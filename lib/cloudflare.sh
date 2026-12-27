# Cloudflare accounts, as NAME:DIR lines from steps/01-accounts.sh. DIR is empty
# for one that is not tied to a folder.
# shellcheck shell=bash
# shellcheck disable=SC2034
CF_ACCOUNTS=()
[[ ! -e "$CONFIG/cloudflare-accounts" ]] || mapfile -t CF_ACCOUNTS < <(sed "s|:~/|:$HOME/|" "$CONFIG/cloudflare-accounts")

# cf runs on mise's Node.
PATH="$HOME/.local/bin:$("$HOME/.local/bin/mise" -C "$HOME" where node 2>/dev/null || true)/bin:$PATH"

# whoami exits with 0 when logged out too, so read its answer instead.
cf_logged_in() { cf auth whoami --profile "$1" 2>/dev/null | jq -e '.authenticated' &>/dev/null; }
# cf_bound NAME DIR: does cf use this profile inside DIR?
cf_bound() {
    [[ -d "$2" ]] && (cd "$2" && cf auth whoami 2>/dev/null) |
        jq -e --arg name "$1" '.profile.name == $name' &>/dev/null
}
