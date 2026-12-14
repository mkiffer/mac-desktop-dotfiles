# Manual acceptance run

Everything that needs a real key, a real click or Recovery. Run
`bash tests/preflight.sh` first and only come here if it is clean. Decision numbers
are `docs/decisions.md`'s.

## Round 0 — the app keys, once

- [ ] **Ctrl-Opt-B / C / S** bring Chrome, Claude and System Settings forward, and
      **Ctrl-Opt-V / W** the VPN client and the remote-desktop app named in
      `skhd/local.skhdrc` (gitignored; decision 15), launching any that are not
      running. All five are on the keys sheet, Ctrl-Opt-/, in its *apps* section.
      **Ctrl-Opt-Return** opens a plain terminal from any app.
      **Ctrl-Opt-G** flips the window gaps between large and small, and back.

## Round 6 — the window manager

skhd grabs keys system-wide, and neither `expect` nor `tmux send-keys` reaches that
layer. `osascript` can, but only with an Accessibility grant of its own, which is
not worth opening for a test. So this round is by hand.

- [x] On a tiled space, `Ctrl-Opt-h` / `Ctrl-Opt-l` move focus between windows
      (2026-09-27). This proves skhd has Accessibility and reaches yabai.
- [x] On the edge window of a space, `Ctrl-Opt-l` slides to the next space and
      `Ctrl-Opt-h` back, with Ctrl and Opt still held (decision 16, 2026-12-15). The script
      switches when run from a shell; this checks that the held keys do not spoil
      the posted Cmd-fn-arrow.
- [ ] Inside tmux, `Alt-h` / `Alt-l` still move between panes. skhd must not have
      taken them; preflight section 3 checks the file, and this checks the keyboard.
- [ ] `Ctrl-Opt-f` fills the screen and returns; Ctrl-drag moves a window.
- [ ] From the Moonlander (decision 2): the right middle thumb plus the left green
      thumb and `h`/`l` move focus; Esc/Hyper and `h`/`l` swap; the left red thumb,
      once Oryx makes it Meh, and `h`/`l` warp; and Option-Shift-] types `’` in a
      text field.
- [ ] The same from the iPad over Jump Desktop.
- [ ] **Meh-l** on the rightmost window of a space: it goes to the next space and
      you follow; on the last space a new one is made, unless it was alone there.
      **Meh-h** on the leftmost brings it back (decision 8). Checked 2026-11-08 by
      script and by a synthesized Meh-l through skhd; the Moonlander's own thumb is
      still to do.
- [ ] From Chrome, with no terminal in front, `Ctrl-Opt-/` shows the keys sheet in
      the middle of the screen, and `Esc` closes it (decision 13). This passed on
      2026-10-03 with chords sent by `osascript` System Events from a Claude Code
      pane, so that route does reach skhd here. This step is for a real keyboard,
      and for the iPad.
- [ ] **The local files took** (decision 15), after `skhd --restart-service` and
      `yabai --restart-service`: `Ctrl-Opt-V` and `Ctrl-Opt-W` open the two apps in
      `skhd/local.skhdrc`; `grep 'load directive' /tmp/skhd_$USER.err.log` finds no
      "could not open file" line from this restart; and the VPN client's window
      floats (`yabai -m query --windows --window` on it reads `"is-floating":true`).
      Then move `skhd/local.skhdrc` aside, restart skhd, and `Ctrl-Opt-h` still
      moves focus: a missing file must cost only those two keys. Put it back.

To undo this round: `rm ~/.config/yabai ~/.config/skhd`, then `skhd --stop-service`
and `yabai --restart-service`, which leaves yabai floating everything.

## Round 6a — SIP partly off, for yabai's scripting addition

Decision 6. The steps are yabai's wiki's for Apple Silicon on macOS 13 and later,
checked against yabai 7.1.25 on macOS 15.7.4. Recovery cannot be driven from a
session, and neither can a sudo password, so steps 1-4 are yours. Steps 5 and 6 must
run in a real terminal pane (docs/notes.md, "sudo needs a real terminal").

1. [x] Shut down. Press and hold the power button until "Loading startup options"
       appears, then Options → Continue. Log in if asked.
2. [x] Utilities → Terminal, and run exactly this. It leaves SIP partly on;
       `csrutil disable` would turn off more than yabai needs. The warning it
       prints is expected.
       ```
       csrutil enable --without fs --without debug --without nvram
       ```
3. [x] Restart into macOS, then run this in a terminal and restart once more:
       ```
       sudo nvram boot-args=-arm64e_preview_abi
       ```
4. [x] `csrutil status` reads `disabled` or `unknown` (the latter is normal on 15),
       and `nvram boot-args` shows `-arm64e_preview_abi`.
5. [x] The sudoers entry that lets yabai load its addition without a password. It
       pins yabai's SHA-256, so **re-run it after every `brew upgrade yabai`**.
       ```
       echo "$(whoami) ALL=(root) NOPASSWD: sha256:$(shasum -a 256 /opt/homebrew/bin/yabai | cut -d " " -f 1) /opt/homebrew/bin/yabai --load-sa" | sudo tee /private/etc/sudoers.d/yabai
       ```
6. [ ] The addition loads. Without the patch every attempt fails with
       `(os/kern) protection failure` in `/tmp/yabai_$USER.err.log`. Run this, and
       again after every `brew upgrade yabai`:
       ```
       sudo ~/projects/mac-desktop-dotfiles/yabai/patch-scripting-addition.sh && sudo yabai --load-sa
       ```
       Then `yabai -m window --opacity 0.9` returns 0 rather than "an error with the
       scripting-addition". Confirmed on 2026-09-30; the box is the user's.
7. [ ] Ctrl-Opt-2 sends a window to space 2 and goes with it (decision 7); a click
       on a space number in the bar switches to it. Both need a real key or click.

To undo it: steps 1-2 with plain `csrutil enable`, then `sudo nvram -d boot-args`,
`sudo rm /private/etc/sudoers.d/yabai`, and
`sudo rm -rf /Library/ScriptingAdditions/yabai.osax` for the patched loader. An
Apple Store repair also re-enables SIP.

## Rolling back

The links `install.sh` made, and the services that read them:

```bash
rm ~/.config/yabai ~/.config/skhd ~/.config/sketchybar ~/.config/borders ~/.config/btop/themes
skhd --stop-service; yabai --stop-service
brew services stop sketchybar; brew services stop borders
```

Then turn the native menu bar's autohide off again (decision 11), or nothing covers
the gap the bar leaves. Round 6a's own undo puts SIP back.
