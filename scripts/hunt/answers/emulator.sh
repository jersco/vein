#!/bin/sh
# Boots an emulator without a window on a throwaway Linux machine with /dev/kvm (GitHub's), for `run.sh android`. EMULATOR_ARGS="-cores 1" makes it a slow phone.
# Never on a shared machine: it changes who may open /dev/kvm.
set -eu
sdk=${ANDROID_HOME:?}
image='system-images;android-35;google_apis;x86_64'
sudo chmod 666 /dev/kvm
# The runner has the SDK's licence accepted already; this accepts nothing, and stops if it is asked to.
"$sdk/cmdline-tools/latest/bin/sdkmanager" "$image" emulator platform-tools </dev/null >/tmp/sdk.log 2>&1 || { tail -20 /tmp/sdk.log; exit 1; }
# Said out loud: on GitHub's machines avdmanager and the emulator otherwise look for the device in different places.
export ANDROID_AVD_HOME="$HOME/.android/avd"
mkdir -p "$ANDROID_AVD_HOME"
echo no | "$sdk/cmdline-tools/latest/bin/avdmanager" create avd --force -n hunt -k "$image" >/dev/null
nohup "$sdk/emulator/emulator" -avd hunt -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect ${EMULATOR_ARGS:-} >/tmp/emulator.log 2>&1 &
pid=$!
# The daemon first, with nothing of ours held open: left to start inside a pipe it keeps the pipe from ending.
"$sdk/platform-tools/adb" start-server >/dev/null 2>&1
i=0; until [ "$("$sdk/platform-tools/adb" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; do
    i=$((i+1)); if [ $i -ge 120 ] || ! kill -0 $pid 2>/dev/null; then echo "no emulator:"; tail -30 /tmp/emulator.log; exit 1; fi; sleep 5
done
echo "emulator up, abis: $("$sdk/platform-tools/adb" shell getprop ro.product.cpu.abilist)"
