#!/opt/homebrew/bin/bash
# Ctrl-Opt-N (skhdrc): send the focused window to space N and follow it (decision 7).
#
#   send-to-space.sh N
#
# Follows two ways: `space --focus` first, and if yabai refuses, focusing the moved
# window by id, which makes macOS switch to its space. A failure to follow was
# reported once and never reproduced, so every press is logged (last 50 kept) to
# $DESK_CACHE/send-to-space.log. Read that log before guessing at a cause.

. "${BASH_SOURCE[0]%/*}/../lib/desk-lib.sh"
Y=/opt/homebrew/bin/yabai
JQ=/usr/bin/jq
LOG="$DESK_CACHE/send-to-space.log"
target="$1"
[[ "$target" =~ ^[0-9]+$ ]] || exit 2

focused_space() { "$Y" -m query --spaces --space 2>/dev/null | "$JQ" -r .index; }

before=$(focused_space)
id=$("$Y" -m query --windows --window 2>/dev/null | "$JQ" -r '.id // empty')
[ -n "$id" ] || { echo "send-to-space: no focused window" >&2; exit 1; }

if ! err=$("$Y" -m window "$id" --space "$target" 2>&1); then
    how="move failed: $err"
elif err=$("$Y" -m space --focus "$target" 2>&1); then
    how="space focus"
elif "$Y" -m window --focus "$id" 2>/dev/null; then
    how="window focus (space focus said: $err)"
else
    how="no follow (space focus said: $err)"
fi

# Nothing in macOS or yabai announces that a window changed space, so tell the bar.
/opt/homebrew/bin/sketchybar --trigger windows_changed

/bin/mkdir -p "${LOG%/*}"
printf '%s window %s: space %s -> %s, after %s, %s\n' \
    "$(/bin/date '+%F %T')" "$id" "$before" "$target" "$(focused_space)" "$how" >> "$LOG"
/usr/bin/tail -n 50 "$LOG" > "$LOG.tmp" && /bin/mv "$LOG.tmp" "$LOG"
