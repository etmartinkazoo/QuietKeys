#!/usr/bin/env bash
# Your git name and email, kept in ~/.gitconfig outside this repo, and a GitHub
# login that git shares.
source "$(dirname "$0")/../lib/common.sh"
need git gh

for key in name email; do
    [[ -z "$(git config --file "$HOME/.gitconfig" "user.$key")" ]] || continue
    if [[ ! -t 0 ]]; then
        later "set your git $key: ./setup.sh git"
        continue
    fi
    pattern='[^[:space:]]'
    [[ "$key" == name ]] || pattern='^[^[:space:]@]+@[^[:space:]@]+$'
    value=""
    until [[ "$value" =~ $pattern ]]; do read -rp "    Git $key: " value; done
    git config --file "$HOME/.gitconfig" "user.$key" "$value"
done

gh auth status --active --hostname github.com &>/dev/null ||
    sign_in GitHub git gh auth login --hostname github.com --git-protocol https --web || exit 0
info "GitHub: logged in as $(gh api user --jq .login 2>/dev/null || echo unknown)"
