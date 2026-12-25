#!/bin/sh
# The tests of how an app is saved, on the real hosts, with real kills. From BloodApp:
#   sh scripts/test/saving/run.sh web [chromium webkit firefox]     browsers without a window (Playwright)
#   sh scripts/test/saving/run.sh android                           a booted emulator with `adb root`: see emulator.sh
#   sh scripts/test/saving/run.sh ios                               a booted simulator, on a Mac
#   sh scripts/test/saving/run.sh mac                               on a Mac with a screen: the app's window comes and goes
set -eu
here=scripts/test/saving
what=${1:-web}; [ $# -eq 0 ] || shift
kept=$(mktemp); cp workspace.blood "$kept"
trap 'cp "$kept" workspace.blood; rm -rf savingapp "$kept"' EXIT
rm -rf savingapp; cp -R $here/app savingapp; mv savingapp/package.blood.in savingapp/package.blood
sed -i.bak 's/members: \["gallery"/members: ["savingapp", "gallery"/' workspace.blood && rm -f workspace.blood.bak
case $what in
web)     ./vein build savingapp web; node $here/web.mjs build/web/savingapp "$@"; node $here/dev.mjs ;;
android) export PATH="$PATH:${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools"
         ./vein build savingapp android; node $here/android.mjs "$(ls build/android/Saving*.apk | head -1)" "$@" ;;
ios)     ./vein build savingapp sim; node $here/apple.mjs ios "$(ls -d build/sim/Saving*.app | head -1)" ;;
mac)     ./vein build savingapp mac; node $here/apple.mjs mac "$(ls -d build/mac/Saving*.app | head -1)" ;;
*)       echo "web, android, ios or mac" >&2; exit 2 ;;
esac
