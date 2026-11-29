# Architecture

How the repository is organized, what each layer is responsible for, how settings flow through the shell, how the Settings window code is laid out, and how to add a settings page. Back to the [documentation index](README.md).

Yoru is plain QML on [Quickshell](https://quickshell.org/): `shell.qml` instantiates the modules, controllers expose IPC, and singleton services hold state. There is no build step.

## Repository structure

```
yoru/
├── shell.qml             # Entry point: instantiates modules and controllers
├── install.sh            # First-time install (packages, audio sink, symlink, settings); also sourced by update.sh
├── update.sh             # Pull the latest version and re-apply what changed
├── .config/cava/cava.conf  # CAVA config copied to ~/.config/cava/configs/yoru.conf
├── assets/screenshots/   # Images used by the README
├── docs/                 # This documentation
├── controllers/          # Always-alive objects: IPC targets and bridges to external daemons
│   ├── SettingsController.qml    # `settings` IPC target (open / close / toggle)
│   ├── ThemeController.qml       # `theme` IPC target (apply / next / list), keeps ThemeService alive
│   ├── BluetoothController.qml   # `bluetooth` IPC target (power / connect / disconnect / list)
│   ├── DisplayController.qml     # `display` IPC target (nightlight / brightness)
│   ├── WallpaperController.qml   # `wallpaper` IPC target (toggle), only while the picker is enabled
│   ├── WallpaperSync.qml         # Mirrors the current wallpaper onto every monitor
│   └── SpeechController.qml      # Bridges yoru-speech events into SpeechState, only while dictation is enabled
├── i18n/                 # UI translations
│   ├── index.json        # Language list
│   ├── en.json           # Source language and fallback
│   └── pt-BR.json
├── themes/               # Built-in themes (read-only JSON): yoru, graphite, midnight, solid
├── scripts/
│   └── i18n-check.py    # Checks translations, hardcoded Settings text and unknown keys
├── services/             # Singleton state managers
│   ├── Settings.qml          # Persistent options (settings.json) with the path API
│   ├── SettingsTree.qml      # The schema: every key and its default (a JsonAdapter)
│   ├── SettingsDefaults.qml  # Pristine copy of the schema, for "modified" dots and restore
│   ├── ThemeService.qml      # Built-in and user themes: apply, create, edit, watch the folder
│   ├── I18n.qml              # Translations
│   ├── ImageCache.qml        # Disk cache for remote images (profile photo, album art)
│   ├── MonitorService.qml    # Reads monitors, applies/saves display settings (yoru-monitors.conf)
│   ├── NightLightService.qml # Drives gammastep
│   ├── BrightnessService.qml # Monitor brightness: brightnessctl and ddcutil
│   ├── BindsService.qml      # Yoru's Hyprland binds (yoru-binds.conf)
│   ├── Eyedropper.qml        # "Pick from screen" through hyprpicker (optional)
│   ├── PlayerService.qml     # MPRIS media state + CAVA integration
│   ├── AppSearch.qml         # App discovery, fuzzy search and icon resolution
│   └── TaskbarApps.qml       # Pinned + open apps grouped by app id
└── modules/              # UI
    ├── topbar/           # Top bar: TopBar.qml, TopBarWidget.qml, widgets/ (Battery, BluetoothIndicator, Clock, Memory, Network, Volume, WorkSpaces)
    ├── island/           # Dynamic Island: Island.qml, IslandPopover.qml, IslandWallpapers.qml, BatteryIcon.qml
    ├── dock/             # Dock.qml, DockApps.qml, DockAppButton.qml
    ├── player/           # Player.qml, PlayerContextMenu.qml, track/ (album, info, controls, progress, waveform)
    ├── wallpaper/        # Picker overlay: carousel, model, state/, scripts/ (scan + thumbnails, Python)
    ├── speech/           # Dictation UI: ipc/ (socket), qml/ (indicator, transcript pill), state/
    ├── common/           # Appearance.qml (theme tokens), functions/ (FuzzySort, Levenshtein, date helpers)
    └── settings/         # The Settings window, see below
```

## Layers

**`shell.qml`** is the single entry point. It always creates the Dock, `WallpaperSync`, and the Settings, Theme, Bluetooth and Display controllers; it lazily creates the top bar or the Island (by `layout.topbar.mode`), the speech controller (only with `modules.speech.enabled`), the wallpaper overlay and controller (only with `modules.wallpaper.enabled`), and the Settings window (only while it is open).

**Controllers** (`controllers/`) are always-alive objects with no UI. They expose Quickshell `IpcHandler` targets (see [IPC](ipc.md)), keep services alive while no window uses them (`ThemeController` keeps `ThemeService` watching the themes folder), or bridge external daemons (`SpeechController`, `WallpaperSync`). The `island` IPC target is the exception: it lives in `modules/island/Island.qml`.

**Services** (`services/`) are `pragma Singleton` objects that own state and talk to the system (files, `hyprctl`, `nmcli`, `gammastep`, MPRIS, PipeWire). Modules and pages read them; they do not know about UI.

**Modules** (`modules/`) are the UI. Each module reads settings through `Settings` and visuals through `Appearance`, and none of them knows whether it is inside the top bar or the Island (the Island reuses widget logic such as `Memory`, `Battery` and `BluetoothIndicator` as hidden probes).

## The settings stack

```
settings.json  <->  SettingsTree (JsonAdapter)  ->  Settings (path API)  ->  Appearance  ->  UI
                    SettingsDefaults (pristine)  ->  "modified" dots, restore
```

- **`SettingsTree.qml`** is the schema: a `JsonAdapter` with every key and its factory default. It is instantiated twice, as the file-backed adapter inside `Settings` and pristine inside `SettingsDefaults`. The full list is in [Configuration](configuration.md).
- **`Settings.qml`** loads and saves `settings.json` (rewriting the whole file on change, watching it for outside edits), exposes the sections as aliases (`Settings.layout`, `Settings.modules`, ...) and offers the **path API** used by the Settings window and IPC:

  | Function | Purpose |
  |---|---|
  | `get(path)` / `set(path, value)` | Read or write a leaf by dotted path, e.g. `"modules.island.autoHide"` |
  | `defaultValue(path)` / `isDefault(path)` | Compare with the factory default |
  | `reset(path)` / `resetSection(prefix)` | Restore a leaf or everything under a prefix |
  | `leavesOf(prefix)` / `isSectionDefault(prefix)` | Enumerate leaves, test a section |
  | `snapshot(prefixes)` / `restoreSnapshot(snap)` | Capture and put back values (undo) |
  | `reload()` | Re-read the file from disk |

  `set()` also emits `changed(path)`, which `ThemeService` uses to save edits into the active user theme. It also resolves the **performance** layer: `Settings.dockPreview`, `visualizer`, `thumbWorkers`, `memoryPollMs` and friends return *explicit override > profile preset > regular setting*, and `screenEnabled(screen)` implements the dock monitor filter. The `display` section is read through the path API (`Settings.get("display.nightLight.enabled")`); it has no alias.
- **`Appearance.qml`** (in `modules/common/`) wraps `Settings.appearance.*` as typed tokens (`Appearance.colors.textPrimary`, `Appearance.sizing.dock.radius`, `Appearance.animation.normal`, ...). Durations are divided by `motion.speed` and become `0` with reduce motion; delays that are not animations (`hideDelay`, `toastHold`) are not scaled.
- **`I18n.qml`** loads `i18n/en.json` (source and fallback) and the selected language, and offers `tr(key, args)` and `trn(key, count, args)` (plural suffixes `_one` / `_other`, `{placeholders}`). A missing key returns the key itself.

## Settings window code organization

`modules/settings/` is organized by role, one folder per kind of file:

| Path | Holds |
|---|---|
| `SettingsWindow.qml` | Window frame and shortcuts |
| `SettingsRegistry.js` | Groups, pages, subpages, icons, search metadata, nav id helpers, i18n key builders |
| `window/` | Window chrome: `Sidebar`, `Toolbar`, `Toast` |
| `scaffold/` | Page structure: `SettingsPage`, `SettingsGroup` (card), `SettingsNote`, `RevealMark` (search highlight) |
| `controls/` | Interactive `Y*` primitives (`YSwitch`, `YSlider`, `YSelect`, `YKeyRecorder`, ...) and drawing bits (`Hairline`, `YGlyph`, `YChecker`) |
| `rows/` | `SettingsRow` and its typed variants (`SwitchRow`, `SliderRow`, `SelectRow`, `SectionNavRow`, ...) |
| `sheets/` | Modal sheets: `ConfirmSheet`, `AppPickerSheet`, `CreateThemeSheet` |
| `views/` | Non-interactive pieces shared by pages: `HeroCard`, `TopbarModeHero`, `TileRow`, `EmptyState`, `CommandBox`, `Hint`, `ErrorText`, `Tag`, `SourceTag`, `ThemePreview`, `YAvatar`, `NowPlayingCard`, `ZoneEditor` |
| `helpers/` | Pure JS functions, one file per scope (`.pragma library`): `nmcli`, `network`, `bluetooth`, `audio`, `lists`, `options`, `paths`, `json`, `color`, `settingsImport` |
| `consts/` | Shared discriminants and fixed data (`.pragma library`), separate from functions: `network`, `bluetooth`, `audio`, `layout`, `displays`, `dialogs`, `advanced`, `profile`, `appearance`, `settingsImport` |
| `pages/` | One file per page and subpage |
| `state/` | `SettingsState` (navigation, history, undo, toasts, overlays, last page) and `SettingsSearch` (the search index) |

### Rules for new code

- A component used by more than one page goes to `views/`, `rows/` or `sheets/`. An inline `component X:` is only for a piece used by a single page.
- A function that touches neither page state nor a singleton goes to `helpers/<scope>.js`. If it needs `I18n` or a service, pass the value in as a parameter (for example `SettingsImport.validate(..., I18n.languages)`).
- A string compared in more than one place goes to `consts/` (use `NetworkConsts.Action.FORGET`, never `"forget"`). QML properties cannot start with a capital letter, so use the import namespace directly.
- i18n keys stay literal in QML (`scripts/i18n-check.py` verifies them). The navigation keys that are built dynamically come from `Registry.pageTitleKey`, `subpageTitleKey` and `groupTitleKey`.
- Nerd Font glyph extractions are done with a script that copies the text, never retyped, and the glyph set is checked before and after.
- No visual literals (colors, radii, sizes, durations): use `Appearance` tokens.

### How search finds rows

The search index (`state/SettingsSearch.qml`) is derived from the i18n dictionaries and the registry, with nothing declared per row. Every dictionary key under a registry `i18n` prefix becomes a row entry when it is a title (`<prefix>.<name>.label`, `.title`, `<prefix>.group.<x>`, or an item of a subpage namespace); its description is `<base>.description`. A key goes to the page with the **longest** matching prefix, so `island.shapePage.*` belongs to `island/shape` and the rest of `island.*` to the Island page. `<base>.keywords` and `search.keywords.<pageId>` add aliases per language. A result finds its row by title through `RevealMark`, which `SettingsRow`, `HeroCard` and `SettingsGroup` use to register themselves. Both the current language and English are searched.

## Adding a settings page

1. **Schema.** Add the keys with their defaults to `services/SettingsTree.qml`. If they are import-validated enums or ranges, add them to `modules/settings/consts/settingsImport.js`.
2. **Registry.** Add an entry to a group in `SettingsRegistry.js`:

   ```js
   { id: "example", icon: "<nerd font glyph>", tint: "#34c759", keywords: [], i18n: ["example"], paths: ["modules.example"], source: "pages/ExamplePage.qml" }
   ```

   - `id` is the nav id (also what `settings open <id>` accepts).
   - `i18n` lists the key prefixes that belong to the page (used by search).
   - `paths` lists the settings prefixes the page edits: they drive the modified dot and the toolbar restore button.
   - `subpages: [{ id: "example/more", i18n: [...], source: "pages/ExampleMorePage.qml", paths: [...] }]` adds nested pages.
3. **Page file.** Create `pages/ExamplePage.qml` with a `SettingsPage` root, `SettingsGroup` cards and typed rows. A row with a `path` gets the modified dot and the hover restore button for free:

   ```qml
   SettingsPage {
       SettingsGroup {
           title: I18n.tr("example.group.main")

           SwitchRow {
               path: "modules.example.enabled"
               title: I18n.tr("example.enabled.label")
               description: I18n.tr("example.enabled.description")
           }
       }
   }
   ```

4. **i18n.** Add the keys to `i18n/en.json` **and** every other language: `nav.<id>` (sidebar title), `subnav.<page>.<sub>` for subpages, `example.group.*`, `<row>.label` / `<row>.description`, and optionally `search.keywords.<id>` and `<row>.keywords`. Then run `python3 scripts/i18n-check.py`.
5. **Try it.** A page file the live shell never loaded before may need a shell restart, see [Contributing](contributing.md#dev-loop).

## Other pieces

- **`modules/common/functions/`** has FuzzySort (`fuzzysort.js`, wrapped by `Fuzzy.qml`), Levenshtein distance (`levendist.js`, `Levendist.qml`) and `DateUtils.qml`.
- **Wallpaper scripts** in `modules/wallpaper/scripts/` are Python (`scan_wallpapers.py`, `generate_thumbnails.py`), run by `WallpaperModel`.
- **Speech** is split by role: `ipc/SpeechIpc.qml` (Unix socket client), `state/SpeechState.qml` (state, mic waveform), `qml/` (indicator, transcript pill, bars).
- **`AppSearch`** provides fuzzy app search and the icon resolution chain (desktop entry icon, substitutions, name guesses, fuzzy lookups) used by the dock and the Dock settings picker.
