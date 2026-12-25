# Source this after env.sh. `apk_id FILE` sets PKG and ACT from the APK itself.
AAPT=$REALHOME/android/sdk/build-tools/36.0.0/aapt2; [ -x "$AAPT" ] || AAPT=$B/sdk/build-tools/36.0.0/aapt2
apk_id() {
  PKG=$("$AAPT" dump packagename "$1")
  ACT=$("$AAPT" dump badging "$1" | sed -n "s/^launchable-activity: name='\([^']*\)'.*/\1/p" | head -1)
}
a() { adb -s emulator-5554 "$@" </dev/null; }
# What says in the log that the first screen with its content is up (Vein says it from 0.2.3).
marker() { case $1 in compose|flutter) echo "Fully drawn $PKG" ;; expo) echo "BENCH drawn" ;; vein) echo "Fully drawn $PKG" ;; esac; }
logs() { a logcat -d -v epoch -s ActivityTaskManager:I ActivityManager:I ReactNativeJS:I; }
