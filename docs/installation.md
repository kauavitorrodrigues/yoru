# Installation

How to install Yoru on Arch Linux, start it, bind the Settings shortcut and fix the usual audio problems. Back to the [documentation index](README.md).

## Requirements

> **Arch Linux only** for now. `install.sh` exits on systems without `pacman`.

- [Hyprland](https://hyprland.org/) 0.56 or newer. The shell talks to it through `hyprctl` and Quickshell's Hyprland module, and the window rule below uses the 0.56 block syntax.
- `quickshell-git` from the AUR (installed by the script when `quickshell` is not found).
- PipeWire with WirePlumber 0.5 or newer (needed for the automatic Spotify routing rule).
- A Nerd Font: JetBrainsMono Nerd Font is the default `appearance.fonts.primary`. It is **not** installed by the script.

## Install

```bash
git clone https://github.com/kauavitorrodrigues/yoru
cd yoru
./install.sh
```

Set `DRY_RUN=1` in the environment (`DRY_RUN=1 ./install.sh`) to see what would change without touching anything.

The script, in order:

1. Installs `yay` if it is missing.
2. Installs the missing packages from the table below: `pacman` ones with `sudo pacman -S --needed`, and `quickshell-git` with `yay` when no `quickshell` binary exists.
3. Creates a persistent virtual **Yoru Spotify Sink** in PipeWire (`~/.config/pipewire/pipewire.conf.d/yoru-spotify-sink.conf`). Spotify plays into it so CAVA can capture it in isolation, and a loopback forwards the audio to your real output.
4. Adds a WirePlumber rule (`~/.config/wireplumber/wireplumber.conf.d/51-yoru-spotify-routing.conf`) that routes Spotify to that sink on launch.
5. Restarts PipeWire, pipewire-pulse and WirePlumber, and checks that `spotify_sink` exists.
6. Copies the CAVA config to `~/.config/cava/configs/yoru.conf`. If a different file is already there it is saved once as `yoru.conf.bak`.
7. Symlinks the repo to `~/.config/quickshell/yoru`. An existing symlink is relinked; an existing non-symlink path is **replaced**.
8. Creates `~/.config/yoru/settings.json` when it does not exist (see the note below).
9. Prints the optional Hyprland lines for the Settings shortcut.

All paths honor `$XDG_CONFIG_HOME`.

> The starter `settings.json` written by the script is only a stub (`{"dock": {"pinnedApps": []}}`). That `dock` key is not part of the current schema (pins live at `layout.dock.pinnedApps`), so it is ignored. The shell rewrites the file with the full schema the first time it saves a setting, see [Configuration](configuration.md#how-the-file-is-written).

## Start Yoru

```bash
quickshell -p ~/.config/quickshell/yoru
```

To start it with Hyprland, add to `hyprland.conf`:

```ini
exec-once = quickshell -p ~/.config/quickshell/yoru
```

### Use the same path everywhere

`qs -p <path> ipc call ...` only reaches a running shell that was started with that **exact** `<path>`. If your `exec-once` starts Yoru with `qs -p /path/to/yoru/shell.qml`, every bind must use that path too, not `~/.config/quickshell/yoru` (and the other way around). The Keyboard shortcuts page records binds with the path of the running shell, and [`update.sh`](updating.md) restarts the shell with the path it was started with. See [IPC](ipc.md#the-exact-path-rule).

## Open the Settings window

Yoru is configured from its [Settings window](settings-window.md). Add this to `hyprland.conf` (`install.sh` prints the same lines at the end):

```ini
bind = $mainMod, comma, exec, qs -p ~/.config/quickshell/yoru ipc call settings toggle

windowrule {
    name = float-yoru-settings
    match:title = ^Yoru Settings$
    float = true
    center = true
}
```

`$mainMod` is usually Super, so the shortcut is `Super + ,`. The window is a normal floating window titled "Yoru Settings"; the rule matches the title, so the title stays "Yoru Settings" in every language (translations must not change `settings.window.title`). The shell moves the window to the workspace you are on, because Hyprland would otherwise open it on the workspace the shell was launched on.

You can also record this shortcut (and others) from Settings > Keyboard shortcuts once the window opens, or open it from a terminal with `qs -p ~/.config/quickshell/yoru ipc call settings open`.

## Dependencies

The install script handles the first block on Arch.

| Package | Source | Purpose |
|---------|--------|---------|
| `quickshell-git` | AUR (`yay`) | Shell framework |
| `pipewire` | pacman | Audio backend |
| `wireplumber` | pacman | PipeWire session manager |
| `pipewire-pulse` | pacman | PulseAudio compatibility layer (also provides `pactl`, used for the dictation mic waveform) |
| `cava` | pacman | Audio visualizer (waveform) |
| `python` | pacman | Wallpaper scan/thumbnail scripts (optional feature) |
| `python-pillow` | pacman | Wallpaper thumbnail generation (optional feature) |
| `inter-font` | pacman | Interface font of the Settings window (`appearance.fonts.ui`) |
| `hyprpicker` | pacman | Screen eyedropper in the Settings color picker (optional; the button is hidden without it) |

Install these yourself:

| Needed for | Package or tool | Notes |
|---|---|---|
| The shell itself | [Hyprland](https://hyprland.org/) | Compositor |
| Fonts | JetBrainsMono Nerd Font | Default shell font and icon glyphs |
| Top bar volume widget | `pavucontrol`, `foot` | Left-click opens pavucontrol, right-click runs `pw-top` in foot |
| Remote images (profile photo, album art) | `curl`, `file` | Normally already present on Arch |
| Top bar network widget | `iproute2` (`ip`) | Base system |
| Battery widget | UPower service | Hidden on machines without a laptop battery |
| [Wallpaper picker](modules/wallpaper.md) and theme wallpapers | [awww](https://codeberg.org/LGFae/awww) | Run `awww-daemon` at startup (for example `exec-once = awww-daemon`) |
| [Voice dictation](modules/dictation.md) | [yoru-speech](https://github.com/kauavitorrodrigues/yoru-speech) | Separate offline daemon |
| Settings > Network | NetworkManager (`nmcli`) | `sudo systemctl enable --now NetworkManager` |
| Settings > Bluetooth | `bluez`, `bluez-utils` | `sudo pacman -S bluez bluez-utils` then `sudo systemctl enable --now bluetooth` |
| Night light | `gammastep` | Only used once you turn night light on |
| Brightness, laptop panels | `brightnessctl` | Backlight devices |
| Brightness, external monitors | `ddcutil` | Needs the i2c setup below |

### Brightness over DDC/CI

External monitors are controlled with `ddcutil`. The Displays page shows these steps when it is not ready:

```sh
sudo pacman -S ddcutil
echo i2c-dev | sudo tee /etc/modules-load.d/i2c-dev.conf && sudo modprobe i2c-dev
sudo usermod -aG i2c $USER   # then log out and back in
```

## Audio visualization

After the first Spotify launch following the install, WirePlumber should route it to the **Yoru Spotify Sink**. You should hear audio normally and see the waveform in the [player](modules/player.md).

If something does not work:

- **No waveform, or you cannot hear Spotify**: open `pavucontrol`, go to the **Playback** tab and set Spotify's output to *Yoru Spotify Sink*. The loopback forwards it to your real output.
- **Waveform works but no sound**: the loopback may not have linked. Re-run `./install.sh` and restart Spotify.
- Older WirePlumber (below 0.5) does not apply the routing rule; use the manual `pavucontrol` step.
- Spotify in a browser tab (`open.spotify.com`) shows track info, but its audio is not routed to the visualizer sink, so there is no waveform for it.
- The Sound page in Settings hides the internal `spotify_sink` and its loopback streams on purpose.

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| `qs ipc call ...` finds no instance | The bind path differs from the path the shell was started with, or the shell is not running. See [the exact path rule](ipc.md#the-exact-path-rule). |
| The Settings window is not centered or floating | The `float-yoru-settings` window rule is missing or the title was changed. |
| No Settings shortcut | Add the `bind` line above, or record one in Settings > Keyboard shortcuts after opening it with IPC. |
| Icons show as boxes | JetBrainsMono Nerd Font is not installed. |
| Settings text looks jagged | `inter-font` is not installed (Qt falls back to another font). |
| Night light fights with your own gammastep | An `exec-once = gammastep ...` line is still in `hyprland.conf`. See [Settings window](settings-window.md#displays). |
