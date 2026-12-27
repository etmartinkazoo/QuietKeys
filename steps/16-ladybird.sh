#!/usr/bin/env bash
# Give Ladybird the extensions in firefox/policies.json and the settings in
# ladybird/settings.json.
source "$(dirname "$0")/../lib/common.sh"
need flatpak jq

app=org.ladybird.Ladybird
flatpak info --system "$app" &>/dev/null || die "Ladybird is not installed: run ./setup.sh flatpaks"

# Its sandbox shows it only the file you open, not the pictures next to it.
flatpak override --user --filesystem="$ROOT/docs:ro" "$app"

# Ladybird overwrites its settings while it runs.
if grep -qxF "$app" <<<"$(flatpak ps --columns=application)"; then
    later "close Ladybird, then run ./setup.sh ladybird"
    exit
fi

# Ladybird can only install extensions by hand, and does not update them, so
# download the latest and load them from the launcher. Keep the paths: the
# extensions' data belongs to them.
extensions="$HOME/.var/app/$app/extensions"
mkdir -p "$extensions"
flags=""
while read -r id; do
    addon="$(curl -fsSL --globoff "https://addons.mozilla.org/api/v5/addons/addon/$id/")"
    read -r slug url sha256 < <(jq -r '[.slug, .current_version.file.url, (.current_version.file.hash | ltrimstr("sha256:"))] | join(" ")' <<<"$addon")
    fetch "$url" "$sha256" "$CACHE/$slug.xpi"
    install -m 644 "$CACHE/$slug.xpi" "$extensions/$slug.xpi"
    flags+=" --load-extension $extensions/$slug.xpi"
done < <(jq -r '.policies.ExtensionSettings | to_entries[] | select(.value.install_url) | .key' "$ROOT/firefox/policies.json")

launcher="$HOME/.local/share/applications/$app.desktop"
mkdir -p "$(dirname "$launcher")"
sed "/^Exec=/s| $app| $app$flags|" "/var/lib/flatpak/exports/share/applications/$app.desktop" >"$launcher"

profile="$HOME/.var/app/$app/config/Ladybird/Profiles/default"
settings="$profile/Settings.json"
bookmarks="$profile/Bookmarks.json"
mkdir -p "$profile"
[[ -s "$settings" ]] || echo '{}' >"$settings"
merged="$(jq -s '.[0] * .[1]' "$settings" "$ROOT/ladybird/settings.json")"
echo "$merged" >"$settings"

# Drop the default bookmarks, unless you added your own.
if [[ ! -s "$bookmarks" ]] || jq -e '[.items[].title] - ["Ladybird", "Ladybird GitHub", "Ladybird Discord"] == []' "$bookmarks" >/dev/null; then
    echo '{"version":2,"items":[]}' >"$bookmarks"
fi
info "extensions and settings are up to date"
