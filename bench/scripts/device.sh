#!/bin/bash
# device.sh FRAMEWORK APK (for expo, the app's folder): the second half of "a new app to running": install, start, and wait for the content, under
# the emulator's lock (the wait for the lock is not counted). Prints "TIME FRAMEWORK run=SECONDS".
set -eu
B=${B:-$HOME/bench-vein}; FW=$1; APK=$2
. "$B/scripts/env.sh" $FW; . "$B/scripts/apk.sh"
if [ $FW = expo ]; then
  # Expo's docs start in Expo Go: `npx expo start`, which fetches Expo Go, installs it and sends it the app.
  . "$B/scripts/env.sh" $FW ${PORT:-38123}; cd "$APK"; PKG=host.exp.exponent
  exec 9>/tmp/emulator.lock; flock 9
  # WARM=1: Expo Go is still on the emulator from the run before. KEEP=1: leave it there for the next one.
  trap 'kill -- -$server 2>/dev/null; a reverse --remove tcp:8081 >/dev/null 2>&1; [ -n "${KEEP:-}" ] || a uninstall $PKG >/dev/null 2>&1 || true' EXIT
  [ -n "${WARM:-}" ] || a uninstall $PKG >/dev/null 2>&1 || true
  a shell am force-stop $PKG; a logcat -c
  total() { sleep 2; awk '$1=="total"{print $2}' "$B/proxy-count.txt"; }
  before=$(total); load=$(cut -d' ' -f1 /proc/loadavg); start=$(date +%s.%N)
  log=$B/log/expo-start.log; CI=1 setsid npx expo start --android --localhost --port 8081 > $log 2>&1 < /dev/null & server=$!
  for i in $(seq 3000); do { grep -q "BENCH drawn" $log || logs | grep -q "BENCH drawn"; } && break; sleep 0.2; done
  end=$(date +%s.%N)
  { grep -q "BENCH drawn" $log || logs | grep -q "BENCH drawn"; } || { tail -20 $log; exit 1; }
  echo "TIME expo run=$(echo "$end - $start" | bc) bytes=$(($(total) - before)) load=$load"
  exit 0
fi
apk_id "$APK"
exec 9>/tmp/emulator.lock; flock 9
trap 'a uninstall $PKG >/dev/null 2>&1 || true' EXIT
a uninstall $PKG >/dev/null 2>&1 || true
load=$(cut -d' ' -f1 /proc/loadavg); start=$(date +%s.%N)
a install -r "$APK" >/dev/null
a logcat -c
a shell am start -W -n $PKG/$ACT | grep -E 'TotalTime|Status' | tr '\n' ' '
want=$(marker $FW)
for i in $(seq 300); do logs | grep -qF "$want" && break; sleep 0.2; done
logs | grep -qF "$want" || { echo "never saw: $want"; exit 1; }
echo "TIME $FW run=$(echo "$(date +%s.%N) - $start" | bc) load=$load"
