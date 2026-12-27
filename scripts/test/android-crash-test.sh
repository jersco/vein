#!/bin/bash
# A stop in a release build names the file and line of Blood on a phone, also in a package of the app's own and in a
# function the compiler has put into its caller. A new app with such a mistake is built, opened on the phone or emulator
# adb sees, and the crash report it kept is read. That takes an adb that can be root, as on a `google_apis` emulator.
# usage: bash scripts/test/android-crash-test.sh build APK   makes the app and copies its release APK to APK
#        bash scripts/test/android-crash-test.sh run APK     installs it, opens it, reads what it kept and uninstalls
set -euo pipefail
here=$(cd "$(dirname "$0")/../.." && pwd -P)
P=com.example.boom

build() {
    local out work
    mkdir -p "$(dirname "$1")"
    out=$(cd "$(dirname "$1")" && pwd -P)/$(basename "$1")
    work=$(mktemp -d)
    trap "rm -rf '$work'" EXIT
    cd "$work"
    "$here/vein" new boom >/dev/null
    cd boom
    "$here/vein" add report >/dev/null
    mkdir shelf
    echo 'Package { name: "shelf" }' > shelf/package.blood
    cat > shelf/shelf.blood <<'BLOOD'
namespace shelf

/// The mistake is on line 4.
pub fn pick(v: [u64], i: u64) -> u64 { v[i] }
BLOOD
    cat >> app.blood <<'BLOOD'

/// Reads item 7 of 3 as the first screen is drawn.
pub fn App.past_the_end(s: App) -> u64 {
    let v: [u64; 3] = [1u64, 2u64, 3u64]
    shelf.pick(v[0u64..3u64], s.kept.next_id + 6u64)
}
BLOOD
    sed -i.was 's/deps: \[/deps: [Dep { name: "shelf" }, /; ' package.blood
    sed -i.was 's/let done = s.done_count()/let done = s.done_count() + s.past_the_end()/' app.blood
    rm ./*.was
    grep -q 'past_the_end()$' app.blood || { echo "The new app no longer has the line this test changes."; exit 1; }
    "$here/vein" build android
    cp build/android/*.apk "$out"
}

run() {
    local adb kept="" want='at shelf/shelf.blood:4: index 7 out of bounds for len 3' _
    adb=${ADB:-${ANDROID_HOME:+$ANDROID_HOME/platform-tools/adb}}
    adb=${adb:-adb}
    "$adb" wait-for-device
    "$adb" root >/dev/null
    "$adb" wait-for-device
    "$adb" uninstall $P >/dev/null 2>&1 || true
    "$adb" install -g "$1" >/dev/null
    trap "'$adb' uninstall $P >/dev/null 2>&1 || true" EXIT
    "$adb" shell am start -W -n $P/blood.BloodActivity >/dev/null
    for _ in $(seq 30); do
        kept=$("$adb" shell cat /data/data/$P/files/blood-report 2>/dev/null | LC_ALL=C tr -c '[:print:]' '\n' | grep -o 'trap: .*' || true)
        [ -z "$kept" ] || break
        sleep 1
    done
    echo "The app kept: ${kept:-nothing}"
    case $kept in
        *"$want"*) echo "A release build's stop names its file and line." ;;
        *) echo "FAILED: it should end in: $want"; exit 1 ;;
    esac
}

case "${1:-} ${2:+apk}" in
    "build apk") build "$2" ;;
    "run apk") run "$2" ;;
    *) echo "usage: bash scripts/test/android-crash-test.sh build|run APK"; exit 2 ;;
esac
