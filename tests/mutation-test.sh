#!/opt/homebrew/bin/bash
# The mutation rig: each automatable mutation in tests/BROKEN-ON-PURPOSE.md, run
# against tests/preflight.sh to show the check it targets can still fail.
#
#   bash tests/mutation-test.sh            every mutation below
#   bash tests/mutation-test.sh NAME...    just those
#   bash tests/mutation-test.sh --list     names, suites, what each expects
#
# Nothing here touches the live system. Each mutation is made in a scratch copy of
# the working tree (uncommitted edits included), and the suite runs inside that copy;
# it finds its subject through its own `cd "$(dirname "$0")/.."`.
#
# A mutation scores only when all four hold, one per way a check can turn out inert:
#
#   the anchor is found exactly once     otherwise INERT: the mutation did not apply
#   the file differs afterwards          otherwise INERT: it applied and changed nothing
#   the suite passes unmutated first     otherwise BASELINE: a red suite kills everything
#   the expected text is on a FAIL line  otherwise WRONG: it failed, but not for this
#
# To add one: `mut <name> <suite> <file> <old> <new> <expected>`. <old> must occur
# once in <file>; to delete a line, include its newline in <old> with $'...\n'. Add
# the row to BROKEN-ON-PURPOSE.md too, and run it once to see it killed.
#
# The baseline needs skhd, yabai, sketchybar and borders running, and the cockpit
# installed for desk-cross (it reads ~/.claude/hooks/lib/claude-theme.sh).
# keys-follow and keys-relative need skhd/local.skhdrc to exist; without it they
# report SURVIVED, correctly, because there is nothing for the sheet to drop.

set -u
cd "$(dirname "$0")/.." || exit 1
REPO=$(pwd)
BASH5=/opt/homebrew/bin/bash
PY=/usr/bin/python3
TO=gtimeout
SUITE_TIMEOUT=900

M_NAME=(); M_SUITE=(); M_FILE=(); M_OLD=(); M_NEW=(); M_WANT=()
mut() { M_NAME+=("$1"); M_SUITE+=("$2"); M_FILE+=("$3"); M_OLD+=("$4"); M_NEW+=("$5"); M_WANT+=("$6"); }

# --- the mutations -----------------------------------------------------------------

# The window manager (preflight section 3). yabai-layout needs yabai running: with it
# stopped the check skips, and the rig reports WRONG, correctly.
mut skhd-meta preflight.sh skhd/skhdrc \
    'ctrl + alt - j : /opt/homebrew/bin/yabai -m window --focus south' \
    'alt - j : /opt/homebrew/bin/yabai -m window --focus south' \
    "binds the terminal's Meta layer"
mut skhd-shifted preflight.sh skhd/skhdrc \
    'ctrl + alt - b : ' 'alt + shift - b : ' \
    "binds the terminal's Meta layer: alt + shift - b"
mut skhd-relpath preflight.sh skhd/skhdrc \
    ': /opt/homebrew/bin/yabai --restart-service' ': yabai --restart-service' \
    'calls yabai relative to PATH'
mut yabai-mouse preflight.sh yabai/yabairc \
    'config mouse_modifier         ctrl' 'config mouse_modifier         cmd' \
    'takes a click the terminal or browser uses'
mut yabai-layout preflight.sh yabai/yabairc \
    'config layout                 bsp' 'config layout                 float' \
    "yabai's live layout is"
# The keys sheet: a command with no English, and one chord dropped (its key glyph
# lost, so one row is a key short).
mut keys-raw preflight.sh skhd/skhdrc \
    '-m space --rotate 90' '-m space --mirror y-axis' \
    'keys sheet has no English for'
mut keys-drop preflight.sh skhd/keys-sheet-rows.sh \
    "0x2C) printf '/' ;;" '0x2C) ;;' \
    'keys sheet shows'
# Every `open -a` chord is described by the app it opens (decision 14).
mut keys-app preflight.sh skhd/keys-sheet-rows.sh \
    '*"/usr/bin/open -a "*)' '*"/usr/bin/open -a XX"*)' \
    'keys sheet has no English for'
# Ctrl-Opt-h / -l press macOS's own space shortcut (decision 16). The script's
# modifiers and key must match what macOS binds, or the key does nothing.
mut space-flags preflight.sh skhd/focus-or-space.sh \
    'SPACE_KEY_FLAGS=9437184' 'SPACE_KEY_FLAGS=8650752' \
    'west: macOS binds modifiers 9437184, focus-or-space.sh sends 8650752'
mut space-key preflight.sh skhd/focus-or-space.sh \
    'west) key=123 ;;' 'west) key=124 ;;' \
    'west: macOS binds key 123, focus-or-space.sh sends 124'

# The local files (decision 15). These rows break the committed .example, which
# section 3 checks by the same rules as the real file, because a row cannot name a
# file a clone lacks.
mut skhd-local-meta preflight.sh skhd/local.skhdrc.example \
    'ctrl + alt - v : ' 'alt - v : ' \
    "binds the terminal's Meta layer: alt - v (local.skhdrc.example)"
mut skhd-local-relpath preflight.sh skhd/local.skhdrc.example \
    '/usr/bin/open -a "Example VPN"' 'yabai -m window --focus west' \
    'calls yabai relative to PATH'
mut skhd-local-junk preflight.sh skhd/local.skhdrc.example \
    'ctrl + alt - w : /usr/bin/open' 'ctrl + alt - w /usr/bin/open' \
    'local.skhdrc.example has a line that is not a chord'
mut keys-local-raw preflight.sh skhd/local.skhdrc.example \
    '/usr/bin/open -a "Example VPN"' '/opt/homebrew/bin/yabai -m space --mirror y-axis' \
    '(local.skhdrc.example)'
mut yabai-local-parse preflight.sh yabai/local.yabairc.example \
    "app='^Example VPN\$'          manage=off" "app='^Example VPN\$'          manage=off )" \
    'parse: yabai/local.yabairc.example'
mut skhd-load preflight.sh skhd/skhdrc \
    $'.load "local.skhdrc"\n' '' \
    'skhdrc does not .load'
mut yabai-source preflight.sh yabai/yabairc \
    '&& source "${BASH_SOURCE[0]%/*}/local.yabairc"' '&& : "${BASH_SOURCE[0]%/*}/local.yabairc"' \
    'yabairc does not source local.yabairc'
# The sheet following the .load. These two need skhd/local.skhdrc to exist.
mut keys-follow preflight.sh skhd/keys-sheet-rows.sh \
    '[ "$depth" -lt 4 ] && [ -r "$target" ]' '[ "$depth" -lt 0 ] && [ -r "$target" ]' \
    'keys sheet shows'
mut keys-relative preflight.sh skhd/keys-sheet-rows.sh \
    '[[ "$target" == /* ]] || target="$dir/$target"' ':' \
    'keys sheet shows'

# The bar (preflight section 4). The baseline needs sketchybar running. The clock's
# timer is anchored by its item, because the CPU item has an update_freq=30 too.
mut sb-poll preflight.sh sketchybar/sketchybarrc \
    '--set clock update_freq=30' '--set clock update_freq=5' \
    'sketchybar polls faster than every 30s'
mut sb-relpath preflight.sh sketchybar/plugins/spaces-and-app.sh \
    '"$DESK_TIMEOUT" 2 "$SB" "${args[@]}"' '"$DESK_TIMEOUT" 2 sketchybar "${args[@]}"' \
    'sketchybar calls a binary relative to PATH'
mut sb-height preflight.sh yabai/yabairc \
    'external_bar           all:28:0' 'external_bar           all:24:0' \
    'bar height: sketchybar is 28, yabai reserves 24'

# The focus border (preflight section 5). The baseline needs borders running.
mut borders-relpath preflight.sh borders/bordersrc \
    '/opt/homebrew/bin/borders style=round' 'borders style=round' \
    'calls borders relative to PATH'
mut borders-hex preflight.sh borders/bordersrc \
    'active_color="$(desk_argb "$CT_ORANGE")"' 'active_color=0xfffab387' \
    'literal colours; take them from lib/desk-lib.sh'

# The palette and the shared library (preflight section 6).
mut desk-cross preflight.sh lib/desk-lib.sh \
    "CT_ORANGE='#fab387'" "CT_ORANGE='#fab386'" \
    'desk-lib.sh and claude-theme.sh disagree'
mut desk-depth preflight.sh sketchybar/plugins/cpu.sh \
    '. "${BASH_SOURCE[0]%/*}/../../lib/desk-lib.sh"' '. "${BASH_SOURCE[0]%/*}/../lib/desk-lib.sh"' \
    'which is not lib/desk-lib.sh from there'
mut desk-unsourced preflight.sh sketchybar/plugins/wifi.sh \
    $'. "${BASH_SOURCE[0]%/*}/../../lib/desk-lib.sh"\n' '' \
    'does not source lib/desk-lib.sh'
mut desk-name preflight.sh sketchybar/sketchybarrc \
    'color="$(desk_argb "$CT_BG_DARK")"' 'color="$(desk_argb "$CT_BG_DRK")"' \
    'uses CT_BG_DRK, which lib/desk-lib.sh does not define'
mut sb-hex preflight.sh sketchybar/sketchybarrc \
    'label.color="$(desk_argb "$CT_BLUE")"' 'label.color=0xff6f9ef2' \
    'sketchybar has 1 literal colours'
mut btop-hex preflight.sh btop/themes/catppuccin-mocha.theme \
    'theme[main_bg]="#1e1e2e"' 'theme[main_bg]="#1e1e2f"' \
    'has #1e1e2f, which is not in lib/desk-lib.sh'
# The keys sheet takes its palette by sourcing desk-lib.sh, so the source check
# covers it like any other caller.
mut keys-palette preflight.sh skhd/keys-sheet-toggle.sh \
    '. "${BASH_SOURCE[0]%/*}/../lib/desk-lib.sh"' '. "${BASH_SOURCE[0]%/*}/../../lib/desk-lib.sh"' \
    'skhd/keys-sheet-toggle.sh sources ../../lib/desk-lib.sh, which is not lib/desk-lib.sh from there'
mut desk-reach preflight.sh sketchybar/plugins/spaces-and-app.sh \
    'lock="$DESK_LOCKS_DIR/sketchybar-spaces"' 'lock="$HOME/.claude/status/locks/sketchybar"' \
    'code reaches into the cockpit'

# --- which to run ------------------------------------------------------------------
if [ "${1:-}" = "--list" ]; then
    for i in "${!M_NAME[@]}"; do
        printf '%-16s %-16s %s\n' "${M_NAME[$i]}" "${M_SUITE[$i]}" "${M_WANT[$i]}"
    done
    exit 0
fi
PICK=()
if [ $# -eq 0 ]; then
    PICK=("${!M_NAME[@]}")
else
    for want in "$@"; do
        hit=""
        for i in "${!M_NAME[@]}"; do [ "${M_NAME[$i]}" = "$want" ] && { PICK+=("$i"); hit=1; }; done
        [ -n "$hit" ] || { printf 'no mutation named %s (--list)\n' "$want" >&2; exit 2; }
    done
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# A copy of the WORKING TREE, uncommitted edits included -- the thing under test is
# what is live, and what is live is the working tree. .git stays behind: no suite
# reads the repo's history, and it is most of the bytes.
fresh_copy() {   # <dir>
    rm -rf "$1"; mkdir -p "$1"
    rsync -a --exclude .git "$REPO/" "$1/"
}

# Colour is stripped before matching, so the check is on the words a person reads.
run_suite() {   # <copy> <suite> -> $OUT, $RC
    OUT=$("$TO" "$SUITE_TIMEOUT" "$BASH5" "$1/tests/$2" 2>&1 | perl -pe 's/\e\[[0-9;]*m//g')
    # The exit status is lost through the pipe, so ask the output: every suite ends
    # with "N passed, M failed", and one that died or timed out before it failed.
    local tail; tail=$(printf '%s\n' "$OUT" | perl -ne 'print if /^\d+ passed, \d+ failed/' | tail -1)
    if [[ "$tail" =~ ^[0-9]+\ passed,\ 0\ failed ]]; then RC=0; else RC=1; fi
}

fail_lines() { printf '%s\n' "$OUT" | perl -ne 'print if /\bFAIL\b/'; }

# --- baseline: every suite involved passes on the unmutated copy -------------------
declare -A BASE_OK=()
fresh_copy "$TMP/base"
for i in "${PICK[@]}"; do
    s="${M_SUITE[$i]}"
    [ -n "${BASE_OK[$s]+set}" ] && continue
    printf 'baseline %s ... ' "$s"
    run_suite "$TMP/base" "$s"
    if [ "$RC" -eq 0 ]; then BASE_OK[$s]=1; echo ok
    else BASE_OK[$s]=0; echo FAILED; fail_lines | sed -n '1,10p'; fi
done
echo

# --- each mutation -----------------------------------------------------------------
killed=0; other=0
for i in "${PICK[@]}"; do
    name="${M_NAME[$i]}"; s="${M_SUITE[$i]}"; f="${M_FILE[$i]}"; want="${M_WANT[$i]}"
    if [ "${BASE_OK[$s]}" != 1 ]; then
        printf '  BASELINE %-16s %s fails unmutated, so nothing it says counts\n' "$name" "$s"
        other=$((other+1)); continue
    fi
    w="$TMP/m-$name"; fresh_copy "$w"
    if ! msg=$(OLD="${M_OLD[$i]}" NEW="${M_NEW[$i]}" "$PY" - "$w/$f" <<'PY'
import os, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
old, new = os.environ["OLD"], os.environ["NEW"]
n = s.count(old)
if n != 1:
    print(f"anchor found {n} times")
    sys.exit(3)
open(p, "w", encoding="utf-8").write(s.replace(old, new))
PY
    ); then
        printf '  INERT    %-16s %s: %s\n' "$name" "$f" "$msg"; other=$((other+1)); rm -rf "$w"; continue
    fi
    if cmp -s "$REPO/$f" "$w/$f"; then
        printf '  INERT    %-16s %s is byte-identical after the mutation\n' "$name" "$f"
        other=$((other+1)); rm -rf "$w"; continue
    fi
    run_suite "$w" "$s"
    if [ "$RC" -eq 0 ]; then
        printf '  SURVIVED %-16s %s still passes -- the check cannot see this\n' "$name" "$s"
        other=$((other+1))
    elif fail_lines | W="$want" perl -ne 'BEGIN{$w=$ENV{W}} $h=1 if index($_,$w)>=0; END{exit !$h}'; then
        printf '  killed   %-16s %s: %s\n' "$name" "$s" "$want"
        killed=$((killed+1))
    else
        printf '  WRONG    %-16s %s failed, but not with "%s":\n' "$name" "$s" "$want"
        fail_lines | sed 's/^/             /'
        other=$((other+1))
    fi
    rm -rf "$w"
done

printf '\n%d killed, %d not\n' "$killed" "$other"
[ "$other" -eq 0 ]
