#!/bin/sh
# Measures loading pictures on an Android emulator, from BloodApp on a Linux with KVM, Node, ImageMagick and Google's
# Android SDK (GitHub's ubuntu-latest has them): `sh scripts/hunt/pictures/android.sh NAME [RUNS] [COND,COND]` builds the probe as the tree
# is now and runs it. It starts the emulator if none runs. Output: .run/out/android-NAME.txt. See android.mjs.
set -eu
name=$1
runs=${2:-5}
conds=${3:-}
top=$(pwd)
app=memprobe
work=$top/.run/pictures
mkdir -p "$work" .run/out
tools=$ANDROID_HOME/cmdline-tools/latest/bin
adb=$ANDROID_HOME/platform-tools/adb
if ! $adb shell true 2>/dev/null; then
    echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | sudo tee /etc/udev/rules.d/99-kvm.rules >/dev/null
    sudo udevadm control --reload-rules
    sudo udevadm trigger --name-match=kvm
    export ANDROID_AVD_HOME=$HOME/.android/avd
    mkdir -p "$ANDROID_AVD_HOME"
    yes | "$tools/sdkmanager" --licenses >/dev/null 2>&1 || true
    "$tools/sdkmanager" platform-tools emulator 'build-tools;36.0.0' 'platforms;android-36' 'ndk;29.0.14206865' 'system-images;android-35;google_apis;x86_64' >/dev/null
    echo no | "$tools/avdmanager" create avd --force --name hunt --device pixel_8 --package 'system-images;android-35;google_apis;x86_64' >/dev/null
    nohup "$ANDROID_HOME/emulator/emulator" -avd hunt -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect -memory 3072 -cores 3 >/tmp/emulator.log 2>&1 &
    timeout 240 $adb wait-for-device
    for i in $(seq 150); do [ "$($adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] && break; sleep 2; done
    sleep 20
    $adb shell settings put global window_animation_scale 0
fi
./vein setup android --agree-to-google-sdk-licence >/dev/null
command -v convert >/dev/null || { sudo apt-get update -qq && sudo apt-get install -y -qq imagemagick >/dev/null; }
[ -f "$work/small.jpg" ] || convert -seed 1 -size 600x400 plasma:fractal -quality 85 "$work/small.jpg"
[ -f "$work/thumb.jpg" ] || convert -seed 1 -size 200x150 plasma:fractal -quality 85 "$work/thumb.jpg"
[ -f "$work/big.jpg" ] || convert -seed 2 -size 4032x3024 plasma:fractal -quality 90 "$work/big.jpg"
rm -rf "$app" build/android
mkdir -p "$app"
cp scripts/hunt/pictures/app/app.blood scripts/hunt/pictures/app/app.json "$app/"
cp scripts/hunt/pictures/app/package.blood.in "$app/package.blood"
# The emulator reaches this computer as 10.0.2.2, without TLS, which a release build takes only when told to.
sed -i 's|https://localhost:8931|http://10.0.2.2:8931|' "$app/app.blood"
cp workspace.blood .run/workspace.keep
cp cli/android/build.blood .run/android.keep
trap 'rm -rf "$top/$app"; cp "$top/.run/workspace.keep" "$top/workspace.blood"; cp "$top/.run/android.keep" "$top/cli/android/build.blood"' EXIT
sed -i 's|android:supportsRtl=\\"true\\"|android:supportsRtl=\\"true\\" android:usesCleartextTraffic=\\"true\\"|' cli/android/build.blood
./vein build "$app" android >/dev/null
apk=$(ls build/android/*.apk "$app"/build/android/*.apk 2>/dev/null | head -1)
timeout 1500 node scripts/hunt/pictures/android.mjs "$apk" "$name" "$work/small.jpg" "$work/thumb.jpg" "$work/big.jpg" "$runs" "$conds" | tee ".run/out/android-$name.txt"
