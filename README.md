<div align="center">

# Yoru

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
| <img width="400" src="assets/screenshots/shell/island-desktop.webp" alt="Desktop with the Dynamic Island and the dock" /> | <img width="400" src="assets/screenshots/shell/island-wallpaper-picker.webp" alt="Wallpaper picker opened inside the Dynamic Island" /> |

| Top bar | Player widget |
|:---:|:---:|
| <img width="400" src="assets/screenshots/shell/overview.png" alt="Top bar overview" /> | <img width="400" src="assets/screenshots/shell/player.png" alt="Player widget" /> |

| Voice dictation | Wallpaper picker |
|:---:|:---:|
| <img width="400" src="assets/screenshots/shell/transcription.png" alt="Voice dictation" /> | <img width="400" src="assets/screenshots/shell/wallpaper-picker.png" alt="Wallpaper picker overlay" /> |

</div>

### Settings window

Every option is configured from the Settings window (`Super + ,`), with themes, live preview and English or Portuguese.

<div align="center">

| Dynamic Island | Appearance and themes |
|:---:|:---:|
| <img width="400" src="assets/screenshots/settings/island.webp" alt="Dynamic Island settings" /> | <img width="400" src="assets/screenshots/settings/appearance.webp" alt="Appearance settings with the Midnight theme" /> |

| Profile | Displays |
|:---:|:---:|
| <img width="400" src="assets/screenshots/settings/profile.webp" alt="Profile settings with a GitHub avatar" /> | <img width="400" src="assets/screenshots/settings/displays.webp" alt="Display settings with the Graphite theme" /> |

| Dock | Player |
|:---:|:---:|
| <img width="400" src="assets/screenshots/settings/dock.webp" alt="Dock settings with pinned apps" /> | <img width="400" src="assets/screenshots/settings/player.webp" alt="Player settings with the Spotify now playing card" /> |

| Performance | Sound |
|:---:|:---:|
| <img width="400" src="assets/screenshots/settings/performance.webp" alt="Performance profiles" /> | <img width="400" src="assets/screenshots/settings/sound.webp" alt="Sound settings with per-app volume" /> |

| Keyboard shortcuts | Em português |
|:---:|:---:|
| <img width="400" src="assets/screenshots/settings/shortcuts.webp" alt="Keyboard shortcuts with the Solid theme" /> | <img width="400" src="assets/screenshots/settings/island-pt-br.webp" alt="Settings window in Brazilian Portuguese" /> |

</div>

## Features

- **Top bar** with workspace switcher, clock, memory, network, Bluetooth, battery and volume widgets, in zones you can rearrange.
- **Dynamic Island**, an optional pill at the top edge that replaces the bar, grows for events and opens into a popover.
- **Application dock** with pinned and open apps, window previews on hover and auto-hide.
- **Music player** for Spotify with album art, controls and a live audio waveform (CAVA), in the bar, the dock or the Island.
- **Settings window** that replaces hand-editing `settings.json`: search, live preview, per-row restore and undo, import and export, English and Português (Brasil).
- **Themes**: four built-in looks plus your own, saved as JSON files, with optional wallpapers.
- **Displays, night light and brightness**, **keyboard shortcuts**, **Wi-Fi**, **Bluetooth** and **sound** from the Settings window.
- **Wallpaper picker** and **voice dictation** (live speech-to-text preview), both optional and off by default.
- **Performance profiles** (full, balanced, lite) for low-RAM machines.
- **IPC** targets for Hyprland binds: settings, themes, Bluetooth, display, Island and wallpaper picker.

## Quick start

> Arch Linux only for now. Requires Hyprland 0.56+.

```bash
git clone https://github.com/kauavitorrodrigues/yoru
cd yoru
./install.sh
```

Start it with `quickshell -p ~/.config/quickshell/yoru`, or add `exec-once = quickshell -p ~/.config/quickshell/yoru` to `hyprland.conf`. Then add the Settings shortcut and window rule that `install.sh` prints at the end (see [Installation](docs/installation.md#open-the-settings-window)) and open the Settings window with `Super + ,`. Update later with `./update.sh`.

## Documentation

**Getting started**
- [Installation](docs/installation.md): requirements, install script, autostart, dependencies and audio troubleshooting.
- [Updating](docs/updating.md): `update.sh`, its options, backups and recovery.

**Using Yoru**
- [Settings window](docs/settings-window.md): layout, search, restore and undo, import and export, and what each page does.
- [Themes](docs/themes.md): built-in and user themes, file format and editing.
- [Configuration](docs/configuration.md): `settings.json` and every key with its defaults.
- [IPC](docs/ipc.md): every IPC target and function, with bind examples.

**Modules**
- [Top bar](docs/modules/topbar.md)
- [Dynamic Island](docs/modules/island.md)
- [Dock](docs/modules/dock.md)
- [Music player](docs/modules/player.md)
- [Wallpaper picker](docs/modules/wallpaper.md)
- [Voice dictation](docs/modules/dictation.md)

**Contributing**
- [Architecture](docs/architecture.md): repository structure, services, the settings stack and how to add a settings page.
- [Contributing](docs/contributing.md): dev loop, i18n rules, conventions and testing.

The full index is in [docs/README.md](docs/README.md).

## Dependencies

`install.sh` installs the required packages on Arch (`quickshell-git`, PipeWire, WirePlumber, CAVA, Python with Pillow, `inter-font`, `hyprpicker`). Optional tools (Hyprland itself, a Nerd Font, `awww`, `gammastep`, `ddcutil`, BlueZ, NetworkManager, and more) are listed in [Installation](docs/installation.md#dependencies).

## Copying

Feel free to copy, modify, and redistribute anything here. Use whatever you find useful — components, logic, structure, all of it.

The only requirement is to keep the copyright notice when distributing substantial portions of the code. See [LICENSE](LICENSE) for the full MIT terms.

## Credits

- [Quickshell](https://quickshell.org/) — shell framework
- [CAVA](https://github.com/karlstav/cava) — console audio visualizer
- [FuzzySort](https://github.com/farzher/fuzzysort) — fuzzy search algorithm
- [end-4](https://github.com/end-4) — dock base derived from [dots-hyprland](https://github.com/end-4/dots-hyprland)
