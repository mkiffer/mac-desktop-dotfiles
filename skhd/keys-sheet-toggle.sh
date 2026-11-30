#!/opt/homebrew/bin/bash
# Ctrl-Opt-/ (skhdrc): open the keys sheet, or close the one that is open
# (decision 13). The sheet is three files:
#   keys-sheet-toggle.sh   this: the toggle, the lock, the time limits
#   keys-sheet-rows.sh     what is on it, read from skhdrc, yabairc and macOS
#   keys-sheet-panel.js    the window, drawn through osascript's Cocoa bridge
# A press returns at once; the panel outlives it.

. "${BASH_SOURCE[0]%/*}/../lib/desk-lib.sh"
DIR="${BASH_SOURCE[0]%/*}"
STATE="$DESK_CACHE/keys-sheet"

/bin/mkdir -p "$STATE" || exit 1

# A held chord auto-repeats; only one press at a time may open or close the panel.
desk_lock "$DESK_LOCKS_DIR/keys-sheet" 10 || exit 0

# Close: the pid file holds gtimeout's pid, which passes its TERM on to osascript.
# Its name is checked first, because a stale pid may now belong to anything.
if [ -r "$STATE/pid" ] && pid=$(<"$STATE/pid") && [[ "$pid" =~ ^[0-9]+$ ]] \
   && [[ "$(/bin/ps -p "$pid" -o comm= 2>/dev/null)" == *timeout ]]; then
    /bin/kill "$pid" 2>/dev/null
    /bin/rm -f "$STATE/pid"
    exit 0
fi

# Open: write the rows and the palette to files, so nothing is quoted twice on the
# way into JavaScript.
"$DESK_TIMEOUT" 5 "$DIR/keys-sheet-rows.sh" > "$STATE/rows" 2>/dev/null || exit 1
for name in "${!CT_@}"; do printf '%s=%s\n' "$name" "${!name}"; done > "$STATE/palette"

# 130s is a backstop past the panel's own 120s limit.
"$DESK_TIMEOUT" 130 /usr/bin/osascript -l JavaScript "$DIR/keys-sheet-panel.js" \
    "$STATE/rows" "$STATE/palette" >/dev/null 2>&1 < /dev/null &
printf '%s' "$!" > "$STATE/pid"
disown
exit 0
