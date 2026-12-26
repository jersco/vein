#!/bin/bash
# series.sh FIRST LAST: rounds of "a new app to running", cold then warm, one framework after another.
B=${B:-$HOME/bench-vein}; cd "$B"
for i in $(seq $1 $2); do
  for fw in ${FWS:-vein flutter compose expo}; do
    for mode in cold warm; do
      log=log/new-$fw-$mode-$i.log
      scripts/newapp.sh $fw $mode $i > $log 2>&1 || { echo "FAILED build $fw $mode $i"; continue; }
      grep -q RETRIED $log && echo "RETRIED $fw $mode $i"
      grep '^TIME' $log
      W=$B/work/$fw-$i/bench
      case $fw in
        vein) out=$W/build/android/Bench.apk ;;
        flutter) out=$W/build/app/outputs/flutter-apk/app-debug.apk ;;
        compose) out=$W/app/build/outputs/apk/debug/app-debug.apk ;;
        expo) out=$W ;;
      esac
      if [ $fw = expo ] && [ $mode = cold ]; then KEEP=1 scripts/device.sh $fw $out > log/dev-$fw-$mode-$i.log 2>&1
      elif [ $fw = expo ]; then WARM=1 scripts/device.sh $fw $out > log/dev-$fw-$mode-$i.log 2>&1
      else scripts/device.sh $fw $out > log/dev-$fw-$mode-$i.log 2>&1; fi
      grep -o 'TIME .*' log/dev-$fw-$mode-$i.log | sed "s/TIME $fw/SEEN $fw $mode $i/" || { echo "FAILED device $fw $mode $i"; tail -3 log/dev-$fw-$mode-$i.log; }
    done
    # Gradle, Kotlin and Dart keep processes around; only those of this folder are ended.
    pkill -f "^$B/(jdk|flutter|vein)/" ; sleep 2
    rm -rf work/$fw-$i/bench/build/app/intermediates work/$fw-$i/bench/app/build/intermediates
  done
done
echo SERIES DONE $1 $2
