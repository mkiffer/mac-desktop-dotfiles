# Working in this repo

Every line here either prevents damage or says where to look. **Nothing here is a
summary** — this file is loaded into every session, so anything restated becomes a
second place for it to drift. Facts live in one place and this file points at it.

## Start here

```bash
bash tests/preflight.sh
```

It prints its own pass count. **Do not hardcode that number anywhere**, including
here. If it is clean, `docs/status.md` says what is open; `MANUAL-TEST.md` holds the
checks that need a human. The decisions are numbered in `docs/decisions.md` and the
comments cite them by number; measured traps are in `docs/notes.md`.

## The repo IS the machine

`~/.config/yabai`, `~/.config/skhd`, `~/.config/sketchybar`, `~/.config/borders` and
`~/.config/btop/themes` are **symlinks into this repo** — `install.sh` made
them. An edit is live on the next reload, and `git checkout` is the undo. Which
reload each one needs is at the top of its file.

## The local files are never committed

`skhd/local.skhdrc` and `yabai/local.yabairc` hold this Mac's own app keys and window
rules, and `.gitignore` keeps them out of the tree (decision 15). **Never `git add`
them, never `git add -f`, and never copy a line out of them into a tracked file.**
What goes in the tracked tree is the `.example` beside each. A local file that does
not parse takes every chord in skhdrc with it; decision 15 says why.

## bash 5, by absolute path, in every shebang

macOS ships bash **3.2**. Every script here is `#!/opt/homebrew/bin/bash`, because
launchd starts yabai, skhd, sketchybar and borders without a login shell.
`tests/preflight.sh` and `install.sh` are the exceptions and must stay
3.2-safe: their job includes running before brew bash exists.

## Every binary by absolute path

A service's PATH is whatever its plist was given at install (`docs/notes.md`). A bare
`yabai` works from a shell and **silently does nothing from a key** under a bare
one. Preflight sections 3 to 5 hold the configs to it.

## No literal tab in any file

The tooling that maintains this repo turns a real tab in a command string into an
underscore. Write `$'\t'`. Preflight fails on any literal tab.

## Bound the spawn rate

An item with `update_freq` is a spawn rate, all day. The bar is event-driven, the
clock and CPU are its only timers, and preflight section 4 refuses anything faster
than the 30s decision 11 gives. `sketchybar/plugins/spaces-and-app.sh` takes a
`desk_lock` that **exits** rather than queues, because a burst of signals arrives at
once; its header says how the last one is not lost. It parses yabai's JSON in bash
to avoid a jq per event; measure before adding a process there. Every external call
in the bar has a timeout (`$DESK_TIMEOUT`, `lib/desk-lib.sh`).

## Alt and Alt-Shift belong to the terminal

Option is the terminal's Meta layer and tmux binds it. skhd grabs globally, so a
chord of only Option, or Option and Shift, silently takes a key from tmux. Decision 2
has the layers; preflight section 3 refuses the chord, in skhdrc and in the local
file. The same holds for any hotkey set in Raycast's own store, which no check can
see (decision 4).

## Check for the lock screen before debugging

A locked Mac stops skhd at start and can empty yabai's list queries.
`docs/notes.md` has what it looks like. Unlock, then debug.

## A check that cannot fail is worse than none

`tests/BROKEN-ON-PURPOSE.md` records every check here being made to fail by
breaking its subject, and `tests/mutation-test.sh` re-runs those mutations.
**Add to both whenever you add a check**, and confirm the mutation actually landed.
A check turns out to be inert when the mutation did not apply, when it applied and
changed nothing, when the harness destroyed the subject before the assertion, or when
it matched a comment rather than code. Preflight drops comment lines before scanning
a config for exactly that reason.
