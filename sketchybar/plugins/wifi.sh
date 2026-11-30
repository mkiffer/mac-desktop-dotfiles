#!/opt/homebrew/bin/bash
# The Wi-Fi item (sketchybarrc), on sketchybar's wifi_change event and on wake; no
# timer. $1 is the Wi-Fi device, looked up once by sketchybarrc (en1 on this Mac).
#
# Connected means the device has an address, and the label is that address. The
# network name is not available: since macOS 15 the SSID reads "<redacted>" to any
# process without Location Services, and sketchybar cannot be granted it.

. "${BASH_SOURCE[0]%/*}/../../lib/desk-lib.sh"

device=${1:-en0}
address=$("$DESK_TIMEOUT" 2 /usr/sbin/ipconfig getifaddr "$device" 2>/dev/null)

if [ -n "$address" ]; then
    item_settings=(icon=󰖩 icon.color="$(desk_argb "$CT_GREEN")" label="$address" label.drawing=on)
else
    item_settings=(icon=󰖪 icon.color="$(desk_argb "$CT_RED")" label.drawing=off)
fi
"$DESK_TIMEOUT" 2 /opt/homebrew/bin/sketchybar --set "$NAME" "${item_settings[@]}"
