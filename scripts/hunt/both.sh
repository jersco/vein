#!/bin/bash
# Builds the measuring programs from this tree and from a copy without the fix, and runs them turn about:
#   sh scripts/hunt/both.sh RUNS PROGRAM:PART...     PROGRAM is text or pages
set -eu
runs=$1; shift
top=$PWD; out=$top/.run/out; mkdir -p "$out"
work=$(mktemp -d)
cp -R "$top" "$work/before"
(cd "$work/before" && git apply -R scripts/hunt/fix.patch && git diff --stat)
for tree in before after; do
    dir=$top; [ $tree = after ] || dir=$work/before
    ( cd "$dir"
      sed -i 's#"pkg/\*\*",#"pkg/**", "scripts/hunt/text", "scripts/hunt/pages",#' workspace.blood
      ./vein check blank >/dev/null
      for program in text pages; do
          BLOOD_CACHE_DIR=$dir/.toolchain/cache "$dir/.toolchain/blood-0.0.22/blood" build hunt_$program.main --release -o "$work/$program.$tree"
      done )
done
nproc; grep -m1 'model name' /proc/cpuinfo || true
for run in $(seq 1 "$runs"); do
    for what in "$@"; do
        program=${what%%:*}; part=${what#*:}
        for tree in before after; do
            echo "## $tree $what run $run"
            /usr/bin/time -f "maxrss_kb=%M cpu_s=%U" -o "$out/$program-$part.$tree.$run.mem" timeout 1200 "$work/$program.$tree" "$part" > "$out/$program-$part.$tree.$run.csv" || echo "FAILED $?"
            cat "$out/$program-$part.$tree.$run.csv" "$out/$program-$part.$tree.$run.mem"
        done
    done
done
