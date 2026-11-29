# Dock

The dock is a floating row of pinned and open applications at the bottom of the screen, with window previews on hover. Back to the [documentation index](../README.md).

## What it shows

Pinned apps come first (even when they are not running), followed by the apps that have open windows. Each icon has small indicator dots, up to three, one per open window; the dots are brighter while one of the app's windows is focused. Apps that are only pinned show no dots.

| Action | Result |
|---|---|
| Left-click | Cycles through the app's windows (focusing the next one each click), or launches the app when it is not running |
| Middle-click | Launches a new instance |
| Right-click | Pins or unpins the app |
| Hover | Shows window previews (see below) |

Pinned apps persist across restarts in `layout.dock.pinnedApps`, and can also be managed in Settings > Dock (add apps from a picker, remove them). Icons are resolved from the desktop entry (by app id or `StartupWMClass`) first, then through a chain of guesses (substitutions, lowercase and reverse-domain names, fuzzy search), which copes with mismatched app ids, Steam games and more.

## Window previews

Hovering an icon opens a popup above the dock with one card per window (up to `previewMaxWindows`, default 3). Clicking a card focuses that window.

- `"live"` (default): a live screencopy stream per window.
- `"static"`: a snapshot captured per window, cheaper.
- `"off"`: window titles only.

A [performance profile](../configuration.md#performance-profiles) can override the mode and the window count (balanced forces `static`, lite forces `off`).

## Auto-hide

With `layout.dock.autoHide` on, the dock stops reserving screen space (windows can use the full height) and only reveals itself as a floating overlay, hiding again shortly after the cursor leaves. Nothing reflows when it appears or disappears; it fades and slides over whatever is underneath. The reveal trigger is a hairline strip glued to the true bottom edge of the screen (not the dock's own, larger, floating footprint), so it does not fire when you are just using content near the bottom of an app. Default `false`.

## Layout and the player

`layout.dock.items` is an ordered list of `"apps"` and, optionally, `"player"`. Since the dock is a single row, `"player"` can only go before or after `"apps"`: `["player", "apps"]` puts it on the left edge, `["apps", "player"]` on the right. See [Player](player.md). An empty list renders nothing, and an unknown token renders a zero-width slot that still takes up one `icons.spacing` gap, which looks just like uneven padding.

`layout.dock.position` is stored but not used: the dock always anchors to the bottom of the screen.

## Monitors

The dock appears on every monitor by default. `performance.screens` (Settings > Displays or Performance) limits it to `["primary"]` (the first monitor) or to named monitors. If none of the listed monitors is connected, the dock falls back to the first screen.

## Related settings

- [`layout.dock.*`](../configuration.md#layout): items, pinned apps, auto-hide, preview mode and window count.
- [`appearance.sizing.dock`](../configuration.md#sizingdock): panel height, margin, radius, padding, icon size and spacing, hover highlight. Settings > Dock > Dock size edits them.
- Settings > Dock > Window previews and Pinned apps.

## Tips

- If the icon row looks off-center, check `layout.dock.items` for a typo before touching `sizing.dock.padding`.
- The dock is a separate Wayland layer surface per monitor (`quickshell:dock`); in auto-hide mode it sits on the overlay layer.
