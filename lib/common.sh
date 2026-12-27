# Shared by setup.sh and every step.
# shellcheck shell=bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/quietkeys"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/quietkeys"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/quietkeys"
BACKUP="$STATE/backup/$(date +%Y%m%d-%H%M%S)"
export ROOT CONFIG CACHE STATE

log()  { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
info() { printf '    %s\n' "$*"; }
warn() { printf '\033[1;33m    warning: %s\033[0m\n' "$*" >&2; }
die()  { printf '\033[1;31merror: %s\033[0m\n' "$*" >&2; exit 1; }

# later MESSAGE: something left for the user. setup.sh lists these at the end.
later() {
    if [[ -n "${QUIETKEYS_LATER:-}" ]]; then echo "$*" >>"$QUIETKEYS_LATER"; else warn "$*"; fi
}

need() {
    local cmd
    for cmd; do
        command -v "$cmd" >/dev/null || die "$cmd is not installed: run ./setup.sh packages"
    done
}

# read_list NAME: packages/NAME.txt without comments or blank lines.
read_list() { sed -E 's/(^|[[:space:]]+)#.*//; /^[[:space:]]*$/d' "$ROOT/packages/$1.txt"; }

# set_aside FILE: move ~/FILE to the backup folder.
set_aside() {
    mkdir -p "$BACKUP/$(dirname "$1")"
    mv "$HOME/$1" "$BACKUP/$1"
    info "moved ~/$1 to $BACKUP"
}

# sign_in NAME STEP COMMAND...: the browser approves whichever account it is
# signed in to, so wait for the user to pick the right one.
sign_in() {
    local name="$1" step="$2" answer
    shift 2
    if [[ -t 0 ]]; then
        read -rp "    Sign in to $name in your browser, then press Enter (s skips): " answer
        if [[ "$answer" != [sS]* ]] && "$@"; then return; fi
    fi
    later "log in to $name: ./setup.sh $step"
    return 1
}

# install_script FILE URL: run an installer unless FILE exists.
install_script() { [[ -e "$1" ]] || curl -fsSL "$2" | sh; }

# fetch URL SHA256 DEST: download once, and refuse anything but the pinned file.
fetch() {
    mkdir -p "$(dirname "$3")"
    if ! echo "$2  $3" | sha256sum --check --status 2>/dev/null; then
        curl -fsSL --output "$3" "$1"
        echo "$2  $3" | sha256sum --check --status || die "checksum mismatch: $1"
    fi
}

# Records what is installed, by checksum. Call begin_install before changing
# anything, so an interrupted install starts over.
is_installed()   { [[ "$(cat "$STATE/$1" 2>/dev/null)" == "$2" ]]; }
begin_install()  { rm -f "$STATE/$1"; }
finish_install() { mkdir -p "$(dirname "$STATE/$1")"; echo "$2" >"$STATE/$1"; }

kconf() { kwriteconfig6 --notify --file "$1" --group "$2" --key "$3" "$4"; }

[[ ! -e /run/.containerenv || -n "${QUIETKEYS_TEST:-}" ]] || die "run this on the host, not inside a container"
((EUID != 0)) || die "run this as your own user, not root"
command -v pacman >/dev/null || die "pacman not found: is this CachyOS?"
