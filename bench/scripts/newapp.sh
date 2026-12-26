#!/bin/bash
# newapp.sh FRAMEWORK cold|warm N [PORT]: a new app, our screens copied in, built for the emulator. cold starts with
# nothing cached and nothing the framework's tools fetch by themselves; warm is one more app with all of it there.
# Prints one TIME line: seconds, bytes downloaded (through proxy.py on PORT) and the load. FRAMEWORK: vein flutter
# expo compose.
set -eu
B=${B:-$HOME/bench-vein}; FW=$1 MODE=$2 N=$3 PORT=${4:-38123}
W=$B/work/$FW-$N; A=$B/apps/$FW
if [ $MODE = cold ]; then
  # Some caches are left read-only.
  chmod -R u+w "$B/homes/$FW" 2>/dev/null || true
  rm -rf "$B/homes/$FW" "$B"/work/$FW-*
  # What builds fetched into the SDK the time before.
  rm -rf "$B"/sdk/{ndk,cmake,emulator,extras,sources,skins} "$B/sdk/platforms/android-37"* "$B/sdk/licenses"/*preview* 2>/dev/null || true
  for d in "$B"/sdk/build-tools/*; do [ "${d##*/}" = 36.0.0 ] || rm -rf "$d"; done
  case $FW in
    flutter) rm -rf "$B/flutter"; mkdir "$B/flutter"; tar xf "$B/dl/flutter.tar.xz" -C "$B/flutter" --strip-components=1 ;;
    vein) rm -rf "$B/vein"; mkdir "$B/vein"; tar xzf "$B/dl/vein.tar.gz" -C "$B/vein" ;;
  esac
fi
rm -rf "$W"; mkdir -p "$W"
. "$B/scripts/env.sh" $FW $PORT
[ $FW = flutter ] && dart --disable-analytics >/dev/null 2>&1
[ $FW = vein ] && unset JAVA_HOME ANDROID_HOME ANDROID_SDK_ROOT
total() { sleep 2; awk '$1=="total"{print $2}' "$B/proxy-count.txt"; }
before=$(total); load=$(cut -d' ' -f1 /proc/loadavg); start=$(date +%s.%N); cd "$W"
case $FW in
  flutter)
    flutter create bench
    cp "$A/lib/main.dart" bench/lib/; mkdir -p bench/assets; cp "$B"/apps/pictures/*.png bench/assets/; rm -rf bench/test
    printf '  assets:\n    - assets/\n' >> bench/pubspec.yaml
    cd bench; flutter build apk --debug --target-platform android-x64 ;;
  compose)
    android create --no-metrics empty-activity --name=Cbench -o bench
    src=bench/app/src; rm -rf $src/main/kotlin/com/example/cbench/{ui/main,data} $src/test $src/androidTest
    cp -r "$A/app/src/main/." $src/main/; mkdir -p $src/main/assets; cp "$B"/apps/pictures/*.png $src/main/assets/
    cd bench
    # With no platform 37 yet, the template's first build installs it and then fails; the second passes.
    ./gradlew -q assembleDebug || { echo RETRIED; ./gradlew -q assembleDebug; } ;;
  vein)
    "$B/vein/vein" new bench "Bench"
    cp "$A/app.blood" bench/; mkdir -p bench/assets; cp "$B"/apps/pictures/*.png bench/assets/; rm bench/app_tests.blood
    cd bench
    "$B/vein/vein" setup android --agree-to-google-sdk-licence
    "$B/vein/vein" build android ;;
  expo)
    npx --yes create-expo-app@latest bench
    cd bench; echo n | npm run reset-project
    rm -rf src/app; cp -r "$A/src/." src/; mkdir -p assets/bench; cp "$B"/apps/pictures/*.png assets/bench/ ;;
esac
end=$(date +%s.%N); after=$(total)
echo "TIME $FW $MODE $N build=$(echo "$end - $start" | bc) bytes=$((after - before)) load=$load"
