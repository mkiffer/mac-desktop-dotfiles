#!/opt/homebrew/bin/bash
# Updates the space items and the front-app label (sketchybarrc's "updater" item).
# sketchybar runs it on an event and names the event in $SENDER:
#   front_app_switched   the app name arrives in $INFO: one sketchybar call
#   anything else        one yabai query for the spaces, one sketchybar call to set
#                        all nine
#
# A burst of events (an app opening four windows) starts several copies at once.
# The first takes the lock; the others mark it dirty and exit, and the holder runs
# once more if one did. So a burst costs at most two queries, and the last event's
# state is always drawn.

. "${BASH_SOURCE[0]%/*}/../../lib/desk-lib.sh"
SB=/opt/homebrew/bin/sketchybar
Y=/opt/homebrew/bin/yabai

update_front_app() {
    local app=$1 window
    if [ -z "$app" ]; then
        window=$("$DESK_TIMEOUT" 2 "$Y" -m query --windows --window 2>/dev/null)
        [[ $window =~ \"app\":\"([^\"]*)\" ]] && app=${BASH_REMATCH[1]}
    fi
    "$DESK_TIMEOUT" 2 "$SB" --set front_app label="$app"
}

# yabai's JSON is read with bash regexes rather than jq, to save a process on every
# event. This relies on yabai writing `"key":value` with no space after the colon,
# and on a space object holding no nested object and no "}" inside a string, so the
# text between two braces is one space. True of yabai 7.1; a space label containing
# "}" would break it.
update_spaces() {
    local json space index focused has_windows args=() seen=()
    json=$("$DESK_TIMEOUT" 2 "$Y" -m query --spaces 2>/dev/null) || return
    json=${json//$'\n'/}
    while [[ $json =~ \{([^}]*)\} ]]; do
        space=${BASH_REMATCH[1]}
        json=${json#*"${BASH_REMATCH[0]}"}
        [[ $space =~ \"index\":([0-9]+) ]] || continue
        index=${BASH_REMATCH[1]}
        [ "$index" -le 9 ] || continue
        [[ $space =~ \"has-focus\":true ]] && focused=on || focused=off
        [[ $space =~ \"windows\":\[[0-9] ]] && has_windows=on || has_windows=off
        seen[index]=1
        args+=(--set "space.$index" drawing=on background.drawing=$focused label.drawing=$has_windows)
    done
    [ "${#seen[@]}" -gt 0 ] || return
    for index in 1 2 3 4 5 6 7 8 9; do
        [ -n "${seen[index]:-}" ] || args+=(--set "space.$index" drawing=off)
    done
    "$DESK_TIMEOUT" 2 "$SB" "${args[@]}"
}

case "${SENDER:-}" in
    front_app_switched) update_front_app "${INFO:-}"; exit 0 ;;
esac

lock="$DESK_LOCKS_DIR/sketchybar-spaces"
dirty="$lock.dirty"
if ! desk_lock "$lock" 10; then
    : > "$dirty"
    exit 0
fi
for pass in 1 2; do
    rm -f "$dirty"
    update_spaces
    [ -e "$dirty" ] || break
done

# At start (sketchybar's "forced" update), after sleep and after a display change,
# nothing has said which app is in front yet.
case "${SENDER:-}" in
    forced | system_woke | display_change) update_front_app "" ;;
esac
