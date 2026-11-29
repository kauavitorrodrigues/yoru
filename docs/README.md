# Yoru documentation

The documentation for Yoru, a Quickshell desktop shell for Hyprland: how to install and update it, configure it from the Settings window or `settings.json`, drive it over IPC, and work on its code. Back to the [project README](../README.md).

## Getting started

| Page | Covers |
|---|---|
| [Installation](installation.md) | Requirements, `install.sh`, autostart, the Settings shortcut and window rule, fonts and optional dependencies, audio visualization and troubleshooting |
| [Updating](updating.md) | `update.sh`, its options, what it does step by step, backups and recovery |

## Using Yoru

| Page | Covers |
|---|---|
| [Settings window](settings-window.md) | Opening it, the sidebar layout, search, modified dots, restore and undo, import and export, languages, and highlights of the Profile, Displays, Keyboard shortcuts, Sound, Network, Bluetooth, Performance and Advanced pages |
| [Themes](themes.md) | Built-in and user themes, the file format, the edit model, wallpapers and theme IPC |
| [IPC](ipc.md) | Every IPC target and function with bind examples, and the exact-path rule |

## Modules

| Page | Covers |
|---|---|
| [Top bar](modules/topbar.md) | Zones, widgets, volume and memory behavior |
| [Dynamic Island](modules/island.md) | The pill, events, the popover and its options |
| [Dock](modules/dock.md) | Pinned and open apps, window previews, auto-hide |
| [Music player](modules/player.md) | Variants, placement and the audio waveform |
| [Wallpaper picker](modules/wallpaper.md) | Enabling the picker, thumbnails, `awww` |
| [Voice dictation](modules/dictation.md) | The `yoru-speech` integration, indicator and transcript |

## Reference

| Page | Covers |
|---|---|
| [Configuration](configuration.md) | `settings.json` storage and every key with its default, performance profiles, appearance tokens |
| [IPC](ipc.md) | Target and function reference |
| [Architecture](architecture.md) | Repository structure, services, controllers, the settings stack |

## Contributing

| Page | Covers |
|---|---|
| [Architecture](architecture.md) | Settings window code organization and how to add a settings page |
| [Contributing](contributing.md) | Dev loop, i18n rules and adding a language, code conventions, commits, testing in isolation |
