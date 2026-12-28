# QuietKeys

![QuietKeys](docs/img/banner.webp)

**Quiet**, because the desktop stays out of the way: few apps, little animation, no nagging websites.\
**Keys**, because you get around from the home row: H, J, K and L work in windows, terminal and editor.

My CachyOS KDE setup: apps and tools from pacman, Flathub for what the repos
lack, languages from mise, fish as the shell, dotfiles linked with stow.

This is one person's setup, shared as an example. Take the parts you like rather
than running all of it: it is built around my laptop, accounts and habits.

![Two tiled terminals: Neovim with the shortcuts, and the list of steps](docs/img/tiled.webp)

There are more screenshots on the [documentation site](https://etmartinkazoo.github.io/QuietKeys/).
Its source is `docs/index.html`; browsers from Flatpak cannot load its pictures from disk, except Ladybird after the
`ladybird` step.

## Before you copy it

Read a step before you run it, and run them one at a time. These ones can
surprise you:

| Step | Watch out for |
|---|---|
| `debloat` | Removes 32-bit graphics (Steam, Wine), kernel headers (NVIDIA and other DKMS drivers), `iwd`, tools for LVM, XFS and other filesystems, and the Chinese, Japanese and Korean fonts |
| `network` | Replaces your firewall rules, blocks incoming connections (such as SSH) except over Tailscale, and stops finding printers on the local network |
| `kde` | Swaps Ctrl and Caps Lock, and replaces many of Plasma's shortcuts |
| `git` | Makes GitHub logins go through `gh` |
| `dev`, `dictation` | Run the installers of mise, herdr and Hex straight from their websites |

`dotfiles` also adds `claude-*-yolo` commands, which let Claude Code act without
asking. Remove them from `claude.fish` if you do not want that.

A good place to start is `packages/pacman.txt`, `dotfiles/` and
`kde/shortcuts.conf`.

## Tested

| Where | What |
|---|---|
| Framework Laptop 13 Pro (Intel Core Ultra Series 3), CachyOS, Plasma 6.8 | Daily use |
| A blank Plasma profile, by hand | The `dotfiles`, `look` and `kde` steps |
| A clean CachyOS container, on every push and every week | Every package and Flatpak is still available; the `dotfiles` step works and keeps the files it replaces; fish, git and Neovim start with it |

Not tested: a full run on a fresh install, other hardware, and AMD or NVIDIA
graphics. Run the container test yourself with:

```sh
podman run --rm -v "$PWD:/repo:ro" docker.io/cachyos/cachyos bash /repo/tests/clean-system.sh
```

## Use

Run as your own user, from a Plasma session:

```sh
./setup.sh               # every step, in order
./setup.sh dotfiles kde  # just these
./setup.sh --list
```

| Step | Does | Edit |
|---|---|---|
| `accounts` | Finds your Claude and Cloudflare accounts, or asks once if there are none yet | `~/.config/quietkeys/` |
| `packages` | Updates the system, installs apps and tools, trims pacman's cache weekly | `packages/pacman.txt` |
| `flatpaks` | Installs and updates apps that pacman does not have | `packages/flatpaks.txt` |
| `appimages` | Installs Grok Bot, which updates itself | `packages/appimages.txt` |
| `firefox` | Private, minimal Firefox without accounts or Sync, with uBlock Origin and Bitwarden pinned | `firefox/policies.json` |
| `ladybird` | The same for Ladybird, as far as it goes: uBlock Origin and Bitwarden (loaded by its launcher), DuckDuckGo, ad and tracker blocking, no notifications or crash reports | `ladybird/settings.json`, `firefox/policies.json` |
| `debloat` | Removes unwanted packages, and zsh's leftovers in `$HOME` | `packages/pacman-remove.txt` |
| `network` | Tailscale, and a firewall that lets nothing else in | `steps/25-network.sh` |
| `apparmor` | Turns on AppArmor with its standard profiles, after a restart | `steps/30-apparmor.sh` |
| `dotfiles` | Links `dotfiles/*` into `$HOME` | `dotfiles/` |
| `git` | Asks for your git name and email, and logs in to GitHub, where missing | `dotfiles/git/.config/git/config` |
| `dev` | Installs mise with the latest Node, Go and Ruby, language servers, `cf`, Claude Code and herdr | `dotfiles/mise/.config/mise/config.toml` |
| `cloudflare` | Logs in to each account and ties it to its project directory, where missing | `~/.config/quietkeys/cloudflare-accounts` |
| `dictation` | Installs Hex and its speech model, indicator at the bottom | `steps/44-dictation.sh` |
| `look` | OpenMono Nerd font for Ghostty, Papirus icons | `steps/45-look.sh` |
| `kde` | Desktops, taskbar, start menu icon, Ctrl/Caps swap, default terminal and browser (Ladybird), no bouncing launch icon or desktop slide, titlebars with only a close button, shortcuts | `kde/shortcuts.conf`, `kde/panel.js` |
| `backup` | Daily encrypted backup of `$HOME` with restic; asks where to | `dotfiles/backup/.config/restic/exclude.txt` |

`./setup.sh doctor` reports what needs attention and changes nothing.

`./setup.sh tpm` unlocks the encrypted disk with the TPM, with or without a PIN. It
only runs when named, and the passphrase keeps working. Without Secure Boot,
choose the PIN: otherwise anyone who has the laptop can get the disk unlocked.

Steps can be re-run, and pacman asks before it changes anything. Replaced
dotfiles and the original KDE configs are kept in `~/.local/state/quietkeys/`.

Your git name and email are in `~/.gitconfig`, outside the repo.

## Keys

Super is Meta. Ctrl and Caps Lock are swapped, so Ctrl is on the home row.

| Keys | Action |
|---|---|
| `Super+Return` | Terminal (Ghostty, plain fish) |
| `Super+Shift+Return` | Browser (Ladybird) |
| `Super+Shift+E` | Email |
| `Super+Shift+F` | Files |
| `Super+Space` | KRunner |
| `Super+D` | Start dictating; again to stop and paste the text |
| `Super+W` | Close window |
| `Super+K` / `Super+J` | Maximize / minimize (`Alt+Tab` brings it back) |
| `Super+H` / `Super+L` | Snap left / right |
| `Super+Shift+K` / `Super+Shift+J` | Snap top / bottom |
| `Super+Shift+H` / `Super+Shift+L` | Move window to previous / next screen |
| `Super+Alt+HJKL` | Focus the window in that direction |
| `Super+1..5` | Go to desktop |
| `Super+Shift+1..5` | Send window to desktop |
| `Super+Ctrl+H` / `Super+Ctrl+L` | Previous / next desktop |
| `Super+O` | Overview |
| `Super+Esc` | Lock |
| `Ctrl+HJKL` | Move between herdr panes and nvim splits |

herdr's prefix is `Ctrl+Space`: then `|` or `-` splits, `r` resizes with `hjkl`,
`c` opens a tab, `1..9` switches tab, `[` enters copy mode, `q` detaches and `?`
lists everything. Closing a window leaves its programs running.

Check shortcut edits for clashes without applying them:

```sh
kde/shortcuts.sh --check
```

For herdr, open Dev Terminal from KRunner (`Super+Space`), or run `dev-term` in
Ghostty.

Konsole is removed. That takes Dolphin's built-in terminal panel along. Text
files open in Neovim.

## Dictation

Speech is transcribed on this machine by [Hex](https://github.com/anomalyco/hex).
Plasma asks twice, once each: to allow Hex's own shortcuts, and at the first
paste to let it type. In the first dialog, do not assign `Super+D`: the `kde`
step binds it. Hex pastes with `Ctrl+Shift+V`, so it works in terminals. If
`Super+D` does nothing, check `hex status` and rerun `./setup.sh kde`.

## Network

Only devices on your tailnet can connect to this computer; what it connects to
itself is not limited. Finding printers, casting devices and `.local` names on
the local network is off.

## Backups

```sh
quietkeys-backup                                   # back up now
quietkeys-backup snapshots                         # list backups
quietkeys-backup restore latest --target /tmp/restore   # try a restore
```

The location and password are in `~/.config/restic`, outside this repo. Keep the
password in Bitwarden too. Container volumes are not included: dump databases.

## Languages

mise installs Node, Go and Ruby. `mise upgrade` moves them to the latest
versions, and `mise use node@22` in a project pins one there.

## Shell

`dotfiles/fish` adds two files to `~/.config/fish/conf.d/`: vi keys, fzf, zoxide,
delta, mise and `$EDITOR` in `quietkeys.fish`, and the Claude account commands in `claude.fish`.
CachyOS's own `config.fish` is left alone.

## Neovim

One file, `dotfiles/nvim/.config/nvim/init.lua`, with plugins
installed by Neovim's own `vim.pack` on first start. Leader is `Space`.

| Keys | Action |
|---|---|
| `Space e` | File tree (`l` opens, `h` closes a folder, `a` adds, `r` renames, `d` deletes, `g?` lists all) |
| `Space Space` | Find files |
| `Space /` | Search in files |
| `Space f` + `b r w d h k .` | Buffers, recent, word under cursor, diagnostics, help, keymaps, resume |
| `Ctrl+J` / `Ctrl+K` | Next / previous result |
| `Space w` / `Space q` | Save / quit |
| `Space \|` / `Space -` | Split right / below |

In code (Ruby, Go, JavaScript, TypeScript and React):

| Keys | Action |
|---|---|
| `gd` / `gr` | Definition / references |
| `K` | Documentation |
| `Space r` / `Space a` | Rename / code action |
| `Space f s` | Symbols in this file |
| `]d` / `[d` | Next / previous problem |
| `Ctrl+J` / `Ctrl+K`, `Enter` | Choose and accept a suggestion |

Go files get their imports fixed and are formatted on save. ruby-lsp needs a
`Gemfile.lock`, so run `bundle install` in a new project first.

`:packupdate` shows plugin updates; `:write` accepts them. The exact versions are
in `nvim-pack-lock.json`, which is part of this repo.

## Undo

There is no undo for everything. Files that were replaced are in
`~/.local/state/quietkeys/backup/`, and the original Plasma settings are in
`~/.local/state/quietkeys/kde-original/`: copy those to `~/.config` and log in again.

```sh
sudo pacman -S konsole   # bring back a package
stow --dir="$PWD/dotfiles" --target="$HOME" --no-folding -D fish   # unlink one
```

## License

[MIT](LICENSE)
