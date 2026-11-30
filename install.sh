#!/usr/bin/env bash
# Links this repo's configs into ~/.config: yabai, skhd, sketchybar, borders and
# btop's themes. The repo is the source of truth and there is no sync step, so an
# edit here is live on the next reload.
#
# Idempotent. It never overwrites a real file or directory at a target, and it
# repoints a symlink that is not its own only with --force.
#
# It does not create skhd/local.skhdrc or yabai/local.yabairc (decision 15). Without
# them the keys and rules they hold are simply absent, so it only says which is
# missing.
#
# bash 3.2 safe, like tests/preflight.sh: it must run before brew bash is installed,
# to say that it is missing.

set -u
REPO=$(cd "$(dirname "$0")" && pwd)
FORCE=0
[ "${1:-}" = "--force" ] && FORCE=1

BREW_PREFIX=$(brew --prefix 2>/dev/null || echo /opt/homebrew)
BREW_BASH="$BREW_PREFIX/bin/bash"

note() { printf '  %s\n' "$1"; }
did()  { printf '  \033[32m%s\033[0m %s\n' "$1" "$2"; }
warn() { printf '  \033[33m%s\033[0m %s\n' "$1" "$2"; }
stop() { printf '  \033[31m%s\033[0m %s\n' "$1" "$2"; }

printf '\n\033[1mdesktop install\033[0m\n'
printf '  repo         %s\n' "$REPO"
printf '  brew prefix  %s\n' "$BREW_PREFIX"

# --- prerequisites --------------------------------------------------------------
# Every script's shebang names brew bash by absolute path (/opt/homebrew on Apple
# Silicon), so the prefix in the shebangs must be the real one.
if [ ! -x "$BREW_BASH" ]; then
    stop "MISSING" "no bash at $BREW_BASH -- run: brew install bash"
    printf '\n  Nothing installed.\n\n'
    exit 1
fi
shebang=$(head -1 "$REPO/lib/desk-lib.sh")
if [ "$shebang" != "#!$BREW_BASH" ]; then
    stop "MISMATCH" "shebangs say '${shebang#\#!}' but brew bash is at $BREW_BASH"
    note "Retarget them before installing:"
    note "  grep -rlI --exclude-dir=.git '^#!.*/bin/bash' $REPO | xargs perl -pi -e 's{^#!.*/bin/bash}{#!$BREW_BASH}'"
    printf '\n  Nothing installed.\n\n'
    exit 1
fi

mkdir -p ~/.config

# --- links ----------------------------------------------------------------------
# link <path in repo> <live path>. A source that does not exist is skipped.
link() {
    src="$REPO/$1"; dst="$2"
    if [ ! -e "$src" ]; then note "skip     $2  (not in this checkout)"; return; fi

    if [ -L "$dst" ]; then
        cur=$(readlink "$dst")
        if [ "$cur" = "$src" ]; then did "ok      " "$dst"; return; fi
        if [ "$FORCE" -eq 0 ]; then
            stop "LINKED  " "$dst -> $cur"
            note "         not ours. Re-run with --force to repoint it."
            return
        fi
        ln -sfn "$src" "$dst"; did "repointed" "$dst"; return
    fi

    if [ -e "$dst" ]; then
        stop "EXISTS  " "$dst is a real file or directory, not a link"
        note "         Move it aside yourself, then re-run:"
        note "           mv '$dst' '$dst.pre-desktop'"
        return
    fi

    ln -s "$src" "$dst"; did "linked  " "$dst"
}

printf '\n'
# Whole directories: each tool looks for its config inside ~/.config/<name>/.
link yabai                         ~/.config/yabai
link skhd                          ~/.config/skhd
link sketchybar                    ~/.config/sketchybar
link borders                       ~/.config/borders
# btop: the themes directory only. btop rewrites btop.conf on every exit, so a linked
# btop.conf would have btop writing into the repo.
mkdir -p ~/.config/btop
link btop/themes                    ~/.config/btop/themes

# --- this Mac's own app keys ----------------------------------------------------
printf '\n'
for f in skhd/local.skhdrc yabai/local.yabairc; do
    if [ ! -e "$REPO/$f" ]; then
        warn "no local" "$f -- this Mac's own app keys and rules are not set"
        note "         To add some: cp '$REPO/$f.example' '$REPO/$f' and edit it."
    fi
done

printf '\n  Then: bash tests/preflight.sh\n\n'
