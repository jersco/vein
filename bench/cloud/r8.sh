#!/bin/bash
# The size of Compose's release APK with code and resource shrinking turned on, which its template leaves off.
set -u
. bench/cloud/common.sh
machine; setup || exit 1
app compose || exit 1
( . $B/scripts/env.sh compose; cd $B/work/compose-5/bench
  sed -i 's/isMinifyEnabled = false/isMinifyEnabled = true\n      isShrinkResources = true/' app/build.gradle.kts
  # The template names this file and does not write it.
  touch app/proguard-rules.pro
  # The first build may only install the platform the template wants.
  ./gradlew -q assembleRelease > $B/log/r8.log 2>&1 || ./gradlew -q assembleRelease > $B/log/r8.log 2>&1 || { tail -30 $B/log/r8.log; exit 1; }
  echo "SIZE compose-r8.apk $(stat -c %s app/build/outputs/apk/release/app-release-unsigned.apk)" ) | tee .run/out/r8.txt
