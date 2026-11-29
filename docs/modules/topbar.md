# Top bar

The top bar is the default system panel: a floating strip along the top edge with a workspace switcher, clock and a few status widgets, laid out in three zones you can rearrange. Back to the [documentation index](../README.md).

It is shown when `layout.topbar.mode` is `"bar"` (the default). Set the mode to `"island"` to use the [Dynamic Island](island.md) instead; the two never run together. Switch from Settings > General.

## Widgets

Each zone (`left`, `center`, `right`) is an ordered list of widget tokens.

| Token | What it shows |
|---|---|
| `workspaces` | Workspace buttons: a dot per workspace, the focused one highlighted. Click to switch. The count is at least `modules.workspaces.defaultCount` (5) and grows with the focused workspace id up to `maxCount` (10). |
| `clock` | Time as `hh:mm`. While [voice dictation](dictation.md) records, it crossfades into a waveform indicator. |
| `player` | The [music player](player.md) widget (only visible while a supported player is running). |
| `memory` | Used RAM in GB, read from `/proc/meminfo` every `layout.topbar.memoryPollMs` (never faster than 1 s). |
| `network` | An icon plus "Connected" or "Not connected" (red), based on whether a default route exists; it follows route changes (`ip monitor route`). |
| `bluetooth` | Shown only while a Bluetooth device is connected: its name, or the number of devices. |
| `volume` | Output volume. Scroll to change it in 5% steps; left-click opens `pavucontrol`; right-click opens `pw-top` in `foot`. |
| `battery` | UPower battery percentage with a level, charging or plugged icon; red at 15% or below; hidden on machines without a laptop battery. |

Defaults: `left: ["workspaces"]`, `center: ["clock"]`, `right: ["player", "memory", "network", "bluetooth", "volume"]`. Move a token between arrays, or reorder it within one, to change where it renders: in Settings > Top bar each zone has a card with a "Move to" menu per widget and an "Add widget" menu for widgets not placed. Leaving a zone empty renders nothing there.

## Voice dictation

If dictation is enabled, a transcript pill floats under the bar while recording; see [Dictation](dictation.md).

## Related settings

- Layout keys: [`layout.topbar.*`](../configuration.md#layout) (zones, mode, memory polling).
- Workspace bounds: [`modules.workspaces.*`](../configuration.md#modules).
- Size: Settings > Top bar > Top bar size (`appearance.sizing.topbar`: card radius, workspace dot sizes), see [Configuration](../configuration.md#sizingtopbar).
- Performance: a [performance profile](../configuration.md#performance-profiles) can slow the memory polling; the Top bar page links to it when overridden.

## Tips

- The widget list is shared with the Island popover (which reuses the workspace switcher and the memory, battery and Bluetooth logic).
- `network` only reports whether there is a default route. For Wi-Fi details use Settings > Network.
- The volume widget needs `pavucontrol` and `foot` installed for the click actions, see [Installation](../installation.md#dependencies).
