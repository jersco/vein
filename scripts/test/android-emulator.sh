#!/bin/bash
# Starts an old Android phone on a Linux machine with KVM and Google's SDK, as GitHub's are, and waits until it is up.
# Android 11: our apps are built for arm64, and it is the oldest image for such a machine that runs arm64 apps.
# The images of Android 10 and 13 for it run none. The phone has the system's bar at the bottom, as most phones do.
# usage: bash scripts/test/android-emulator.sh [API [OPTION...]]   the options go to the emulator, such as -camera-back.
set -euo pipefail
api=${1:-30}
[ $# -gt 0 ] && shift
sdk=${ANDROID_HOME:?set ANDROID_HOME to the Android SDK}
image="system-images;android-$api;google_apis;x86_64"
adb="$sdk/platform-tools/adb"
log=${TMPDIR:-/tmp}/emulator.log

[ -w /dev/kvm ] || { echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | sudo tee /etc/udev/rules.d/99-kvm4all.rules >/dev/null; sudo udevadm control --reload-rules; sudo udevadm trigger --name-match=kvm; sleep 2; }
# `yes` ends with its pipe closed, which is no failure.
(set +o pipefail; yes 2>/dev/null | "$sdk/cmdline-tools/latest/bin/sdkmanager" emulator platform-tools "$image" >/dev/null)
# Said to both tools: each has a place of its own where it looks first.
export ANDROID_AVD_HOME=$HOME/.android/avd
mkdir -p "$ANDROID_AVD_HOME"
echo no | "$sdk/cmdline-tools/latest/bin/avdmanager" create avd --force --name old --package "$image" >/dev/null
ini=$ANDROID_AVD_HOME/old.avd/config.ini
for kv in hw.cpu.ncore=2 hw.ramSize=2048 hw.lcd.width=720 hw.lcd.height=1600 hw.lcd.density=320 hw.keyboard=no hw.mainKeys=no vm.heapSize=256 disk.dataPartition.size=4G; do
    sed -i "/^${kv%%=*}[ =]/d" "$ini"
    echo "$kv" >> "$ini"
done
nohup "$sdk/emulator/emulator" -avd old -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect -cores 2 -memory 2048 "$@" >"$log" 2>&1 &
timeout 300 "$adb" wait-for-device || { echo "The emulator did not start:"; tail -20 "$log"; exit 1; }
for _ in $(seq 180); do
    if [ "$(timeout 30 "$adb" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; then
        # Some seconds more, until the phone answers to what is asked of it.
        sleep 15
        echo "Android $api is up after $SECONDS s."
        exit 0
    fi
    sleep 2
done
echo "The emulator did not finish starting:"
tail -20 "$log"
exit 1
