#!/usr/bin/env bash
# MikasaUI installer: deploy the Hyprland + Quickshell desktop setup.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOME_DIR="${HOME:?HOME is not set}"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME_DIR/.config}"
BIN_DIR="$HOME_DIR/.local/bin"
STATE_DIR="${XDG_STATE_HOME:-$HOME_DIR/.local/state}/mikasa-ui"
BACKUP_DIR="$STATE_DIR/backup-$(date +%Y%m%d-%H%M%S)"

DRY_RUN=0
SKIP_DEPS=0
BACKUP_COUNT=0

usage() {
    cat <<'EOF'
Usage: ./install.sh [options]

Copy the MikasaUI configuration into your home directory. Existing files that
would be replaced are backed up first under:
  ~/.local/state/mikasa-ui/backup-<timestamp>/

Options:
  -n, --dry-run   Show what would be changed without writing anything
      --skip-deps Skip the dependency check
  -h, --help      Show this help

Environment:
  XDG_CONFIG_HOME, XDG_STATE_HOME and HOME are respected.
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        -n|--dry-run) DRY_RUN=1 ;;
        --skip-deps) SKIP_DEPS=1 ;;
        -h|--help) usage; exit 0 ;;
        *)
            echo "Unknown option: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
    shift
done

log() { printf '%s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }

check_dependencies() {
    local missing=() optional_missing=() missing_fonts=()
    local cmd

    need() {
        if ! command -v "$1" >/dev/null 2>&1; then
            missing+=("$1")
        fi
    }

    need hyprctl
    need foot
    need fuzzel
    need python3
    need jq
    need xdg-user-dir
    need notify-send
    need grim
    need slurp
    need swappy
    need wl-copy
    need wl-paste
    need cliphist
    need wpctl
    need pactl
    need nmcli
    need bluetoothctl
    need powerprofilesctl
    need brightnessctl
    need hyprpicker
    need gpu-screen-recorder
    need vmstat
    need free
    need awk

    if ! command -v quickshell >/dev/null 2>&1 &&
       [ ! -x "$HOME_DIR/.local/opt/quickshell/bin/quickshell" ]; then
        missing+=("quickshell")
    fi
    if ! command -v kew >/dev/null 2>&1 &&
       [ ! -x "$HOME_DIR/.local/opt/kew/bin/kew" ]; then
        missing+=("kew")
    fi

    for cmd in ydotool ydotoold gnome-keyring-daemon trash-empty mpris-proxy gsettings cal fastfetch; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            optional_missing+=("$cmd")
        fi
    done

    if command -v fc-list >/dev/null 2>&1; then
        local families
        families="$(fc-list : family 2>/dev/null || true)"
        for font in "Rubik" "Material Symbols Rounded" "JetBrains"; do
            if ! printf '%s\n' "$families" | grep -qi "$font"; then
                missing_fonts+=("$font")
            fi
        done
    fi

    if [ "${#missing[@]}" -gt 0 ]; then
        warn "missing required commands: ${missing[*]}"
        log "  Arch Linux / CachyOS: sudo pacman -S --needed hyprland quickshell foot fuzzel kew \\"
        log "    grim slurp swappy wl-clipboard cliphist libnotify wireplumber libpulse \\"
        log "    networkmanager bluez-utils power-profiles-daemon brightnessctl hyprpicker \\"
        log "    gpu-screen-recorder python jq procps-ng xdg-user-dirs util-linux"
        log "  Other distributions: install the packages providing the commands above."
        if [ "$SKIP_DEPS" -eq 0 ]; then
            log "Install the missing packages, or re-run with --skip-deps to continue anyway."
            exit 1
        fi
    fi

    if [ "${#optional_missing[@]}" -gt 0 ]; then
        warn "optional commands not found (some shortcuts will be skipped): ${optional_missing[*]}"
    fi
    if [ "${#missing_fonts[@]}" -gt 0 ]; then
        warn "fonts not found: ${missing_fonts[*]} (Arch: ttf-rubik-vf ttf-material-symbols-variable ttf-jetbrains-mono-nerd)"
        # The JetBrains check matches both "JetBrains Mono" and "JetBrainsMono Nerd Font".
    fi
}

backup_path() {
    local target="$1"
    [ -e "$target" ] || [ -L "$target" ] || return 0

    local rel="${target#"$HOME_DIR"/}"
    local dest="$BACKUP_DIR/$rel"
    BACKUP_COUNT=$((BACKUP_COUNT + 1))

    if [ "$DRY_RUN" -eq 1 ]; then
        log "[dry-run] backup ${target/#$HOME_DIR/~} -> ${dest/#$HOME_DIR/~}"
        return 0
    fi

    mkdir -p "$(dirname "$dest")"
    cp -a "$target" "$dest"
    rm -rf "$target"
}

install_dir() {
    local src="$1" dest="$2"
    backup_path "$dest"
    if [ "$DRY_RUN" -eq 1 ]; then
        log "[dry-run] copy $src -> ${dest/#$HOME_DIR/~}"
        return 0
    fi
    mkdir -p "$(dirname "$dest")"
    cp -a "$src" "$dest"
    log "installed ${dest/#$HOME_DIR/~}/"
}

install_file() {
    local src="$1" dest="$2" mode="${3:-644}"
    backup_path "$dest"
    if [ "$DRY_RUN" -eq 1 ]; then
        log "[dry-run] copy $src -> ${dest/#$HOME_DIR/~}"
        return 0
    fi
    mkdir -p "$(dirname "$dest")"
    cp "$src" "$dest"
    chmod "$mode" "$dest"
    log "installed ${dest/#$HOME_DIR/~}"
}

if [ "$SKIP_DEPS" -eq 0 ]; then
    check_dependencies
fi

log "MikasaUI installer"
log "  repository: $REPO_DIR"
log "  config:     ${CONFIG_DIR/#$HOME_DIR/~}"
log "  scripts:    ${BIN_DIR/#$HOME_DIR/~}"
[ "$DRY_RUN" -eq 1 ] && log "  mode:       dry-run"

# Hyprland: keep existing user overrides across upgrades.
preserve_dir=""
if [ "$DRY_RUN" -eq 0 ]; then
    preserve_dir="$(mktemp -d)"
    for file in user-vars.lua user-config.lua; do
        if [ -f "$CONFIG_DIR/hypr/$file" ]; then
            cp -a "$CONFIG_DIR/hypr/$file" "$preserve_dir/$file"
        fi
    done
fi

install_dir "$REPO_DIR/config/hypr" "$CONFIG_DIR/hypr"

if [ "$DRY_RUN" -eq 0 ]; then
    for file in user-vars.lua user-config.lua; do
        if [ -f "$preserve_dir/$file" ]; then
            cp -a "$preserve_dir/$file" "$CONFIG_DIR/hypr/$file"
            log "preserved ~/.config/hypr/$file"
        fi
    done
    rm -rf "$preserve_dir"
fi

# Quickshell shell, terminal, launcher and music player configs.
install_dir "$REPO_DIR/config/quickshell/ref" "$CONFIG_DIR/quickshell/ref"
install_dir "$REPO_DIR/config/foot" "$CONFIG_DIR/foot"
install_dir "$REPO_DIR/config/fuzzel" "$CONFIG_DIR/fuzzel"
install_file "$REPO_DIR/config/fish/functions/fish_greeting.fish" "$CONFIG_DIR/fish/functions/fish_greeting.fish" 644

install_file "$REPO_DIR/config/kew/kewrc" "$CONFIG_DIR/kew/kewrc" 644
install_file "$REPO_DIR/config/kew/layouts/current.layout" "$CONFIG_DIR/kew/layouts/current.layout" 644
install_file "$REPO_DIR/config/kew/layouts/alt.layout" "$CONFIG_DIR/kew/layouts/alt.layout" 644
install_file "$REPO_DIR/config/kew/themes/kuura.theme" "$CONFIG_DIR/kew/themes/kuura.theme" 644

# Helper scripts.
for script in "$REPO_DIR"/scripts/*; do
    install_file "$script" "$BIN_DIR/$(basename "$script")" 755
done

if [ "$DRY_RUN" -eq 1 ]; then
    log "Dry run complete. No files were written."
    exit 0
fi

if [ "$BACKUP_COUNT" -gt 0 ]; then
    log "Backup of $BACKUP_COUNT replaced path(s): ${BACKUP_DIR/#$HOME_DIR/~}"
fi

case ":$PATH:" in
    *":$BIN_DIR:"*) ;;
    *) log "Note: $BIN_DIR is not in your current PATH. The Hyprland config adds it automatically." ;;
esac

pictures="$(xdg-user-dir PICTURES 2>/dev/null || printf '%s' "$HOME_DIR/Pictures")"
videos="$(xdg-user-dir VIDEOS 2>/dev/null || printf '%s' "$HOME_DIR/Videos")"

cat <<EOF

Next steps:
  1. Build and install the pinned per-window titlebar plugin:
       ~/.local/bin/install-hyprbars
  2. Log out and log back in to Hyprland to start the new configuration.
     To reload in the current session instead:
       hyprctl reload && ~/.local/bin/qs-ref-restart
  3. Try Super+Space (launcher), Super+N (sidebar), Super+K (kew player),
     Print (screenshot) and Ctrl+Alt+R (screen recording).
  4. Screenshots are saved to $pictures
     Recordings are saved to $videos
  5. kew reads its theme from ~/.local/state/kew/kewstaterc if that file
     already exists. If your player does not use the Kuura colours, run
     'kew theme kuura' and pick the TrueColor theme in kew.
  6. Wallpaper and demo cover art live in ~/.config/quickshell/ref/assets/.
EOF
