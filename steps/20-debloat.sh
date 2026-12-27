#!/usr/bin/env bash
# Remove the packages in packages/pacman-remove.txt.
source "$(dirname "$0")/../lib/common.sh"

remove=()
while read -r pkg; do
    pacman -Qq "$pkg" &>/dev/null || continue
    if [[ "$pkg" == @(kwi|konsole) ]] && ! pacman -Qq ghostty &>/dev/null; then
        warn "keeping $pkg: Ghostty is not installed yet"
        continue
    fi
    remove+=("$pkg")
done < <(read_list pacman-remove)

if ((${#remove[@]})); then
    sudo pacman -Rs "${remove[@]}"
else
    info "nothing to remove"
fi

# pacman leaves zsh's files in $HOME.
if ! pacman -Qq zsh &>/dev/null; then
    rm -f "$HOME"/.zcompdump*
    if [[ -e "$HOME/.zshrc" || -L "$HOME/.zshrc" ]]; then set_aside .zshrc; fi
fi
