#!/usr/bin/env bash
# Log in to each account from steps/01-accounts.sh, and tie it to its directory.
source "$(dirname "$0")/../lib/common.sh"
source "$ROOT/lib/cloudflare.sh"
if ((${#CF_ACCOUNTS[@]} == 0)); then
    info "no accounts: see ./setup.sh accounts"
    exit
fi
command -v cf >/dev/null || die "cf is not installed: run ./setup.sh dev"

cf_login() { cf auth create "$1" && cf_logged_in "$1"; }

for account in "${CF_ACCOUNTS[@]}"; do
    name="${account%%:*}" dir="${account#*:}"
    [[ -z "$dir" ]] || mkdir -p "$dir"
    cf_logged_in "$name" || sign_in "Cloudflare ($name)" cloudflare cf_login "$name" || continue
    [[ -z "$dir" ]] || cf_bound "$name" "$dir" || cf auth activate "$name" "$dir"
    info "$name: ${dir:-logged in}"
done
