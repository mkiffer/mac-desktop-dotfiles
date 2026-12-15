#!/usr/bin/env bash
# Preflight: everything about this repo that can be checked without a keyboard.
# Prints its own pass count; never hardcode that number anywhere.
#
#   1  tools            brew bash, jq, gtimeout, the font
#   2  scripts          every script parses; no literal tab; no glyph after $NAME
#   3  window manager   yabai and skhd, their local files, the keys sheet
#   4  sketchybar       event-driven, absolute paths, bar height
#   5  borders          absolute path, colours from the palette
#   6  palette and lib  lib/desk-lib.sh, its callers, btop, no reach into the cockpit
#
# bash 3.2 safe: one of its jobs is to say brew bash is missing, which it cannot do
# if it needs brew bash. No associative arrays, no mapfile, no ${x^^}.
#
# Every check here has been made to fail by breaking its subject:
# tests/BROKEN-ON-PURPOSE.md records how, and tests/mutation-test.sh re-runs the
# mutations that can be automated. Comment lines are dropped before any scan of a
# config, because the configs explain the very names the checks look for.

set -u
cd "$(dirname "$0")/.." || exit 1
REPO=$(pwd)

PASS=0; FAIL=0; SKIP=0
ok()   { PASS=$((PASS+1)); printf '  \033[32mok\033[0m   %s\n' "$1"; }
bad()  { FAIL=$((FAIL+1)); printf '  \033[31mFAIL\033[0m %s\n' "$1"; [ $# -gt 1 ] && printf '       %s\n' "$2"; }
skip() { SKIP=$((SKIP+1)); printf '  \033[33mskip\033[0m %s\n' "$1"; [ $# -gt 1 ] && printf '       %s\n' "$2"; }
sect() { printf '\n\033[1m%s\033[0m\n' "$1"; }

BREW_PREFIX=$(brew --prefix 2>/dev/null || echo /opt/homebrew)
BREW_BASH="$BREW_PREFIX/bin/bash"

# The config folders. Section 2 lints these plus tests/ and install.sh. Section 6's
# reach check walks the folders only, because tests/ names ~/.claude on purpose.
CONFIG_DIRS="yabai skhd sketchybar borders btop lib"
lint_roots() {   # every config folder, tests/ and install.sh that exists, absolute
    for p in $CONFIG_DIRS tests install.sh; do [ -e "$REPO/$p" ] && printf '%s\n' "$REPO/$p"; done
}
# Code lines only: drop shell and JS comment lines.
code_only() { grep -vE '^[[:space:]]*(#|//)' "$@"; }

# --- 1. tools -------------------------------------------------------------------
sect "1. tools"

if [ -x "$BREW_BASH" ]; then
    v=$("$BREW_BASH" -c 'echo $BASH_VERSINFO')
    if [ "${v:-0}" -ge 5 ]; then ok "bash $($BREW_BASH --version | head -1 | awk '{print $4}') at $BREW_BASH"
    else bad "brew bash is $v, need >= 5"; fi
else
    bad "no bash at $BREW_BASH" "macOS ships 3.2, which has no declare -A, mapfile, printf -v or \${x,,}. Run: brew install bash"
fi

# jq: send-to-space.sh, warp-or-space.sh, btop-window.sh.
if command -v jq >/dev/null 2>&1; then ok "jq -- $(jq --version 2>&1 | head -1)"
else bad "jq missing" "brew install jq"; fi

if command -v gtimeout >/dev/null 2>&1; then ok "gtimeout present"
else bad "gtimeout missing" "brew install coreutils -- macOS has no timeout(1)"; fi

if ls ~/Library/Fonts /Library/Fonts 2>/dev/null | grep -qi caskaydia; then
    ok "CaskaydiaCove Nerd Font installed"
else
    bad "CaskaydiaCove Nerd Font not installed" "brew install --cask font-caskaydia-cove-nerd-font"
fi

# --- 2. every script parses -----------------------------------------------------
sect "2. every script parses"

# Brew bash if present: a script using bash 5 syntax may not parse under 3.2.
if [ -x "$BREW_BASH" ]; then PARSER="$BREW_BASH"; else PARSER=/bin/bash; fi
n=0; bad_n=0
for f in $(find $(lint_roots) -name '*.sh' -not -path '*/.git/*' | sort); do
    n=$((n+1))
    if ! err=$("$PARSER" -n "$f" 2>&1); then bad_n=$((bad_n+1)); bad "parse: ${f#$REPO/}" "$err"; fi
done
[ "$bad_n" -eq 0 ] && ok "$n scripts parse under $PARSER"

# No literal tab: the tooling that maintains this repo turns a typed tab in a command
# string into an underscore. The tab here is built, not typed. grep gets a file list
# rather than -r --include, which ugrep and BSD grep treat differently.
TAB_CHAR=$(printf '\t')
tabbed=$(find $(lint_roots) \( -name '*.sh' -o -name '*.conf' -o -name '*.lua' \) -type f -print0 \
         | xargs -0 grep -l -- "$TAB_CHAR" 2>/dev/null | sed "s|^$REPO/||" | tr '\n' ' ')
[ -z "$tabbed" ] && ok "no file carries a literal tab" \
                 || bad "literal tabs in: $tabbed" "write \$'\\t' instead -- a real tab does not survive the tooling"

# No unbraced expansion right before a multi-byte glyph: bash reads the glyph's first
# byte as part of the name, and `set -u` aborts. perl, because the two greps read a
# byte class differently.
GLYPH_LINT='print "$ARGV:$.: $_" if /^\s*#/ ? 0 : /\$[A-Za-z_]\w*[\x80-\xff]/; close ARGV if eof'
glyphed=$(find $(lint_roots) \( -name '*.sh' -o -name '*.conf' -o -name '*.lua' \) -type f -print0 \
          | xargs -0 perl -ne "$GLYPH_LINT" | sed "s|^$REPO/||")
[ -z "$glyphed" ] && ok "no unbraced expansion runs into a multi-byte glyph" \
                  || bad "unbraced expansion before a glyph:" "$glyphed"$'\n'"       write \${NAME} -- bash absorbs the glyph's first byte into the variable name"

# --- 3. the window manager keeps off the terminal's keys ---------------------------
# skhd grabs a chord system-wide, before iTerm sees it. Option and Option-Shift are
# the terminal's Meta layer, which tmux binds, so no chord may be only alt and shift.
# Every rule covers skhd/local.skhdrc when it exists and its committed .example
# always, so tests/mutation-test.sh can break the example without a private file.
sect "3. window manager"
SKHDRC="$REPO/skhd/skhdrc"
YABAIRC="$REPO/yabai/yabairc"
SKHDRC_LOCAL="$REPO/skhd/local.skhdrc"
SKHDRC_EXAMPLE="$REPO/skhd/local.skhdrc.example"
YABAIRC_LOCAL="$REPO/yabai/local.yabairc"
YABAIRC_EXAMPLE="$REPO/yabai/local.yabairc.example"
skhd_binds() { grep -vE '^[[:space:]]*#' "$1" | grep -E ' : '; }
if [ ! -r "$SKHDRC" ] || [ ! -r "$YABAIRC" ]; then
    skip "skhd/skhdrc or yabai/yabairc missing"
else
    # What skhd binds: skhdrc and, if present, the local file it loads.
    binds=$(skhd_binds "$SKHDRC"; [ -r "$SKHDRC_LOCAL" ] && skhd_binds "$SKHDRC_LOCAL")
    nb=$(printf '%s\n' "$binds" | grep -c .)
    # The left side is "mods - key", or a bare key. An empty modifier list counts as
    # the terminal's too. skhd's `meh` and `hyper` include ctrl, so any modifier but
    # alt or shift makes a chord safe. Each offender is named with its file.
    meta=$(for f in "$SKHDRC" "$SKHDRC_LOCAL" "$SKHDRC_EXAMPLE"; do
        [ -r "$f" ] || continue
        skhd_binds "$f" | awk -v f="${f##*/}" '{
        lhs = $0; sub(/ : .*/, "", lhs); mods = ""
        if (index(lhs, " - ")) { mods = lhs; sub(/ - .*/, "", mods) }
        gsub(/[[:space:]]/, "", mods)
        n = split(mods, m, "+"); term = 1
        for (i = 1; i <= n; i++) if (m[i] !~ /^[lr]?(alt|shift)$/) term = 0
        if (term) print lhs " (" f ")" }'
    done)
    if [ "$nb" -eq 0 ]; then
        bad "skhdrc: parsed no bindings at all"
    elif [ -n "$meta" ]; then
        bad "skhd binds the terminal's Meta layer: $(printf '%s' "$meta" | tr '\n' ',' | sed 's/,$//')" \
            "alt and alt+shift belong to the terminal and tmux. Add ctrl or cmd."
    else
        ok "skhd: none of $nb bindings, nor the example's, is only alt and shift"
    fi

    # Absolute paths make a chord independent of the PATH skhd's service was given.
    rel=$({ printf '%s\n' "$binds"; [ -r "$SKHDRC_EXAMPLE" ] && skhd_binds "$SKHDRC_EXAMPLE"; } \
          | sed 's/^[^:]* : //' | grep -E '(^|[;&|[:space:]])yabai[[:space:]]')
    [ -z "$rel" ] && ok "skhdrc: every yabai call names its absolute path" \
                  || bad "skhdrc calls yabai relative to PATH: $(printf '%s' "$rel" | head -1)"

    # yabai runs yabairc; without the executable bit it logs one line and leaves
    # every space floating, which looks exactly like yabai being off.
    if [ ! -x "$YABAIRC" ]; then bad "yabai/yabairc is not executable" "chmod +x yabai/yabairc"
    elif ! err=$("$PARSER" -n "$YABAIRC" 2>&1); then bad "parse: yabai/yabairc" "$err"
    else ok "yabai/yabairc is executable and parses"; fi
    # The local rules are sourced, so they need no bit, but a syntax error stops the
    # source line and every rule in the file.
    for f in "$YABAIRC_LOCAL" "$YABAIRC_EXAMPLE"; do
        [ -r "$f" ] || continue
        if err=$("$PARSER" -n "$f" 2>&1); then ok "${f#$REPO/} parses"
        else bad "parse: ${f#$REPO/}" "$err"; fi
    done

    # The local files are wired in. Without the .load the local chords are dead and
    # the keys sheet silently stops listing them. skhd needs the relative form: it
    # resolves it from ~/.config/skhd.
    if ! grep -vE '^[[:space:]]*#' "$SKHDRC" | grep -qE '^[[:space:]]*\.load[[:space:]]+"local\.skhdrc"'; then
        bad "skhdrc does not .load \"local.skhdrc\": this Mac's own app keys are dead" "skhd/local.skhdrc.example"
    elif ! grep -vE '^[[:space:]]*#' "$YABAIRC" | grep -qE '(^|[;&|[:space:]])(source|\.)[[:space:]]+"[^"]*/local\.yabairc"'; then
        bad "yabairc does not source local.yabairc: this Mac's own window rules are dead" "yabai/local.yabairc.example"
    else
        ok "skhdrc loads local.skhdrc and yabairc sources local.yabairc"
    fi

    # One line skhd cannot parse in a loaded file drops every chord, skhdrc's too. So
    # a local file holds only comments, blank lines and plain chords.
    for f in "$SKHDRC_LOCAL" "$SKHDRC_EXAMPLE"; do
        [ -r "$f" ] || continue
        junk=$(grep -vE '^[[:space:]]*(#|$)' "$f" | grep -vE ' : ' | head -1)
        [ -z "$junk" ] && ok "${f#$REPO/}: every line is a comment or a chord" \
            || bad "${f#$REPO/} has a line that is not a chord: $junk" \
                   "skhd would reject the file and drop every chord with it"
    done

    # yabai takes modifier+click for itself: alt-click is iTerm's cursor move and
    # block select, cmd-click opens links in the browser and iTerm.
    mm=$(grep -vE '^[[:space:]]*#' "$YABAIRC" | grep -E 'config[[:space:]]+mouse_modifier' | awk '{print $NF}')
    case "$mm" in
        alt|cmd) bad "yabairc: mouse_modifier $mm takes a click the terminal or browser uses" ;;
        "")      bad "yabairc: no mouse_modifier found" ;;
        *)       ok "yabairc: mouse_modifier is $mm" ;;
    esac

    # A config that parses is not a config that took: running yabai must report the
    # layout yabairc sets.
    want=$(grep -vE '^[[:space:]]*#' "$YABAIRC" | grep -E 'config[[:space:]]+layout' | awk '{print $NF}')
    if ! pgrep -xq yabai; then
        skip "yabai not running, cannot read its live layout"
    elif got=$(gtimeout 3 yabai -m config layout 2>&1) && [ "$got" = "$want" ]; then
        ok "yabai's live layout is $got, as yabairc sets it"
    else
        bad "yabai's live layout is '$got', yabairc sets '$want'" "yabai --restart-service"
    fi
    # A focus key that lands on a display with no usable window focuses the display,
    # and macOS takes that as a wallpaper click (decision 10). Unset means the
    # default, Always, so only an explicit 0 passes.
    wmc=$(defaults read "${PREFLIGHT_WM_PLIST:-com.apple.WindowManager}" EnableStandardClickToShowDesktop 2>/dev/null)
    [ "$wmc" = 0 ] && ok "a click on the wallpaper does not reveal the desktop" \
        || bad "macOS reveals the desktop on a wallpaper click (${wmc:-unset, so Always}), and a yabai focus can be one" \
               "System Settings > Desktop & Dock > Click wallpaper to reveal desktop: Only in Stage Manager"
    # Ctrl-Opt-h and -l reach the space beside by pressing macOS's own "Move left/right
    # a space" shortcut (decision 16). If the script's key and flags stop matching
    # what macOS has bound (79 left, 81 right), the press does nothing and says
    # nothing, so the two are compared here.
    FOS="$REPO/skhd/focus-or-space.sh"
    if [ -r "$FOS" ]; then
        want_flags=$(code_only "$FOS" | sed -nE 's/^SPACE_KEY_FLAGS=([0-9]+).*/\1/p')
        hk=$(mktemp -t preflight-hotkeys) || hk=/nonexistent
        if [ -n "${PREFLIGHT_HOTKEYS_PLIST:-}" ]; then cp "$PREFLIGHT_HOTKEYS_PLIST" "$hk"
        else defaults export com.apple.symbolichotkeys "$hk" 2>/dev/null; fi
        hk_get() { /usr/bin/plutil -extract "AppleSymbolicHotKeys.$1" raw -o - "$hk" 2>/dev/null; }
        sk_bad=""
        for pair in 79:123:west 81:124:east; do
            id=${pair%%:*}; rest=${pair#*:}; code=${rest%%:*}; dir=${rest#*:}
            script_code=$(code_only "$FOS" | sed -nE "s/^[[:space:]]*$dir\) key=([0-9]+).*/\1/p")
            en=$(hk_get "$id.enabled"); got_code=$(hk_get "$id.value.parameters.1"); got_flags=$(hk_get "$id.value.parameters.2")
            if [ "$en" != true ]; then sk_bad="macOS shortcut $id ($dir a space) is off"
            elif [ "$got_code" != "$code" ] || [ "$script_code" != "$code" ]; then
                sk_bad="$dir: macOS binds key ${got_code:-none}, focus-or-space.sh sends ${script_code:-none}, expected $code"
            elif [ "$got_flags" != "$want_flags" ]; then
                sk_bad="$dir: macOS binds modifiers ${got_flags:-none}, focus-or-space.sh sends ${want_flags:-none}"
            fi
            [ -n "$sk_bad" ] && break
        done
        rm -f "$hk"
        [ -z "$sk_bad" ] && ok "focus-or-space.sh sends the keys macOS binds to Move left/right a space" \
            || bad "$sk_bad" "System Settings > Keyboard > Keyboard Shortcuts > Mission Control, or SPACE_KEY_FLAGS in skhd/focus-or-space.sh"
    fi
    pgrep -xq skhd && ok "skhd is running" \
                   || bad "skhd is not running" "skhd --start-service, then allow it under Privacy & Security > Accessibility (or unlock the Mac: docs/notes.md)"

    # The keys sheet reads skhdrc, so it cannot list a chord that is gone. It can drop
    # one, or show one as a raw "? command" because describe() has no English for it.
    # Only the skhd rows are counted. The count includes the local file's chords, so
    # a sheet that stops following the .load comes up short. The example is run as if
    # it were skhdrc, so a placeholder the table cannot describe fails too.
    sheet_check() {   # <file the sheet reads as skhdrc> <chords it binds> <its name>
        sheet=$(KEYS_SKHDRC="$1" KEYS_HOTKEYS=/nonexistent KEYS_YABAIRC=/nonexistent \
                gtimeout 5 "$REPO/skhd/keys-sheet-rows.sh" 2>&1)
        shown=$(printf '%s\n' "$sheet" | awk -F'|' '$1 == "K" { n += split($3, k, " ") } END { print n + 0 }')
        raw=$(printf '%s\n' "$sheet" | awk -F'|' '$1 == "K" && $4 ~ /^\? / { print $4 }' | head -1)
        if [ "$shown" -ne "$2" ]; then
            bad "keys sheet shows $shown of $3's $2 chords" "skhd/keys-sheet-rows.sh"
        elif [ -n "$raw" ]; then
            bad "keys sheet has no English for: ${raw#\? } ($3)" "add it to describe() in skhd/keys-sheet-rows.sh"
        else
            ok "keys sheet: all $2 of $3's chords, each described"
        fi
    }
    sheet_check "$SKHDRC" "$nb" "skhd"
    [ -r "$SKHDRC_EXAMPLE" ] && sheet_check "$SKHDRC_EXAMPLE" \
        "$(skhd_binds "$SKHDRC_EXAMPLE" | grep -c .)" "local.skhdrc.example"
fi

# --- 4. the bar is event-driven ----------------------------------------------------
# An update_freq is a script run on a timer, all day. Only the clock and CPU have
# one, and nothing may be faster than 30s.
sect "4. sketchybar"
SB_DIR="$REPO/sketchybar"
SKETCHYBARRC="$SB_DIR/sketchybarrc"
if [ ! -r "$SKETCHYBARRC" ] || [ ! -r "$YABAIRC" ]; then
    skip "sketchybar/sketchybarrc or yabai/yabairc missing"
else
    if [ ! -x "$SKETCHYBARRC" ]; then bad "sketchybar/sketchybarrc is not executable" "chmod +x sketchybar/sketchybarrc"
    elif ! err=$("$PARSER" -n "$SKETCHYBARRC" 2>&1); then bad "parse: sketchybar/sketchybarrc" "$err"
    else ok "sketchybar/sketchybarrc is executable and parses"; fi

    code=$(cat "$SKETCHYBARRC" "$SB_DIR"/plugins/*.sh | grep -vE '^[[:space:]]*#')
    fast=$(printf '%s\n' "$code" | grep -oE 'update_freq=[0-9]+' | awk -F= '$2 < 30')
    nf=$(printf '%s\n' "$code" | grep -oE 'update_freq=[0-9]+' | grep -c .)
    if [ "$nf" -eq 0 ]; then bad "sketchybar: found no update_freq at all, not even the clock's"
    elif [ -n "$fast" ]; then bad "sketchybar polls faster than every 30s: $(printf '%s' "$fast" | tr '\n' ' ')" \
                                  "subscribe to an event instead (sketchybarrc header)"
    else ok "sketchybar: $nf timer(s), none faster than 30s"; fi

    # Absolute paths are held in SB= and Y=, so neither name may appear as a bare
    # command word.
    rel=$(printf '%s\n' "$code" | grep -E '(^|[;&|(]|[[:space:]])(sketchybar|yabai)[[:space:]]')
    [ -z "$rel" ] && ok "sketchybar: every sketchybar and yabai call names its absolute path" \
                  || bad "sketchybar calls a binary relative to PATH: $(printf '%s' "$rel" | head -1)"

    # Stated in two files; if they differ, tiled windows slide under the bar or leave
    # a gap.
    h_sb=$(grep -E '^HEIGHT=[0-9]+' "$SKETCHYBARRC" | head -1 | cut -d= -f2)
    h_y=$(grep -vE '^[[:space:]]*#' "$YABAIRC" | grep -oE 'external_bar[[:space:]]+all:[0-9]+' | grep -oE '[0-9]+$')
    if [ -z "$h_sb" ] || [ -z "$h_y" ]; then bad "bar height: sketchybarrc HEIGHT='$h_sb', yabairc external_bar top='$h_y'"
    elif [ "$h_sb" != "$h_y" ]; then bad "bar height: sketchybar is $h_sb, yabai reserves $h_y"
    else ok "bar height: sketchybar is $h_sb and yabai reserves the same"; fi

    if [ ! -x /opt/homebrew/bin/sketchybar ]; then
        skip "sketchybar not installed, cannot see it running"
    else
        pgrep -xq sketchybar && ok "sketchybar is running" \
                             || bad "sketchybar is not running" "brew services start sketchybar"
    fi
fi

# --- 5. the focus border -------------------------------------------------------------
# bordersrc runs under launchd too, and its colours come from the palette: a hex of
# its own would be a second palette.
sect "5. borders"
BORDERSRC="$REPO/borders/bordersrc"
if [ ! -r "$BORDERSRC" ]; then
    skip "borders/bordersrc missing"
else
    if [ ! -x "$BORDERSRC" ]; then bad "borders/bordersrc is not executable" "chmod +x borders/bordersrc"
    elif ! err=$("$PARSER" -n "$BORDERSRC" 2>&1); then bad "parse: borders/bordersrc" "$err"
    else ok "borders/bordersrc is executable and parses"; fi

    bcode=$(grep -vE '^[[:space:]]*#' "$BORDERSRC")
    rel=$(printf '%s\n' "$bcode" | grep -E '(^|[;&|(]|[[:space:]])borders[[:space:]]')
    [ -z "$rel" ] && ok "borders/bordersrc calls borders by its absolute path" \
                  || bad "borders/bordersrc calls borders relative to PATH: $(printf '%s' "$rel" | head -1)"
    n=$(printf '%s\n' "$bcode" | grep -cE '(#|0x)[0-9a-fA-F]{6}')
    [ "${n:-0}" -eq 0 ] && ok "borders/bordersrc sources its colours rather than restating them" \
                        || bad "borders/bordersrc has $n literal colours; take them from lib/desk-lib.sh"

    if [ ! -x /opt/homebrew/bin/borders ]; then
        skip "borders not installed, cannot see it running"
    else
        pgrep -xq borders && ok "borders is running" \
                          || bad "borders is not running" "brew services start borders"
    fi
fi

# --- 6. the palette and the shared library -------------------------------------------
# Everything takes its palette, timeout and lock from lib/desk-lib.sh and must work
# with no ~/.claude at all. Its CT_ lines are a copy of the cockpit's claude-theme.sh,
# so the two are compared when the cockpit is installed.
sect "6. palette and library"
LIB_FILE="$REPO/lib/desk-lib.sh"
# NAME=#hex, hex lowercased, sorted.
palette_pairs() { sed -nE "s/^(CT_[A-Z_]+)='(#[0-9a-fA-F]{6})'.*/\1=\2/p" "$1" | awk -F= '{print $1 "=" tolower($2)}' | sort; }
if [ ! -r "$LIB_FILE" ]; then
    bad "lib/desk-lib.sh missing"
else
    LIB_PALETTE=$(palette_pairs "$LIB_FILE")
    nd=$(printf '%s\n' "$LIB_PALETTE" | grep -c '=')

    # Compared with the installed cockpit, through its symlink, because that is the
    # palette actually in use on this machine.
    LIVE_THEME="${PREFLIGHT_CLAUDE_THEME:-$HOME/.claude/hooks/lib/claude-theme.sh}"
    if [ "$nd" -eq 0 ]; then
        bad "lib/desk-lib.sh has no CT_NAME='#hex' line" "keep one per line in that shape"
    elif [ ! -r "$LIVE_THEME" ]; then
        skip "desk-lib.sh: no cockpit palette at $LIVE_THEME to compare with"
    else
        d=$(diff <(printf '%s\n' "$LIB_PALETTE") <(palette_pairs "$LIVE_THEME") | grep -E '^[<>]' | tr '\n' ' ')
        [ -z "$d" ] && ok "desk-lib.sh's $nd colours match $LIVE_THEME" \
                    || bad "desk-lib.sh and claude-theme.sh disagree (< desk-lib, > cockpit): $d" \
                           "a colour change goes into both in the same commit"
    fi

    # Every script that uses a CT_, DESK_ or desk_ name sources desk-lib.sh by a path
    # relative to itself, and that path really reaches it (-ef compares the files),
    # so one `..` too few fails here rather than as a bar drawn in no colour.
    users=0; unsourced=0
    for f in $(cd "$REPO" && find yabai skhd sketchybar borders -type f 2>/dev/null | sort); do
        head -1 "$REPO/$f" | grep -q '^#!.*bash' || continue
        code_only "$REPO/$f" | perl -ne '$h=1 if /\b(?:CT|DESK)_[A-Z]|\bdesk_[a-z]/; END{exit !$h}' || continue
        users=$((users+1))
        rel=$(code_only "$REPO/$f" | sed -nE 's/^\. "\$\{BASH_SOURCE\[0\]%\/\*\}\/(.*lib\/desk-lib\.sh)"$/\1/p' | head -1)
        if [ -z "$rel" ]; then
            unsourced=$((unsourced+1)); bad "$f uses the palette or lock but does not source lib/desk-lib.sh" \
                                            '. "${BASH_SOURCE[0]%/*}/<..>/lib/desk-lib.sh"'
        elif [ ! "$(dirname "$REPO/$f")/$rel" -ef "$LIB_FILE" ]; then
            unsourced=$((unsourced+1)); bad "$f sources $rel, which is not lib/desk-lib.sh from there"
        fi
    done
    if [ "$users" -eq 0 ]; then bad "found no script using desk-lib.sh at all, so this check saw nothing"
    elif [ "$unsourced" -eq 0 ]; then ok "all $users scripts that use desk-lib.sh source it from their own path"; fi

    # Every name used is defined in desk-lib.sh: a misspelt CT_ name is an empty
    # string, and sketchybar draws an empty colour as nothing. The panel's pal.CT_*
    # names count too.
    defined=$(perl -ne 'print "$1\n" if /^((?:CT|DESK)_\w+)=/ || /^(desk_\w+)\s*\(\)/' "$LIB_FILE")
    used=0; undef=0
    for f in $(cd "$REPO" && find yabai skhd sketchybar borders -type f 2>/dev/null | sort); do
        for name in $(code_only "$REPO/$f" | perl -ne 'print "$1\n" while /\b((?:CT|DESK)_[A-Z][A-Z0-9_]*|desk_[a-z][a-z0-9_]*)\b/g' | sort -u); do
            used=$((used+1))
            printf '%s\n' "$defined" | grep -qx -- "$name" \
                || { undef=$((undef+1)); bad "$f uses $name, which lib/desk-lib.sh does not define"; }
        done
    done
    if [ "$used" -eq 0 ]; then bad "found no CT_, DESK_ or desk_ name in use, so this check saw nothing"
    elif [ "$undef" -eq 0 ]; then ok "every CT_, DESK_ and desk_ name in use ($used, per file) is defined in desk-lib.sh"; fi

    # The bar sources its colours, so a literal one is a second palette starting.
    n=$(code_only "$REPO"/sketchybar/sketchybarrc "$REPO"/sketchybar/plugins/*.sh | grep -cE '(#|0x)[0-9a-fA-F]{6}')
    [ "${n:-0}" -eq 0 ] && ok "sketchybar sources its colours rather than restating them" \
                        || bad "sketchybar has $n literal colours; take them from lib/desk-lib.sh"

    # btop cannot source bash, so it restates hexes; each must be one of desk-lib.sh's.
    BTOP_THEME=btop/themes/catppuccin-mocha.theme
    if [ ! -r "$REPO/$BTOP_THEME" ]; then
        skip "theme: $BTOP_THEME missing"
    else
        stray=0
        for hex in $(grep -o -E '#[0-9a-fA-F]{6}' "$REPO/$BTOP_THEME" | tr 'A-F' 'a-f' | sort -u); do
            printf '%s\n' "$LIB_PALETTE" | grep -q -- "=$hex\$" \
                || { stray=$((stray+1)); bad "theme: $BTOP_THEME has $hex, which is not in lib/desk-lib.sh"; }
        done
        [ "$stray" -eq 0 ] && ok "theme: $BTOP_THEME agrees with lib/desk-lib.sh"
    fi
fi

# No code line reaches into the cockpit, by its install (.claude/) or its repo
# (claude/hooks/): a Mac with only this repo has neither.
nfiles=0; reach=""
for f in $(cd "$REPO" && find $CONFIG_DIRS -type f 2>/dev/null | sort); do
    nfiles=$((nfiles+1))
    hit=$(code_only "$REPO/$f" | grep -E '\.claude/|claude/hooks/' | head -1)
    [ -n "$hit" ] && reach="$reach$f: $hit"$'\n'
done
if [ "$nfiles" -eq 0 ]; then bad "found no files in $CONFIG_DIRS"
elif [ -z "$reach" ]; then ok "no code line in $nfiles files reaches into the cockpit"
else bad "code reaches into the cockpit (.claude/ or claude/hooks/):" "$reach"; fi

# --- report ---------------------------------------------------------------------
printf '\n%s\n' "----------------------------------------"
printf '%d passed, %d failed, %d skipped\n' "$PASS" "$FAIL" "$SKIP"
[ "$FAIL" -eq 0 ]
