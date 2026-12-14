# Status

yabai, skhd, sketchybar, borders, the btop theme and the keys sheet are built,
committed and running; Raycast is installed and configured in its own store.
`MANUAL-TEST.md` holds the checks that need a real key or click.

## Open threads, in the order they matter

1. **`yabai -m space --focus` does nothing on macOS 27.2.1** (decision 6). It
   returns 0 and stays put. Ctrl-Opt-h/-l moved to macOS's own shortcut
   (decision 16); Ctrl-Opt-N and Meh-h/-l still follow the window they move
   (2026-12-15). Unchecked: a click on a space number in the bar, which calls
   `space --focus` directly and so is probably dead.
2. **After every `brew upgrade yabai`**, in a real terminal pane: MANUAL-TEST.md
   Round 6a step 5 (the sudoers hash) and step 6 (`sudo
   yabai/patch-scripting-addition.sh && sudo yabai --load-sa`). Until both are done,
   opacity and space creation stop working (decision 6).
3. **Window dimming is configured but off.** `normal_window_opacity` is 1.0 in
   yabairc, so unfocused windows are not dimmed, though dimming was confirmed working
   on 2026-09-30. Lower it to turn dimming on, or leave it.
4. **Borders, for the user to choose.** With a 10pt gap there is room to outline
   inactive windows. Proposed: the focused window at 3pt `CT_ORANGE` and the others
   at 2pt `CT_BORDER` instead of transparent (decision 12). Show a screenshot before
   committing.
5. **Settings in apps' own stores, not files here**, for the user:
   - iTerm2: Profiles → Window → Style **No Title Bar**; Appearance → Tabs, untick
     "show tab bar even when there is only one tab"; close the spare `⌘2` tab.
   - Chrome: Customize Chrome → a custom frame colour, `CT_BG_DARK`.
   - VS Code: five settings that slim its chrome were offered, but
     `~/Library/Application Support/Code/User/settings.json` is the user's own and
     nothing was written. **Ask before editing it.** Colour overrides there would be
     another copy of the palette that preflight cannot see.
6. **MANUAL-TEST.md Round 6a step 7 is unticked**: Ctrl-Opt-N following its window,
   and a click on a space in the bar, both need a real key and a real click.
