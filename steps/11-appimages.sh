#!/usr/bin/env bash
# Install the AppImages in packages/appimages.txt, each with a launcher and icon.
source "$(dirname "$0")/../lib/common.sh"
pacman -Qq fuse2 &>/dev/null || die "fuse2 is not installed: run ./setup.sh packages"

bin="$HOME/.local/bin"
launchers="$HOME/.local/share/applications"
icons="$HOME/.local/share/icons/hicolor/256x256/apps"
mkdir -p "$bin" "$launchers" "$icons"

while read -r name url sha256; do
    app="$bin/$name.AppImage"
    if [[ -e "$app" && -e "$launchers/$name.desktop" ]]; then
        info "$name is installed"
        continue
    fi
    fetch "$url" "$sha256" "$CACHE/$name.AppImage"
    [[ -e "$app" ]] || install -m 755 "$CACHE/$name.AppImage" "$app"

    files="$(mktemp -d)"
    (cd "$files" && "$app" --appimage-extract >/dev/null)
    cp "$files/squashfs-root/usr/share/icons/hicolor/256x256/apps/$name.png" "$icons/"
    # Their launchers turn off Chromium's sandbox, which works fine here.
    sed "s|^Exec=AppRun|Exec=\"$app\"|; s| --no-sandbox||" "$files/squashfs-root/$name.desktop" >"$launchers/$name.desktop"
    rm -rf "$files"
    rm "$CACHE/$name.AppImage"
    info "installed $name"
done < <(read_list appimages)
