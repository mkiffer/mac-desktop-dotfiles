#!/opt/homebrew/bin/bash
# Ctrl-Opt-h / Ctrl-Opt-l (skhdrc): focus the window west or east, and with none that
# way, go to the space beside (decision 16).
#
#   focus-or-space.sh west|east
#
# The space step presses macOS's own "Move left/right a space" shortcut rather than
# calling `yabai -m space --focus`, which returns 0 and does nothing on macOS 27.2.1
# with yabai 7.1.25. The shortcut is Cmd-fn-arrow here, read from
# com.apple.symbolichotkeys (79 is left, 81 is right). Preflight section 3 holds
# SPACE_KEY_FLAGS below to what that plist says, because if the two disagree the key
# does nothing and says nothing.
#
# The key is posted as a CGEvent through osascript's Cocoa bridge. System Events'
# `key code ... using command down` cannot do it: it sends no fn flag, and without fn
# the shortcut does not fire (docs/notes.md).
#
# The lock exits rather than queues, so a held key drops the repeats that arrive
# while one switch is still being posted.

. "${BASH_SOURCE[0]%/*}/../lib/desk-lib.sh"
Y=/opt/homebrew/bin/yabai

SPACE_KEY_FLAGS=9437184   # 0x900000: command (0x100000) | secondary fn (0x800000)

case "$1" in
    west) key=123 ;;   # left arrow
    east) key=124 ;;   # right arrow
    *) exit 2 ;;
esac

"$DESK_TIMEOUT" 3 "$Y" -m window --focus "$1" 2>/dev/null && exit 0

desk_lock "$DESK_LOCKS_DIR/focus-or-space" || exit 0

"$DESK_TIMEOUT" 5 /usr/bin/osascript -l JavaScript \
    -e 'ObjC.import("CoreGraphics")' \
    -e 'function run(argv) {
            [true, false].forEach(function (down) {
                var e = $.CGEventCreateKeyboardEvent($(), Number(argv[0]), down);
                $.CGEventSetFlags(e, Number(argv[1]));
                $.CGEventPost($.kCGHIDEventTap, e);
            });
        }' \
    "$key" "$SPACE_KEY_FLAGS" >/dev/null
