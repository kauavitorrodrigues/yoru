# Contributing

How to work on Yoru: the development loop, i18n rules and adding a language, code conventions, commit style and how to test safely. Back to the [documentation index](README.md). For where code lives, see [Architecture](architecture.md).

## Dev loop

The shell runs straight from the repository (`~/.config/quickshell/yoru` is a symlink to your clone), and Quickshell hot-reloads QML files when they change: edit, save, and the running shell updates. There is no build step.

- **New page and component files may need a restart.** A file the live shell never loaded before (for example a brand new Settings page), or a file it loaded in an older state, can stay on the compiled old version even after hot reloads. When something looks stale, restart the shell.
- **Restart the shell** with the same path it was started with (see [the exact path rule](ipc.md#the-exact-path-rule)):

  ```sh
  qs list --all                      # find the instance id and its config path
  qs kill -i <id>
  hyprctl dispatch exec "qs -p '<path from qs list>'"
  ```

  `./update.sh --force` does the same and also re-applies the install steps, see [Updating](updating.md).
- If Hyprland was restarted and your terminal still has an old `HYPRLAND_INSTANCE_SIGNATURE`, `hyprctl dispatch exec` may talk to the wrong instance: point it at the newest socket under `/run/user/$UID/hypr/`.
- `qs log` (or the terminal when you run `qs -p .` yourself) shows QML errors and `console.warn` output, including the `Settings.get/set: unknown path` warnings.

## Testing in isolation

Do not experiment on your live shell or your real settings. Run an isolated copy against throw-away XDG directories:

```sh
export XDG_CONFIG_HOME=$(mktemp -d) XDG_STATE_HOME=$(mktemp -d) XDG_CACHE_HOME=$(mktemp -d)
qs -p /path/to/yoru/shell.qml
```

This gives the copy its own `settings.json`, themes, window state and image cache (and, because Hyprland paths honor `XDG_CONFIG_HOME` too, its own `yoru-monitors.conf` and `yoru-binds.conf`). Note that `hyprctl keyword` calls, `gammastep`, `nmcli` and `ddcutil` still act on the real system, so test those pages with fake commands first (put stub scripts earlier in `PATH`).

Other tips:

- Validate a new page in the isolated copy, then restart the live shell at the end (see the dev loop).
- Check the page at the minimum window size (three quarters of the default 960 x 640) and in both languages.
- Mouse interactions (dragging sliders and list items) need manual testing; the keyboard path (Tab, arrows, Enter, Esc) should work everywhere.
- Run `python3 scripts/i18n-check.py` before every commit.

## i18n rules

- Settings window QML never contains UI text literals. Every user-visible string goes through `I18n.tr("key")` (or `I18n.trn("key", count)` for plurals) with a key defined in `i18n/en.json`.
- Plural keys come in pairs: `key_one` and `key_other`, with `{count}` and other `{placeholders}` kept in every language.
- Keep i18n keys literal in the call (the checker verifies them). Dynamic navigation keys come from `Registry.pageTitleKey`, `subpageTitleKey` and `groupTitleKey`.
- The window title `settings.window.title` must stay "Yoru Settings" in every language, because the Hyprland window rule matches it.
- `scripts/i18n-check.py` fails on: keys missing from or extra in a language compared with `en.json`, a `text: "..."` string literal in `modules/settings/**/*.qml`, and `I18n.tr` / `I18n.trn` calls with an unknown key (it scans `modules/` and `controllers/`). Run it from the repository root.
- The check only enforces hardcoded text inside `modules/settings/`. The top bar widgets and the Island still contain a few English-only labels (such as "Connected" or "Muted"); do not add more, and prefer moving them to `i18n/en.json` when you touch them.
- Search matches your language and English, plus optional `keywords` entries (`search.keywords.<page>` and `<option>.keywords`) for words people might type.

### Adding a language

1. Copy `i18n/en.json` to `i18n/<code>.json` (for example `pt-BR.json`) and translate the values. Keep the keys, the `{placeholders}` and the `_one` / `_other` plural pairs.
2. Add `{ "code": "pt-BR", "name": "Português (Brasil)" }` to `i18n/index.json`.
3. Run `python3 scripts/i18n-check.py` to catch missing or extra keys, then choose the language in Settings > General > Language.

English is the source and the fallback: a missing translation shows the English text.

## Code conventions

- **No visual literals.** Colors, fonts, sizes, radii and durations come from `Appearance` tokens (`Appearance.colors.*`, `Appearance.sizing.*`, `Appearance.animation.*`). A new token needs a default in `services/SettingsTree.qml` and an entry in `modules/common/Appearance.qml`; a new theme-covered radius also goes in `ThemeService.radiusKeys`.
- **Animations** use the durations and curves from `Appearance.animation` / `Appearance.animationCurves`. Delays that must not collapse to zero with reduce motion use `hideDelay` or `toastHold`.
- **Settings access** is by path through `Settings.get` / `Settings.set` in pages, and by typed property (`Settings.layout.dock.autoHide`) in modules.
- **Settings window layout rules** (where components, helpers and constants go) are in [Architecture](architecture.md#rules-for-new-code).
- **Optional features have zero footprint when off**: instantiate behind a `LazyLoader` keyed on the setting, like dictation and the wallpaper picker do in `shell.qml`.
- **Shell commands** from QML use argument arrays (or `sh -c` with positional parameters), never string concatenation with user input.
- Do not edit a file that Yoru generates for users from code (`yoru-monitors.conf`, `yoru-binds.conf`); Yoru owns them.

## Commits

Commit messages follow `type(scope): short imperative summary`, lowercase, no trailing period. Types in use: `feature`, `fix`, `perf`, `refactor`, `docs` (older history also has `feat`). Scope is the area touched. Examples from the history:

```
feature(settings): add in-shell settings window
fix(dock): resolve app icons via StartupWMClass before theme icon guesses
perf(wallpaper): unload the overlay while the picker is closed
feature(island): add reserveSpace option to keep windows below the island
```

Keep one logical change per commit, and update the docs in the same change when you add or rename a setting, an IPC function or a page (see the [index](README.md) for where each topic lives).
