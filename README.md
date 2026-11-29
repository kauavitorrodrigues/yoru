# Yoru

<div align="center">

### A minimal desktop shell for Wayland

Built with [Quickshell](https://quickshell.org/)

[![License](https://img.shields.io/badge/license-MIT-9ccbfb?style=for-the-badge&labelColor=101418&color=FFFFFF)](LICENSE)

</div>

Yoru is a custom desktop shell for [Hyprland](https://hyprland.org/), built entirely in QML using the Quickshell framework. It provides a clean top bar (or an optional Dynamic Island), an application dock, a music player widget with audio visualization, and a Settings window to configure all of it without editing files.

## Screenshots

### Shell

<div align="center">

| Dynamic Island and dock | Wallpaper picker in the Island |
|:---:|:---:|
| <img src="assets/screenshots/shell/island-desktop.webp" alt="Desktop with the Dynamic Island and the dock" /> | <img src="assets/screenshots/shell/island-wallpaper-picker.webp" alt="Wallpaper picker opened inside the Dynamic Island" /> |

| Top bar | Player widget |
|:---:|:---:|
| <img src="assets/screenshots/shell/overview.png" alt="Top bar overview" /> | <img src="assets/screenshots/shell/player.png" alt="Player widget" /> |

| Voice dictation | Wallpaper picker |
|:---:|:---:|
| <img src="assets/screenshots/shell/transcription.png" alt="Voice dictation" /> | <img src="assets/screenshots/shell/wallpaper-picker.png" alt="Wallpaper picker overlay" /> |

</div>

### Settings window

Every option is configured from the Settings window (`Super + ,`), with themes, live preview and English or Portuguese.

<div align="center">

| Dynamic Island | Appearance and themes |
|:---:|:---:|
| <img src="assets/screenshots/settings/island.webp" alt="Dynamic Island settings" /> | <img src="assets/screenshots/settings/appearance.webp" alt="Appearance settings with the Midnight theme" /> |

| Profile | Displays |
|:---:|:---:|
| <img src="assets/screenshots/settings/profile.webp" alt="Profile settings with a GitHub avatar" /> | <img src="assets/screenshots/settings/displays.webp" alt="Display settings with the Graphite theme" /> |

| Dock | Player |
|:---:|:---:|
| <img src="assets/screenshots/settings/dock.webp" alt="Dock settings with pinned apps" /> | <img src="assets/screenshots/settings/player.webp" alt="Player settings with the Spotify now playing card" /> |

| Performance | Sound |
|:---:|:---:|
| <img src="assets/screenshots/settings/performance.webp" alt="Performance profiles" /> | <img src="assets/screenshots/settings/sound.webp" alt="Sound settings with per-app volume" /> |

| Keyboard shortcuts | Em português |
|:---:|:---:|
| <img src="assets/screenshots/settings/shortcuts.webp" alt="Keyboard shortcuts with the Solid theme" /> | <img src="assets/screenshots/settings/island-pt-br.webp" alt="Settings window in Brazilian Portuguese" /> |

</div>

## Repository Structure

```
yoru/
├── shell.qml           # Main entry point
├── install.sh          # First-time install (packages, audio sink, symlink, settings)
├── update.sh           # Pull the latest version and re-apply what changed
├── controllers/        # IPC-facing controllers (bridge daemon events to state)
│   ├── SpeechController.qml
│   ├── WallpaperController.qml
│   ├── WallpaperSync.qml
│   ├── SettingsController.qml   # `settings` IPC target (open / close / toggle)
│   ├── ThemeController.qml      # `theme` IPC target (apply / next / list)
│   └── BluetoothController.qml  # `bluetooth` IPC target (power / connect / disconnect / list)
├── i18n/               # UI translations
│   ├── index.json      # Language list
│   ├── en.json         # Source language and fallback
│   └── pt-BR.json
├── themes/             # Built-in themes (read-only JSON, see Themes)
│   ├── yoru.json, graphite.json, midnight.json, solid.json
├── scripts/
│   └── i18n-check.py   # Checks translations and hardcoded UI text
├── modules/            # UI components
│   ├── topbar/         # Top system bar and widgets
│   ├── island/         # Dynamic Island (optional replacement for the top bar)
│   ├── dock/           # Application dock
│   ├── player/         # Music player widget
│   ├── settings/       # Settings window
│   │   ├── SettingsWindow.qml    # Window frame and shortcuts
│   │   ├── SettingsRegistry.js   # Page list, groups, icons, search metadata, nav ids
│   │   ├── window/     # Window chrome: sidebar, toolbar, toast
│   │   ├── scaffold/   # Page structure: page, group (card), note, search reveal mark
│   │   ├── controls/   # Interactive Y* primitives (switch, slider, select, ...) and drawing bits
│   │   ├── rows/       # Settings rows (SettingsRow and its typed variants)
│   │   ├── sheets/     # Modal sheets (confirm, app picker, create theme)
│   │   ├── views/      # Non-interactive pieces shared by pages (cards, tags, empty states)
│   │   ├── helpers/    # Pure JS functions, one file per scope (.pragma library)
│   │   ├── consts/     # Shared constants and discriminants (.pragma library)
│   │   ├── pages/      # One file per page (and subpage)
│   │   └── state/      # Window state (SettingsState) and search (SettingsSearch)
│   ├── speech/         # Voice dictation UI (optional, see below)
│   ├── wallpaper/      # Wallpaper picker overlay (optional, see below)
│   └── common/         # Shared utilities and algorithms
└── services/           # Singleton state managers
    ├── Settings.qml        # Persistent shell options (settings.json) with a path API
    ├── SettingsTree.qml    # The settings schema: every key and its default
    ├── SettingsDefaults.qml # Pristine copy of the schema, used for "modified" and restore
    ├── ThemeService.qml    # Built-in and user themes: apply, create, edit, watch the folder
    ├── I18n.qml            # Translations
    ├── ImageCache.qml      # Disk cache for remote images (profile photo, album art)
    ├── MonitorService.qml  # Reads monitors and applies/saves display settings (yoru-monitors.conf)
    ├── Eyedropper.qml      # "Pick from screen" through hyprpicker (optional)
    ├── PlayerService.qml   # MPRIS media state + CAVA integration
    ├── AppSearch.qml       # App discovery and icon resolution
    └── TaskbarApps.qml     # Open window tracking
```

## Features

**Settings Window**
A macOS System Settings–style window that replaces hand-editing `settings.json`. A sidebar groups 14 pages under Account, Shell, Layout, Modules and System. Search (`Ctrl+F` / `Ctrl+K`) finds any option; changes apply live; a dot marks every value that differs from the default, and rows, pages or everything can be restored with an Undo toast. Settings can be exported and imported. Set your name and photo (a local path or an `https://` link, cached in `~/.cache/yoru/images` and refreshed at most daily), pick a theme, accent color and fonts, adjust opacity, animation speed or turn on reduce motion, and control output/input devices and per-app volume under Sound. Available in English and Português (Brasil). See [Configuration](#configuration).

**Top Bar**
System panel with workspace switcher, clock, RAM usage, network status, Bluetooth indicator, and volume control. Volume adjusts with the scroll wheel; left-click opens pavucontrol, right-click opens pw-top.

**Application Dock**
Shows pinned and open applications with window count indicator dots for running windows only. Left-click cycles through windows (or launches when not running), middle-click launches a new instance, and right-click toggles pin/unpin. Pinned apps persist across restarts and can also be managed in Settings > Dock (stored in `settings.json`, see [Configuration](#configuration)).

**Music Player**
MPRIS-based player widget for Spotify with album art, scrolling track info, playback controls, a progress bar, and a live audio waveform powered by [CAVA](https://github.com/karlstav/cava). Ships in three variants — `full`, `minimal`, and `compact` — and can be placed in the top bar or the dock, configurable in Settings > Player; see [Configuration](#configuration) below.

**App Search**
Fuzzy application search using FuzzySort with a smart icon resolution fallback chain — handles mismatched app IDs, Steam games, and more.

**Workspace Switching**
Hyprland workspace integration with numbered buttons (1–9) dispatched over IPC.

**Voice Dictation** *(optional)*
Live speech-to-text preview while recording, shown as a floating pill under the top bar, plus a waveform indicator that replaces the clock while active. Fully opt-in — see [Voice Dictation](#voice-dictation-optional) below.

**Wallpaper Picker** *(optional)*
A keyboard-driven overlay for browsing and applying wallpapers, with cached thumbnails generated in the background. Toggled via a keybind instead of always visible. Fully opt-in — see [Wallpaper Picker](#wallpaper-picker-optional) below.

## Installation

> **Arch Linux only** for now.

Clone the repo and run the install script:

```bash
git clone https://github.com/kauavitorrodrigues/yoru
cd yoru
./install.sh
```

The script will:

1. Install `yay` if not present
2. Install all required packages via `pacman` and `yay` (including the `inter-font` package used by the Settings window)
3. Create a persistent virtual **Spotify Sink** in PipeWire — Spotify routes here so CAVA can capture it in isolation, and a loopback forwards the audio back to your real output so you can still hear it
4. Add a WirePlumber rule that automatically routes Spotify to that sink on launch
5. Copy the CAVA config to `~/.config/cava/configs/yoru.conf`
6. Symlink the repo to `~/.config/quickshell/yoru`
7. Create `~/.config/yoru/settings.json` for persistent shell settings (including dock pinned apps)
8. Print the optional Hyprland lines for the Settings shortcut (see [Configuration](#configuration))

Then start Yoru:

```bash
quickshell -p ~/.config/quickshell/yoru
```

Or add it to `hyprland.conf` to launch on startup:

```ini
exec-once = quickshell -p ~/.config/quickshell/yoru
```

### Audio visualization note

After the first Spotify launch post-install, WirePlumber should automatically route it to the **Yoru Spotify Sink**. You should hear audio normally and see the waveform in the player widget.

If something doesn't work:

- **No waveform / can't hear Spotify** — open `pavucontrol`, go to the **Playback** tab, and manually set Spotify's output to *Yoru Spotify Sink*. The loopback will then forward it to your real output.
- **Waveform works but no sound** — the loopback may not have linked correctly. Re-run `./install.sh` and restart Spotify.

> WirePlumber 0.5+ is required for the automatic routing rule. Older setups will need the manual `pavucontrol` step.

### Updating

From your Yoru checkout:

```bash
./update.sh
```

The script fetches the upstream of your current branch, shows the incoming commits, fast-forwards (`git pull --ff-only`), re-applies the install steps that can change between versions (missing packages, the `~/.config/quickshell/yoru` symlink, the CAVA config, the PipeWire/WirePlumber configs), and restarts the running shell.

| Option | Effect |
|---|---|
| `--dry-run` | Print every action, change nothing (it still runs `git fetch` to show incoming commits) |
| `--force` | Re-apply all steps even when there are no new commits |
| `--no-restart` | Do not restart the running Yoru shell |
| `-h`, `--help` | Show usage |

What it does, in order:

1. Refuses to run with uncommitted changes to tracked files or a detached HEAD.
2. Backs up `settings.json` to `settings.json.bak-YYYYMMDD-HHMMSS` (honours `XDG_CONFIG_HOME`); the 5 newest backups are kept.
3. Fetches the upstream. With no new commits it prints "Already up to date" and exits.
4. If your branch has diverged from upstream it stops and tells you how to rebase or merge. It never merges or rebases for you.
5. Pulls, then re-runs itself from the freshly pulled copy so update-logic improvements apply immediately.
6. Installs only missing packages, fixes the symlink if it points elsewhere, and rewrites the CAVA/PipeWire/WirePlumber configs only when their content changed. PipeWire is restarted only when its configs changed. `settings.json` is never overwritten.
7. Inside Hyprland, kills only the Quickshell instance running this config (`qs kill -i <id>`) and relaunches it with `hyprctl dispatch exec`. Elsewhere it prints how to restart manually.
8. Checks `hyprland.conf` (and files it `source`s) for the optional settings keybind and `float-yoru-settings` windowrule and prints them if missing. It never edits your Hyprland config.
9. Prints a summary: commits applied, packages installed, what changed, backup path.

If the update misbehaves, restore your settings from the latest `settings.json.bak-*` in `~/.config/yoru/`.

### Configuration

Yoru is configured from its **Settings window**. Open it with a keybind (below) or from the shell with `qs -p ~/.config/quickshell/yoru ipc call settings open`, change anything, and the shell updates immediately: there is nothing to save or reload. A dot next to a page or a row marks a value that differs from the default, and every row has a restore button.

The sidebar has five groups and 14 pages: **Account** (Profile), **Shell** (General, Appearance, Motion), **Layout** (Top Bar, Island, Dock, Workspaces, Displays), **Modules** (Player, Wallpapers, Dictation) and **System** (Performance, Advanced).

**Keyboard shortcuts.** Settings > Keyboard shortcuts records binds for Yoru's own actions (open settings and a few pages, island toggle/expand/collapse, wallpaper picker, next theme, Bluetooth power, night light, brightness). Click a shortcut, press the keys; Esc cancels, Backspace clears. A shortcut is applied to the running Hyprland straight away (`hyprctl --batch`) and saved to `~/.config/hypr/yoru-binds.conf` (`$XDG_CONFIG_HOME/hypr/`), which the page can add to your `hyprland.conf` as a `source =` line (with a backup, `hyprland.conf.bak-yoru-shortcuts`). Yoru only ever writes that file. Actions you already bind yourself are shown as "Set in hyprland.conf" and left alone, the rest of your binds are listed read-only, and picking a combination another bind uses warns you and asks first. Combinations Hyprland already grabs never reach the window, so they can't be recorded there.

To set the bind by hand instead (for example before the page can open), add this to `hyprland.conf` (the window is a normal floating window titled "Yoru Settings"; `install.sh` prints these same lines at the end):

> **Use the same path everywhere.** `qs -p <path> ipc call …` only reaches a running shell started with that exact `<path>`. If your `exec-once` starts Yoru with `qs -p /path/to/yoru/shell.qml`, your binds must use that path too, not `~/.config/quickshell/yoru` (and vice versa). The Keyboard shortcuts page and `update.sh` reuse the path the running shell was started with.

```ini
bind = $mainMod, comma, exec, qs -p ~/.config/quickshell/yoru ipc call settings toggle

windowrule {
    name = float-yoru-settings
    match:title = ^Yoru Settings$
    float = true
    center = true
}
```

The window rule uses Hyprland 0.56 block syntax and matches on the title, so the window title stays "Yoru Settings" in every language (translations must not change `settings.window.title`). `$mainMod` is usually Super, so the shortcut is `Super + ,`.

#### Displays

Settings > Displays configures your monitors live: resolution and refresh rate, scale, rotation, variable refresh rate, arrangement (drag the displays in the diagram, or move the selected one with the arrow keys) and mirroring. Changes are applied to Hyprland straight away with `hyprctl keyword monitor` and you get 15 seconds to confirm them; if you do nothing (or press Revert) the previous settings come back. Confirmed settings are written to `~/.config/hypr/yoru-monitors.conf` (or `$XDG_CONFIG_HOME/hypr/yoru-monitors.conf`), one rule per display:

```ini
monitor = DP-1, 1920x1080@143.98, 0x0, 1, vrr, 0
```

For the settings to survive a restart, `hyprland.conf` must load that file, after any generic `monitor=,preferred,auto,auto` rule so it overrides it:

```ini
source = ~/.config/hypr/yoru-monitors.conf
```

The Displays page warns when that line is missing and has an "Add to hyprland.conf" button that appends it at the end of `hyprland.conf` after saving a backup as `hyprland.conf.bak-yoru`.

**Night light** (Settings > Displays) runs `gammastep` for you: a fixed temperature, a schedule (HH:MM to HH:MM, overnight ranges work) or sunset to sunrise (needs your latitude and longitude). It is off by default and Yoru does not touch gammastep until you turn it on. When enabled it stops any other `gammastep` first (`pkill -x gammastep`) and runs its own, and turning it off resets the screen with `gammastep -x`. If your `hyprland.conf` still has an `exec-once = gammastep ...` line (for example `gammastep -O 5000`), the page shows it with its file and line number: remove it, otherwise it fights Yoru at every login. Yoru never edits that file.

**Brightness** (same page) changes the real monitor brightness: `brightnessctl` for laptop backlights and DDC/CI through `ddcutil` for external monitors. For DDC the page shows the setup steps when it is not ready:

```sh
sudo pacman -S ddcutil
echo i2c-dev | sudo tee /etc/modules-load.d/i2c-dev.conf && sudo modprobe i2c-dev
sudo usermod -aG i2c $USER   # then log out and back in
```

Both can be bound from Settings > Keyboard shortcuts, or by hand (brightness applies to the focused monitor, in percent):

```ini
bind = $mainMod, N, exec, qs -p ~/.config/quickshell/yoru ipc call display nightlight toggle
binde = , XF86MonBrightnessUp, exec, qs -p ~/.config/quickshell/yoru ipc call display brightness -- +5
binde = , XF86MonBrightnessDown, exec, qs -p ~/.config/quickshell/yoru ipc call display brightness -- -5
```

`display nightlight on|off|toggle` and `display brightness +N|-N|N` are the two functions.

Open a specific page from a script with `qs -p ~/.config/quickshell/yoru ipc call settings open <page>`. Pages are `profile`, `general`, `appearance`, `motion`, `topbar`, `island`, `dock`, `workspaces`, `displays`, `player`, `wallpapers`, `dictation`, `performance` and `advanced`. Subpages use a slash: `appearance/customize`, `motion/timing`, `topbar/size`, `island/shape`, `dock/size` and `wallpapers/size`. `settings close` and `settings toggle` also exist.

**Network.** The Network page talks to NetworkManager through `nmcli` (`sudo systemctl enable --now NetworkManager`); without it the page says so. With no Wi-Fi adapter it shows a "No Wi-Fi adapter" card and still lists wired connections. Docker, bridge and virtual devices are hidden.

**Bluetooth.** The Bluetooth page uses Quickshell's native BlueZ module, so it needs `bluez` and `bluez-utils` installed and the service running (`sudo pacman -S bluez bluez-utils`, `sudo systemctl enable --now bluetooth`). Without them the page explains what is missing. Device discovery runs only while the page is open. For keybinds there is an IPC target: `qs ipc call bluetooth power on|off|toggle`, `qs ipc call bluetooth connect <name-or-address>`, `qs ipc call bluetooth disconnect <name-or-address>` and `qs ipc call bluetooth list` (name, address, connected and paired flags, tab-separated).

What you can do in the window:

- **Search** (`Ctrl+F` or `Ctrl+K`): finds any option by title, description or related words, in your language and in English. `↑` `↓` choose, `Enter` opens the page and highlights the row, `Esc` clears.
- **Go back and forward** with the arrows in the toolbar or `Alt+←` / `Alt+→`; `Ctrl+W` closes the window. It reopens on the page you left.
- **Bluetooth**: pair, connect and forget devices from the Bluetooth page, with the adapter power switch. It needs BlueZ.
- **Network**: Wi-Fi on/off, scan, join (with password or hidden networks) and forget networks, plus read-only wired details (IP, link speed). It needs NetworkManager.
- **Restore defaults** for the whole page (toolbar), a single row (the restore button that appears on hover), or everything (Advanced). Restores can be undone from the toast that follows.
- **Advanced** opens the settings file (or its folder), reloads it from disk, exports a copy, imports a file, restores all settings to their defaults, and clears the image cache. Import validates the file first: you see how many values will change, invalid values are skipped and unknown keys are ignored, and nothing is applied until you confirm. The import can be undone.

#### `settings.json` is the storage

Everything the window changes is written to `~/.config/yoru/settings.json` (it follows `$XDG_CONFIG_HOME`). Editing the file by hand still works and is picked up live, so you can keep it in your dotfiles; the window is just a friendlier way to produce the same file. A missing key means "use the default", so a partial file is enough. Keys the shell does not know are ignored. Because the shell rewrites the file whenever a setting changes from the window, expect it to be reformatted and to list the keys it knows.

The top-level sections:

- **`general`**: the interface language.
- **`profile`**: `name` (empty uses your system name) and `avatar`, shown in the Settings sidebar. The photo is a local path or an `https://` link; remote photos are cached in `~/.cache/yoru/images`, which is pruned automatically (unused for 30 days, or the oldest ones once it passes 100 MB).
- **`layout`**: purely structural: which zone (dock / top bar left / center / right) each widget renders in, and in what order.
- **`modules`**: per-widget behavior: the player's variant, the Island, voice dictation, the wallpaper picker, workspace count bounds.
- **`performance`**: one-switch memory/CPU presets for low-RAM machines (see [Performance profiles](#performance-profiles-low-ram-machines)).
- **`appearance`**: every visual token the shell renders with (colors, fonts, animation timing, sizes). Anything you don't set falls back to the built-in value from `Appearance.qml`. The Appearance and Motion pages cover the common choices (theme, accent, fonts, opacity, animation speed, reduce motion).

A small excerpt, to show the shape:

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

The sections below are an advanced reference for the keys; every one of them has a row in the Settings window. The Settings window state itself (the page you were on) lives in `$XDG_STATE_HOME/yoru/settings-ui.json` (default `~/.local/state/yoru/`), not in `settings.json`.

#### Languages

Interface text lives in `i18n/<code>.json` (nested JSON, one file per language); English (`en.json`) is the source and the fallback, so a missing translation shows the English text. The language list is `i18n/index.json`, and you pick it in **General > Language** (the row appears once `index.json` lists more than one language); the window changes instantly. The choice is saved as `general.language` (default `"en"`). English and Português (Brasil) ship today.

To add a language:

1. Copy `i18n/en.json` to `i18n/<code>.json` (for example `pt-BR.json`) and translate the values. Keep the keys, the `{placeholders}` and the `_one` / `_other` plural pairs.
2. Add `{ "code": "pt-BR", "name": "Português (Brasil)" }` to `i18n/index.json`.
3. Run `python3 scripts/i18n-check.py` to catch missing or extra keys, then choose the language in Settings.

Keep the window title (`settings.window.title`) as "Yoru Settings" in every language, because the Hyprland window rule matches it.

**For contributors:** QML never contains UI text literals. Every user-visible string goes through `I18n.tr("key")` (or `I18n.trn("key", count)` for plurals) with a key in `i18n/en.json`, and `scripts/i18n-check.py` also fails on hardcoded text and unknown keys.

Search matches both your language and English, plus optional `keywords` entries (`search.keywords.<page>` and `<option>.keywords`) that you can add for words people might type.

#### `layout.topbar` / `layout.dock` — widget placement

- `layout.topbar.left` / `center` / `right` — each is an ordered list of tokens drawn from `"workspaces"`, `"clock"`, `"player"`, `"memory"`, `"network"`, `"bluetooth"`, `"volume"`. Move a token between arrays or reorder it within one to change where it renders — e.g. moving `"player"` to the front of `right` puts it before Memory, to the back puts it after Volume.
- `layout.dock.items` — an ordered list of `"apps"` and, optionally, `"player"`. Since the dock is a single row, `"player"` can only go before or after `"apps"` (`["player", "apps"]` for the left edge, `["apps", "player"]` for the right edge) — there's no "middle" option, since splitting the app list in two would make it re-center unevenly as apps come and go.
- `layout.dock.pinnedApps` — app IDs pinned to the dock so they show up even when not running (see [Application Dock](#features) above); persisted automatically when you pin/unpin with a right-click on the dock icon.
- `layout.dock.preview` (`"live"` | `"static"` | `"off"`, default `"live"`) and `layout.dock.previewMaxWindows` (default `3`) — window previews when hovering a dock app; the [performance profile](#performance-profiles-low-ram-machines) can override them.
- `layout.topbar.memoryPollMs` (default `5000`) — how often the memory widget refreshes.
- `layout.dock.position` — reserved for future use (currently only `"bottom"` is actually implemented; the dock is hardcoded to anchor to the bottom of the screen).
- `layout.dock.autoHide` — when `true`, the dock stops reserving screen space (windows can use the full height) and only reveals itself as a floating overlay, hiding again shortly after the cursor leaves. Same behavior as macOS/GNOME auto-hide docks — nothing reflows when it appears or disappears, it just fades/slides over whatever's underneath. The reveal trigger is a hairline strip glued to the true bottom edge of the screen (not the dock's own — larger — floating footprint), so it doesn't fire when you're just interacting with normal app content near the bottom of the screen. Defaults to `false`.
- Leaving any of the three `topbar` arrays or `dock.items` empty (`[]`) renders nothing in that spot — it does not fall back to a default.

#### `layout.topbar.mode` / `modules.island` — island mode (Dynamic Island)

Set `layout.topbar.mode` to `"island"` to replace the top bar with a macOS-style Dynamic Island: a pill flush with the top edge of the screen, horizontally centered, with concave "wave" flares where it meets the edge. By default it reserves no screen space (handy on small laptop screens); set `reserveSpace` to keep windows below it and uses the same translucent surface color as the other widgets. The default is `"bar"`.

```json
"layout": { "topbar": { "mode": "island" } },
"modules": {
    "island": {
        "autoCollapseMs": 2500,
        "expandOnHover": false,
        "closeOnLeave": false,
        "autoHide": false,
        "monitor": "",
        "reserveSpace": false,
        "events": ["player", "volume", "network"]
    }
}
```

**Collapsed:** the current workspace number, the clock (centered), memory usage, the network state (wifi icon, red when offline) and a phone-style battery with a charge bolt. A mini waveform appears next to them while audio plays.

**Events:** `player` (track / play state), `volume` and `network` changes briefly grow the island to show the new value, then it collapses again. Voice dictation takes the island over while recording.

**Popover:** click the island (or use IPC) to open it. It shows the usual workspace switcher and a clock/date card, a media card (cover, title/artist, waveform, progress and controls) and quick tiles for volume (drag the bar, scroll, click to mute), network, memory and battery (with time remaining). Click again to close.

- `events` — which events briefly expand the island: any of `"player"`, `"volume"`, `"network"`. Leave it empty to disable them.
- `autoCollapseMs` — how long an event stays visible before the island collapses again.
- `expandOnHover` — when `true`, hovering also opens the popover (a click always does). Defaults to `false`.
- `closeOnLeave` — when `true`, the popover closes shortly after the cursor leaves it. Defaults to `false`.
- `autoHide` — when `true`, the island is fully hidden and only appears while the cursor is at the top-center of the screen (an invisible strip `appearance.sizing.island.hotspotWidth` wide), hiding again shortly after it leaves. Same idea as the dock's `autoHide`. It also appears briefly for events, while recording, or while the popover is open. Defaults to `false`.
- `monitor` — output name to show the island on (e.g. `"eDP-1"`); empty means the first screen.
- `reserveSpace` — when `true`, the island reserves `sizing.island.idleHeight` pixels at the top of its monitor so tiled windows don't go under it. The zone stays fixed while the island expands. Has no effect with `autoHide`. Defaults to `false`.
- `showTranscript` — when `false`, dictation shows only the waveform in the island, without the live text. Defaults to `true`.
- `showWorkspace` — when `false`, the workspace number badge is hidden from the collapsed island views. Defaults to `true`.
- `wallpaperInIsland` — when `true`, the wallpaper picker opens inside the island (arrows/Tab to move, Enter to apply, Esc to close) instead of the separate overlay. Requires `modules.wallpaper.enabled`. Defaults to `false`.
- Manual control: `qs ipc call island toggle` (also `expand` / `collapse`).
- Sizing lives in `appearance.sizing.island`: `idleHeight`, `idleWidth`, `radius`, `padding`, `maxWidth`, `openMargin` (popover padding), `flare` (size of the wave at the top corners; `0` for straight sides), `hiddenHeight` and `hotspotWidth`.

#### `modules.player.variant` — player widget layout

Controls the player's density, independent of where it's placed:

```json
"modules": {
    "player": {
        "variant": "compact"
    }
}
```

- `"full"` *(default)* — album art, stacked title/artist, and the waveform.
- `"minimal"` — a Spotify icon in place of the album art, title and artist on a single line, and a shorter waveform to match.
- `"compact"` — same as `"minimal"` but drops the artist entirely, showing only the Spotify icon and the track title. Handy for tight spots like the dock.

`modules.player.visualizer` (default `true`) — set it to `false` to disable the waveform entirely; `cava` is then never launched. When enabled, `cava` only runs while a player widget is visible and Spotify is playing.

#### `modules.workspaces` — workspace switcher bounds

```json
"modules": {
    "workspaces": {
        "defaultCount": 5,
        "maxCount": 10
    }
}
```

- `defaultCount` — minimum number of workspace buttons always shown.
- `maxCount` — hard ceiling; the switcher grows past `defaultCount` as you focus higher workspace numbers, up to this limit.

#### Performance profiles (low-RAM machines)

`performance.profile` turns the heavy features down in one go. Every other key under `performance` is an optional override: **explicit `performance.*` value > profile preset > the regular setting** (`layout.dock.preview`, `modules.player.visualizer`, ...).

| Profile | Effect |
| --- | --- |
| `"full"` (default) | No preset: the regular settings apply as-is. |
| `"balanced"` | Static dock previews, 2 thumbnail workers, source images capped at 80M pixels. |
| `"lite"` | Dock previews off, no cava visualizer, no animated GIF previews in the wallpaper picker, 1 thumbnail worker, source images capped at 40M pixels, dock on the primary monitor only, memory widget polled every 10 s. |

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

- `dockPreview` (`"live"` | `"static"` | `"off"`) and `dockPreviewMaxWindows` — dock window previews (`live` keeps a screencopy stream per window).
- `screens` — which monitors get a dock: `["all"]`, `["primary"]` (the first one), or monitor names such as `["DP-1"]`. If none of the listed monitors is connected (e.g. the external one is unplugged), the dock falls back to the first screen. The top bar and the island already live on a single monitor (the island's is `modules.island.monitor`).
- `player.visualizer` — `false` means `cava` is never launched.
- `wallpaper.animatedPreview` — `false` skips generating and playing animated GIF previews. `thumbWorkers` is the thumbnail decoding pool size and `maxSourcePixels` rejects source images above it instead of decoding them.
- `topbar.memoryPollMs` — how often the memory widget refreshes.

Leave a key out (or `null`) to use the preset / regular setting.

#### System-level safety nets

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

#### Themes

A theme is a saved look: colors, fonts, corner radii and, optionally, a wallpaper. The four built-in themes (Yoru, Graphite, Midnight, Solid) are files in the repo's `themes/` folder and are read-only. Yours live in `~/.config/yoru/themes/<id>.json` (`$XDG_CONFIG_HOME` is honored); `settings.json` only stores which one is active (`appearance.theme`). Manage them in **Appearance** (theme picker, "New theme") and **Appearance > Manage themes** (apply, duplicate, rename, delete, wallpaper, open the folder).

Every field is optional; a missing key falls back to the factory default. The id is the file name, and a user theme can never reuse a built-in id.

```json
{
  "name": "Sunset",
  "version": 1,
  "wallpaper": "/home/you/Pictures/sunset.png",
  "colors": { "accent": "#ff9f0a", "windowSurface": "#ee1a1020" },
  "fonts": { "ui": "Inter", "primary": "JetBrainsMono Nerd Font", "sizes": { "xs": 8, "sm": 12, "md": 13, "base": 14 } },
  "radii": { "settings.cardRadius": 16, "dock.radius": 22 }
}
```

- `colors` takes any `appearance.colors.*` key. Opacity is the alpha of the surface colors (`#AARRGGBB`).
- `radii` keys are paths under `appearance.sizing`: `dock.radius`, `dock.previewRadius`, `dock.icons.hoverRadius`, `topbar.cardRadius`, `island.radius`, `settings.radius`, `settings.sidebarItemRadius`, `settings.tileRadius`, `settings.controlRadius`, `settings.cardRadius`, `settings.popupRadius`, `wallpaper.overlayRadius`, `wallpaper.itemRadius`.
- **Editing is editing the active theme.** With one of your themes active, changing a color, font, text size or radius (in Appearance, Customize or the per-feature Size pages) is also written to its file. With a built-in active, the change only marks it "Modified" and the page offers "Save as new theme". "New theme" starts from your current look, including the wallpaper `awww` is showing.
- **Applying** a theme writes all of its values (anything it does not set goes back to the default) and shows a toast with Undo. If the theme has a wallpaper that exists, it is set with `awww img <path>`, the same way the wallpaper picker does; a theme without one leaves the wallpaper alone. Starting the shell never applies a theme: your settings stay exactly as they are.
- The folder is watched: files you add, edit or delete outside the app show up, and editing the active theme's file updates the look live.
- IPC: `qs ipc call theme apply <id>`, `qs ipc call theme next` (cycles all themes) and `qs ipc call theme list` (one id per line, the active one marked with `*`).

#### `appearance` — theme tokens

Every constant in `modules/common/Appearance.qml` is overridable here, grouped the same way it's defined there. The Appearance, Motion and per-feature "Size" pages edit these for you; this is the reference for the file:

```json
"appearance": {
    "theme": "yoru",
    "motion": { "speed": 1.0, "reduceMotion": false },
    "animation": {
        "instant": 80, "fast": 120, "normal": 200, "medium": 300, "slow": 800,
        "playerProgress": 900, "marqueePause": 1500
    },
    "animationCurves": {
        "linear": 0, "inOutQuad": 0, "inCubic": 0, "outCubic": 0
    },
    "fonts": {
        "primary": "JetBrainsMono Nerd Font",
        "ui": "Inter",
        "sizes": { "xs": 8, "sm": 12, "md": 13, "base": 14 }
    },
    "colors": {
        "transparent": "transparent",
        "shellSurface": "#9e141212", "shellSurfaceElevated": "#b8141212",
        "textPrimary": "#ffffff", "textSecondary": "#c4c4c4", "textMuted": "#a0a0a0",
        "textDisabled": "#4cffffff", "textOnLight": "#505050",
        "stateDanger": "#FF8080",
        "hoverSoft": "#1fffffff", "hoverStrong": "#29ffffff",
        "indicatorActive": "#e6ffffff", "indicatorInactive": "#73ffffff",
        "cardPlaceholder": "#14ffffff", "scrim": "#66000000",
        "accent": "#ededed", "accentInk": "#141212", "selection": "#1affffff",
        "border": "#14ffffff", "inputBorder": "#26ffffff", "focusRing": "#73ffffff",
        "modified": "#f3c27a", "windowSurface": "#eb141212", "sidebarSurface": "#09ffffff",
        "cardSurface": "#0dffffff", "popoverSurface": "#262222",
        "previewTop": "#2c3f5a", "previewBottom": "#1b1726", "notch": "#050505"
    },
    "sizing": {
        "dock": {
            "panelHeight": 84, "bottomMargin": 14, "radius": 18,
            "padding": { "top": 1, "bottom": 4, "left": 14, "right": 14 },
            "previewRadius": 14,
            "icons": {
                "size": 46, "spacing": 12, "hoverPadding": 5, "hoverRadius": 13
            }
        },
        "topbar": {
            "cardRadius": 15, "workspaceButtonFocusedSize": 13, "workspaceButtonIdleSize": 8
        },
        "island": {
            "idleHeight": 34, "idleWidth": 120, "radius": 20, "padding": 18, "maxWidth": 440,
            "openMargin": 10, "flare": 12, "hiddenHeight": 4, "hotspotWidth": 360
        },
        "wallpaper": {
            "overlayWidth": 1000, "overlayHeight": 550, "overlayRadius": 15,
            "itemWidth": 200, "itemHeight": 500, "itemRadius": 12
        },
        "settings": {
            "width": 960, "height": 640, "sidebarWidth": 232, "radius": 18
        }
    }
}
```

- `theme` — the id of the last theme preset applied from Settings > Appearance (a label; the colors themselves live in `colors`).
- `motion` — `speed` multiplies every animation duration (`0.5` slower to `2` faster, default `1.0`); `reduceMotion` makes all animations instant (default `false`).
- `animation` — durations in milliseconds for hover/press transitions, crossfades, the player's progress bar, and the dock/topbar marquee pause.
- `animationCurves` — [`Easing`](https://doc.qt.io/qt-6/qml-qtquick-propertyanimation.html#easing.type-prop) curve type enum values used by those animations (leave these alone unless you know the specific Qt enum ints you want).
- `fonts` — `primary` is the shell's font family (data, numbers, icons), `ui` is the font used for text in the Settings window (default `Inter`, installed by `inter-font`), and `sizes` is the size scale (`xs`/`sm`/`md`/`base`, in px) used across widgets.
- `colors` — every color token the shell draws with (including the accent and the Settings window surfaces), as `"#RRGGBB"` or `"#AARRGGBB"` (alpha-first) hex strings — surfaces, text tones, hover/indicator states, and the danger/scrim colors.
- `sizing` — per-feature layout constants: dock panel height/padding/icon sizing/radii, topbar card radius and workspace dot sizes, island dimensions, and wallpaper overlay/thumbnail dimensions, and the Settings window's own metrics (`sizing.settings`: window size, sidebar width, row heights, control sizes; only `width`, `height`, `sidebarWidth` and `radius` are shown above, see `services/SettingsTree.qml` for the rest).
- `sizing.dock.padding` — insets the dock's row of items from its background on each side independently (`top`/`bottom`/`left`/`right`); e.g. `{ "left": 30, "right": 2 }` shifts the whole item row toward the right edge instead of centering it. Note this is unrelated to `layout.dock.items` — an unrecognized token there (anything other than `"apps"`/`"player"`) silently renders as a zero-width slot that still eats one `icons.spacing` gap, which looks just like uneven padding on whichever side it lands. If one edge looks off even with equal `padding.left`/`right`, check `layout.dock.items` for a typo before touching this.
- `sizing.dock.icons` — everything about the dock's app icons grouped under one key instead of scattering `icon`-prefixed fields across `sizing.dock`: `size` (icon dimensions), `spacing` (gap between icons), `hoverPadding`/`hoverRadius` (the highlight circle behind an icon on hover — `hoverPadding` is how many pixels it extends past `size` on each side, so the highlight scales sensibly if you change `size` instead of looking too tight or too loose).

Colors and sizes both accept partial overrides — e.g. bumping just `sizing.dock.icons.size` to make dock icons bigger, or `colors.textPrimary` to shift the whole shell's primary text color, without touching anything else.

### Voice Dictation (optional)

Yoru can show a live speech-to-text preview while recording, backed by [yoru-speech](https://github.com/kauavitorrodrigues/yoru-speech), a separate offline dictation daemon. This integration is **disabled by default** and has zero footprint until turned on — no IPC connection, no daemon-facing subprocess, nothing — because both the daemon bridge (`SpeechController`) and the transcript pill (`TranscriptOverlay`) are only ever instantiated behind the flag below. (The waveform indicator itself always exists in the top bar per Yoru's crossfade pattern — Clock and indicator are both mounted so they can fade between each other — but it just sits invisible and idle with no daemon connected.)

To enable it:

1. Install and run `yoru-speech` separately (see its own repo for setup — model selection, language, and everything else specific to transcription lives in *its* config, not Yoru's).
2. Turn it on in Settings > Dictation, or add a `speech` block under `modules` in `~/.config/yoru/settings.json`:

   ```json
   "modules": {
       "speech": {
           "enabled": true,
           "socketPath": ""
       }
   }
   ```

   - `enabled` — turns the whole integration on/off: the IPC connection to `yoru-speech` and the transcript pill only exist while this is `true`.
   - `socketPath` — path to the daemon's IPC socket. Leave empty to auto-detect at `$XDG_RUNTIME_DIR/yoru-speech.sock`; only set this if you've configured `yoru-speech` to use a custom path.

Settings > Dictation edits the same keys and also has the `modules.island.showTranscript` switch (live text next to the waveform in the Island).

### Wallpaper Picker (optional)

Yoru can show a keyboard-driven wallpaper picker overlay, backed by [awww](https://codeberg.org/LGFae/awww) for applying the selection. This integration is **disabled by default** and has zero footprint until turned on — the overlay and its IPC toggle handler are only ever instantiated behind the flag below.

To enable it:

1. Install and run `awww-daemon` separately (already handled by `exec-once = awww-daemon` if you're on this machine's Hyprland config).
2. Turn it on in Settings > Wallpapers, or add a `wallpaper` block under `modules` in `~/.config/yoru/settings.json`:

   ```json
   "modules": {
       "wallpaper": {
           "enabled": true,
           "directory": "",
           "cacheDir": ""
       }
   }
   ```

   - `enabled` — turns the whole integration on/off: the overlay and the IPC toggle only exist while this is `true`.
   - `directory` — folder to scan for wallpapers. Leave empty to default to `~/Pictures/Wallpapers`.
   - `cacheDir` — folder to store generated thumbnails. Leave empty to default to `$XDG_CACHE_HOME/yoru/wallpaper-thumbnails` (or `~/.cache/yoru/wallpaper-thumbnails`).
   - `roundedCards` — `true` (default) draws the thumbnails with rounded corners. Set to `false` for square cards, which skips the offscreen layers and mask behind the rounded corners and uses less GPU memory.

3. Bind a key to toggle it in `hyprland.conf`:

   ```ini
   bind = $mainMod, W, exec, qs -p ~/.config/quickshell/yoru ipc call wallpaper toggle
   ```

Navigate with Tab / Shift+Tab / arrow keys, apply with Enter/Return, close with Escape.

## Dependencies

The install script handles all of these automatically on Arch.

| Package | Source | Purpose |
|---------|--------|---------|
| `quickshell-git` | AUR (`yay`) | Shell framework |
| `pipewire` | pacman | Audio backend |
| `wireplumber` | pacman | PipeWire session manager |
| `pipewire-pulse` | pacman | PulseAudio compatibility layer |
| `cava` | pacman | Audio visualizer (waveform) |
| `python` | pacman | Wallpaper scan/thumbnail scripts (optional feature) |
| `python-pillow` | pacman | Wallpaper thumbnail generation (optional feature) |
| `inter-font` | pacman | Interface font of the Settings window (`appearance.fonts.ui`) |
| `hyprpicker` | pacman | Screen eyedropper in the Settings color picker (optional; the button is hidden without it) |

**Also required (install manually):**
- [Hyprland](https://hyprland.org/) — Wayland compositor
- `pavucontrol` — volume control GUI
- `foot` — terminal (used for pw-top shortcut)
- `curl` and `file` — download and validate remote images (profile photo); normally already present on Arch (`curl` and `file` are in the base system)
- JetBrainsMono Nerd Font
- [awww](https://codeberg.org/LGFae/awww) — wallpaper daemon (only needed for the optional [Wallpaper Picker](#wallpaper-picker-optional))

## Structure Details

### Modules

| Module | Description |
|--------|-------------|
| `modules/topbar/` | Top bar container and all system widgets |
| `modules/island/` | Dynamic Island shown instead of the top bar (`mode: "island"`) |
| `modules/dock/` | Dock with open app list and per-app buttons |
| `modules/player/` | Full player UI — album, info, controls, waveform |
| `modules/settings/` | Settings window: `SettingsWindow.qml` (frame and shortcuts); `SettingsRegistry.js` (groups, pages, subpages, search metadata, nav id helpers); `window/` (sidebar, toolbar, toast); `scaffold/` (page, group, note, reveal mark); `controls/` (`Y*` primitives); `rows/` (setting rows); `sheets/` (modal sheets); `views/` (shared non-interactive pieces); `helpers/` and `consts/` (pure JS and constants); `pages/` (one file per page); `state/` (`SettingsState` navigation/undo/toasts, `SettingsSearch`) |
| `modules/speech/` | Voice dictation UI — waveform indicator and live transcript pill (optional, see [Voice Dictation](#voice-dictation-optional)) |
| `modules/wallpaper/` | Wallpaper picker overlay — carousel, thumbnail scripts, and visibility state (optional, see [Wallpaper Picker](#wallpaper-picker-optional)) |
| `modules/common/` | FuzzySort and Levenshtein distance algorithms, date utilities |

### Services

| Service | Description |
|---------|-------------|
| `PlayerService.qml` | Tracks MPRIS state (title, artist, art, play state), runs CAVA subprocess for waveform data at ~30fps (only while the player widget is visible and `modules.player.visualizer` is not `false`) |
| `AppSearch.qml` | Fuzzy app search with multi-step icon guessing fallback |
| `Settings.qml` | Centralized persistent shell settings backed by `settings.json`; path API (`get`, `set`, `reset`, `isDefault`, `resetSection`, `snapshot`/`restoreSnapshot`) used by the Settings window |
| `SettingsTree.qml` | The settings schema: every key with its factory default (a `JsonAdapter`) |
| `SettingsDefaults.qml` | A pristine instance of the schema, to compare against and restore from |
| `ThemeService.qml` | Themes as JSON files (built-ins in `themes/`, yours in `~/.config/yoru/themes/`): `apply`, `create`, `duplicate`, `rename`, `remove`, `setWallpaper`; saves edits into the active user theme and watches the folder for outside changes (see [Themes](#themes)) |
| `I18n.qml` | Loads `i18n/*.json`; `tr()` / `trn()` with `{placeholders}`, plural suffixes and fallback to English |
| `ImageCache.qml` | Disk cache in `~/.cache/yoru/images` for remote images (profile photo, album art), downloaded with `curl` and revalidated at most daily |
| `TaskbarApps.qml` | Maintains a merged map of pinned + open apps grouped by app ID |

### Controllers

| Controller | Description |
|------------|-------------|
| `SettingsController.qml` | Exposes a Quickshell `IpcHandler` for the `settings` target (`qs ipc call settings open <page>` / `close` / `toggle`) |
| `ThemeController.qml` | Exposes the `theme` IPC target (`qs ipc call theme apply <id>` / `next` / `list`) and keeps `ThemeService` alive |
| `BluetoothController.qml` | Exposes the `bluetooth` IPC target (`power` / `connect` / `disconnect` / `list`) on top of Quickshell's BlueZ module |
| `SpeechController.qml` | Bridges `yoru-speech` IPC events into `SpeechState` (see [Voice Dictation](#voice-dictation-optional)); only instantiated when `modules.speech.enabled` is `true` |
| `WallpaperController.qml` | Exposes a Quickshell `IpcHandler` (`qs ipc call wallpaper toggle`) that flips `WallpaperState.visible` (see [Wallpaper Picker](#wallpaper-picker-optional)); only instantiated when `modules.wallpaper.enabled` is `true` |

## Copying

Feel free to copy, modify, and redistribute anything here. Use whatever you find useful — components, logic, structure, all of it.

The only requirement is to keep the copyright notice when distributing substantial portions of the code. See [LICENSE](LICENSE) for the full MIT terms.

## Credits

- [Quickshell](https://quickshell.org/) — shell framework
- [CAVA](https://github.com/karlstav/cava) — console audio visualizer
- [FuzzySort](https://github.com/farzher/fuzzysort) — fuzzy search algorithm
- [end-4](https://github.com/end-4) — dock base derived from [dots-hyprland](https://github.com/end-4/dots-hyprland)
