#!/usr/bin/env bash
# Install the apps in packages/flatpaks.txt, then update.
source "$(dirname "$0")/../lib/common.sh"
need flatpak

installed() { flatpak info --system "$1" &>/dev/null; }

grep -qxF flathub <<<"$(flatpak remotes --system --columns=name)" ||
    sudo flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo

# Refs and bundles register their own remote, which needs sudo.
flathub=()
while read -r app url sha256; do
    if [[ -z "$url" ]]; then
        flathub+=("$app")
    elif [[ -z "$sha256" ]]; then
        installed "$app" || sudo flatpak install --system --assumeyes --from "$url" </dev/null
    elif ! installed "$app" || ! is_installed "bundles/$app" "$sha256"; then
        fetch "$url" "$sha256" "$CACHE/$app.flatpak"
        begin_install "bundles/$app"
        sudo flatpak install --system --assumeyes --or-update --bundle "$CACHE/$app.flatpak" </dev/null
        finish_install "bundles/$app" "$sha256"
    fi
done < <(read_list flatpaks)

flatpak install --system --assumeyes --or-update flathub "${flathub[@]}"
flatpak update --system --assumeyes

# A session started before Flatpak was installed does not look in its folders.
if [[ "${XDG_DATA_DIRS:-}" != */flatpak/exports/share* ]]; then
    later "log out and back in, for the Flatpak apps to show up in Plasma"
fi
