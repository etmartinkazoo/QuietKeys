#!/usr/bin/env bash
# Try what works without a desktop on a clean CachyOS, in a throwaway container:
#   podman run --rm -v "$PWD:/repo:ro" docker.io/cachyos/cachyos bash /repo/tests/clean-system.sh
set -euo pipefail

[[ -e /run/.containerenv || -e /.dockerenv ]] || { echo "run this in a container, see the top of this file" >&2; exit 1; }
ok()   { echo "ok: $*"; }
fail() { echo "FAILED: $*" >&2; exit 1; }
as_user() { runuser -u tester -- env HOME=/home/tester "$@"; }

export QUIETKEYS_TEST=1

useradd --create-home tester
cp -R /repo /home/tester/dotfiles
chown -R tester: /home/tester/dotfiles
cd /home/tester/dotfiles
# shellcheck disable=SC2016 # expanded by the inner bash
list() { as_user bash -c 'source lib/common.sh; read_list "$1"' _ "$1"; }

pacman -Syu --noconfirm --needed curl fish git jq neovim stow >/dev/null
mapfile -t pkgs < <(list pacman)
pacman -Sp "${pkgs[@]}" >/dev/null || fail "packages/pacman.txt has packages that cannot be installed"
ok "all ${#pkgs[@]} pacman packages are available"

while read -r app url _; do
    curl -fsSL --retry 3 --range 0-0 --output /dev/null "${url:-https://flathub.org/api/v2/appstream/$app}" || fail "$app is not available"
done < <(list flatpaks)
ok "all Flatpak apps are available"

while read -r app url _; do
    curl -fsSL --retry 3 --range 0-0 --output /dev/null "$url" || fail "$app is not available"
done < <(list appimages)
ok "all AppImages are available"

echo "mine" >/home/tester/.inputrc
as_user ./setup.sh dotfiles
as_user ./setup.sh dotfiles
[[ /home/tester/.inputrc -ef dotfiles/readline/.inputrc ]] || fail ".inputrc is not linked"
grep -qxF mine /home/tester/.local/state/quietkeys/backup/*/.inputrc || fail "the existing .inputrc was not kept"
ok "dotfiles link, twice, and replaced files are kept"

errors="$(as_user fish --interactive --command 'exit' 2>&1)" || fail "fish does not start: $errors"
[[ -z "$errors" ]] || fail "fish starts with errors: $errors"
as_user git config --get init.defaultBranch >/dev/null || fail "git does not read its config"
echo '# note' >/tmp/a.txt
syntax="$(as_user nvim --clean --headless --cmd 'set rtp^=/home/tester/.config/nvim' /tmp/a.txt \
    +'lua io.write(vim.fn.synIDattr(vim.fn.synID(1, 1, 1), "name"))' +qa 2>&1)"
[[ "$syntax" == textComment ]] || fail "text files are not highlighted: $syntax"
ok "fish, git and Neovim read their config"

if as_user ./setup.sh dotfiels &>/dev/null; then fail "a mistyped step was accepted"; fi
ok "a mistyped step is refused"
