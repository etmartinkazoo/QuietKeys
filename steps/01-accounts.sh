#!/usr/bin/env bash
# Find out which Claude and Cloudflare accounts you have, and ask only when there
# are none on this computer yet. The answers stay in ~/.config/quietkeys, outside
# this repo: edit them there.
source "$(dirname "$0")/../lib/common.sh"
source "$ROOT/lib/cloudflare.sh"

# Accounts already set up, in the format of the file they go in.
found_claude-accounts() {
    local config
    for config in "$HOME"/.claude-*/.claude.json; do
        [[ ! -e "$config" ]] || basename "$(dirname "$config")" | sed 's/^\.claude-//'
    done
}
# One that is not tied to a folder is listed without one, and left alone.
found_cloudflare-accounts() {
    cf auth list 2>/dev/null | jq -r '.[] | .name + ":" + (.boundDirectories[0] // "")' 2>/dev/null || true
}

yes() {
    local answer
    read -rp "    $1 [y/N] " answer
    [[ "$answer" == [yY]* ]]
}

# ask_names EXAMPLE: sets $names from a comma-separated answer.
ask_names() {
    local answer name
    while true; do
        read -rp "    What are their names? Comma separated, such as $1: " answer
        read -ra names <<<"${answer//,/ }"
        ((${#names[@]})) || continue
        for name in "${names[@]}"; do
            [[ "$name" =~ ^[A-Za-z0-9][A-Za-z0-9_-]*$ ]] && continue
            warn "'$name': use only letters, numbers, - and _"
            continue 2
        done
        return
    done
}

mkdir -p "$CONFIG"
for file in claude-accounts cloudflare-accounts; do
    if [[ -e "$CONFIG/$file" ]]; then
        info "$file: $(paste -sd ' ' "$CONFIG/$file" | grep . || echo none)"
        continue
    fi
    found="$("found_$file")"
    if [[ -n "$found" ]]; then
        echo "${found//":$HOME/"/":~/"}" >"$CONFIG/$file"
        info "$file, already set up: $(paste -sd ' ' "$CONFIG/$file")"
        continue
    fi
    if [[ ! -t 0 ]]; then
        later "answer the account questions: ./setup.sh accounts"
        continue
    fi

    lines=()
    if [[ "$file" == claude-accounts ]]; then
        if yes "Do you have more than one Claude account?"; then
            ask_names "work, personal"
            lines=("${names[@]}")
            info "open them with: ${names[*]/#/claude-}"
        fi
    elif yes "Do you use Cloudflare's command line tool, cf?"; then
        ask_names "work, personal"
        for name in "${names[@]}"; do
            read -rp "    Project folder for $name [~/Projects/$name]: " dir
            dir="${dir:-~/Projects/$name}"
            [[ "$dir" == [/~]* ]] || dir=\~/"$dir"
            lines+=("$name:${dir/#"$HOME"\//\~/}")
        done
    fi
    printf '%s\n' "${lines[@]}" | sed '/^$/d' >"$CONFIG/$file"
done
