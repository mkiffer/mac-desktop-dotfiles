# mac-desktop-dotfiles

The window manager, keyboard layer, menu bar and window border for one Mac, kept as
a git repo that the live config links into. It is a personal setup published for
reference: the choices were measured on that Mac and that keyboard, so read
[docs/decisions.md](docs/decisions.md) for the reasoning rather than copying them
wholesale.

## What it does

- **Tiling** with [yabai](https://github.com/asmvik/yabai): every space is bsp, with
  10pt gaps; fixed-size and transient windows float.
- **Keys** with skhd, on three layers that
  stay off Option and Option-Shift, which belong to the terminal and tmux.
- **A top bar** with [sketchybar](https://github.com/FelixKratz/SketchyBar) in place
  of the native menu bar: spaces, front app, Wi-Fi, CPU and a clock. It is
  event-driven; only the clock and CPU poll, every 30s.
- **A border** round the focused window with
  [JankyBorders](https://github.com/FelixKratz/JankyBorders).
- **A keys sheet**: Ctrl-Opt-/ shows every chord in a panel over any app, read from
  the config at each press, so it never goes stale.
- **One palette**, Catppuccin Mocha, shared by the bar, the border, the keys sheet and a
  btop theme.

## Requirements

- Apple Silicon Mac with Homebrew at `/opt/homebrew`. Every script's shebang is
  `#!/opt/homebrew/bin/bash`; `install.sh` stops if brew bash lives elsewhere and
  prints the command to retarget them.
- `brew install bash coreutils jq asmvik/formulae/skhd asmvik/formulae/yabai
  felixkratz/formulae/sketchybar felixkratz/formulae/borders btop`
  and `brew install --cask font-caskaydia-cove-nerd-font`.
- skhd and yabai need Accessibility (System Settings → Privacy & Security).
- In System Settings: the menu bar set to hide automatically, and *Click wallpaper
  to reveal desktop* set to Only in Stage Manager (decisions 10 and 11).
- **Optional:** window opacity and creating spaces need yabai's scripting addition,
  which needs SIP partly disabled and, on macOS 15, a patch to the loader. Everything
  else works without it. MANUAL-TEST.md Round 6a has the steps and the undo
  (decision 6).

## Install

```bash
git clone <this repo> ~/projects/mac-desktop-dotfiles
cd ~/projects/mac-desktop-dotfiles
./install.sh            # links ~/.config/{yabai,skhd,sketchybar,borders,btop/themes}
```

`install.sh` is idempotent. It refuses to overwrite a real file or directory at any
of those paths, and repoints a symlink that is not its own only with `--force`.
Because the live paths are links, an edit in the repo is live on the next reload.

Then start the services: `yabai --start-service`, `skhd --start-service`,
`brew services start sketchybar`, `brew services start borders`. For btop, set
`color_theme = "catppuccin-mocha"` in `~/.config/btop/btop.conf` (btop owns that file).

**This Mac's own app keys are not in the repo.** Make yours from the examples:

```bash
cp skhd/local.skhdrc.example skhd/local.skhdrc
cp yabai/local.yabairc.example yabai/local.yabairc
```

Both are gitignored. Without them nothing breaks; their keys and rules are simply
absent. A `local.skhdrc` that does not parse takes every chord with it (decision 15),
so keep it to plain chord lines.

## Keys

| Chord | Does |
|---|---|
| Ctrl-Opt h j k l | focus window; h/l fall through to the space beside |
| Ctrl-Opt-Shift h j k l (Meh) | warp window; h/l carry it to the next space, making one past the last |
| Ctrl-Opt-Shift-Cmd h j k l (Hyper) | swap with neighbour |
| Ctrl-Opt [ / ] / = | shrink split / grow split / even out the space |
| Ctrl-Opt f / t / e / r | fill the space / float centred / flip split / rotate 90° |
| Ctrl-Opt g | gaps 10 ⇄ 5 |
| Ctrl-Opt x | close window |
| Ctrl-Opt 1-5 | send window to that space and follow it |
| Ctrl-Opt b / c / s / i | Chrome / Claude / System Settings / iTerm |
| Ctrl-Opt Return | new plain-shell iTerm window |
| Ctrl-Opt m | btop window |
| Ctrl-Opt / | the keys sheet |
| Hyper r | restart yabai |
| Ctrl-drag / Ctrl-right-drag | move / resize a window; drop on another to swap |
| Ctrl-Opt Space | Raycast (set in Raycast, not here) |

Ctrl-1..9 is macOS's own "switch to Desktop N". `skhd/skhdrc` is the source of truth;
Ctrl-Opt-/ shows what it actually binds, local keys included.

## How it fits together

- **yabai** (`yabai/yabairc`) does the layout and has no keys. It loads the
  scripting addition when it can, and adds signals that fire sketchybar's custom
  `windows_changed` event when a window opens, closes, hides or shows.
- **skhd** (`skhd/skhdrc`) turns chords into yabai commands, or into the scripts
  beside it for anything more than one call: `send-to-space.sh`,
  `warp-or-space.sh`, `toggle-gaps.sh`, `plain-window.sh`, `btop-window.sh` and the
  three `keys-sheet-*` files.
- **sketchybar** (`sketchybar/sketchybarrc`) builds the bar once at start. One
  script, `plugins/spaces-and-app.sh`, redraws the spaces and the front app on
  space, app and window events; a lock that exits rather than waits keeps a burst of
  events to two yabai queries.
- **borders** (`borders/bordersrc`) draws the focus border.
- **`lib/desk-lib.sh`** is sourced by all of these for the palette (`CT_*`), the
  `gtimeout` path, a lock (`desk_lock`) and a colour helper. Its `CT_*` lines are a
  copy of the `claude-cockpit` repo's `claude-theme.sh`, so this repo works without
  the cockpit; preflight compares the two when the cockpit is installed.

Every binary is called by absolute path, so the scripts do not depend on the PATH
each service was installed with (docs/notes.md).

## Layout

```
yabai/        yabairc, the local rules example, the scripting-addition patch
skhd/         skhdrc, the local keys example, the scripts the chords run
sketchybar/   sketchybarrc and plugins/ (one script per item)
borders/      bordersrc
btop/themes/  the btop theme
lib/          desk-lib.sh, shared by all of the above
tests/        preflight.sh, mutation-test.sh, BROKEN-ON-PURPOSE.md
docs/         decisions.md, notes.md (measured traps), status.md (open threads)
MANUAL-TEST.md  the checks that need a real key, click or Recovery
```

## Tests

```bash
bash tests/preflight.sh          # everything checkable without a keyboard
bash tests/mutation-test.sh      # breaks each check's subject in a scratch copy
```

Preflight lints every script, checks the configs against each other and against
the rules above, and checks that the services are running. The rig shows each check
can still fail; `tests/BROKEN-ON-PURPOSE.md` records every check being broken on
purpose. Neither touches the live system. `MANUAL-TEST.md` covers the rest.

## Rolling back

```bash
rm ~/.config/yabai ~/.config/skhd ~/.config/sketchybar ~/.config/borders ~/.config/btop/themes
skhd --stop-service; yabai --stop-service
brew services stop sketchybar; brew services stop borders
```

Then turn the menu bar's autohide off again, or nothing fills the gap the bar
leaves. MANUAL-TEST.md Round 6a has the undo for SIP and the scripting addition.

## Licence

MIT. This repo was split out of `claude-cockpit` in 2026-11; the git history before
that lives there.
