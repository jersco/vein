#!/bin/bash
# A new app to a built app, cold and warm, for all four: seconds and bytes downloaded. As many rounds as fit.
set -u
BEGAN=$(date +%s); . bench/cloud/common.sh
machine; setup || exit 1
last=0
for i in $(seq 5); do
  s=$(date +%s); [ $(( s - BEGAN + last )) -le 2520 ] || { echo "no room for round $i"; break; }
  for fw in vein flutter compose expo; do
    for mode in cold warm; do
      log=$B/log/new-$fw-$mode-$i.log
      $B/scripts/newapp.sh $fw $mode $i > $log 2>&1 || { echo "FAILED build $fw $mode $i"; tail -15 $log; continue; }
      grep -q '^RETRIED' $log && echo "RETRIED $fw $mode $i"
      grep '^TIME' $log | tee -a .run/out/new.txt
    done
    pkill -f "^$B/(jdk|flutter|vein)/"; sleep 2
    rm -rf $B/work/$fw-$i/bench/build/app/intermediates $B/work/$fw-$i/bench/app/build/intermediates
  done
  last=$(( $(date +%s) - s )); echo "round $i took ${last}s"
done
