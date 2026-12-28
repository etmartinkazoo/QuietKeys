#!/usr/bin/env bash
# Report what needs attention. Changes nothing. Only runs when named:
#   ./setup.sh doctor
source "$(dirname "$0")/../lib/common.sh"
source "$ROOT/lib/cloudflare.sh"

# check NAME PROBLEMS: fine when PROBLEMS is empty.
check() {
    if [[ -z "$2" ]]; then
        info "ok: $1"
    else
        warn "$1"
        while IFS= read -r line; do info "    $line"; done <<<"$2"
    fi
}

# expect NAME PROBLEM COMMAND...: fine when COMMAND works.
expect() {
    local name="$1" problem="$2"
    shift 2
    if "$@" &>/dev/null; then problem=""; fi
    check "$name" "$problem"
}

check "system services" "$(systemctl --failed --plain --no-legend | cut -d' ' -f1)"
check "user services" "$(systemctl --user --failed --plain --no-legend | cut -d' ' -f1)"

expect "kernel" "the running kernel was replaced: restart" test -d "/usr/lib/modules/$(uname -r)"

check "disk space" "$(df --output=pcent,target / /boot | awk 'NR > 1 && $1 + 0 >= 85 {print $2 " is " $1 " full"}')"

check "new default configs to compare, not copy over yours (pacdiff)" "$(find /etc -name '*.pacnew' 2>/dev/null || true)"

out=""
systemctl is-active --quiet ufw || out="ufw is not running"
# "in_tailscale0" is how ufw stores: allow in on tailscale0
rules="$(grep -hs '^### tuple' /etc/ufw/user.rules /etc/ufw/user6.rules | grep -v 'in_tailscale0' || true)"
[[ -z "$rules" ]] || out+="${out:+$'\n'}open outside Tailscale: run ./setup.sh network"
check "firewall" "$out"

expect "AppArmor" "off: run ./setup.sh apparmor, then restart" grep -qw apparmor /sys/kernel/security/lsm

expect "Tailscale" "not connected: run ./setup.sh network" tailscale status
expect "GitHub" "not logged in: run ./setup.sh git" gh auth status --active --hostname github.com

out=""
for account in "${CF_ACCOUNTS[@]}"; do
    name="${account%%:*}" dir="${account#*:}"
    if ! cf_logged_in "$name" || { [[ -n "$dir" ]] && ! cf_bound "$name" "$dir"; }; then
        out+="${out:+$'\n'}$name is not connected${dir:+ to $dir}: run ./setup.sh cloudflare"
    fi
done
check "Cloudflare" "$out"

out=""
if [[ ! -e "$STATE/last-backup" ]]; then
    out="none yet: run ./setup.sh backup, then quietkeys-backup"
elif [[ -n "$(find "$STATE/last-backup" -mtime +2)" ]]; then
    out="the last one was on $(date -r "$STATE/last-backup" +%F)"
fi
check "backup" "$out"

check "dotfile links" "$(cd "$ROOT/dotfiles" && for pkg in *; do
    find "$pkg" -type f -printf '%P\n' | while IFS= read -r file; do
        [[ "$HOME/$file" -ef "$pkg/$file" ]] || echo "$HOME/$file"
    done
done)"

out="$(git -C "$ROOT" status --short 2>&1 || true)"
if ! git -C "$ROOT" rev-parse '@{upstream}' &>/dev/null; then
    out+="${out:+$'\n'}not on GitHub yet"
elif [[ -n "$(git -C "$ROOT" log --oneline '@{upstream}..')" ]]; then
    out+="${out:+$'\n'}commits to push"
fi
check "this repo" "$out"

# fwupdmgr exits with 2 when there is nothing to update.
code=0
timeout 60 fwupdmgr get-updates --no-unreported-check &>/dev/null || code=$?
case "$code" in
    0) out="updates available: fwupdmgr update" ;;
    2) out="" ;;
    *) out="could not check: fwupdmgr get-updates" ;;
esac
check "firmware" "$out"
