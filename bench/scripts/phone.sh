#!/bin/sh
# The list of results.md, on your own Android phone: plugged in, unlocked, USB debugging on. From the framework folder:
#   sh bench/scripts/phone.sh
# It leaves the app Bench on the phone.
set -eu
V=$PWD/vein A=$PWD/bench/apps D=$(mktemp -d)/bench
"$V" new "$D" Bench >/dev/null
cp "$A/vein/app.blood" "$D/"; rm "$D/app_tests.blood"; mkdir -p "$D/assets"; cp "$A"/pictures/*.png "$D/assets/"
cd "$D"; "$V" measure android "$@"
