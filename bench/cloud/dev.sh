#!/bin/bash
# A change, from the file being saved to the screen showing it: on an emulator and in a browser.
# CHANGE=word, logic or both (the default), RUNS changes of each after the first (20), BUDGET seconds for it all (6600).
set -u
BEGAN=$(date +%s); . bench/cloud/common.sh
# GitHub sets CI, which tells Expo never to reload.
unset CI
DEVS=${DEVS:-vein:android flutter:android expo:android vein:web flutter:web expo:web}
FWS=$(for d in $DEVS; do echo ${d%:*}; done | sort -u)
PW=${NODE_PATH:-}; machine; setup || exit 1
for fw in $FWS; do app $fw & done; wait
# Compose's template wants a platform that its first build installs, and then fails.
case " $DEVS " in *" compose:"*) ( . $B/scripts/env.sh compose; cd $B/work/compose-5/bench
  ./gradlew -q assembleDebug || ./gradlew -q assembleDebug ) > $B/log/compose-first.log 2>&1 || tail -15 $B/log/compose-first.log ;; esac
emulator_up || exit 1
for a in $B/sdk $B/vein/.toolchain/android/sdk; do [ ! -x $a/platform-tools/adb ] || echo "ADB ${a#$B/} $($a/platform-tools/adb version | head -2 | tr '\n' ' ')"; done
left() { echo $(( ${BUDGET:-6600} - ($(date +%s) - BEGAN) )); }
dev() { # framework android|web
  [ $(left) -gt 200 ] || { echo "no room for $1 $2"; return; }
  ( . $B/scripts/env.sh $1; [ $1 != vein ] || unset JAVA_HOME ANDROID_HOME ANDROID_SDK_ROOT
    export NODE_PATH=$PW PLAYWRIGHT_BROWSERS_PATH=$REALHOME/.cache/ms-playwright
    timeout $(( $(left) < 900 ? $(left) : 900 )) node $B/scripts/devloop.js $1 $2 $B/work/$1-5/bench ${RUNS:-20} ) > $B/log/dev.txt 2>&1
  local code=$?
  pkill -f "^$B/(jdk|flutter|vein|node)/"; sleep 3
  # A session that breaks is run once more; what it timed before it broke is not counted.
  if [ $code != 0 ] && [ -z "${3:-}" ]; then
    sed 's/^/VOID /' $B/log/dev.txt | tee -a .run/out/dev.txt
    for p in com.example.bench host.exp.exponent; do $B/sdk/platform-tools/adb -s emulator-5554 uninstall $p >/dev/null 2>&1; done
    dev $1 $2 again
  else tee -a .run/out/dev.txt < $B/log/dev.txt; fi
}
# One after another, each a session of its own, so that its first save is a first one.
for kind in ${CHANGE:-word logic}; do
  export CHANGE=$kind
  for d in $DEVS; do
    dev ${d%:*} ${d#*:}
    for p in com.example.bench com.example.cbench host.exp.exponent; do $B/sdk/platform-tools/adb -s emulator-5554 uninstall $p >/dev/null 2>&1; done
  done
done
