#!/usr/bin/env bash
# Update the system and install packages/pacman.txt.
source "$(dirname "$0")/../lib/common.sh"

mapfile -t pkgs < <(read_list pacman)
sudo pacman -Syu --needed "${pkgs[@]}"

# Weekly, drop all but the last three versions of each cached package.
systemctl is-enabled --quiet paccache.timer || sudo systemctl enable --now paccache.timer
