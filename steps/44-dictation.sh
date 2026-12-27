#!/usr/bin/env bash
# Hex: local voice dictation. Super+D is set in kde/shortcuts.conf.
source "$(dirname "$0")/../lib/common.sh"

hex="$HOME/.local/bin/hex"
install_script "$hex" https://anoma.ly/hex/install-linux.sh

# Terminals need Ctrl+Shift+V to paste. Hex's own shortcut stays off Super+D,
# or the kde step could not bind that.
"$hex" settings apply - <<'JSON'
{
  "indicator_position": "bottom",
  "paste_with_shift": true,
  "dictation_hotkey": "control+option+space",
  "release_microphone_while_idle": true,
  "labs.keep_microphone_open": false
}
JSON

model_ready() { [[ "$("$hex" model status)" == installed[[:space:]]verified* ]]; }
model_ready || "$hex" model install
model_ready || die "the Hex speech model is not ready: see hex model status"

"$hex" start
"$hex" status >/dev/null || die "Hex is not running: see hex logs"
info "Hex is running, with its speech model ready"
