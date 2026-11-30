#!/opt/homebrew/bin/bash
# Meh-h / Meh-l (skhdrc): warp the focused window west or east, and at the edge of
# its space carry it to the space beside (decision 8).
#
#   warp-or-space.sh west|east
#
#   a window that way        warp, as before
#   a space that way         move the window there and follow (send-to-space.sh)
#   east of the last space   create a space, then the same
#   west of the first        nothing; new spaces are only made at the end
#
# A window already alone in the last space makes no new one: holding the key would
# otherwise make a space per repeat. Native full-screen spaces are skipped, because
# yabai cannot move a window into one.
#
# Spaces are counted on this window's display only. With the Sidecar iPad attached,
# its space sits between the monitor's in yabai's index order, and "next" must not
# carry a window onto the other screen.

Y=/opt/homebrew/bin/yabai
JQ=/usr/bin/jq
direction="$1"
case "$direction" in west|east) ;; *) exit 2 ;; esac

"$Y" -m window --warp "$direction" 2>/dev/null && exit 0

window=$("$Y" -m query --windows --window 2>/dev/null) || exit 1
current=$("$JQ" -r '.space // empty' <<<"$window")
display=$("$JQ" -r '.display // empty' <<<"$window")
[ -n "$current" ] && [ -n "$display" ] || exit 1

spaces=$("$Y" -m query --spaces --display "$display" 2>/dev/null) || exit 1

# The nearest space that way which can take a window, or nothing.
if [ "$direction" = east ]; then
    target=$("$JQ" -r --argjson c "$current" \
        '[.[] | select(.index > $c and (."is-native-fullscreen" | not)) | .index] | min // empty' <<<"$spaces")
else
    target=$("$JQ" -r --argjson c "$current" \
        '[.[] | select(.index < $c and (."is-native-fullscreen" | not)) | .index] | max // empty' <<<"$spaces")
fi

if [ -z "$target" ]; then
    [ "$direction" = east ] || exit 0
    windows_here=$("$JQ" -r --argjson c "$current" '.[] | select(.index == $c) | (.windows | length)' <<<"$spaces")
    [ "$windows_here" = 1 ] && exit 0
    # Find the new space by id, diffing the list before and after. Its index is not
    # predictable: with the iPad attached it takes the index the iPad's space had.
    ids_before=$("$JQ" -c '[.[].id]' <<<"$spaces")
    "$Y" -m space --create "$display" 2>/dev/null || exit 1
    target=$("$Y" -m query --spaces --display "$display" 2>/dev/null \
        | "$JQ" -r --argjson b "$ids_before" '[.[] | select(.id as $i | $b | index($i) | not) | .index] | first // empty')
    [ -n "$target" ] || exit 1
fi

exec "${BASH_SOURCE[0]%/*}/send-to-space.sh" "$target"
