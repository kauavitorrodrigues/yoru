# Settings window

Yoru is configured from its Settings window, a macOS System Settings style window that replaces hand-editing `settings.json`. This page covers how to open it, how it is organized, how search, restore, undo and import/export work, and the highlights of the pages that do more than flip a switch. Back to the [documentation index](README.md).

Changes apply live: there is nothing to save or reload. Everything is stored in [`settings.json`](configuration.md).

## Opening it

- With the keybind from [Installation](installation.md#open-the-settings-window) (`Super + ,` by default).
- From a terminal or script: `qs -p ~/.config/quickshell/yoru ipc call settings open`, optionally with a page id, see [IPC](ipc.md#settings).
- From the Settings window itself: Settings > Keyboard shortcuts records binds for opening it and a few of its pages.

The window title is always "Yoru Settings" (the Hyprland window rule matches it). It reopens on the page you left; that position is kept in `$XDG_STATE_HOME/yoru/settings-ui.json` (default `~/.local/state/yoru/`), not in `settings.json`.

## Layout

The sidebar has five groups and 18 pages. Seven of them have a subpage (written `page/subpage`).

| Group | Pages (id) | Subpages |
|---|---|---|
| Account | Profile (`profile`) | |
| Shell | General (`general`), Appearance (`appearance`), Motion (`motion`), Keyboard shortcuts (`shortcuts`) | `appearance/customize`, `appearance/themes`, `motion/timing` |
| Layout | Top bar (`topbar`), Dynamic Island (`island`), Dock (`dock`), Workspaces (`workspaces`), Displays (`displays`) | `topbar/size`, `island/shape`, `dock/size` |
| Modules | Player (`player`), Wallpapers (`wallpapers`), Voice dictation (`dictation`) | `wallpapers/size` |
| System | Sound (`sound`), Network (`network`), Bluetooth (`bluetooth`), Performance (`performance`), Advanced (`advanced`) | |

The sidebar list scrolls and follows the selected page. General also holds the top bar / Island mode switch, the (read-only) shortcut hint and the language picker.

## Using the window

- **Search** (`Ctrl+F` or `Ctrl+K`): finds any option by title, description or related words, in your language and in English (accents and case are ignored). `Up`/`Down` choose, `Enter` opens the page and highlights the row, `Esc` clears. The index is built from the translation files, so every new option is searchable as soon as it has a title key (see [Architecture](architecture.md#how-search-finds-rows)).
- **Back and forward**: the arrows in the toolbar or `Alt+Left` / `Alt+Right`. `Ctrl+W` closes the window, and `Esc` closes the topmost sheet or picker first, then the window.
- **Modified dots**: a dot next to a page, a subpage or a row marks a value that differs from the default.
- **Restore**: the toolbar button restores the whole page (or subpage); the restore button that appears when you hover a row restores that row; Advanced restores everything. Every restore ends in a toast with **Undo**.
- **Tab and arrows** move keyboard focus between controls, and the page scrolls to the focused one.

## Languages

English and Português (Brasil) ship today. Pick the language in **General > Language**; the window changes instantly and the choice is saved as `general.language` (default `"en"`). The row only appears when `i18n/index.json` lists more than one language. A missing translation falls back to the English text. To add a language, see [Contributing](contributing.md#adding-a-language).

## Page highlights

### Profile

Your name and photo, shown in the sidebar. An empty name uses your system user name. The photo is a local path (PNG, JPEG, WebP or GIF) or an `https://` link; only the path or link is stored in `settings.json`. If a local file disappears the photo falls back to your initials. The tip in the sheet: `https://github.com/<user>.png` uses your GitHub avatar.

Remote photos (and album covers) go through `ImageCache`, a disk cache in `~/.cache/yoru/images` (`$XDG_CACHE_HOME` is honored):

- Downloads use `curl` (HTTPS only, 10 s and 5 MB limits) and the result is checked with `file` to be an image.
- A cached link is revalidated at most once every 24 hours with a conditional request; a failed download keeps the previous copy and retries after 5 minutes.
- The folder is pruned shortly after startup: images unused for 30 days go first, then the least recently used ones until it is under about 100 MB. The current photo is never pruned.
- Settings > Advanced > Cache size shows the usage and has **Clear cache**.

### Appearance, Motion and themes

Appearance has the theme picker, accent color, surface opacity, fonts and text size; **Customize** exposes every color, text size and corner radius, with a color picker that can pick from the screen when `hyprpicker` is installed. Motion has animation speed and reduce motion, with **Timing** for the individual durations and easing curves. Themes are covered in [Themes](themes.md).

### Displays

The Displays page configures your monitors live: resolution and refresh rate, scale (a scale must split the resolution into whole pixels; the page suggests a valid one), rotation, variable refresh rate (off, on, fullscreen only), arrangement and mirroring. Drag the displays in the diagram to arrange them, or move the selected one with the arrow keys (10 px per press). With 2+ displays you can also choose which displays get the dock and which one hosts the Island.

Changes are applied to Hyprland straight away with `hyprctl keyword monitor`, and you get **15 seconds** to confirm them; if you do nothing (or press Revert) the previous settings come back. Confirmed settings are written to `~/.config/hypr/yoru-monitors.conf` (or `$XDG_CONFIG_HOME/hypr/yoru-monitors.conf`), one rule per display:

```ini
monitor = DP-1, 1920x1080@143.98, 0x0, 1, vrr, 0
```

The file starts with a comment saying hand edits are overwritten. For the settings to survive a restart, `hyprland.conf` must load it, after any generic `monitor=,preferred,auto,auto` rule so it overrides it:

```ini
source = ~/.config/hypr/yoru-monitors.conf
```

The page warns when that line is missing and has an **Add to hyprland.conf** button that appends it at the end of `hyprland.conf` after saving a backup as `hyprland.conf.bak-yoru`.

**Night light** runs `gammastep` for you: a fixed temperature (1000-6500 K, default 4500), a schedule (HH:MM to HH:MM, overnight ranges work) or sunset to sunrise (needs your latitude and longitude). It is off by default and Yoru does not touch gammastep until you turn it on. When enabled it stops any other `gammastep` first (`pkill -x gammastep`) and runs its own; turning it off resets the screen with `gammastep -x`. If your `hyprland.conf` still has an `exec-once = gammastep ...` line (for example `gammastep -O 5000`), the page shows it with its file and line number: remove it, otherwise it fights Yoru at every login. Yoru never edits that file. Keys: `display.nightLight.*`, see [Configuration](configuration.md#display).

**Brightness** changes the real monitor brightness: `brightnessctl` for laptop backlights and DDC/CI through `ddcutil` for external monitors (setup steps in [Installation](installation.md#brightness-over-ddcci), also shown on the page when DDC is not ready). Writes are throttled to one every 300 ms. Both can be bound from Keyboard shortcuts or by hand, see [IPC](ipc.md#display).

### Keyboard shortcuts

Settings > Keyboard shortcuts records binds for Yoru's own actions: open settings and a few pages (themes, displays, Bluetooth), Island toggle/expand/collapse, wallpaper picker, next theme, Bluetooth power, night light and brightness up/down. Click a shortcut and press the keys; `Esc` cancels, `Backspace` (or `Delete`) clears.

- A shortcut is applied to the running Hyprland straight away (`hyprctl --batch`) and saved to `~/.config/hypr/yoru-binds.conf` (`$XDG_CONFIG_HOME/hypr/`). Yoru only ever writes that file, and hand edits to it are overwritten.
- The page can add `source = ~/.config/hypr/yoru-binds.conf` to your `hyprland.conf` (with a backup, `hyprland.conf.bak-yoru-shortcuts`).
- Actions you already bind yourself are shown as "Set in hyprland.conf" and left alone. The rest of your binds are listed read-only (filterable). Picking a combination another bind uses warns you and asks first.
- Combinations Hyprland already grabs never reach the window, so they cannot be recorded there.
- The recorded commands use the path of the running shell (`qs -p <path to shell.qml> ipc call ...`), so they work with the shell started the way it is now. See [the exact path rule](ipc.md#the-exact-path-rule).

### Sound

Uses PipeWire: output and input device, volume and mute for each, and a per-application volume list. Yoru's own virtual Spotify sink and its loopback streams are hidden.

### Network

Talks to NetworkManager through `nmcli`; without it the page says so and shows the command to enable it (`sudo systemctl enable --now NetworkManager`). Wi-Fi on/off, scan, join (with a password, or a hidden network), disconnect and forget networks, plus read-only wired details (IP, link speed, cable unplugged). With no Wi-Fi adapter it shows a "No Wi-Fi adapter" card and still lists wired connections. Docker, bridge, virtual and loopback devices are hidden. The Wi-Fi password is passed to NetworkManager, which stores it; Yoru does not keep it.

### Bluetooth

Uses Quickshell's native BlueZ module, so it needs `bluez` and `bluez-utils` installed and the service running (`sudo pacman -S bluez bluez-utils`, `sudo systemctl enable --now bluetooth`). Without them the page explains what is missing; a blocked adapter shows the `rfkill unblock bluetooth` hint. It has the adapter power switch and pair, connect, disconnect, trust and forget for devices. Device discovery runs only while the page is open. For keybinds there is an IPC target, see [IPC](ipc.md#bluetooth).

### Performance

One-switch presets (Full, Balanced, Lite) plus per-feature adjustments (dock preview mode and window count, audio visualizer, animated wallpaper previews, thumbnail workers, largest source image, memory reading interval, dock displays). Each adjustment is tagged "from profile" or "custom". How profiles resolve, and the system-level safety nets, are in [Configuration](configuration.md#performance-profiles).

### Advanced

- Opens the settings file (or its folder).
- **Reload from disk** re-reads the file after a hand edit (it is also picked up live).
- **Export** saves a copy of the settings file; **Import** applies the values from another file. Import validates the file first: you see how many values will change, values of the wrong type are skipped, unknown keys are ignored, and nothing is applied until you confirm. The import can be undone from the toast.
- **Restore all defaults** resets every setting on every page, including your name and photo (undoable right after).
- Shows the image cache size and clears it.

## Limitations

- File and folder pickers are the standard Qt dialogs, not themed.
- Settings that live outside Yoru (your `hyprland.conf`, other gammastep launchers) are only read or hinted at, never edited, apart from the single `source =` line the Displays and Keyboard shortcuts pages can append after a backup.
- The Island's collapsed and popover views, and the top bar widgets, still contain a few English-only labels (see [Contributing](contributing.md#i18n-rules)).
