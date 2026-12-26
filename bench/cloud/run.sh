#!/bin/bash
# Cold start, memory and frames of the release apps on an emulator of this machine's own. Flutter is there twice: arm64,
# which the emulator translates as it does Vein's, and x86_64. Expo only as x86_64: its arm64 build does not start on
# an x86_64 emulator. Compose is Java bytecode either way.
set -u
BEGAN=$(date +%s); . bench/cloud/common.sh
machine; setup || exit 1
for fw in vein flutter expo compose; do app $fw & done; wait
built() { echo "built $1 after $(( $(date +%s) - BEGAN ))s"; }
( . $B/scripts/env.sh vein; unset JAVA_HOME ANDROID_HOME ANDROID_SDK_ROOT; cd $B/work/vein-5/bench
  # It fetches what it needs as it goes, and a server may refuse once.
  { "$B/vein/vein" build android > $B/log/b-vein.log 2>&1 || { sleep 90; "$B/vein/vein" build android >> $B/log/b-vein.log 2>&1; }; } &&
  cp build/android/Bench.apk $B/out/vein-arm64.apk && built vein ) &
( . $B/scripts/env.sh flutter; cd $B/work/flutter-5/bench
  flutter build apk --release --target-platform android-arm64 > $B/log/b-flutter.log 2>&1 && cp build/app/outputs/flutter-apk/app-release.apk $B/out/flutter-arm64.apk
  flutter build apk --release --target-platform android-x64 >> $B/log/b-flutter.log 2>&1 && cp build/app/outputs/flutter-apk/app-release.apk $B/out/flutter-x64.apk; built flutter )
( . $B/scripts/env.sh compose; cd $B/work/compose-5/bench
  ./gradlew -q assembleRelease > $B/log/b-compose.log 2>&1 || ./gradlew -q assembleRelease >> $B/log/b-compose.log 2>&1
  keytool -genkeypair -keystore $B/out/debug.keystore -storepass android -keypass android -alias debug -keyalg RSA -validity 100 -dname CN=Debug >/dev/null 2>&1
  $B/sdk/build-tools/36.0.0/apksigner sign --ks $B/out/debug.keystore --ks-pass pass:android --out $B/out/compose-arm64.apk app/build/outputs/apk/release/app-release-unsigned.apk && built compose )
( . $B/scripts/env.sh expo; cd $B/work/expo-5/bench
  npx expo prebuild -p android </dev/null > $B/log/b-expo.log 2>&1 && (cd android && ./gradlew -q assembleRelease -PreactNativeArchitectures=x86_64 >> $B/log/b-expo.log 2>&1) &&
  cp android/app/build/outputs/apk/release/app-release.apk $B/out/expo-x64.apk && built expo )
wait
for f in vein flutter compose expo; do grep -q . $B/log/b-$f.log 2>/dev/null && tail -3 $B/log/b-$f.log; done
( . $B/scripts/env.sh run; pkill -f "^$B/(jdk|flutter|vein)/" ); sleep 5
emulator_up || exit 1
apps=; for a in vein:vein-arm64 flutter:flutter-arm64 flutter_x64:flutter-x64 expo_x64:expo-x64 compose:compose-arm64; do
  [ -f $B/out/${a#*:}.apk ] && apps="$apps ${a%:*}:$B/out/${a#*:}.apk" || echo "FAILED no APK for ${a%:*}"; done
timeout $(( 2700 - ($(date +%s) - BEGAN) )) bash $B/scripts/run.sh 5 $apps | tee .run/out/run.txt
cp $B/out/shot-*.png .run/out/ 2>/dev/null
mkdir -p .run/out/frames; cp $B/log/frames-*.txt .run/out/frames/ 2>/dev/null
