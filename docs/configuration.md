# Configuration

Everything Yoru remembers lives in one file, `settings.json`. This page explains how that file is stored and written, and is the reference for every key with its default (taken from the settings schema, `services/SettingsTree.qml`). Back to the [documentation index](README.md).

Most people never need it: every key has a row in the [Settings window](settings-window.md). Use this page when you keep the file in your dotfiles or script changes.

## The file

Everything the window changes is written to `~/.config/yoru/settings.json` (it follows `$XDG_CONFIG_HOME`).

- **Hand edits are picked up live.** Save the file and the shell updates; **Settings > Advanced > Reload from disk** forces a re-read.
- **A missing key means "use the default"**, so a partial file is enough. Keys the shell does not know are ignored.
- The Settings window state (the page you were on) is not here: it lives in `$XDG_STATE_HOME/yoru/settings-ui.json` (default `~/.local/state/yoru/`).
- Themes are separate files in `~/.config/yoru/themes/`, see [Themes](themes.md); `settings.json` only stores the active theme id.

### How the file is written

The shell keeps the whole schema in memory and rewrites the **entire file** shortly after any change (writes are debounced by 80 ms). The result is that:

- the file is **reformatted** and lists every key the shell knows, with its current value, once you change anything from the window;
- keys the shell does not know are dropped on that rewrite (for example the top-level `dock` block that `install.sh` wrote before it switched to `layout.dock.pinnedApps`);
- a hand edit made while the shell has an unsaved change loses to the change in memory, which is written first.

For a checked load of someone else's file use **Import** in Settings > Advanced: wrong types are skipped and unknown keys ignored before anything is applied.

An excerpt, to show the shape:

```json
{
    "general": { "language": "en" },
    "layout": {
        "dock": { "pinnedApps": ["zen", "kitty", "Spotify"], "autoHide": false },
        "topbar": {
            "left": ["workspaces"],
            "center": ["clock"],
            "right": ["player", "memory", "network", "volume"]
        }
    },
    "modules": {
        "player": { "variant": "full" },
        "workspaces": { "defaultCount": 5, "maxCount": 10 }
    },
    "appearance": {
        "theme": "yoru",
        "motion": { "speed": 1.0, "reduceMotion": false },
        "sizing": { "dock": { "icons": { "size": 44 } } },
        "colors": { "textPrimary": "#ffffff" }
    }
}
```

## Sections

| Section | What it holds |
|---|---|
| [`general`](#general) | The interface language |
| [`profile`](#profile) | Your name and photo |
| [`layout`](#layout) | Structure: which widget renders where, the dock, the top bar mode |
| [`modules`](#modules) | Per-widget behavior: player, Island, dictation, wallpaper picker, workspaces |
| [`performance`](#performance) | Memory/CPU presets for low-RAM machines |
| [`display`](#display) | Night light |
| [`appearance`](#appearance) | Every visual token: theme, motion, colors, fonts, sizes |

## general

| Key | Type | Default | Notes |
|---|---|---|---|
| `language` | string | `"en"` | A code listed in `i18n/index.json` (`en`, `pt-BR`). Unknown codes fall back to English. |

## profile

| Key | Type | Default | Notes |
|---|---|---|---|
| `name` | string | `""` | Shown in the Settings sidebar. Empty uses your system user name. |
| `avatar` | string | `""` | A local path or an `https://` link. Remote photos are cached, see [Profile](settings-window.md#profile). |

## layout

Purely structural settings.

| Key | Type | Default | Notes |
|---|---|---|---|
| `topbar.mode` | string | `"bar"` | `"bar"` or `"island"`: replaces the top bar with the [Dynamic Island](modules/island.md). |
| `topbar.left` | list of strings | `["workspaces"]` | Ordered widget tokens for the left zone. |
| `topbar.center` | list of strings | `["clock"]` | Center zone. |
| `topbar.right` | list of strings | `["player", "memory", "network", "bluetooth", "volume"]` | Right zone. |
| `topbar.memoryPollMs` | int | `5000` | How often the memory widget refreshes (the widget never polls faster than 1000). A [performance profile](#performance-profiles) can override it. |
| `dock.items` | list of strings | `["apps"]` | `"apps"` and, optionally, `"player"`. |
| `dock.pinnedApps` | list of strings | `[]` | App ids pinned to the dock. |
| `dock.autoHide` | bool | `false` | Reveal only when the cursor reaches the bottom edge. |
| `dock.preview` | string | `"live"` | `"live"`, `"static"` or `"off"`: window previews on hover. |
| `dock.previewMaxWindows` | int | `3` | Most windows previewed per app. |
| `dock.position` | string | `"bottom"` | Reserved: the value is stored but not read; the dock always anchors to the bottom. |

Widget tokens for `topbar.*` are `"workspaces"`, `"clock"`, `"player"`, `"memory"`, `"network"`, `"bluetooth"`, `"volume"` and `"battery"`. Move a token between arrays, or reorder it within one, to change where it renders. Leaving any of the three arrays (or `dock.items`) empty renders nothing in that spot; it does not fall back to a default. An unknown token renders nothing (for `dock.items` it still takes up one icon gap, which looks like uneven padding).

`dock.items` is a single row, so `"player"` can only go before or after `"apps"`: `["player", "apps"]` for the left edge, `["apps", "player"]` for the right edge. See [Dock](modules/dock.md) and [Top bar](modules/topbar.md).

## modules

| Key | Type | Default | Notes |
|---|---|---|---|
| `player.variant` | string | `"full"` | `"full"`, `"minimal"` or `"compact"`, see [Player](modules/player.md). |
| `player.visualizer` | bool | `true` | `false` means `cava` is never launched. |
| `speech.enabled` | bool | `false` | Turns on the [dictation](modules/dictation.md) integration. |
| `speech.socketPath` | string | `""` | Daemon socket; empty uses `$XDG_RUNTIME_DIR/yoru-speech.sock`. |
| `wallpaper.enabled` | bool | `false` | Turns on the [wallpaper picker](modules/wallpaper.md). |
| `wallpaper.directory` | string | `""` | Folder to scan; empty uses `~/Pictures/Wallpapers`. |
| `wallpaper.cacheDir` | string | `""` | Thumbnail folder; empty uses `$XDG_CACHE_HOME/yoru/wallpaper-thumbnails` (or `~/.cache/yoru/wallpaper-thumbnails`). |
| `wallpaper.roundedCards` | bool | `true` | `false` draws square thumbnails, which uses less GPU memory. |
| `island.autoCollapseMs` | int | `2500` | How long an event stays visible before the Island collapses. |
| `island.expandOnHover` | bool | `false` | Hovering also opens the popover (a click always does). |
| `island.closeOnLeave` | bool | `false` | The popover closes shortly after the cursor leaves. |
| `island.autoHide` | bool | `false` | Hidden until the cursor reaches the top-center of the screen. |
| `island.monitor` | string | `""` | Output name (for example `"eDP-1"`); empty means the first screen. |
| `island.reserveSpace` | bool | `false` | Keep tiled windows below the idle pill. Ignored with `autoHide`. |
| `island.events` | list of strings | `["player", "volume", "network"]` | Which events briefly expand the Island; empty disables them. |
| `island.showTranscript` | bool | `true` | Show the live dictation text next to the waveform. |
| `island.showWorkspace` | bool | `true` | Show the workspace number badge in the collapsed Island. |
| `island.wallpaperInIsland` | bool | `false` | Open the wallpaper picker inside the Island instead of the overlay (needs `wallpaper.enabled`). |
| `workspaces.defaultCount` | int | `5` | Workspace buttons always shown. |
| `workspaces.maxCount` | int | `10` | Hard ceiling; the switcher grows up to it as you focus higher workspaces. The Settings window allows 1 to 20. |

`workspaces.defaultCount` never exceeds `workspaces.maxCount`: when you change one through the Settings window, the other follows (a hand edit is not adjusted). See [Island](modules/island.md) for the behavior of each Island key.

## performance

`performance.profile` turns the heavy features down in one go. Every other key under `performance` is an optional **override**; `null` (the default) means "use the preset, or the regular setting".

| Key | Type | Default | Notes |
|---|---|---|---|
| `profile` | string | `"full"` | `"full"`, `"balanced"` or `"lite"`. |
| `dockPreview` | string or null | `null` | `"live"`, `"static"` or `"off"`. |
| `dockPreviewMaxWindows` | int or null | `null` | Most windows previewed per app. |
| `screens` | list or null | `null` | Which monitors get a dock: `["all"]`, `["primary"]` (the first one) or monitor names such as `["DP-1"]`. `null` or `[]` means all. |
| `player.visualizer` | bool or null | `null` | `false` means `cava` is never launched. |
| `wallpaper.animatedPreview` | bool or null | `null` | `false` skips generating and playing animated GIF previews. |
| `wallpaper.thumbWorkers` | int or null | `null` | Thumbnail decoding pool size. |
| `wallpaper.maxSourcePixels` | int or null | `null` | Source images above this many pixels are rejected instead of decoded. |
| `topbar.memoryPollMs` | int or null | `null` | How often the memory widget refreshes. |

### Performance profiles

The order of precedence is: **explicit `performance.*` value > profile preset > the regular setting** (`layout.dock.preview`, `modules.player.visualizer`, ...).

| Profile | Effect |
| --- | --- |
| `"full"` (default) | No preset: the regular settings apply as-is. |
| `"balanced"` | Static dock previews, 2 thumbnail workers, source images capped at 80M pixels. |
| `"lite"` | Dock previews off, no cava visualizer, no animated GIF previews in the wallpaper picker, 1 thumbnail worker, source images capped at 40M pixels, dock on the primary monitor only, memory widget polled every 10 s. |

Without a profile or override the regular values are: previews and `previewMaxWindows` from `layout.dock`, visualizer from `modules.player.visualizer`, animated previews on, 2 thumbnail workers, a 100M pixel cap, memory poll from `layout.topbar.memoryPollMs`, and the dock on all monitors.

```json
"performance": {
    "profile": "lite",
    "dockPreview": "static",
    "dockPreviewMaxWindows": 3,
    "screens": ["primary"],
    "player": { "visualizer": false },
    "wallpaper": {
        "animatedPreview": false,
        "thumbWorkers": 1,
        "maxSourcePixels": 40000000
    },
    "topbar": { "memoryPollMs": 10000 }
}
```

If none of the monitors listed in `screens` is connected (for example the external one is unplugged), the dock falls back to the first screen. The top bar and the Island already live on a single monitor (the Island's is `modules.island.monitor`).

### System-level safety nets

These live outside Yoru but matter most on 8 GB machines:

```ini
# hyprland.conf
exec-once = systemd-run --user --scope \
  -p MemoryHigh=350M -p MemoryMax=500M -p MemorySwapMax=0 \
  env MALLOC_ARENA_MAX=2 MALLOC_TRIM_THRESHOLD_=65536 \
  quickshell -p ~/.config/quickshell/yoru
```

- `MemoryMax` makes the kernel kill only the shell on a leak, instead of the whole session. `MemoryHigh` throttles it before that point.
- `MALLOC_ARENA_MAX=2` usually reduces the RSS of multithreaded Qt apps.
- On 8 GB machines, consider [`zram-generator`](https://github.com/systemd/zram-generator) for compressed swap in RAM.
- Voice dictation (`yoru-speech` / Whisper) is the largest optional consumer: prefer a `tiny` or `base` model and on-demand loading.
- `quickshell-git` builds from the AUR; on low-RAM machines use `MAKEFLAGS=-j2` to keep the compile from exhausting memory.

## display

Night light, driven by `gammastep`. Off by default: Yoru does not touch gammastep until `enabled` is `true`. See [Displays](settings-window.md#displays).

| Key | Type | Default | Notes |
|---|---|---|---|
| `nightLight.enabled` | bool | `false` | |
| `nightLight.temperature` | int | `4500` | Kelvin, 1000 to 6500 (6500 is the normal screen color). |
| `nightLight.mode` | string | `"always"` | `"always"`, `"schedule"` or `"sun"`. |
| `nightLight.from` | string | `"20:00"` | Schedule start, `HH:MM`. |
| `nightLight.to` | string | `"07:00"` | Schedule end, `HH:MM`; may be earlier than `from` (overnight). |
| `nightLight.latitude` | number or null | `null` | `"sun"` mode, degrees -90 to 90. |
| `nightLight.longitude` | number or null | `null` | `"sun"` mode, degrees -180 to 180. |

This section is not covered by Settings > Advanced "Restore all defaults" or Import (they cover the other sections); restore it from the Displays page.

## appearance

Every constant in `modules/common/Appearance.qml` is overridable here, grouped the same way it is defined there. The Appearance, Motion and per-feature "Size" pages edit these for you. Anything you do not set falls back to the factory value shown below, and colors and sizes both accept partial overrides: bump just `sizing.dock.icons.size`, or just `colors.textPrimary`, without touching anything else.

- **`theme`** (default `"yoru"`): the id of the active [theme](themes.md). It is a label; the colors themselves live in `colors`.
- **`motion`**: `speed` (real, default `1.0`, range `0.5` slower to `2` faster) divides every animation duration; `reduceMotion` (bool, default `false`) makes all animations instant. Delays that are not animations (hide delay, toast hold, marquee pause) are not scaled.
- **`animation`**: durations in milliseconds for hover/press transitions, crossfades, the player's progress bar and the marquee pause.
- **`animationCurves`**: [`Easing`](https://doc.qt.io/qt-6/qml-qtquick-propertyanimation.html#easing.type-prop) type enum values used by those animations. Leave these alone unless you know the Qt enum ints you want.
- **`fonts`**: `primary` is the shell font (data, numbers, icons), `ui` is the font of the Settings window, and `sizes` is the text scale in px.
- **`colors`**: every color token, as `"#RRGGBB"` or `"#AARRGGBB"` (alpha first) hex strings. Surface opacity is the alpha of the surface colors.
- **`sizing`**: per-feature layout constants (dock, top bar, Island, wallpaper picker and the Settings window's own metrics).

### appearance.animation

| Key | Type | Default |
|---|---|---|
| `instant` | int | `80` |
| `fast` | int | `120` |
| `normal` | int | `200` |
| `medium` | int | `300` |
| `slow` | int | `800` |
| `playerProgress` | int | `900` |
| `marqueePause` | int | `1500` |

### appearance.animationCurves

| Key | Type | Default |
|---|---|---|
| `linear` | int | `Easing.Linear` |
| `inOutQuad` | int | `Easing.InOutQuad` |
| `inCubic` | int | `Easing.InCubic` |
| `outCubic` | int | `Easing.OutCubic` |

The defaults are Qt `Easing` enum constants; the file stores their integer values (`Easing.Linear` is `0`).

### appearance.fonts

| Key | Type | Default |
|---|---|---|
| `primary` | string | `"JetBrainsMono Nerd Font"` |
| `ui` | string | `"Inter"` |
| `sizes.xs` | int | `8` |
| `sizes.sm` | int | `12` |
| `sizes.md` | int | `13` |
| `sizes.base` | int | `14` |

### appearance.colors

| Key | Default | Used for |
|---|---|---|
| `transparent` | `"transparent"` | Fully transparent |
| `shellSurface` | `"#9e141212"` | Bar and dock surface |
| `shellSurfaceElevated` | `"#b8141212"` | Island and popup surface |
| `textPrimary` | `"#ffffff"` | Primary text |
| `textSecondary` | `"#c4c4c4"` | Secondary text |
| `textMuted` | `"#a0a0a0"` | Muted text |
| `textDisabled` | `"#4cffffff"` | Disabled text |
| `textOnLight` | `"#505050"` | Text on light |
| `stateDanger` | `"#FF8080"` | Danger |
| `hoverSoft` | `"#1fffffff"` | Hover |
| `hoverStrong` | `"#29ffffff"` | Hover (strong) |
| `indicatorActive` | `"#e6ffffff"` | Active indicator |
| `indicatorInactive` | `"#73ffffff"` | Inactive indicator |
| `cardPlaceholder` | `"#14ffffff"` | Card placeholder |
| `scrim` | `"#66000000"` | Shadow and scrim |
| `accent` | `"#ededed"` | Accent |
| `accentInk` | `"#141212"` | Text on accent |
| `selection` | `"#1affffff"` | Selection |
| `border` | `"#14ffffff"` | Border |
| `inputBorder` | `"#26ffffff"` | Input border |
| `focusRing` | `"#73ffffff"` | Focus ring |
| `modified` | `"#f3c27a"` | Changed marker |
| `windowSurface` | `"#eb141212"` | Window background |
| `sidebarSurface` | `"#09ffffff"` | Sidebar |
| `cardSurface` | `"#0dffffff"` | Card |
| `popoverSurface` | `"#262222"` | Menus and toasts |
| `previewTop` | `"#2c3f5a"` | Preview wallpaper (top) |
| `previewBottom` | `"#1b1726"` | Preview wallpaper (bottom) |
| `notch` | `"#050505"` | Preview island |

### appearance.sizing

All sizes are in pixels unless noted.

#### sizing.dock

| Key | Type | Default |
|---|---|---|
| `panelHeight` | int | `84` |
| `bottomMargin` | int | `14` |
| `radius` | int | `18` |
| `padding.top` | int | `1` |
| `padding.bottom` | int | `4` |
| `padding.left` | int | `14` |
| `padding.right` | int | `14` |
| `previewRadius` | int | `14` |
| `icons.size` | int | `46` |
| `icons.spacing` | int | `12` |
| `icons.hoverPadding` | int | `5` |
| `icons.hoverRadius` | int | `13` |

`sizing.dock.padding` insets the dock's row of items from its background on each side independently; for example `{ "left": 30, "right": 2 }` shifts the whole item row toward the right edge instead of centering it. `sizing.dock.icons` groups everything about the app icons: `size`, `spacing`, and `hoverPadding` / `hoverRadius` (the highlight circle behind an icon on hover; `hoverPadding` is how far it extends past `size` on each side, so the highlight scales when you change `size`). If one edge of the dock looks off even with equal `padding.left` and `padding.right`, check `layout.dock.items` for a typo before touching padding.

#### sizing.topbar

| Key | Type | Default |
|---|---|---|
| `cardRadius` | int | `15` |
| `workspaceButtonFocusedSize` | int | `13` |
| `workspaceButtonIdleSize` | int | `8` |

#### sizing.island

| Key | Type | Default |
|---|---|---|
| `idleHeight` | int | `34` |
| `idleWidth` | int | `120` |
| `hiddenHeight` | int | `4` |
| `hotspotWidth` | int | `360` |
| `radius` | int | `20` |
| `padding` | int | `18` |
| `maxWidth` | int | `440` |
| `openMargin` | int | `10` |
| `flare` | int | `12` |

`flare` is the size of the concave wave where the Island meets the top edge (`0` for straight sides); `hiddenHeight` and `hotspotWidth` size the auto-hide strip; `openMargin` is the popover padding.

#### sizing.wallpaper

| Key | Type | Default |
|---|---|---|
| `overlayWidth` | int | `1000` |
| `overlayHeight` | int | `550` |
| `overlayRadius` | int | `15` |
| `itemWidth` | int | `200` |
| `itemHeight` | int | `500` |
| `itemRadius` | int | `12` |

#### sizing.settings

The Settings window's own metrics. The first four (`width`, `height`, `sidebarWidth`, `radius`) are the ones most worth changing; the rest are row heights, control sizes and spacing.

| Key | Type | Default |
|---|---|---|
| `width` | int | `960` |
| `height` | int | `640` |
| `sidebarWidth` | int | `232` |
| `radius` | int | `18` |
| `sidebarItemHeight` | int | `30` |
| `sidebarItemRadius` | int | `8` |
| `tileSize` | int | `22` |
| `tileRadius` | int | `6` |
| `toolbarHeight` | int | `50` |
| `contentPadding` | int | `20` |
| `groupLabelSize` | int | `11` |
| `rowMinHeight` | int | `44` |
| `rowPaddingX` | int | `14` |
| `rowPaddingY` | int | `8` |
| `rowGap` | int | `16` |
| `controlHeight` | int | `28` |
| `controlRadius` | int | `8` |
| `cardRadius` | int | `12` |
| `switchWidth` | int | `36` |
| `switchHeight` | int | `20` |
| `switchThumb` | int | `16` |
| `sliderWidth` | int | `150` |
| `sliderTrack` | int | `4` |
| `sliderThumb` | int | `16` |
| `pageMaxWidth` | int | `640` |
| `pageGap` | int | `22` |
| `heroPreviewWidth` | int | `150` |
| `heroPreviewHeight` | int | `74` |
| `dotSize` | int | `6` |
| `focusRingWidth` | int | `2` |
| `menuItemHeight` | int | `28` |
| `menuMinWidth` | int | `128` |
| `popupRadius` | int | `10` |
| `toastBottomMargin` | int | `16` |
| `disabledOpacity` | real | `0.5` |
| `popupScale` | real | `0.95` |
| `shapePreviewHeight` | int | `96` |
| `sheetWidth` | int | `380` |
| `sheetListHeight` | int | `288` |
| `colorAreaHeight` | int | `150` |
| `colorBarHeight` | int | `14` |
| `colorPopoverWidth` | int | `232` |
| `accentSwatch` | int | `24` |
| `fontListHeight` | int | `260` |
