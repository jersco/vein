#!/bin/bash
# Android SDK for one framework (run with env.sh sourced): licenses, platform, build tools. adb is the machine's own, so
# that no second adb server is started on a shared machine.
# `yes` answers the license questions; it ends with a broken pipe, so no pipefail here.
set -eu
yes | sdkmanager --install "platform-tools" "platforms;android-36" "build-tools;36.0.0" "$@" >/dev/null
mine=$REALHOME/android/sdk/platform-tools/adb
[ ! -x "$mine" ] || ln -sf "$mine" "$ANDROID_HOME/platform-tools/adb"
