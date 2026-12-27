# Runs before ~/.config/fish/config.fish, which stays CachyOS's own.
fish_add_path --global ~/.local/bin

if command -q nvim
    set -gx EDITOR nvim
    set -gx DIFFPROG 'nvim -d'
end

status is-interactive; or exit

command -q nvim; and alias vim=nvim

command -q mise; and mise activate fish | source

set -g fish_key_bindings fish_vi_key_bindings
set -g fish_cursor_default block
set -g fish_cursor_insert line
# vi mode drops this one; keep it.
bind -M insert ctrl-a beginning-of-line

command -q fzf; and fzf --fish | source

command -q zoxide; and zoxide init fish | source

# Not in git's config, so git works without delta.
command -q delta; and set -gx GIT_PAGER delta
