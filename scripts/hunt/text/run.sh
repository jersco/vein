#!/bin/sh
# One command, before and after a fix, from BloodApp:  sh scripts/hunt/text/run.sh [PART...]
# PART: stream chat editor field label code wide (all when none). Builds one release program from the real packages
# and runs each part on its own, so one that fails or hangs leaves the others' numbers.
#   HUNT_RUNS=5       runs of each part
#   HUNT_OUT=dir      also write PART.RUN.csv there
#   HUNT_LIMIT=900    seconds a part may take (needs `timeout`)
#   HUNT_BIN=path     keep the program there, for a profiler
set -eu
cd "$(dirname "$0")/../../.."
top=$PWD
work=$(mktemp -d)
cp workspace.blood "$work/workspace"
trap 'cp "$work/workspace" "$top/workspace.blood"; rm -rf "$work"' EXIT
sed 's#"pkg/\*\*",#"pkg/**", "scripts/hunt/text",#' "$work/workspace" > workspace.blood
# Also makes what `vein` generates, such as .vein/words.
./vein check blank
BLOOD_CACHE_DIR=$top/.toolchain/cache "$top/.toolchain/blood-0.0.22/blood" build hunt_text.main --release -o "${HUNT_BIN:=$work/hunt-text}"
[ $# -gt 0 ] || set -- chat editor field label code wide stream
failed=0
for part in "$@"; do
    run=1
    while [ "$run" -le "${HUNT_RUNS:-1}" ]; do
        echo "## $part run $run"
        status=0
        ${HUNT_LIMIT:+timeout "$HUNT_LIMIT"} "$HUNT_BIN" "$part" > "$work/out.csv" || status=$?
        cat "$work/out.csv"
        if [ -n "${HUNT_OUT:-}" ]; then cp "$work/out.csv" "$HUNT_OUT/$part.$run.csv"; fi
        if [ "$status" -ne 0 ]; then echo "PART $part FAILED ($status)"; failed=1; break; fi
        run=$((run + 1))
    done
done
exit $failed
