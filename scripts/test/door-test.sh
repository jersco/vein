#!/bin/sh
# What the painters' shaders really paint, by the pixels: the app in scripts/test/door is built for each target, opened
# there, and its picture compared with the same painted by plain boxes. The phone without a screen runs no shader.
#   sh scripts/test/door-test.sh [web] [mac] [sim] [android]      (web when none is named; OUT=FOLDER keeps the pictures)
set -eu
cd "$(dirname "$0")/door"
# Under this name only while it runs: `vein` takes every package it finds into the workspace around it.
trap 'rm -f proof/package.blood said.txt' EXIT
cp proof/package.blood.in proof/package.blood
bad=0
for target in "${@:-web}"; do
    rm -rf ".vein/report/on-$target"
    # The test ends in a step that fails in a real app, since only then its pictures are kept.
    ../../../vein test proof --on "$target" >said.txt 2>&1 || true
    picture=$(ls .vein/report/on-"$target"/*/*/*.png 2>/dev/null | tail -1)
    echo "== $target"
    if [ -z "$picture" ]; then cat said.txt; echo "✗ no picture"; bad=1; continue; fi
    [ -z "${OUT:-}" ] || cp "$picture" "$OUT/door-$target.png"
    node look.mjs "$picture" "$target" || bad=1
    [ "$target" != web ] || node first.mjs || bad=1
done
exit $bad
