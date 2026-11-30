#!/opt/homebrew/bin/bash
# The clock item (sketchybarrc). printf's %(...)T is a builtin, so no `date` process.
printf -v now '%(%a %d %b  %H:%M)T' -1
/opt/homebrew/bin/sketchybar --set "$NAME" label="$now"
