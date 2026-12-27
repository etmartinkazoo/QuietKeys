#!/usr/bin/env bash
# Apply firefox/policies.json to every profile. Check it at about:policies.
source "$(dirname "$0")/../lib/common.sh"
need firefox jq

source="$ROOT/firefox/policies.json"
target=/etc/firefox/policies/policies.json
jq empty "$source" || die "firefox/policies.json is not valid JSON"

if cmp -s "$source" "$target"; then
    info "policies are up to date"
    exit
fi
sudo install -Dm644 "$source" "$target"
info "policies applied"
if pgrep -x firefox >/dev/null; then
    later "restart Firefox, for its new policies"
fi
