# Notes: traps measured on this Mac

Things that behave in a way you would not guess, each found the hard way. They are
facts about macOS and the tools, not choices; the choices are in
[decisions.md](decisions.md).

## The lock screen stops skhd and can empty yabai's lists

With the Mac at the lock screen, loginwindow turns on secure keyboard entry. skhd
then exits at start (`/tmp/skhd_$USER.err.log`: "secure keyboard entry is enabled by
... 'loginwindow'! abort..") and launchd keeps respawning it, so preflight says "skhd
is not running". At the same time `yabai -m query --spaces` and `--displays` printed
only `[`, even after a yabai restart, while single queries (`--space 1`,
`--display`) still worked. Unlocking fixed both.

The empty lists may really be the Sidecar iPad connecting or dropping rather than
the lock: the first broken `--displays` output had an empty entry before the monitor.

**If skhd is down or yabai's lists are empty, check the skhd log for the
secure-input line and unlock before debugging further.**

## The iPad is a Sidecar display, not a stream

It is display 2, 1376x1032 points, west of the monitor, holding space 4 alone. yabai
can mis-track its windows (decision 10), and its space sits between the monitor's in
yabai's index order, which is why `warp-or-space.sh` counts spaces per display.

## skhd stops reloading

skhd is meant to reload skhdrc on save. Here it has twice kept running the old file,
and `skhd --reload` answered `could not open pid-file`. `skhd --restart-service`
fixes it. If an skhdrc edit does nothing, restart the service, then press a chord
that changed.

## The services' PATH is whatever they were installed with

`yabai --install-service` and `skhd --install-service` copy the installing shell's
PATH into their launchd plists; `brew services` writes its own, which includes
`/opt/homebrew/bin`. On this Mac all four plists have it, but a service installed
from a bare environment would not, and a bare `yabai` in a script would then work
from a shell and silently do nothing from a key. So every script names its binaries
by absolute path, and preflight sections 3 to 5 check the configs for it.

## With the menu bar showing, the bar looks broken rather than hidden

If the native menu bar's autohide is off, it covers sketchybar, and sketchybar skips
updating an item that is not on screen (`updates=when_shown`). So every item stays
empty: no spaces, no app, no clock.

## macOS 15 redacts the Wi-Fi network name

From macOS 15 the SSID reads `<redacted>` from `networksetup`, `ipconfig` and
`system_profiler` alike unless the asking app has Location Services, and sketchybar
cannot be granted it. Measured on 15.7.4. The bar shows the IP address instead.

## `yabai --load-sa` exiting 0 is not evidence

It exited 0 the first time while the injection had failed. Check
`yabai -m window --opacity 0.9` instead: it answers "an error with the
scripting-addition" when the addition is not loaded.

## JXA: `$.NSEventMaskAny` matches nothing

The Cocoa bridge returns it as the string `"9223372036854775807"`, which becomes
2^63 as a double, a mask that matches no event. The keys panel's first build
received nothing, not even its own activation, so it never got the keyboard. That
looked exactly like macOS 14's activation rules refusing a background process.
`Number.MAX_SAFE_INTEGER` works as the mask.

The bridge here also has no `initWithString:` for `NSAttributedString` ("is not a
function"); the panel styles an `NSTextView` by range instead.

## JXA: a CGColor through the bridge is killed on macOS 27

`layer.borderColor = nsColor.CGColor` fails pointer authentication inside
`-[CALayer setBorderColor:]` and the kernel kills osascript (`EXC_BAD_ACCESS`,
`EXC_ARM_PAC_FAIL`, SIGKILL). It worked on 26. Nothing is printed and the toggle
script still exits 0, so a press of Ctrl-Opt-/ just shows nothing; the evidence is
an `osascript-*.ips` in `~/Library/Logs/DiagnosticReports`. The panel draws its
border with an `NSBox` instead, which takes the `NSColor` itself. Keep `CGColor`
and other CF types off the bridge.

On 27 the panel is also never the key window when started from a shell
(`activateIgnoringOtherApps` no longer lets a background process take focus). From
the skhd press it was dismissed normally on 2026-12-13; if keys stop closing it, this
is the first place to look. A second Ctrl-Opt-/ closes it either way: the toggle
kills it by pid.

## A synthesized space shortcut needs the fn flag

macOS stores "Move left/right a space" as key 123/124 with modifiers `9437184`, which
is `0x900000`: Command (`0x100000`) and the secondary-fn flag (`0x800000`). It is not
Control, though it reads like it at a glance. A press posted without fn returns 0
and does nothing, and so does System Events' `key code 124 using command down`,
which has no way to add fn. A CGEvent with both flags, posted at the HID tap, does
switch (`skhd/focus-or-space.sh`). Check with a screenshot, not only with yabai.
On 2026-12-14 yabai's space query was right, but its own `space --focus` was the
thing that had stopped working.

## sudo needs a real terminal

A command run through Claude Code's `!` has no terminal, so sudo cannot ask for a
password and fails with `a terminal is required`. Run MANUAL-TEST.md Round 6a's sudo
steps in a real pane.

## Screenshots work

`screencapture -x` works from a session here since Screen Recording was granted
(2026-09-28), which is enough to check the bar and the border without a human.
