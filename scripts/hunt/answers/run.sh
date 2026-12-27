#!/bin/sh
# What one draw per frame for answers is worth. From BloodApp, on a machine with Node and Chrome:
#   sh scripts/hunt/answers/run.sh web [sqlite stream single tap]     SLOW=6 RUNS=5 OUT=folder
#   sh scripts/hunt/answers/run.sh android                            a booted emulator with adb root
# BUILD=folder keeps the built app there, and `web`/`android` with BUILT=folder measure that one instead of building.
set -eu
here=scripts/hunt/answers
what=${1:-web}; [ $# -eq 0 ] || shift
build() {
    kept=$(mktemp); cp workspace.blood "$kept"
    trap 'cp "$kept" workspace.blood; rm -rf answers "$kept"' EXIT
    rm -rf answers; cp -R $here/app answers; mv answers/package.blood.in answers/package.blood
    sed -i.bak 's/members: \["gallery"/members: ["answers", "gallery"/' workspace.blood
    rm -f workspace.blood.bak
    ./vein build answers "$1"
    cp "$kept" workspace.blood; rm -rf answers
}
case $what in
build-web) build web; mkdir -p "$1"; cp -R build/web/answers/. "$1/" ;;
build-android) build android; mkdir -p "$1"; cp "$(ls build/android/*.apk | head -1)" "$1/answers.apk" ;;
web)     [ -n "${BUILT:-}" ] || build web; node $here/web.mjs "${BUILT:-build/web/answers}" "$@" ;;
android) export PATH="$PATH:$ANDROID_HOME/platform-tools"; [ -n "${BUILT:-}" ] || build android
         node $here/android.mjs "$(ls "${BUILT:-build/android}"/*.apk | head -1)" "$@" ;;
*)       echo "web or android" >&2; exit 2 ;;
esac
