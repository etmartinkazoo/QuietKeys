#!/usr/bin/env bash
# Languages through mise, and tools that do not come from packages/pacman.txt.
source "$(dirname "$0")/../lib/common.sh"

bin="$HOME/.local/bin"
[[ "$HOME/.config/mise/config.toml" -ef "$ROOT/dotfiles/mise/.config/mise/config.toml" ]] ||
    die "mise's config is not linked: run ./setup.sh dotfiles"

cd "$HOME"
MISE_INSTALL_HELP=0 install_script "$bin/mise" https://mise.run
"$bin/mise" install --yes

# Node ships an older npm, which then asks to be updated on every install.
"$bin/mise" exec -- npm install --global npm@latest

# TypeScript 7 dropped the tsserver that typescript-language-server drives.
# In ~/.local, so they survive a Node upgrade.
# npm blocks install scripts unless allowed: workerd, which cf needs, has one.
"$bin/mise" exec -- npm install --global --prefix "$HOME/.local" --allow-scripts=workerd \
    typescript-language-server typescript@6 cf

# An existing install in ~/.local updates itself, and would hide pacman's.
[[ -e "$bin/claude" ]] || sudo pacman -S --needed claude-code
install_script "$bin/herdr" https://herdr.dev/install.sh
