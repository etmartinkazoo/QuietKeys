#!/usr/bin/env bash
# Symlink dotfiles/* into $HOME with stow.
source "$(dirname "$0")/../lib/common.sh"
need stow

cd "$ROOT/dotfiles"
packages=(*)

# Stow refuses to replace real files, so move any that are in the way.
for pkg in "${packages[@]}"; do
    while IFS= read -r -d '' file; do
        target="$HOME/$file"
        [[ -e "$target" && ! -L "$target" && ! "$target" -ef "$pkg/$file" ]] || continue
        set_aside "$file"
    done < <(find "$pkg" -type f -printf '%P\0')
done

# --no-folding: link files, not directories, so apps cannot write into this repo.
stow --target="$HOME" --no-folding --restow "${packages[@]}"
info "linked: ${packages[*]}"
