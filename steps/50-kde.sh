#!/usr/bin/env bash
# Plasma's keyboard, windows, default apps, shortcuts and taskbar. Run from your
# Plasma session.
source "$(dirname "$0")/../lib/common.sh"
busctl --user status org.kde.KWin &>/dev/null || die "KWin is not running: use your Plasma session"

# Keep the first, untouched copy of what we are about to change.
mkdir -p "$STATE/kde-original"
for file in kglobalshortcutsrc kwinrc kxkbrc; do
    [[ ! -f "$HOME/.config/$file" ]] || cp --update=none "$HOME/.config/$file" "$STATE/kde-original/"
done

# Swap Ctrl and Caps Lock.
if [[ -z "$(kreadconfig6 --file kxkbrc --group Layout --key LayoutList)" ]]; then
    layout="$(localectl status | sed -n 's/.*X11 Layout: *//p')"
    kconf kxkbrc Layout LayoutList "${layout:-us}"
    kconf kxkbrc Layout Use true
fi
kconf kxkbrc Layout ResetOldOptions true
kconf kxkbrc Layout Options ctrl:swapcaps
dbus-send --session --type=signal /Layouts org.kde.keyboard.reloadConfig

# Default terminal and browser, and Neovim for text files.
kconf kdeglobals General TerminalApplication ghostty
kconf kdeglobals General TerminalService com.mitchellh.ghostty.desktop
kconf kdeglobals General BrowserApplication org.ladybird.Ladybird.desktop
# xdg-mime needs qtpaths, which Qt 6 keeps out of PATH.
PATH="/usr/lib/qt6/bin:$PATH" xdg-mime default org.ladybird.Ladybird.desktop \
    x-scheme-handler/http x-scheme-handler/https text/html application/xhtml+xml
PATH="/usr/lib/qt6/bin:$PATH" xdg-mime default org.neovim.nvim.desktop \
    text/plain text/markdown text/x-cmake application/json application/x-yaml

# No bouncing launch icon, no desktop slide, and only a close button.
kconf klaunchrc FeedbackStyle BusyCursor false
kconf kwinrc Plugins slideEnabled false
kconf kwinrc org.kde.kdecoration2 ButtonsOnLeft ""
kconf kwinrc org.kde.kdecoration2 ButtonsOnRight X
busctl --user call org.kde.KWin /Effects org.kde.kwin.Effects unloadEffect s slide
busctl --user call org.kde.KWin /KWin org.kde.KWin reconfigure

kbuildsycoca6 &>/dev/null || later "log out and back in, for new launchers to show up (kbuildsycoca6 failed)"
"$ROOT/kde/shortcuts.sh"

desktops=(org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager)
count="$(busctl --user get-property "${desktops[@]}" count | cut -d' ' -f2)"
for ((n = count; n < 5; n++)); do
    busctl --user call "${desktops[@]}" createDesktop us "$n" "Desktop $((n + 1))"
done

plasma_script() {
    busctl --user call org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell evaluateScript s "$1" >/dev/null
}
# Plasma shows an edited start menu icon only after dropping its cached icons and
# showing another one.
dbus-send --session --type=signal /KIconLoader org.kde.KIconLoader.iconChanged int32:0
plasma_script "$(sed 's/"quietkeys"/"start-here-kde"/' "$ROOT/kde/panel.js")"
sleep 1
plasma_script "$(cat "$ROOT/kde/panel.js")"
