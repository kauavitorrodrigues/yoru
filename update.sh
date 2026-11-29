#!/bin/bash
# Yoru — update script
# Pulls the latest commits (fast-forward only), re-applies the install steps
# that can change between versions, and restarts the shell.
# Run it from your Yoru checkout:  ./update.sh [--dry-run] [--force] [--no-restart]

set -euo pipefail

YORU_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=install.sh
source "$YORU_DIR/install.sh"

usage() {
    cat <<'EOF'
Usage: ./update.sh [options]

Updates this Yoru checkout to the latest commit of its upstream branch,
re-applies the install steps (missing packages, symlink, CAVA, PipeWire and
WirePlumber configs) and restarts the shell.

Options:
  --dry-run     Print every action and change nothing (a `git fetch` is still
                done so incoming commits can be shown)
  --force       Re-apply all steps even if there are no new commits
  --no-restart  Do not restart the running Yoru shell
  -h, --help    Show this help

Never merges or rebases: if your branch has diverged from upstream the script
stops and tells you what to do. Settings are backed up (last 5 are kept) to
<config>/yoru/settings.json.bak-YYYYMMDD-HHMMSS before anything else changes.
EOF
}

FORCE=0
NO_RESTART=0
POST_PULL=0
for arg in "$@"; do
    case "$arg" in
        --dry-run)    DRY_RUN=1 ;;
        --force)      FORCE=1 ;;
        --no-restart) NO_RESTART=1 ;;
        --post-pull)  POST_PULL=1 ;;   # internal: second stage after the pull
        -h|--help)    usage; exit 0 ;;
        *) usage >&2; err "Unknown option: $arg" ;;
    esac
done

# Flags forwarded to the re-executed (freshly pulled) script.
FWD_FLAGS=()
(( DRY_RUN ))    && FWD_FLAGS+=(--dry-run)
(( FORCE ))      && FWD_FLAGS+=(--force)
(( NO_RESTART )) && FWD_FLAGS+=(--no-restart)

# State passed from stage 1 to stage 2 through the environment.
OLD_HEAD="${YORU_UPD_OLD_HEAD:-}"
BACKUP_PATH="${YORU_UPD_BACKUP:-}"
RESTARTED="no"

git_() { git -C "$YORU_DIR" "$@"; }

# ── settings backup ───────────────────────────────────────────────────────────
backup_settings() {
    step "Backing up settings"
    if [[ ! -f "$YORU_SETTINGS_FILE" ]]; then
        ok "No settings file yet — nothing to back up"
        return
    fi
    local stamp dest newest
    stamp="$(date +%Y%m%d-%H%M%S)"
    dest="$YORU_SETTINGS_FILE.bak-$stamp"

    # Skip when identical to the newest backup, so repeated runs do not push
    # older (different) backups out of the rotation.
    local existing=("$YORU_SETTINGS_FILE".bak-[0-9]*-[0-9]*)
    if [[ -e "${existing[0]}" ]]; then
        newest="${existing[${#existing[@]}-1]}"
        if cmp -s "$YORU_SETTINGS_FILE" "$newest"; then
            BACKUP_PATH="$newest"
            ok "Settings unchanged since last backup → $newest"
            return
        fi
    fi

    if (( DRY_RUN )); then
        dry "would copy $YORU_SETTINGS_FILE → $dest (keeping the 5 newest backups)"
        BACKUP_PATH="$dest (dry-run, not created)"
        return
    fi
    cp -p "$YORU_SETTINGS_FILE" "$dest"
    BACKUP_PATH="$dest"
    ok "Settings backed up → $dest"

    # Rotate: names sort chronologically; keep the 5 newest.
    existing=("$YORU_SETTINGS_FILE".bak-[0-9]*-[0-9]*)
    local count=${#existing[@]} i
    if (( count > 5 )); then
        for (( i = 0; i < count - 5; i++ )); do
            rm -f -- "${existing[i]}"
        done
        ok "Removed $(( count - 5 )) old backup(s), kept 5"
    fi
}

# ── stage 1: checks, backup, fetch, pull ──────────────────────────────────────
pre_pull() {
    git_ rev-parse --is-inside-work-tree &>/dev/null \
        || err "$YORU_DIR is not a git checkout — update.sh only works from a clone of the Yoru repo."

    step "Checking repository"
    local branch
    branch="$(git_ symbolic-ref --short -q HEAD)" \
        || err "HEAD is detached. Check out a branch first (e.g. 'git switch main') and run update.sh again."

    local dirty
    dirty="$(git_ status --porcelain --untracked-files=no)"
    if [[ -n "$dirty" ]]; then
        warn "You have uncommitted changes in $YORU_DIR:"
        echo "$dirty" | head -n 10 | sed 's/^/        /'
        (( $(echo "$dirty" | wc -l) > 10 )) && echo "        ..."
        err "Commit or stash them first (git stash), then run update.sh again."
    fi
    ok "On branch $branch, working tree clean"

    backup_settings

    step "Fetching updates"
    local upstream remote
    if ! upstream="$(git_ rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null)"; then
        warn "Branch '$branch' has no upstream branch configured, so there is nothing to update from."
        echo "        Set one with:  git branch --set-upstream-to=origin/$branch $branch"
        exit 1
    fi
    remote="$(git_ config "branch.$branch.remote" || true)"
    if [[ -n "$remote" && "$remote" != "." ]]; then
        git_ fetch --quiet "$remote" || err "git fetch $remote failed — check your network connection."
    fi
    ok "Upstream: $upstream"

    local incoming ahead
    incoming="$(git_ rev-list --count 'HEAD..@{u}')"
    ahead="$(git_ rev-list --count '@{u}..HEAD')"

    if (( incoming > 0 && ahead > 0 )); then
        warn "Your branch has diverged: $ahead local commit(s) not on $upstream, $incoming new upstream commit(s)."
        echo "        update.sh never merges or rebases for you. Choose one:"
        echo "          git -C \"$YORU_DIR\" rebase $upstream     # replay your commits on top"
        echo "          git -C \"$YORU_DIR\" merge $upstream      # or merge"
        echo "        then run ./update.sh --force to re-apply the install steps."
        exit 1
    fi
    (( ahead > 0 )) && warn "$ahead local commit(s) are not pushed to $upstream (nothing to pull)"

    if (( incoming == 0 )); then
        if (( ! FORCE )); then
            ok "Already up to date"
            exit 0
        fi
        ok "No new commits — continuing because of --force"
        return
    fi

    echo -e "\n  ${incoming} new commit(s):"
    git_ log --oneline 'HEAD..@{u}' | sed 's/^/    /'

    OLD_HEAD="$(git_ rev-parse HEAD)"
    if (( DRY_RUN )); then
        dry "would run: git pull --ff-only"
        return
    fi
    step "Pulling"
    git_ pull --ff-only --quiet || err "git pull --ff-only failed. Nothing was changed."
    ok "Now at $(git_ rev-parse --short HEAD)"

    # Hand over to the freshly pulled script so improvements to the update logic
    # apply right now. YORU_UPDATE_REEXEC guards against loops: stage 1 refuses
    # to run when it was itself started by a re-exec.
    if [[ -f "$YORU_DIR/update.sh" ]]; then
        export YORU_UPDATE_REEXEC=1 YORU_UPD_OLD_HEAD="$OLD_HEAD" YORU_UPD_BACKUP="$BACKUP_PATH"
        exec bash "$YORU_DIR/update.sh" --post-pull "${FWD_FLAGS[@]}"
    fi
    warn "update.sh is gone in the new version — finishing with the current copy"
}

# ── restart the shell ─────────────────────────────────────────────────────────
# Prints "<instance-id>\t<config path>" for every running instance whose config
# is this checkout. The path is kept as the instance reported it: `qs -p` only
# reaches an instance through the exact path it was started with, so the
# restart must reuse it or the user's binds (`qs -p <path> ipc call …`) break.
find_yoru_instances() {
    local id path real want_repo want_link
    want_repo="$(realpath -m "$YORU_DIR")"
    want_link="$(realpath -m "$QS_DIR")"
    while IFS=$'\t' read -r id path; do
        [[ -n "$id" && -n "$path" ]] || continue
        real="$(realpath -m "$path")"
        [[ -d "$real" ]] || real="$(dirname "$real")"
        if [[ "$real" == "$want_repo" || "$real" == "$want_link" ]]; then
            printf '%s\t%s\n' "$id" "$path"
        fi
    done < <(qs list --all 2>/dev/null | awk '
        /^Instance /           { id = $2; sub(/:$/, "", id) }
        /^[ \t]*Config path:/  { sub(/^[ \t]*Config path:[ \t]*/, ""); print id "\t" $0 }')
}

restart_shell() {
    step "Restarting Yoru"
    if (( NO_RESTART )); then
        warn "Skipped (--no-restart). Restart manually: qs kill -i <id>; qs -p \"$QS_DIR\""
        return
    fi
    if [[ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
        warn "Not running inside Hyprland — restart Yoru yourself:"
        echo "        qs list --all                 # find the instance id"
        echo "        qs kill -i <id>"
        echo "        qs -p \"$QS_DIR\" &"
        return
    fi
    if ! command -v qs &>/dev/null; then
        warn "'qs' not found — restart Yoru manually."
        return
    fi

    local ids=() id path launch_path=""
    while IFS=$'\t' read -r id path; do
        ids+=("$id")
        [[ -z "$launch_path" ]] && launch_path="$path"
    done < <(find_yoru_instances)
    if (( ${#ids[@]} == 0 )); then
        ok "Yoru is not running — start it with: qs -p \"$QS_DIR\""
        return
    fi
    # Relaunch with the same path the running shell used (see find_yoru_instances).
    [[ -n "$launch_path" ]] || launch_path="$QS_DIR"
    for id in "${ids[@]}"; do
        if (( DRY_RUN )); then
            dry "would run: qs kill -i $id"
        else
            qs kill -i "$id" || warn "Could not kill instance $id"
        fi
    done
    if (( DRY_RUN )); then
        dry "would run: hyprctl dispatch exec \"qs -p '$launch_path'\""
        return
    fi
    sleep 0.5
    hyprctl dispatch exec "qs -p '$launch_path'" >/dev/null
    RESTARTED="yes (${#ids[@]} instance(s) replaced)"
    ok "Yoru restarted"
}

# ── hyprland.conf hints ───────────────────────────────────────────────────────
# Echoes hyprland.conf plus (best effort, depth-limited) every file it `source`s.
collect_hypr_files() {
    local file="$1" depth="${2:-0}" dir line pat f
    [[ -f "$file" ]] || return 0
    echo "$file"
    (( depth >= 5 )) && return 0
    dir="$(dirname "$file")"
    while IFS= read -r line; do
        pat="${line#*=}"
        pat="${pat#"${pat%%[![:space:]]*}"}"
        pat="${pat%"${pat##*[![:space:]]}"}"
        pat="${pat/#\~/$HOME}"
        pat="${pat//\$HOME/$HOME}"
        [[ "$pat" == /* ]] || pat="$dir/$pat"
        for f in $pat; do   # unquoted on purpose: allow globs
            collect_hypr_files "$f" $(( depth + 1 ))
        done
    done < <(grep -E '^[[:space:]]*source[[:space:]]*=' "$file" 2>/dev/null || true)
}

check_hypr_config() {
    step "Checking Hyprland config"
    local main_conf="$CONFIG_HOME/hypr/hyprland.conf" files=() f
    if [[ ! -f "$main_conf" ]]; then
        warn "$main_conf not found — skipping"
        return
    fi
    while IFS= read -r f; do files+=("$f"); done < <(collect_hypr_files "$main_conf")

    local has_bind=0 has_rule=0
    for f in "${files[@]}"; do
        grep -q 'ipc call settings toggle' "$f" 2>/dev/null && has_bind=1
        grep -q 'float-yoru-settings' "$f" 2>/dev/null && has_rule=1
    done
    (( has_bind )) && ok "Settings keybind present" \
        || { warn "No settings keybind found. Optional — add to hyprland.conf:"; echo; print_hypr_bind_hint; }
    (( has_rule )) && ok "float-yoru-settings windowrule present" \
        || { warn "No float-yoru-settings windowrule found. Optional — add to hyprland.conf:"; echo; print_hypr_rule_hint; }
}

# ── stage 2: re-apply install steps ───────────────────────────────────────────
post_pull() {
    check_arch
    install_deps
    setup_shell
    setup_cava
    setup_sink
    setup_routing
    if (( AUDIO_CHANGED )); then
        if (( DRY_RUN )); then
            step "Restarting PipeWire / WirePlumber"
            dry "would run: systemctl --user restart pipewire pipewire-pulse wireplumber"
        else
            restart_audio
        fi
    else
        ok "Audio configs unchanged — not restarting PipeWire"
    fi
    setup_settings
    restart_shell
    check_hypr_config
}

summary() {
    local applied=0 pkgs="none" changes="nothing"
    if [[ -n "$OLD_HEAD" ]] && ! (( DRY_RUN )); then
        applied="$(git_ rev-list --count "$OLD_HEAD..HEAD")"
    fi
    (( ${#INSTALLED_PKGS[@]} )) && pkgs="${INSTALLED_PKGS[*]}"
    (( ${#CHANGES[@]} )) && changes="$(IFS=,; echo "${CHANGES[*]}" | sed 's/,/, /g')"

    echo -e "\n${GREEN}────────────────────────────────────────${NC}"
    if (( DRY_RUN )); then
        echo -e "${GREEN}  Dry run finished${NC} — nothing was changed."
    else
        echo -e "${GREEN}  Update finished${NC}"
    fi
    echo "    Commits applied:    $applied"
    echo "    Packages installed: $pkgs"
    echo "    Changed:            $changes"
    echo "    Shell restarted:    $RESTARTED"
    echo "    Settings backup:    ${BACKUP_PATH:-none}"
    echo -e "${GREEN}────────────────────────────────────────${NC}\n"
}

main() {
    echo -e "\n${GREEN}Yoru updater${NC}"
    echo "────────────────────────────────────────"
    (( DRY_RUN )) && warn "Dry run: no changes will be made"

    if (( POST_PULL )); then
        step "Applying update (post-pull stage)"
    else
        [[ "${YORU_UPDATE_REEXEC:-}" != 1 ]] \
            || err "Refusing to run the pull stage from a re-executed updater (loop guard)."
        pre_pull
    fi
    post_pull
    summary
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi
