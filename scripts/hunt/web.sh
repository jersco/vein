#!/bin/bash
# Times the three long screens of scripts/hunt/big in a browser without and with the fix, turn about:
#   bash scripts/hunt/web.sh RUNS "SLOWER..."
set -eu
runs=$1; rates=$2; top=$PWD; out=$top/.run/out; mkdir -p "$out"
work=$(mktemp -d); cp -R "$top" "$work/before"
(cd "$work/before" && git apply -R scripts/hunt/fix.patch)
for tree in before after; do
    dir=$top; [ $tree = after ] || dir=$work/before
    ( cd "$dir"
      sed -i 's#"pkg/\*\*",#"pkg/**", "scripts/hunt/big",#' workspace.blood
      ./vein build big web
      find build -maxdepth 3 -type d | head; )
done
echo "tree,rate,run,scene,what,ms_median,ms_max,frames,task_ms,wasm_bytes,told" > "$out/web.csv"
for run in $(seq "$runs"); do
    for rate in $rates; do
        for tree in before after; do
            dir=$top; [ $tree = after ] || dir=$work/before
            web=$(dirname "$(find "$dir/build/web" -name index.html | head -1)")
            timeout 900 node scripts/hunt/web.mjs "$web" "$rate" | tail -n +2 | sed "s/^/$tree,$rate,$run,/" | tee -a "$out/web.csv" || echo "FAILED $tree $rate $run"
        done
    done
done
