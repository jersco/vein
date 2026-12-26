#!/bin/sh
# Every picture of the game again, with one command:  sh make.sh [WORK]
# Fetches the renderer into WORK (kept for the next time), builds it, draws and packs. `make.sh WORK stills` draws the
# sample town in both looks into WORK/stills instead. Needs git, python3 with numpy and Pillow, and a Mac with Metal.
set -eu
art=$(cd "$(dirname "$0")" && pwd)
work=${1:-/tmp/realm-art}
rev=3e44b99d7d136432313fad48bf29cf0965a35a85
mkdir -p "$work"
work=$(cd "$work" && pwd)
[ -d "$work/bloodshot" ] || git clone -q https://github.com/anomalyco/bloodshot "$work/bloodshot"
(
    cd "$work/bloodshot"
    git checkout -q "$rev"
    cp "$art/realm_art.film" src/examples/flagship/realm_art.blood
    [ -d .toolchain ] || ./scripts/bloodshot setup
    ./scripts/bloodshot build realm_art
)
renderer="$work/bloodshot/target/realm_art"
if [ "${2:-}" = stills ]; then
    python3 -B "$art/stills.py" "$renderer" "$work/draw" "$work/stills"
else
    python3 -B "$art/pack.py" "$renderer" "$work/draw" "$art/../assets/sheet.webp" "$art/../sheet.blood"
fi
