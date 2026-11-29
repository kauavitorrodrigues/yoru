# IPC

Yoru exposes a few Quickshell IPC targets so Hyprland binds and scripts can drive the shell. This page lists every target and function, with example commands and binds. Back to the [documentation index](README.md).

Calls look like this:

```sh
qs -p ~/.config/quickshell/yoru ipc call <target> <function> [args...]
```

`qs -p <path> ipc show` lists the targets and functions of the running shell. Replies are printed on stdout.

## The exact path rule

`qs -p <path> ipc call ...` only reaches a running shell that was started with that **exact** `<path>`. If your `exec-once` starts Yoru with `qs -p /path/to/yoru/shell.qml`, your binds must use that path too, not `~/.config/quickshell/yoru` (and vice versa). Keyboard shortcuts recorded in Settings use the path of the running shell, and [`update.sh`](updating.md) restarts the shell with the path it was started with, so both stay consistent with however you launched it. Pick one path and use it everywhere.

## Targets at a glance

| Target | Functions | Available |
|---|---|---|
| [`settings`](#settings) | `open [page]`, `close`, `toggle` | Always |
| [`theme`](#theme) | `apply <id>`, `next`, `list` | Always |
| [`bluetooth`](#bluetooth) | `power`, `connect`, `disconnect`, `list` | Always (needs BlueZ for useful answers) |
| [`display`](#display) | `nightlight`, `brightness` | Always |
| [`island`](#island) | `toggle`, `expand`, `collapse` | Only while `layout.topbar.mode` is `"island"` |
| [`wallpaper`](#wallpaper) | `toggle` | Only while `modules.wallpaper.enabled` is `true` |

Voice dictation has no IPC target on the Yoru side: it listens to the `yoru-speech` daemon's socket, see [Dictation](modules/dictation.md).

## settings

```sh
qs -p ~/.config/quickshell/yoru ipc call settings open
qs -p ~/.config/quickshell/yoru ipc call settings open displays
qs -p ~/.config/quickshell/yoru ipc call settings open appearance/themes
qs -p ~/.config/quickshell/yoru ipc call settings close
qs -p ~/.config/quickshell/yoru ipc call settings toggle
```

`open` takes an optional page id. Pages: `profile`, `general`, `appearance`, `motion`, `shortcuts`, `topbar`, `island`, `dock`, `workspaces`, `displays`, `player`, `wallpapers`, `dictation`, `sound`, `network`, `bluetooth`, `performance` and `advanced`. Subpages use a slash: `appearance/customize`, `appearance/themes`, `motion/timing`, `topbar/size`, `island/shape`, `dock/size` and `wallpapers/size`. An unknown id opens a placeholder page, so check the spelling. With no argument it opens on the page you last used.

Bind example (also in [Installation](installation.md#open-the-settings-window)):

```ini
bind = $mainMod, comma, exec, qs -p ~/.config/quickshell/yoru ipc call settings toggle
```

## theme

```sh
qs -p ~/.config/quickshell/yoru ipc call theme apply midnight   # "ok" or "unknown theme: <id>"
qs -p ~/.config/quickshell/yoru ipc call theme next             # cycles all themes, prints the new id
qs -p ~/.config/quickshell/yoru ipc call theme list             # one id per line, active one ends with " *"
```

See [Themes](themes.md).

```ini
bind = $mainMod SHIFT, T, exec, qs -p ~/.config/quickshell/yoru ipc call theme next
```

## bluetooth

```sh
qs -p ~/.config/quickshell/yoru ipc call bluetooth power toggle          # on | off | toggle
qs -p ~/.config/quickshell/yoru ipc call bluetooth connect "WH-1000XM4"  # name or address
qs -p ~/.config/quickshell/yoru ipc call bluetooth disconnect "WH-1000XM4"
qs -p ~/.config/quickshell/yoru ipc call bluetooth list
```

- `connect` / `disconnect` match an exact address or name first, then a name substring that matches exactly one device.
- `list` prints paired or connected devices, one per line, tab-separated: name, address, `connected`/`disconnected`, `paired`/`unpaired`.
- Replies explain failures: no adapter or BlueZ not running, adapter blocked (`rfkill unblock bluetooth`), device not found, Bluetooth is off.

## display

```sh
qs -p ~/.config/quickshell/yoru ipc call display nightlight toggle   # on | off | toggle
qs -p ~/.config/quickshell/yoru ipc call display brightness -- +5    # relative, percent
qs -p ~/.config/quickshell/yoru ipc call display brightness -- -5
qs -p ~/.config/quickshell/yoru ipc call display brightness 40       # absolute
```

`nightlight` sets `display.nightLight.enabled` and replies `on` or `off`. `brightness` applies to the **focused monitor**, in percent; the `--` stops the CLI from reading `-5` as an option. The first call can answer "detecting displays, try again in a few seconds" while DDC is probed. See [Settings window > Displays](settings-window.md#displays).

```ini
bind = $mainMod, N, exec, qs -p ~/.config/quickshell/yoru ipc call display nightlight toggle
binde = , XF86MonBrightnessUp, exec, qs -p ~/.config/quickshell/yoru ipc call display brightness -- +5
binde = , XF86MonBrightnessDown, exec, qs -p ~/.config/quickshell/yoru ipc call display brightness -- -5
```

## island

```sh
qs -p ~/.config/quickshell/yoru ipc call island toggle
qs -p ~/.config/quickshell/yoru ipc call island expand
qs -p ~/.config/quickshell/yoru ipc call island collapse
```

Opens or closes the [Dynamic Island](modules/island.md) popover. The target does not exist in bar mode.

## wallpaper

```sh
qs -p ~/.config/quickshell/yoru ipc call wallpaper toggle
```

Shows or hides the [wallpaper picker](modules/wallpaper.md) (the overlay, or the Island view when `modules.island.wallpaperInIsland` is on). The target only exists while `modules.wallpaper.enabled` is `true`.

```ini
bind = $mainMod, W, exec, qs -p ~/.config/quickshell/yoru ipc call wallpaper toggle
```

## Binding from Settings

Settings > Keyboard shortcuts can record these actions without editing any file: `settings toggle`, `settings open appearance/themes`, `settings open displays`, `settings open bluetooth`, `island toggle`, `island expand`, `island collapse`, `wallpaper toggle`, `theme next`, `bluetooth power toggle`, `display nightlight toggle` and `display brightness -- +5` / `-- -5`. It writes them to `~/.config/hypr/yoru-binds.conf` and applies them live. Anything else (for example `theme apply <id>`) needs a hand-written bind. See [Keyboard shortcuts](settings-window.md#keyboard-shortcuts).
