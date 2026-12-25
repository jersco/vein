#!/bin/sh
# The tests of how an app is saved, on the real hosts, with real kills. From BloodApp:
#   sh scripts/saving/run.sh web [chromium webkit firefox]     browsers without a window (Playwright)
#   sh scripts/saving/run.sh android                           a booted emulator with `adb root`: see emulator.sh
set -eu
here=scripts/saving
what=${1:-web}; [ $# -eq 0 ] || shift
kept=$(mktemp); cp workspace.blood "$kept"
trap 'cp "$kept" workspace.blood; rm -rf savingapp "$kept"' EXIT
rm -rf savingapp; cp -R $here/app savingapp; mv savingapp/package.blood.in savingapp/package.blood
sed -i.bak 's/members: \["gallery"/members: ["savingapp", "gallery"/' workspace.blood && rm -f workspace.blood.bak
case $what in
web)     ./vein build savingapp web; node $here/web.mjs build/web/savingapp "$@"; node $here/dev.mjs ;;
android) export PATH="$PATH:${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools"
         ./vein build savingapp android; node $here/android.mjs "$(ls build/android/Saving*.apk | head -1)" "$@" ;;
*)       echo "web or android" >&2; exit 2 ;;
esac
