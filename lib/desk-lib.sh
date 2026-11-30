#!/opt/homebrew/bin/bash
# Shared by the bar, the border and the skhd scripts: the palette, a colour helper,
# the timeout binary and a lock. Defines things; starts nothing.
#
# Source it by a path relative to the sourcing script, never through $HOME:
#     . "${BASH_SOURCE[0]%/*}/../lib/desk-lib.sh"       sketchybarrc, bordersrc, skhd/*.sh
#     . "${BASH_SOURCE[0]%/*}/../../lib/desk-lib.sh"    sketchybar/plugins/*.sh
# The services reach their configs through the ~/.config symlinks, and the kernel
# resolves `..` after a symlink physically, so the path lands in this repo.
# Preflight section 6 checks every caller's path.

[ -n "${DESK_LIB_LOADED:-}" ] && return 0
DESK_LIB_LOADED=1

# launchd sets no locale, and spaces-and-app.sh matches regexes over yabai's JSON,
# app names included.
export LC_ALL=C.UTF-8

# The palette: Outback Dusk. A copy of the CT_ lines in the claude-cockpit repo's
# claude/hooks/lib/claude-theme.sh, kept so this repo works without the cockpit.
# Preflight section 6 compares the two when the cockpit is installed; change a colour
# in both in the same commit. Keep one NAME='#hex' per line: preflight parses that
# shape.
CT_BG='#211f30'        # terminal background
CT_BG_DARK='#1a1926'   # sidebars, popups
CT_BG_HL='#2c2940'     # current line
CT_SELECTION='#4a3f6e' # visual selection, active tab
CT_FG='#ecdfc8'        # body text
CT_FG_DARK='#c8bba4'   # secondary text
CT_DIM='#948cae'       # readable dim
CT_COMMENT='#645e82'   # inert text
CT_GUTTER='#3a3653'
CT_BORDER='#4a4566'    # unfocused pane frame

CT_BLUE='#6f9ef2'      # focus / primary
CT_CYAN='#76c3db'      # info / prompt
CT_MAGENTA='#bc9ae8'   # pointer / accent
CT_GREEN='#a6c06a'     # success
CT_YELLOW='#f2c94c'
CT_ORANGE='#f5993f'    # attention
CT_RED='#e5634d'       # error
CT_PINK='#ec7f9c'      # cloud edges
CT_TEAL='#5fa89a'      # river shadow

# desk_argb <#rrggbb> [alpha-hex] -> 0xAARRGGBB, the form sketchybar and borders take.
desk_argb() { printf '0x%s%s' "${2:-ff}" "${1#\#}"; }

# macOS has no timeout(1). By absolute path, so a service's PATH does not matter.
DESK_TIMEOUT=/opt/homebrew/bin/gtimeout

# Runtime state lives under ~/.cache/desk.
DESK_CACHE="$HOME/.cache/desk"
DESK_LOCKS_DIR="$DESK_CACHE/locks"

# desk_lock <dir> [stale_seconds] -> 0 if taken, 1 if someone else holds it.
# mkdir is atomic. The caller exits on 1 rather than waiting, so a burst of events
# or a held key cannot pile up processes. A lock older than stale_seconds is taken
# over, so a killed holder cannot wedge it. Its birth time is read with the `read`
# builtin, so checking it spawns nothing. Released on exit by one shared trap.
DESK_LOCKS=()

desk_lock() {
    local d="$1" stale="${2:-30}" now born
    printf -v now '%(%s)T' -1
    if [ -d "$d" ]; then
        born=0
        [ -r "$d/born" ] && { IFS= read -r born < "$d/born" || :; }
        case "$born" in ''|*[!0-9]*) born=0 ;; esac
        [ "$(( now - born ))" -gt "$stale" ] && { rm -f "$d/born" 2>/dev/null; rmdir "$d" 2>/dev/null; }
    fi
    [ -d "${d%/*}" ] || mkdir -p "${d%/*}" 2>/dev/null
    mkdir "$d" 2>/dev/null || return 1
    printf '%s\n' "$now" > "$d/born" 2>/dev/null
    DESK_LOCKS+=("$d")
    trap desk_release_locks EXIT INT TERM
    return 0
}

desk_release_locks() {
    local d
    for d in "${DESK_LOCKS[@]}"; do
        [ -n "$d" ] && { rm -f "$d/born" 2>/dev/null; rmdir "$d" 2>/dev/null; }
    done
    DESK_LOCKS=()
}

# desk_ensure_iterm -> 0 once iTerm2 answers AppleScript, 1 if it could not start.
# A window asked for while iTerm is still launching never appears, so a closed iTerm
# is opened and then polled: at most 20 tries, half a second apart.
desk_ensure_iterm() {
    local try
    /usr/bin/pgrep -qx iTerm2 && return 0
    /usr/bin/open -a iTerm || return 1
    for try in {1..20}; do
        "$DESK_TIMEOUT" 2 /usr/bin/osascript -e 'tell application "iTerm2" to count windows' \
            >/dev/null 2>&1 && return 0
        /bin/sleep 0.5
    done
    return 0
}
