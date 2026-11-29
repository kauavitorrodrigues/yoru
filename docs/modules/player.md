# Music player

An MPRIS-based player widget for Spotify, with album art, scrolling track info, playback controls, a progress bar and a live audio waveform powered by [CAVA](https://github.com/karlstav/cava). Back to the [documentation index](../README.md).

## What it does

The widget appears whenever a supported player is running and disappears when it closes. The supported player is the native Spotify app; if it is not running, a browser tab on `open.spotify.com` is used instead (track info and controls only: its audio is not routed to the visualizer sink, so there is no waveform). Right-click the widget to open a larger popup with the album, track info, progress and controls.

It can be placed in the top bar (`player` token), in the dock (`"player"` in `layout.dock.items`), or both. The Dynamic Island has its own compact view: a mini waveform in the collapsed pill, a player event when a track starts, and a Spotify tile in the popover (click to play/pause, scroll to skip).

Album art for remote URLs goes through the [image cache](../settings-window.md#profile).

## Variants

`modules.player.variant` controls density, independent of where the widget is placed:

```json
"modules": {
    "player": {
        "variant": "compact"
    }
}
```

- `"full"` (default): album art, stacked title and artist, and the waveform.
- `"minimal"`: a Spotify icon in place of the album art, title and artist on a single line, and a shorter waveform to match.
- `"compact"`: like `"minimal"` but without the artist, showing only the Spotify icon and the track title. Handy for tight spots like the dock.

## Audio visualization

The waveform comes from `cava`, which captures the **Yoru Spotify Sink** created by `install.sh` (config at `~/.config/cava/configs/yoru.conf`: 8 bars, 30 fps, source `spotify_sink.monitor`). Seven bars are shown.

- `modules.player.visualizer` (default `true`): set it to `false` to disable the waveform entirely; `cava` is then never launched.
- When enabled, `cava` only runs while Spotify is playing and at least one player view that shows the waveform is visible.
- A performance profile (`lite`) or `performance.player.visualizer` can turn it off, see [Configuration](../configuration.md#performance-profiles).

If there is no waveform, see [audio visualization troubleshooting](../installation.md#audio-visualization).

## Related settings

- [`modules.player.*`](../configuration.md#modules) and where the widget appears (`layout.topbar.*`, `layout.dock.items`).
- Settings > Player: layout, where it appears, audio visualizer, and a "Now playing" card.

## Tips

- Spotify must be routed to the Yoru Spotify Sink for the waveform; WirePlumber does this automatically on launch with the installed rule.
- Moving `"player"` to the front of `layout.topbar.right` puts it before the memory widget; to the back, after volume.
