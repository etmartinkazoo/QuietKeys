#!/usr/bin/env bash
# CachyOS KDE setup. Run as your own user; it asks for sudo when needed.
#
#   ./setup.sh              run every step, in order
#   ./setup.sh look kde     run only the named steps
#   ./setup.sh --list       show the steps

# tpm and doctor only run when named.
STEPS=(accounts packages flatpaks appimages firefox ladybird debloat network apparmor dotfiles git dev cloudflare dictation look kde backup)

case "${1:-}" in
    -h | --help) sed -n '2,6s/^# \{0,1\}//p' "$0"; exit ;;
    -l | --list) printf '%s\n' "${STEPS[@]}"; exit ;;
esac
source "$(dirname "$(readlink -f "$0")")/lib/common.sh"

# Resolve every name first, so a typo stops us before anything runs.
(($# == 0)) || STEPS=("$@")
files=()
for step in "${STEPS[@]}"; do
    file=("$ROOT"/steps/[0-9][0-9]-"$step".sh)
    [[ -f "${file[0]}" ]] || die "unknown step '$step' (try --list)"
    files+=("${file[0]}")
done

QUIETKEYS_LATER="$(mktemp)"
export QUIETKEYS_LATER
show_later() {
    if [[ -s "$QUIETKEYS_LATER" ]]; then
        log "Still to do"
        while IFS= read -r line; do info "- $line"; done <"$QUIETKEYS_LATER"
    fi
    rm -f "$QUIETKEYS_LATER"
}
trap show_later EXIT

for file in "${files[@]}"; do
    log "$(basename "$file" .sh)"
    bash "$file"
done
log "Finished"
