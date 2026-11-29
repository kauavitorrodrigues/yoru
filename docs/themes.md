# Themes

A theme is a saved look: colors, fonts, corner radii and, optionally, a wallpaper. This page covers built-in and user themes, the file format, how editing works, and the theme IPC. Back to the [documentation index](README.md).

## Built-in and user themes

The four built-in themes (**Yoru**, **Graphite**, **Midnight** and **Solid**) are files in the repo's `themes/` folder and are read-only. Yours live in `~/.config/yoru/themes/<id>.json` (`$XDG_CONFIG_HOME` is honored). `settings.json` only stores which theme is active (`appearance.theme`, default `"yoru"`, see [Configuration](configuration.md#appearance)).

Manage themes in **Appearance** (theme picker, "New theme") and **Appearance > Manage themes** (the Themes subpage: apply, duplicate, rename, delete, wallpaper, open the folder).

## File format

Every field is optional; a missing key falls back to the factory default. The id is the file name without `.json` (a slug of the name for themes made in Settings), and a user theme can never reuse a built-in id.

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

- `colors` takes any `appearance.colors.*` key except `transparent`. Opacity is the alpha of the surface colors (`#AARRGGBB`).
- `fonts` covers `ui`, `primary` and the four `sizes`.
- `radii` keys are paths under `appearance.sizing`: `dock.radius`, `dock.previewRadius`, `dock.icons.hoverRadius`, `topbar.cardRadius`, `island.radius`, `settings.radius`, `settings.sidebarItemRadius`, `settings.tileRadius`, `settings.controlRadius`, `settings.cardRadius`, `settings.popupRadius`, `wallpaper.overlayRadius`, `wallpaper.itemRadius`.
- `wallpaper` is an absolute path, or empty for none.

The built-in `themes/yoru.json` shows the minimal shape: just the name, version and a few surface colors.

## How editing works

- **Editing is editing the active theme.** With one of your themes active, changing a color, font, text size or radius (in Appearance, Customize or the per-feature Size pages) is also written to its file (debounced). With a built-in theme active, the change only marks it **Modified** and the page offers **Save as new theme**. "New theme" starts from your current look, including the wallpaper `awww` is showing.
- **Applying** a theme writes all of its values (anything it does not set goes back to the default) and shows a toast with Undo. Undo restores the settings but does not restore the previous wallpaper.
- **Starting the shell never applies a theme**: your settings stay exactly as they are.
- The themes folder is watched: files you add, edit or delete outside the app show up, and editing the active theme's file updates the look live.
- Renaming a theme changes only its display name; the file keeps its id. Deleting the file of the active theme outside the app leaves `appearance.theme` pointing at an id that no longer exists.

## Wallpaper behavior

If the theme has a wallpaper and the file exists, applying the theme sets it with `awww img <path>`, the same mechanism the [wallpaper picker](modules/wallpaper.md) uses. A theme without a wallpaper (or whose file is missing) leaves the current wallpaper alone. This needs `awww-daemon` running.

## IPC

```sh
qs -p ~/.config/quickshell/yoru ipc call theme apply midnight
qs -p ~/.config/quickshell/yoru ipc call theme next
qs -p ~/.config/quickshell/yoru ipc call theme list
```

`apply <id>` answers `ok` or `unknown theme: <id>`; `next` cycles through all themes (the built-in ones first, then yours sorted by name) and prints the id it applied; `list` prints one id per line with the active one followed by ` *`. See [IPC](ipc.md#theme). The Keyboard shortcuts page can bind "next theme".
