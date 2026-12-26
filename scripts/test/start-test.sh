#!/bin/sh
# The Gallery starts and draws on the oldest iPhone simulator this Mac has. An app that links a library which that one
# lacks dies at launch there, and nowhere newer.
#   sh scripts/test/start-test.sh
set -e
cd "$(dirname "$0")/../.."
oldest='[.devices | to_entries[] | (.key | capture("SimRuntime.iOS-(?<a>[0-9]+)-(?<b>[0-9]+)$")) as $v
  | {os: [($v.a|tonumber), ($v.b|tonumber)], runtime: .key, phone: (.value | map(select(.name | startswith("iPhone")))[0])}
  | select(.phone)] | sort_by(.os)[0] | "\(.runtime) \(.phone.deviceTypeIdentifier) iOS \(.os[0]).\(.os[1])"'
set -- $(xcrun simctl list devices available -j | jq -r "$oldest")
echo "The Gallery on the oldest simulator here: $3 $4"
# A simulator of its own, gone afterwards: the ones that are there may be somebody's.
id=$(xcrun simctl create "Vein start test" "$2" "$1")
trap 'xcrun simctl shutdown "$id" 2>/dev/null || true; xcrun simctl delete "$id"' EXIT
./vein build gallery sim
app=build/sim/Gallery.app
bundle=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' $app/Info.plist)
xcrun simctl boot "$id"
xcrun simctl bootstatus "$id" >/dev/null
xcrun simctl install "$id" $app
log=$(mktemp)
xcrun simctl launch --console --terminate-running-process "$id" "$bundle" >"$log" 2>&1 &
launch=$!
# Until the frame is there or the app is gone, since a new simulator's first launch takes what it takes, and no longer than
# five minutes. The time is printed, to see it creep.
began=$(date +%s)
drawn=
while [ $(($(date +%s) - began)) -lt 300 ]; do
  grep -q 'BloodStart: ' "$log" && { drawn=1; break; }
  kill -0 $launch 2>/dev/null || break
  sleep 1
done
echo "Waited $(($(date +%s) - began)) s after the launch."
xcrun simctl terminate "$id" "$bundle" 2>/dev/null || true
wait $launch 2>/dev/null || true
if [ -z "$drawn" ]; then
  tail -30 "$log" >&2
  echo "The Gallery drew no first frame there." >&2
  exit 1
fi
grep -o 'BloodStart: .*' "$log"
