# Updating

How `update.sh` brings a Yoru checkout up to date, what it re-applies, and how to recover if something goes wrong. Back to the [documentation index](README.md).

From your Yoru checkout:

```bash
./update.sh
```

The script fetches the upstream of your current branch, shows the incoming commits, fast-forwards (`git pull --ff-only`), re-applies the install steps that can change between versions (missing packages, the `~/.config/quickshell/yoru` symlink, the CAVA config, the PipeWire and WirePlumber configs) and restarts the running shell.

## Options

| Option | Effect |
|---|---|
| `--dry-run` | Print every action and change nothing (it still runs `git fetch` to show incoming commits) |
| `--force` | Re-apply all steps even when there are no new commits |
| `--no-restart` | Do not restart the running Yoru shell |
| `-h`, `--help` | Show usage |

## What it does, in order

1. Refuses to run outside a git checkout, on a detached HEAD, or with uncommitted changes to tracked files (untracked files are fine).
2. Backs up `settings.json` to `settings.json.bak-YYYYMMDD-HHMMSS` next to it (honors `XDG_CONFIG_HOME`). The 5 newest backups are kept. When the file is identical to the newest backup, no new backup is made, so repeated runs do not push older backups out.
3. Fetches the upstream. With no new commits it prints "Already up to date" and exits (unless `--force`). A branch without an upstream stops here and tells you how to set one.
4. If your branch has diverged from upstream it stops and tells you how to rebase or merge. It never merges or rebases for you.
5. Pulls, then re-runs itself from the freshly pulled copy so improvements to the update logic apply immediately.
6. Installs only missing packages, fixes the symlink if it points elsewhere, and rewrites the CAVA, PipeWire and WirePlumber configs only when their content changed. PipeWire is restarted only when its configs changed. `settings.json` is never overwritten.
7. Inside Hyprland, kills only the Quickshell instance running this config (`qs kill -i <id>`) and relaunches it with `hyprctl dispatch exec`, **using the same path the running shell was started with**, so your `qs -p <path> ipc call ...` binds keep working. Outside Hyprland, or without `qs`, it prints how to restart manually. With no running instance it only tells you how to start one.
8. Checks `hyprland.conf` (and the files it `source`s) for the optional settings keybind and the `float-yoru-settings` window rule, and prints them if missing. It never edits your Hyprland config.
9. Prints a summary: commits applied, packages installed, what changed, whether the shell was restarted, and the backup path.

## Recovery

- If the update misbehaves, restore your settings from the latest `settings.json.bak-*` in `~/.config/yoru/`. You can also use Settings > Advanced > Import to apply a backup file (see [Settings window](settings-window.md#advanced)).
- Your own themes live in `~/.config/yoru/themes/` and are not touched by the update.
- To go back to a previous version, check out the older commit in your clone and run `./update.sh --force --no-restart`, then restart the shell yourself (see [Contributing](contributing.md#dev-loop)).
- If the shell does not come back after the restart, start it by hand: `qs -p ~/.config/quickshell/yoru` (or the path your `exec-once` uses).
