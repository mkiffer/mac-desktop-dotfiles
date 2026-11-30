#!/opt/homebrew/bin/bash
# Ctrl-Opt-G (skhdrc): flip every space's gaps between LARGE and SMALL (decision 9).
# 10 points suits the desk monitor, 5 the Sidecar iPad.
#
# The current size is read back from yabai, so there is no state file to drift. A
# yabai restart re-runs yabairc, whose padding is LARGE; keep the two in step.

Y=/opt/homebrew/bin/yabai
LARGE=10
SMALL=5

current=$("$Y" -m config window_gap 2>/dev/null) || exit 1
[ "$current" = "$LARGE" ] && size=$SMALL || size=$LARGE

for setting in top_padding bottom_padding left_padding right_padding window_gap; do
    "$Y" -m config "$setting" "$size"
done
