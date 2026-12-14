# Decisions

Why the setup is the way it is. Comments in the code cite these by number
("decision 6"). They were measured on one Mac (Apple Silicon, macOS 15.7.4, yabai
7.1.25 at the time), so read them for the reasoning rather than as instructions for
yours. Measured traps that are not choices are in [notes.md](notes.md).

Until the split from the `claude-cockpit` repo in 2026-11 these were numbered 16-28
in that repo's README; the old numbers are listed at the end.

## Keyboard

### 1. Option is the key beside Space, set by the keyboard's own switch

The Keychron K2 HE in Windows mode sends Ctrl, Win, Alt along the bottom row, which
macOS reads as Ctrl, Cmd, Opt. The Cmd/Opt swap once saved for it in System Settings
should be restored to default: if macOS re-applies it after a reconnect, it undoes
the switch. One mechanism, not two that cancel. (When checked, the saved swap was not
even in effect: `hidutil property --matching '{"ProductID":0xe20}' --get
UserKeyMapping` read `(null)` while the pane showed it set.)

### 2. skhd has three layers, all off the terminal's keys

| Layer | Modifiers | Used for |
|---|---|---|
| desktop | Ctrl-Opt | focus, size, shape, spaces, apps |
| Meh | Ctrl-Opt-Shift | warp |
| Hyper | Ctrl-Opt-Shift-Cmd | swap, restart yabai |

Option is the terminal's Meta layer (iTerm sends Esc+) and tmux binds it. skhd grabs
globally, so any overlap silently takes a key from tmux. Preflight section 3 refuses
any chord made only of Option and Shift, in skhdrc and in the local file.

The layout suits a ZSA Moonlander: its right middle thumb is Alt and drives tmux
alone; adding the left green thumb (Ctrl) makes it the desktop layer; Meh (left red
thumb) and Hyper (Esc/Hyper) are one key each, so the right hand stays on hjkl.

Rejected:

- **Cmd-Opt**: takes Chrome's DevTools, Finder's move and Hide Others, and Cmd
  reaches a remote-desktop app as the Windows key.
- **A Ctrl-Shift hold on the space bar**: it would share a key with tmux's prefix,
  Alt-Space.
- **Opt-Shift** (in use 2026-10-11 to 10-27): easier on the Keychron, but it cost
  Option-Shift+letter in every app, both the characters and any shortcut on them.
  Ctrl-Opt was in use before that and came back once both keys were under a thumb.

### 3. The mouse modifier is Ctrl

yabai takes modifier+click for itself, so the chosen modifier loses its own click.
Cmd would cost Cmd-click in the browser and iTerm; Alt would cost iTerm's cursor move
and block selection; the Keychron's Fn never reaches macOS. Ctrl-click is only a
secondary click, and the mouse has a right button.

### 4. Raycast opens on Ctrl-Opt-Space, and skhd must not bind that chord

Raycast's suggested Option-Space arrives through iTerm as tmux's `M-Space`.
Cmd-Space was passed over because iPadOS keeps it for its own Spotlight, so it never
reaches the Mac through Jump Desktop. Raycast keeps its hotkeys in its own store,
which preflight cannot see, so any hotkey added there must follow decision 2 by hand:
never Option or Option-Shift alone. Raycast's windows float by rule, and its window
management commands stay unbound because yabai owns placement.

## Windows

### 5. bsp everywhere, with gaps; fixed-size and transient windows float by rule

The gaps are 10 points (see decision 9 for the toggle). The float rules are in
`yabai/yabairc`, plus this Mac's own in `yabai/local.yabairc` (decision 15). One
of them is for an app this repo does not ship: claude-cockpit's artifact viewer,
`claude-webview`, which places its own window over the terminal (decision 32 there).

### 6. SIP is partly off for yabai's scripting addition, which loads only after a patch

The addition is needed for window opacity and for creating spaces. Until macOS
27.2.1 it was **not** needed for focusing a space: `yabai -m space --focus 2`
switched space with the injection failing. On 27.2.1 (26B131) with yabai 7.1.25,
`space --focus` returns 0 and does nothing, with the addition loaded or not, and a
restart of yabai does not help. Ctrl-Opt-h and -l no longer depend on it
(decision 16). Ctrl-Opt-N and Meh-h/-l still follow their window (confirmed by hand
2026-12-15): the window they move stays focused and macOS goes to it. A click on
the bar calls `space --focus` with no window to follow, so it is likely dead.

What is in effect:

- `csrutil enable --without fs --without debug --without nvram` and the
  `-arm64e_preview_abi` boot argument, per yabai's wiki (MANUAL-TEST.md Round 6a,
  with the undo). `csrutil status` reads "unknown (Custom Configuration)";
  `sysctl kern.bootargs` shows the flag.
- A sudoers rule so `sudo -n yabai --load-sa` needs no password. It is pinned to
  yabai's SHA-256.
- `yabai/patch-scripting-addition.sh`. Without it every injection failed with
  `could not spawn remote thread: (os/kern) protection failure` /
  `scripting-addition failed to inject payload into Dock.app!` in yabai's error log.
  The loader's arm64e slice is pointer-auth ABI v1 (capabilities `0x81`) and Dock.app
  is v0 (`0x80`); the kernel refuses v1 code into a v0 process (`otool -f` on the
  loader, `otool -h` on the Dock). The script rewrites the byte to `0x80` and
  re-signs (yabai issue #2686). After it, `sudo yabai --load-sa` injects and
  `yabai -m window --opacity 0.9` returns 0.

**Every `brew upgrade yabai` needs two things re-run by hand**: the sudoers rule
(Round 6a step 5), because the hash changes, and the patch (step 6), because
`--load-sa` reinstalls an unpatched loader whenever yabai's version changes. Until
both are done, opacity stops working. No preflight check can see a stale sudoers
rule: the file is root-only, and `sudo -n -l` approves any path for an admin account.

SIP was "stays on" until 2026-09-28; the injection failed until the patch on
2026-09-30.

### 7. Send-to-space is Ctrl-Opt-N, and it follows the window twice over

Two modifiers and a number, not three, because three was too far a reach.
`skhd/send-to-space.sh` focuses the target space, and if yabai refuses, focuses the
moved window by id so macOS switches to its space. A press that moved the window
without following was reported once and never reproduced, from a shell or through
`zsh -c` with launchd's bare environment. So every press is logged to
`~/.cache/desk/send-to-space.log` (last 50). **The next real press that fails to
follow is the evidence; read that log before guessing.**

### 8. Meh-h / Meh-l carry a window across spaces

`skhd/warp-or-space.sh` warps as before; with no window that way, the window goes
to the space beside on the same display, and east of the last space a new one is
made. A window alone in the last space makes no new space, so a held key cannot pile
up empty ones. West of the first does nothing. Native full-screen spaces are skipped.
It hands over to `send-to-space.sh`, so these presses are in the same log.

### 9. Ctrl-Opt-G flips the gaps between 10 and 5

10 suits the desk monitor and 5 the iPad. `skhd/toggle-gaps.sh` reads the current
size back from yabai, so there is no state file to drift, and a yabai restart goes
back to yabairc's 10. It sets every space at once. The iPad turned out to be a Sidecar
display of its own (notes.md), so per-display gaps are possible; they are not built.

### 10. A click on the wallpaper does not reveal the desktop

Ctrl-Opt-H once swept every window aside from space 4, the iPad. yabai listed the
window there as `is-visible: false`, so focus-west found no window on that display
and focused the display itself. The wallpaper took that as a click, and macOS's
*Click wallpaper to reveal desktop* was at its default, Always. It is now **Only in
Stage Manager** (System Settings → Desktop & Dock), and preflight section 3 requires
`EnableStandardClickToShowDesktop` to be an explicit 0.

## Bar and border

### 11. sketchybar is the top bar, and the native menu bar autohides

It shows the spaces (lit when focused, dotted when they hold windows), the front app,
Wi-Fi, CPU and a clock. The space numbers are what macOS never shows for Ctrl-1..9.
Clicking a space focuses it.

It is event-driven: `plugins/spaces-and-app.sh` runs on space and app switches, on
yabai's window signals and on send-to-space; Wi-Fi runs on sketchybar's
`wifi_change`. The clock and CPU are the only timers, at 30s, and preflight section 4
allows nothing faster. Wi-Fi shows the IP address, not the network name, because
macOS 15 redacts the SSID (notes.md).

The menu bar's autohide is a System Settings value, not a file here: Control Centre →
Automatically hide and show the menu bar → Always. With it off the bar looks broken
rather than hidden (notes.md). The palette is read at start: after a theme change,
`sketchybar --reload`.

### 12. The focused window gets a border; title bars stay as each app draws them

macOS has no setting for other apps' title bars, and the tools that recolour them
inject code into every app and break on most macOS updates, even with SIP partly
off. JankyBorders (`borders/bordersrc`) draws a 2pt `CT_ORANGE` border round the
focused window in any app. Other windows get a transparent border, because when this
was set the window gap was 1 and borders on every window would have overlapped. The
gap is now 10, so outlining them is an open choice (status.md). The palette is read
at start: after a theme change, `brew services restart borders`.

## Keys and apps

### 13. Ctrl-Opt-/ shows every chord in a panel, from any app

For the moment the terminal is not open (in Chrome, with the resize keys forgotten).
The same chord, any key, a click, or switching away closes it, and so does 120s of
nothing. `/` is the `?` key.

- **Nothing on it is typed twice.** `skhd/keys-sheet-rows.sh` reads the chords from
  skhdrc (following its `.load`) at every press, the mouse from yabairc's
  `mouse_modifier`, and Ctrl-1..N from macOS's hotkey plist. What it adds is the
  English for each command; a command it has no English for shows as `? <command>`,
  and preflight section 3 fails on that and on any chord the sheet drops.
- **The window is JXA** (`skhd/keys-sheet-panel.js` under `osascript -l
  JavaScript`): a Cocoa panel with accessory policy (no Dock icon), on every space
  including full-screen ones. yabai does not tile it. It needs nothing installed or
  built.
- `skhd/keys-sheet-toggle.sh` is the toggle: a lock that exits rather than waits,
  and a `gtimeout 130` backstop behind the panel's own 120s.

Two bridge traps cost time building it; they are in notes.md.

### 14. Apps have Ctrl-Opt keys, and Ctrl-Opt-Return is a plain terminal

`b` Chrome, `c` Claude desktop, `s` System Settings, `i` iTerm, `m` btop, plus `v`
a VPN client and `w` a remote-desktop app in the local file (decision 15). Each is
`/usr/bin/open -a`: it focuses the app, or launches it, and macOS goes to its space.
No yabai rule pins any of them to a space.

`Return` opens a plain iTerm window from any app (`skhd/plain-window.sh`), never the
cockpit, even when the cockpit has no window. A lock that exits keeps a held chord to
one window. A closed iTerm is launched first and waited for: before that, the chord
did nothing with iTerm closed.

### 15. This Mac's own app keys live in gitignored local files

So the repo can be public without naming the apps this Mac runs (2026-11-29).
`skhd/local.skhdrc` holds `v` and `w`, pulled in by `.load "local.skhdrc"` in
skhdrc's apps section; `yabai/local.yabairc` holds the VPN client's float rule,
sourced by yabairc if readable. Each has a committed `.example` with placeholder apps.

From skhd 0.3.9's `parse.c`:

- a relative `.load` is read from the directory of the path skhd opened skhdrc by,
  `~/.config/skhd`, the link into this repo;
- a **missing** file costs one warning in skhd's log and nothing else, so a fresh
  clone needs no empty one;
- a loaded file that does **not parse** frees the whole mode map: every chord in
  skhdrc goes with it, Hyper-R included.

So preflight section 3 holds the local files, when they exist, to skhdrc's rules plus
one more: every line is a comment, blank, or a plain chord. The keys sheet expands
the file at the `.load`, so its chords appear in the apps section.

### 16. Ctrl-Opt-h / -l reach the space beside through macOS's own shortcut

After the macOS 27.2.1 update `yabai -m space --focus` stopped switching (decision 6),
so at the edge of a space Ctrl-Opt-h and -l did nothing (2026-12-14).
`skhd/focus-or-space.sh` focuses the window that way as before; with none, it presses
macOS's "Move left/right a space" shortcut instead of asking yabai. That shortcut is
Cmd-fn-arrow on this Mac (`com.apple.symbolichotkeys` 79 and 81, modifiers
`9437184`), and switching through it needs no scripting addition and no yabai
support for the Dock of the day. yabai still sees the new space.

The key is posted as a CGEvent with both flags. A synthesized press without fn does
nothing (docs/notes.md). If the script's key or flags stop matching what macOS
binds, the press does nothing silently, so preflight section 3 compares them.

The cost is Apple's slide animation, and the shortcut stays bound in macOS: Cmd-arrow
in an app that uses it for start and end of line was already taken before this.

## Old numbers

| Old (cockpit README) | New |
|---|---|
| 16 | 1 |
| 17 | 2 |
| 18 | 5 |
| 19 | 6 |
| 20 | 3 |
| 21 | 4 |
| 22 | 11 |
| 23 | 12 |
| 27 | 13 |
| 28 | 14 (app keys), 15 (local files), 7 (send-to-space), 8 (warp across), 9 (gaps), 10 (wallpaper click) |

24 and 25, the editor window, stayed with the cockpit.
