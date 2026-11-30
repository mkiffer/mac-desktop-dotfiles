#!/opt/homebrew/bin/bash
# Ctrl-Opt-M (skhdrc): focus the btop window, or open btop in a new iTerm2 window.
#
# The window is found by title. iTerm2 titles it after its job, and yabai reports
# "btop"; while the window is being resized iTerm appends the size ("btop — 168✕75"),
# so the match is on the prefix. Quitting btop (q) closes the window.
#
# Default profile, so the font matches; the colours are btop's own theme
# (btop/themes, selected in ~/.config/btop/btop.conf). One window per press, as in
# plain-window.sh.

. "${BASH_SOURCE[0]%/*}/../lib/desk-lib.sh"
Y=/opt/homebrew/bin/yabai

desk_lock "$DESK_LOCKS_DIR/btop-window" || exit 0
desk_ensure_iterm || exit 1

id=$("$DESK_TIMEOUT" 3 "$Y" -m query --windows 2>/dev/null \
    | "$DESK_TIMEOUT" 3 /usr/bin/jq -r '[.[] | select(.app == "iTerm2" and (.title | startswith("btop")))][0].id // empty' 2>/dev/null)

case "$id" in
    ''|*[!0-9]*) ;;
    *) "$DESK_TIMEOUT" 3 "$Y" -m window --focus "$id" 2>/dev/null && exit 0 ;;
esac

"$DESK_TIMEOUT" 10 /usr/bin/osascript \
    -e 'tell application "iTerm2"' \
    -e 'create window with default profile command "/opt/homebrew/bin/btop"' \
    -e 'activate' \
    -e 'end tell' >/dev/null
