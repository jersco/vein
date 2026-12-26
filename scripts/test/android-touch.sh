#!/bin/bash
# Plays a finger on the Gallery on the phone or emulator adb sees, and fails when a check of scripts/test/android-touch.mjs does.
# It runs the Gallery from `vein dev`, whose door the finger is played through, and stops it again at the end.
# usage: bash scripts/test/android-touch.sh [PORT]
set -euo pipefail
here=$(cd "$(dirname "$0")/../.." && pwd)
port=${1:-8717}
tool=${ADB:-${ANDROID_HOME:+$ANDROID_HOME/platform-tools/adb}}
tool=${tool:-adb}
command -v "$tool" >/dev/null || { echo "There is no adb: set ANDROID_HOME, or ADB."; exit 1; }
# A Gallery that still runs from before has the same door, and would be replaced under the finger.
"$tool" shell am force-stop com.example.bloodgallery >/dev/null 2>&1 || true
log=$(mktemp)
# In a group of its own, so that all it started ends with it.
set -m
"$here/vein" dev android gallery </dev/null >"$log" 2>&1 &
dev=$!
set +m
trap 'kill -- -$dev 2>/dev/null || true; "$tool" forward --remove tcp:$port >/dev/null 2>&1 || true; rm -f "$log"' EXIT
door=vein.com.example.bloodgallery
up=
for _ in $(seq 180); do
    if timeout 20 "$tool" shell cat /proc/net/unix 2>/dev/null | grep -q "$door"; then up=1; break; fi
    kill -0 $dev 2>/dev/null || break
    sleep 5
done
[ -n "$up" ] || { tail -30 "$log"; echo "The Gallery did not come up from \`vein dev android\`: see what it said above."; exit 1; }
"$tool" forward tcp:$port localabstract:$door >/dev/null
# The door opens before the first draw.
sleep 15
timeout 600 node "$here/scripts/test/android-touch.mjs" "$port" || { code=$?; tail -30 "$log"; exit $code; }
