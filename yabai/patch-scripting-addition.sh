#!/opt/homebrew/bin/bash
# Make yabai's scripting addition injectable into the Dock on macOS 15 (decision 6).
# Run as root, then load the addition:
#     sudo ~/projects/mac-desktop-dotfiles/yabai/patch-scripting-addition.sh && sudo yabai --load-sa
#
# The loader's arm64e slice is built for pointer-auth ABI v1 (capabilities 0x81) and
# Dock.app is ABI v0 (0x80). The kernel refuses v1 code in a v0 process, which shows
# as "could not spawn remote thread: (os/kern) protection failure" in yabai's error
# log. The code is the same under both ABIs, so rewriting the byte to 0x80 and
# re-signing is enough. Diagnosis by Razboy20:
#     https://github.com/asmvik/yabai/issues/2686
#
# `yabai --load-sa` reinstalls the loader whenever yabai's version changes, so re-run
# this after every `brew upgrade yabai`, with MANUAL-TEST.md Round 6a step 5.
# Idempotent: a patched loader has no 0x81 slice and is left alone.
# Undo: `sudo rm -rf /Library/ScriptingAdditions/yabai.osax && sudo yabai --load-sa`.
set -euo pipefail

loader=/Library/ScriptingAdditions/yabai.osax/Contents/MacOS/loader
[[ -f $loader ]] || { echo "no loader at $loader -- run 'sudo yabai --load-sa' first" >&2; exit 1; }
(( EUID == 0 )) || { echo "run as root (sudo)" >&2; exit 1; }

# Index and file offset of the fat slice whose capabilities are 0x81.
read -r index offset < <(otool -f "$loader" | awk '
    /^architecture/        { i = $2; f = 0 }
    /capabilities 0x81/    { f = 1 }
    f && /offset/          { print i, $2; exit }') || true

if [[ -z ${offset:-} ]]; then
    echo "already patched: no slice of $loader has caps 0x81"
    exit 0
fi

# The capability byte appears twice. In the fat header (8 bytes, then 20 per
# fat_arch) cpusubtype is big-endian at +4, so its top byte is at +4. In the slice's
# own Mach-O header cpusubtype is little-endian at +8, so its top byte is at +11.
printf '\x80' | dd of="$loader" bs=1 seek=$(( 8 + index * 20 + 4 )) count=1 conv=notrunc 2>/dev/null
printf '\x80' | dd of="$loader" bs=1 seek=$(( offset + 11 )) count=1 conv=notrunc 2>/dev/null
codesign -f -s - "$loader"

otool -f "$loader" | grep -q 'capabilities 0x81' && { echo "patch did not land" >&2; exit 1; }
echo "patched slice $index of $loader to caps 0x80 and re-signed"
