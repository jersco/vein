#!/bin/bash
# run.sh ROUNDS FRAMEWORK:RELEASE.apk ...   On the emulator, under its lock (taken per round, apps interleaved):
# cold start, memory with the list open, and the frames of eight flings. One RUN line per app and round.
set -eu
B=${B:-$HOME/bench-vein}; . "$B/scripts/env.sh" run; . "$B/scripts/apk.sh"
rounds=$1; shift
lock() { exec 9>/tmp/emulator.lock; flock 9; }
since() { # epoch of the first log line holding $1, minus that of the activity's START, in ms
  logs | awk -v want="$1" -v pkg="$PKG" '/START u0/ && index($0, pkg) && !s {s=$1} index($0, want) && s && !d {d=$1} END { if (s && d) printf "%d", (d-s)*1000; else printf "-" }'; }
# A flick from y $1 to $2, through the emulator's console and in the screen's own pixels (1080x2400, twice the size
# `wm size` gives). Like a finger, it does not wait for the app; `input swipe` does, and gives a slow app fewer places.
flick() {
  for k in 0 1 2 3 4 5 6 7 8; do a emu event mouse 540 $(( $1 + ($2 - $1) * k / 8 )) 0 1 >/dev/null; done
  a emu event mouse 540 $2 0 0 >/dev/null
}
# One app at a time is on the device: Vein's and Flutter's have the same package name.
for r in $(seq $rounds); do
  for it in "$@"; do
    fw=${it%%:*}; lock
    apk_id "${it#*:}"; a uninstall $PKG >/dev/null 2>&1 || true; a install "${it#*:}" >/dev/null || { echo "FAILED install $fw"; flock -u 9; continue; }
    # The first start after an install is Android's own preparation, and is left out.
    a shell am start -W -n $PKG/$ACT >/dev/null; sleep 8
    a shell am force-stop $PKG; sleep 2; a logcat -c; load=$(cut -d' ' -f1 /proc/loadavg)
    total=$(a shell am start -W -n $PKG/$ACT | sed -n 's/TotalTime: //p' | tr -d '\r')
    want=$(marker ${fw%%_*})
    for i in $(seq 150); do logs | grep -qF "$want" && break; sleep 0.2; done
    content=$(since "$want"); shown=$(since "Displayed $PKG")
    sleep 8
    up=$(a shell pidof $PKG | tr -d '\r'); [ -n "$up" ] || echo "FAILED $fw is not running"
    pss=$(a shell dumpsys meminfo $PKG | awk '/TOTAL PSS:/{print $3; exit}')
    a shell dumpsys SurfaceFlinger --timestats -disable -clear >/dev/null; a shell dumpsys SurfaceFlinger --timestats -enable >/dev/null
    for i in 1 2 3 4; do flick 1800 600; sleep 1.2; done
    # Half way: the picture says whether the list really moved.
    [ $r != 1 ] || a exec-out screencap -p > "$B/out/shot-$fw-scrolled.png"
    for i in 1 2 3 4; do flick 800 2000; sleep 1.2; done
    a shell dumpsys SurfaceFlinger --timestats -dump > "$B/log/frames-$fw-$r.txt"; python3 "$B/scripts/summary.py" --frames "$B/log/frames-$fw-$r.txt"; a shell dumpsys SurfaceFlinger --timestats -disable >/dev/null
    after=$(a shell dumpsys meminfo $PKG | awk '/TOTAL PSS:/{print $3; exit}')
    echo "RUN $fw $r total=$total shown=$shown content=$content pss_kb=$pss pss_after_kb=$after load=$load"
    [ $r != 1 ] || a exec-out screencap -p > "$B/out/shot-$fw.png"
    a uninstall $PKG >/dev/null 2>&1 || true; flock -u 9
  done
done
