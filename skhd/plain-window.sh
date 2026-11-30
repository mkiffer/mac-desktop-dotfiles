#!/opt/homebrew/bin/bash
# Ctrl-Opt-Return (skhdrc): a new iTerm2 window running a plain login shell, from any
# app (decision 14).
#
# Always plain: the profile's command (the cockpit, in the claude-cockpit repo) is
# replaced for this one window, so Cmd-N and the Dock still give the cockpit. It uses
# the default profile, so the colours and font match.
#
# A held chord auto-repeats and a new iTerm window takes a moment, so the lock exits
# rather than waits: one window per press.

. "${BASH_SOURCE[0]%/*}/../lib/desk-lib.sh"

desk_lock "$DESK_LOCKS_DIR/plain-window" || exit 0
desk_ensure_iterm || exit 1

"$DESK_TIMEOUT" 10 /usr/bin/osascript \
    -e 'tell application "iTerm2"' \
    -e 'create window with default profile command "/bin/zsh -l"' \
    -e 'activate' \
    -e 'end tell' >/dev/null
