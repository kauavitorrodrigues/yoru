#!/bin/bash
# Yoru — install script
# Arch Linux only. Sets up dependencies, virtual Spotify sink, CAVA config,
# and Quickshell integration.

set -euo pipefail

YORU_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
QS_DIR="$CONFIG_HOME/quickshell/yoru"
YORU_CONF_DIR="$CONFIG_HOME/yoru"
YORU_SETTINGS_FILE="$YORU_CONF_DIR/settings.json"
CAVA_CONF="$CONFIG_HOME/cava/configs/yoru.conf"
CAVA_MIC_CONF="$CONFIG_HOME/cava/configs/mic.conf" # voice dictation waveform (modules/speech)
PW_CONF_DIR="$CONFIG_HOME/pipewire/pipewire.conf.d"
WP_CONF_DIR="$CONFIG_HOME/wireplumber/wireplumber.conf.d"

# State shared with update.sh (this file is safe to source: see main guard below).
DRY_RUN="${DRY_RUN:-0}"   # 1 = report what would change, touch nothing
AUDIO_CHANGED=0           # set to 1 when a PipeWire/WirePlumber config was (re)written
CAVA_CHANGED=0
CHANGES=()                # human-readable list of what was changed
INSTALLED_PKGS=()         # packages installed during this run

# ── colors ────────────────────────────────────────────────────────────────────
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
ok()   { echo -e "${GREEN}  ✔${NC}  $*"; }
warn() { echo -e "${YELLOW}  !${NC}  $*"; }
err()  { echo -e "${RED}  ✘${NC}  $*"; exit 1; }
step() { echo -e "\n${GREEN}▶${NC}  $*"; }
dry()  { echo -e "${YELLOW}  ~${NC}  [dry-run] $*"; }

# write_if_changed DEST < content
# Writes stdin to DEST only if it differs from what is on disk.
# Returns 0 if DEST was (or, in dry-run, would be) written, 1 if already identical.
write_if_changed() {
    local dest="$1" tmp
    tmp="$(mktemp)"
    cat > "$tmp"
    if [[ -f "$dest" ]] && cmp -s "$tmp" "$dest"; then
        rm -f "$tmp"
        return 1
    fi
    if [[ "$DRY_RUN" != 1 ]]; then
        mkdir -p "$(dirname "$dest")"
        cat "$tmp" > "$dest"
    fi
    rm -f "$tmp"
    return 0
}

# ── arch check ────────────────────────────────────────────────────────────────
check_arch() {
    if ! command -v pacman &>/dev/null; then
        err "Yoru currently only supports Arch Linux."
    fi
}

# ── install dependencies ──────────────────────────────────────────────────────
install_deps() {
    step "Installing dependencies"

    # yay is required for AUR packages
    if ! command -v yay &>/dev/null; then
        if [[ "$DRY_RUN" == 1 ]]; then
            dry "would install yay from AUR"
        else
            warn "yay not found — installing yay from AUR"
            local tmp
            tmp=$(mktemp -d)
            git clone https://aur.archlinux.org/yay.git "$tmp/yay"
            (cd "$tmp/yay" && makepkg -si --noconfirm)
            rm -rf "$tmp"
            ok "yay installed"
            INSTALLED_PKGS+=(yay)
        fi
    else
        ok "yay"
    fi

    # pacman packages
    local pacman_pkgs=(pipewire wireplumber pipewire-pulse cava python python-pillow inter-font hyprpicker)
    local to_install=()
    for pkg in "${pacman_pkgs[@]}"; do
        if pacman -Q "$pkg" &>/dev/null; then
            ok "$pkg"
        else
            to_install+=("$pkg")
        fi
    done
    if (( ${#to_install[@]} )); then
        if [[ "$DRY_RUN" == 1 ]]; then
            dry "would run: sudo pacman -S --needed --noconfirm ${to_install[*]}"
        else
            step "Installing via pacman: ${to_install[*]}"
            sudo pacman -S --needed --noconfirm "${to_install[@]}"
            INSTALLED_PKGS+=("${to_install[@]}")
        fi
    fi

    # quickshell from AUR
    if command -v quickshell &>/dev/null; then
        ok "quickshell"
    elif [[ "$DRY_RUN" == 1 ]]; then
        dry "would run: yay -S --needed --noconfirm quickshell-git"
    else
        step "Installing quickshell-git from AUR"
        yay -S --needed --noconfirm quickshell-git
        ok "quickshell"
        INSTALLED_PKGS+=(quickshell-git)
    fi
}

# ── virtual spotify sink (pipewire) ───────────────────────────────────────────
setup_sink() {
    step "Creating virtual Spotify sink"
    if write_if_changed "$PW_CONF_DIR/yoru-spotify-sink.conf" <<'EOF'
# Yoru — virtual sink for isolated Spotify audio capture + loopback to speakers
context.objects = [
  { factory = adapter
    args = {
      factory.name     = support.null-audio-sink
      node.name        = spotify_sink
      node.description = "Yoru Spotify Sink"
      media.class      = Audio/Sink
      audio.position   = [FL FR]
    }
  }
]

context.modules = [
  { name = libpipewire-module-loopback
    args = {
      capture.props = {
        node.name           = "capture.yoru_spotify_loopback"
        audio.position      = [FL FR]
        node.target         = "spotify_sink"
        stream.capture.sink = true
      }
      playback.props = {
        node.name        = "playback.yoru_spotify_loopback"
        node.passive     = true
        audio.position   = [FL FR]
      }
    }
  }
]
EOF
    then
        AUDIO_CHANGED=1
        CHANGES+=("PipeWire sink config")
        if [[ "$DRY_RUN" == 1 ]]; then dry "would write $PW_CONF_DIR/yoru-spotify-sink.conf"
        else ok "PipeWire config written → $PW_CONF_DIR/yoru-spotify-sink.conf"; fi
    else
        ok "PipeWire config already up to date"
    fi
}

# ── wireplumber rule: auto-route spotify → virtual sink ───────────────────────
setup_routing() {
    step "Setting up Spotify auto-routing (WirePlumber)"
    if write_if_changed "$WP_CONF_DIR/51-yoru-spotify-routing.conf" <<'EOF'
# Yoru — route any Spotify stream to the virtual spotify_sink
wireplumber.settings = {}

monitor.bluez.rules = []

wireplumber.components = []

wireplumber.profiles = {
  main = {}
}

# Intercept node creation and set target for Spotify streams
stream.rules = [
  {
    matches = [
      { application.name = "Spotify" }
      { application.name = "spotify" }
      { application.process.binary = "spotify" }
    ]
    actions = {
      modify-props = {
        target.object = "spotify_sink"
      }
    }
  }
]
EOF
    then
        AUDIO_CHANGED=1
        CHANGES+=("WirePlumber routing rule")
        if [[ "$DRY_RUN" == 1 ]]; then dry "would write $WP_CONF_DIR/51-yoru-spotify-routing.conf"
        else ok "WirePlumber routing rule written → $WP_CONF_DIR/51-yoru-spotify-routing.conf"; fi
    else
        ok "WirePlumber routing rule already up to date"
    fi
}

# ── restart pipewire stack ────────────────────────────────────────────────────
restart_audio() {
    step "Restarting PipeWire / WirePlumber"
    systemctl --user restart pipewire pipewire-pulse wireplumber 2>/dev/null || {
        warn "Could not restart via systemctl. You may need to log out and back in."
        return
    }
    sleep 2

    if pactl list sinks short 2>/dev/null | grep -q "spotify_sink"; then
        ok "spotify_sink is active"
    else
        warn "Sink not visible yet — it should appear after re-login if it's not here."
    fi
}

# ── cava config ───────────────────────────────────────────────────────────────
# Copies one CAVA config when its content changed; an existing different file
# is backed up once to <dst>.bak.
install_cava_file() {
    local src="$1" dst="$2" label="$3"
    if [[ -f "$dst" ]] && cmp -s "$src" "$dst"; then
        ok "$label already up to date"
        return
    fi
    CAVA_CHANGED=1
    CHANGES+=("$label")
    if [[ "$DRY_RUN" == 1 ]]; then
        dry "would copy $src → $dst"
        return
    fi
    mkdir -p "$(dirname "$dst")"
    if [[ -f "$dst" && ! -e "$dst.bak" ]]; then
        cp "$dst" "$dst.bak"
        warn "Existing $label differed — backed up to $dst.bak"
    fi
    cp "$src" "$dst"
    ok "$label → $dst"
}

setup_cava() {
    step "Installing CAVA configs"
    install_cava_file "$YORU_DIR/.config/cava/cava.conf" "$CAVA_CONF" "CAVA config"
    # The dictation waveform reads this; @SOURCE@ is replaced with the default
    # microphone at runtime (modules/speech/state/SpeechState.qml).
    install_cava_file "$YORU_DIR/.config/cava/mic.conf" "$CAVA_MIC_CONF" "CAVA microphone config"
}

# ── symlink shell ─────────────────────────────────────────────────────────────
setup_shell() {
    step "Linking Yoru to Quickshell config dir"
    if [[ -L "$QS_DIR" && "$(readlink -f "$QS_DIR")" == "$YORU_DIR" ]]; then
        ok "Already linked $YORU_DIR → $QS_DIR"
        return
    fi
    if [[ -L "$QS_DIR" ]]; then
        warn "$QS_DIR points to $(readlink "$QS_DIR") — relinking to $YORU_DIR"
    elif [[ -e "$QS_DIR" ]]; then
        warn "$QS_DIR exists and is not a symlink — it will be replaced"
    fi
    CHANGES+=("shell symlink")
    if [[ "$DRY_RUN" == 1 ]]; then
        dry "would link $YORU_DIR → $QS_DIR"
        return
    fi
    mkdir -p "$(dirname "$QS_DIR")"
    if [[ -e "$QS_DIR" || -L "$QS_DIR" ]]; then
        rm -rf "$QS_DIR"
    fi
    ln -s "$YORU_DIR" "$QS_DIR"
    ok "Linked $YORU_DIR → $QS_DIR"
}

# ── yoru settings ─────────────────────────────────────────────────────────────
setup_settings() {
    step "Preparing Yoru settings storage"

    if [[ ! -f "$YORU_SETTINGS_FILE" ]]; then
        if [[ "$DRY_RUN" == 1 ]]; then
            dry "would create $YORU_SETTINGS_FILE"
            return
        fi
        mkdir -p "$YORU_CONF_DIR"
        cat > "$YORU_SETTINGS_FILE" <<'EOF'
{
    "layout": {
        "dock": {
            "pinnedApps": []
        }
    }
}
EOF
        CHANGES+=("settings.json created")
        ok "Created settings file → $YORU_SETTINGS_FILE"
    else
        ok "Settings file already exists → $YORU_SETTINGS_FILE"
    fi
}

# ── hyprland hints (shared with update.sh) ───────────────────────────────────
print_hypr_bind_hint() {
    echo -e "    bind = \$mainMod, comma, exec, qs -p ~/.config/quickshell/yoru ipc call settings toggle\n"
}
print_hypr_rule_hint() {
    echo -e "    windowrule {\n        name = float-yoru-settings\n        match:title = ^Yoru Settings\$\n        float = true\n        center = true\n    }\n"
}

# ── run ───────────────────────────────────────────────────────────────────────
main() {
    echo -e "\n${GREEN}Yoru installer${NC}"
    echo "────────────────────────────────────────"

    check_arch
    install_deps
    setup_sink
    setup_routing
    restart_audio
    setup_cava
    setup_shell
    setup_settings

    echo -e "\n${GREEN}────────────────────────────────────────${NC}"
    echo -e "${GREEN}  Done!${NC}  Start Yoru with:\n"
    echo -e "    quickshell -p \"$QS_DIR\"\n"
    echo -e "  Or set it as your Hyprland shell in hyprland.conf:\n"
    echo -e "    exec-once = quickshell -p \"$QS_DIR\"\n"
    echo -e "  NOTE: Open Spotify, then check Sound settings (pavucontrol)"
    echo -e "  and make sure its output is set to 'Yoru Spotify Sink'."
    echo -e "  WirePlumber should do this automatically on next Spotify launch.\n"
    echo -e "  Dock pins are persisted in: $YORU_SETTINGS_FILE\n"
    echo -e "  Optional: open Yoru Settings with a shortcut. Add to hyprland.conf:\n"
    print_hypr_bind_hint
    print_hypr_rule_hint
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi
