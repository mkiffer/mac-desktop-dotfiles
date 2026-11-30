#!/opt/homebrew/bin/bash
# Prints the keys sheet's rows for keys-sheet-panel.js to draw (decision 13).
#
# Nothing here is a list of keys. The chords come from skhdrc (and the local file it
# .loads), the mouse from yabairc, and space switching from macOS's preferences, at
# every press. So the sheet cannot show a chord that no longer exists.
#
# What is here is the English for each command. A command the table in describe()
# does not know still appears, as "? <command>". Preflight section 3 fails on any
# "? " row and on any chord the sheet drops, so keep describe() up with skhdrc.
#
# Output, one record per line, '|'-separated (no chord or description contains one):
#   S|section title                from skhdrc's "# --- title ---" headers
#   K|mods|keys|description        mods and keys already as glyphs
#
# The environment can point it at other files, which preflight uses:
# KEYS_SKHDRC, KEYS_YABAIRC, KEYS_HOTKEYS.

SKHD_DIR="${BASH_SOURCE[0]%/*}"
SKHDRC="${KEYS_SKHDRC:-$SKHD_DIR/skhdrc}"
YABAIRC="${KEYS_YABAIRC:-$SKHD_DIR/../yabai/yabairc}"
HOTKEYS="${KEYS_HOTKEYS:-$HOME/Library/Preferences/com.apple.symbolichotkeys.plist}"

# Modifier glyphs in the order macOS prints them in its menus.
mods_glyphs() {
    local m out=""
    for m in ctrl alt shift cmd; do
        case " ${1//+/ } " in
            *" $m "*) case "$m" in
                          ctrl) out+="⌃" ;; alt) out+="⌥" ;;
                          shift) out+="⇧" ;; cmd) out+="⌘" ;;
                      esac ;;
        esac
    done
    printf '%s' "$out"
}

# skhd's keycodes for keys it has no literal for. Anything else prints as itself.
key_glyph() {
    case "$1" in
        0x21) printf '[' ;; 0x1E) printf ']' ;; 0x18) printf '=' ;;
        0x2C) printf '/' ;; 0x2B) printf ',' ;; 0x2F) printf '.' ;;
        space) printf 'Space' ;; return) printf '↩' ;;
        *) printf '%s' "$1" ;;
    esac
}

# describe <command> -> its English. Only the part before the first `;` is matched:
# that call names the action, and anything after it is follow-up.
describe() {
    local c="$1" y
    y="${c%%;*}"
    case "$y" in
        *"window --close"*)          printf 'close window' ;;
        *"window --focus "*"space --focus "*) printf 'focus window, else space' ;;
        *"window --focus "*)         printf 'focus window' ;;
        *"window --swap "*)          printf 'swap with neighbour' ;;
        *"window --warp "*)          printf 'warp (re-split there)' ;;
        *"--ratio rel:-"*)           printf 'shrink this split' ;;
        *"--ratio rel:"*)            printf 'grow this split' ;;
        *"space --balance"*)         printf 'even out the space' ;;
        *"--toggle zoom-fullscreen"*) printf 'fill the space / back' ;;
        *"--toggle float"*)          printf 'float centred / back' ;;
        *"--toggle split"*)          printf 'side-by-side ⇄ stacked' ;;
        *"space --rotate"*)          printf 'rotate layout 90°' ;;
        *"window --space "*)         printf 'send window to space, follow' ;;
        *"send-to-space.sh "*)       printf 'send window to space, follow' ;;
        *"warp-or-space.sh "*)       printf 'warp, else carry to next space' ;;
        *"toggle-gaps.sh"*)          printf 'gaps large ⇄ small' ;;
        *"--restart-service"*)       printf 'restart yabai' ;;
        *"keys-sheet-toggle.sh"*)    printf 'this sheet' ;;
        *"plain-window.sh"*)         printf 'new plain terminal' ;;
        *"btop-window.sh"*)          printf 'btop' ;;
        *"/usr/bin/open -a "*)       y="${y#*open -a }"; y="${y//\"/}"; printf '%s' "$y" ;;
        *)                           printf "? %s" "${c#/opt/homebrew/bin/}" ;;
    esac
}

# skhd_lines <file> [depth] -> the file's lines, with each `.load "<file>"` replaced
# in place by that file's lines, so loaded chords stay in the section that loads
# them. Paths resolve as skhd 0.3.9's parse.c does: relative to the directory of the
# file that names them. An unreadable file is skipped, as skhd only warns. skhd has
# no depth limit; the limit here stops a file that loads itself.
skhd_lines() {
    local file="$1" depth="${2:-0}" line target dir=.
    [[ "$file" == */* ]] && dir="${file%/*}"
    while IFS= read -r line || [ -n "$line" ]; do
        if [[ "$line" =~ ^[[:space:]]*\.load[[:space:]]+\"([^\"]*)\" ]]; then
            target="${BASH_REMATCH[1]}"
            [[ "$target" == /* ]] || target="$dir/$target"
            [ "$depth" -lt 4 ] && [ -r "$target" ] && skhd_lines "$target" $((depth + 1))
            continue
        fi
        printf '%s\n' "$line"
    done < "$file"
}

# Chords with the same modifiers and description share one row, keys side by side:
# the four focus chords become "⌃⌥ h j k l". Rows keep skhdrc's order.
emit_skhd() {
    local line lhs cmd mods key desc id
    local -a order=()
    local -A keys=()
    while IFS= read -r line; do
        case "$line" in
            "# ---"*)
                flush_skhd
                line="${line#\# --- }"; line="${line%% ---*}"; line="${line%%:*}"
                printf 'S|%s\n' "$line"
                continue ;;
            \#*|"") continue ;;
        esac
        [[ "$line" == *" : "* ]] || continue
        lhs="${line%% : *}"; cmd="${line#* : }"
        if [[ "$lhs" == *" - "* ]]; then
            mods="${lhs%% - *}"; key="${lhs##* - }"
        else
            mods=""; key="$lhs"
        fi
        mods="${mods// /}"; key="${key// /}"
        desc=$(describe "$cmd")
        id="$(mods_glyphs "$mods")|$desc"
        if [ -z "${keys[$id]+set}" ]; then order+=("$id"); keys[$id]=""; fi
        keys[$id]+="${keys[$id]:+ }$(key_glyph "$key")"
    done < <(skhd_lines "$SKHDRC")
    flush_skhd
}

# Prints the rows gathered since the last section header and clears them. It reads
# emit_skhd's locals `order` and `keys` through bash's dynamic scope.
flush_skhd() {
    local id
    for id in "${order[@]}"; do
        printf 'K|%s|%s|%s\n' "${id%%|*}" "${keys[$id]}" "${id#*|}"
    done
    order=(); keys=()
}

# yabai's mouse actions, from the line in yabairc that names the modifier.
emit_mouse() {
    local mm
    mm=$(grep -E '^[^#]*config[[:space:]]+mouse_modifier' "$YABAIRC" 2>/dev/null | awk '{print $NF}')
    [ -n "$mm" ] || return 0
    mm=$(mods_glyphs "$mm")
    printf 'S|mouse\n'
    printf 'K|%s|drag|move window\n' "$mm"
    printf 'K|%s|right-drag|resize window\n' "$mm"
    printf 'K|%s|drag onto a window|swap the two\n' "$mm"
}

# macOS's "Switch to Desktop N" hotkeys are ids 118 onward, Ctrl-N by default. Counts
# the enabled run from 1.
emit_spaces() {
    local i n=0 on
    for i in 118 119 120 121 122 123 124 125 126; do
        on=$(/opt/homebrew/bin/gtimeout 2 /usr/bin/plutil -extract "AppleSymbolicHotKeys.$i.enabled" raw -o - "$HOTKEYS" 2>/dev/null)
        [ "$on" = true ] || break
        n=$((n + 1))
    done
    [ "$n" -gt 0 ] || return 0
    printf 'S|macOS\n'
    if [ "$n" -eq 1 ]; then printf 'K|⌃|1|go to space 1\n'
    else printf 'K|⌃|1 … %s|go to space N\n' "$n"; fi
}

emit_skhd
emit_spaces
emit_mouse
