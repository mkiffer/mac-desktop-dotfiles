#!/opt/homebrew/bin/bash
# The CPU item (sketchybarrc), on the bar's 30-second timer. $1 is the core count,
# looked up once by sketchybarrc.
#
# One ps and no sampling: macOS's %cpu is already a decaying average over about a
# minute, the right grain for a 30s reading, where `top -l 2` would hold a process
# open for a second each time. The sum is a share of one core, hence the divide.

. "${BASH_SOURCE[0]%/*}/../../lib/desk-lib.sh"

cores=${1:-1}
percent=$("$DESK_TIMEOUT" 2 /bin/ps -A -o %cpu= | awk -v n="$cores" '{s += $1} END {printf "%d", s / n + 0.5}')
[ -n "$percent" ] || exit 0
[ "$percent" -gt 100 ] && percent=100

if   [ "$percent" -ge 80 ]; then colour=$CT_RED
elif [ "$percent" -ge 50 ]; then colour=$CT_YELLOW
else                             colour=$CT_FG
fi
"$DESK_TIMEOUT" 2 /opt/homebrew/bin/sketchybar --set "$NAME" label="$percent%" icon.color="$(desk_argb "$colour")"
