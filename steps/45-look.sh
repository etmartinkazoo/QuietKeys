#!/usr/bin/env bash
# The OpenMono Nerd font, which Ghostty uses, and Papirus icons.
source "$(dirname "$0")/../lib/common.sh"

FONT_VERSION=1.002
FONT_SHA256=77ecbe3fa29248543b679f8a9dbb16707074343dfe06fb42bd233fb5d11549ea
ICONS=Papirus-Dark # or Papirus, Papirus-Light

fonts="$HOME/.local/share/fonts/OpenMonoNerd"
if [[ ! -d "$fonts" ]] || ! is_installed look/font "$FONT_SHA256"; then
    zip="$CACHE/OpenMonoNerd-$FONT_VERSION.zip"
    fetch "https://github.com/anomalyco/openmono/releases/download/v$FONT_VERSION/OpenMonoNerd-$FONT_VERSION.zip" \
        "$FONT_SHA256" "$zip"
    begin_install look/font
    rm -rf "$fonts"
    mkdir -p "$fonts"
    unzip -q -j "$zip" '*.ttf' '*/OFL.txt' -d "$fonts"
    fc-cache "$(dirname "$fonts")"
    finish_install look/font "$FONT_SHA256"
fi

info "font: OpenMono Nerd $FONT_VERSION"

[[ -d "/usr/share/icons/$ICONS" ]] || die "$ICONS is not installed: run ./setup.sh packages"
/usr/lib/plasma-changeicons "$ICONS"
[[ "$(kreadconfig6 --file kdeglobals --group Icons --key Theme)" == "$ICONS" ]] ||
    die "Plasma did not switch to $ICONS"
info "icons: $ICONS"
