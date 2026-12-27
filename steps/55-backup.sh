#!/usr/bin/env bash
# Daily encrypted backup of $HOME with restic. The location and password stay in
# ~/.config/restic, outside this repo.
source "$(dirname "$0")/../lib/common.sh"
need restic

backup="$HOME/.local/bin/quietkeys-backup"
[[ -x "$backup" ]] || die "quietkeys-backup is not linked: run ./setup.sh dotfiles"

umask 077
config="$HOME/.config/restic"
mkdir -p "$config"
chmod 700 "$config"
if ! grep -qs '^RESTIC_REPOSITORY=' "$config/env"; then
    repository=""
    if [[ -t 0 ]]; then
        info "Where should backups go? Not this disk. For example:"
        info "  /run/media/$USER/DRIVE/restic      an external drive"
        info "  sftp:user@host:/path/restic        a machine on your tailnet"
        info "  s3:https://ENDPOINT/BUCKET         cloud storage; put its keys in"
        info "                                     $config/env first"
        read -rp "    Location (empty to skip): " repository
    fi
    if [[ -z "$repository" ]]; then
        later "run ./setup.sh backup in a terminal, to choose where backups go"
        exit
    fi
    printf 'RESTIC_REPOSITORY=%q\n' "$repository" >>"$config/env"
fi
if [[ ! -s "$config/password" ]]; then
    openssl rand -base64 24 >"$config/password"
    later "save the backup password from $config/password in Bitwarden: without it, backups are useless"
fi

# restic exits with 10 when there is no repository yet.
code=0
"$backup" cat config &>/dev/null || code=$?
case "$code" in
    0) ;;
    10) "$backup" init ;;
    *) die "cannot open the backup location; see: quietkeys-backup cat config" ;;
esac

systemctl --user daemon-reload
systemctl --user enable --quiet --now quietkeys-backup.timer
info "backing up every day; run one now with: quietkeys-backup"
