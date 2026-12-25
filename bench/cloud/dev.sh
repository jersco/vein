#!/bin/bash
# A change, from the file being saved to the screen showing it: on an emulator and in a browser.
# CHANGE=word (the default) or logic.
set -u
BEGAN=$(date +%s); . bench/cloud/common.sh
# GitHub sets CI, which tells Expo never to reload.
unset CI
DEVS=${DEVS:-vein:android flutter:android expo:android compose:android vein:web flutter:web expo:web}
FWS=$(for d in $DEVS; do echo ${d%:*}; done | sort -u)
PW=${NODE_PATH:-}; machine; setup || exit 1
for fw in $FWS; do app $fw & done; wait
# Compose's template wants a platform that its first build installs, and then fails.
case " $DEVS " in *" compose:"*) ( . $B/scripts/env.sh compose; cd $B/work/compose-5/bench
  ./gradlew -q assembleDebug || ./gradlew -q assembleDebug ) > $B/log/compose-first.log 2>&1 || tail -15 $B/log/compose-first.log ;; esac
emulator_up || exit 1
left() { echo $(( 2700 - ($(date +%s) - BEGAN) )); }
dev() { # framework android|web
  [ $(left) -gt 200 ] || { echo "no room for $1 $2"; return; }
  ( . $B/scripts/env.sh $1; [ $1 != vein ] || unset JAVA_HOME ANDROID_HOME ANDROID_SDK_ROOT
    export NODE_PATH=$PW PLAYWRIGHT_BROWSERS_PATH=$REALHOME/.cache/ms-playwright
    timeout $(( $(left) < 700 ? $(left) : 700 )) node $B/scripts/devloop.js $1 $2 $B/work/$1-5/bench 5 ) 2>&1 | tee -a .run/out/dev.txt
  pkill -f "^$B/(jdk|flutter|vein|node)/"; sleep 3
}
for d in $DEVS; do
  dev ${d%:*} ${d#*:}
  for p in com.example.bench com.example.cbench host.exp.exponent; do $B/sdk/platform-tools/adb -s emulator-5554 uninstall $p >/dev/null 2>&1; done
done
