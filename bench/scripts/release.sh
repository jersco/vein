#!/bin/bash
# release.sh: release builds (arm64) of the apps in work/*-5. FWS says which, in the order they take turns; TARGET is
# apk or web. Each turn is a clean build and then a second one after a word of the title has changed. Round 0 is not
# timed: it downloads what a release build needs. Then up to ROUNDS (5) timed ones, as long as another one still fits
# into BUDGET seconds since this shell's parent started (BEGAN, seconds since 1970).
set -u
B=${B:-$HOME/bench-vein}; FWS=${FWS:-vein flutter expo}; TARGET=${TARGET:-apk}; ROUNDS=${ROUNDS:-5}
BUDGET=${BUDGET:-2400}; BEGAN=${BEGAN:-$(date +%s)}
now() { date +%s.%N; }
word() { case $1 in vein) echo 'app.blood|title: "Bench"' ;; flutter) echo "lib/main.dart|title: const Text('Bench')" ;;
  expo) echo "src/app/index.tsx|title: 'Bench'" ;; compose) echo 'app/src/main/kotlin/com/example/cbench/Navigation.kt|Text("Bench")' ;; esac; }
enter() { . "$B/scripts/env.sh" $1; [ $1 != vein ] || unset JAVA_HOME ANDROID_HOME ANDROID_SDK_ROOT; cd "$B/work/$1-5/bench"; }
gradle_clean() { rm -rf build android/build android/app/build android/app/.cxx app/build node_modules/*/android/build node_modules/*/android/.cxx; }
clean() { case $1 in vein) rm -rf .vein build .blood "$HOME/.cache/blood/objs" ;; flutter) flutter clean >/dev/null 2>&1 ;; compose) gradle_clean ;;
  expo) if [ $TARGET = web ]; then rm -rf dist; else gradle_clean; fi ;; esac; }
build() { # framework clean|second
  local cache=; [ $2 = second ] || cache=--no-build-cache
  case $1-$TARGET in
    vein-apk) "$B/vein/vein" build android ;;
    vein-web) "$B/vein/vein" build web ;;
    flutter-apk) flutter build apk --release --target-platform android-arm64 ;;
    flutter-web) flutter build web --release ;;
    compose-apk) ./gradlew -q $cache assembleRelease ;;
    expo-apk) [ -d android ] || npx expo prebuild -p android </dev/null && (cd android && ./gradlew -q $cache assembleRelease -PreactNativeArchitectures=arm64-v8a) ;;
    expo-web) if [ $2 = second ]; then npx expo export -p web; else npx expo export -p web --clear; fi ;;
  esac; }
apk() { case $1 in vein) echo build/android/Bench.apk ;; flutter) echo build/app/outputs/flutter-apk/app-release.apk ;;
  compose) echo app/build/outputs/apk/release/app-release-unsigned.apk ;; expo) echo android/app/build/outputs/apk/release/app-release.apk ;; esac; }
one() { # framework round clean|second
  local s log=$B/log/rel-$1-$TARGET-$3.log tag=REL try; [ $2 != 0 ] || tag=WARMUP
  for try in 1 2; do
    s=$(now)
    if build $1 $3 > "$log" 2>&1; then echo "$tag $1 $TARGET-$3 $2 seconds=$(echo "$(now) - $s" | bc) load=$(cut -d' ' -f1 /proc/loadavg)"; return 0; fi
    cp "$log" "$log.failed-$2-$try"; echo "FAILED $1 $TARGET-$3 round $2 try $try"; tail -15 "$log"
  done; return 1; }
turn() { # framework round
  ( enter $1; IFS='|' read -r file old <<< "$(word $1)"
    grep -qF "$old" $file || { echo "FAILED $1: no $old in $file"; exit 1; }
    clean $1; one $1 $2 clean || exit 1
    cp $file $B/log/word.keep; sed -i "s/$(printf '%s' "$old" | sed 's/[]\/$*.^[]/\\&/g')/$(printf '%s' "${old/Bench/Benched}" | sed 's/[\/&]/\\&/g')/" $file
    [ $2 = 0 ] || one $1 $2 second
    cp $B/log/word.keep $file
    if [ $TARGET = apk ] && [ -f $(apk $1) ]; then cp $(apk $1) $B/out/$1-arm64.apk; fi ); }
for fw in $FWS; do turn $fw 0 & done; wait
echo "warm-up done after $(( $(date +%s) - BEGAN ))s"
# Expo's turn takes ten minutes. When a whole round no longer fits, the quick ones may still have one, up to EXTRA.
EXTRA=${EXTRA:-$BUDGET}; last=0 quick=0
for i in $(seq $ROUNDS); do
  s=$(date +%s); who=$FWS
  if [ $(( s - BEGAN + last )) -gt $BUDGET ]; then
    who=${FWS/ expo/}
    [ "$who" != "$FWS" ] && [ $(( s - BEGAN + quick )) -le $EXTRA ] || { echo "no room for round $i"; break; }
    echo "round $i: without expo"
  fi
  quick=0
  for fw in $who; do t=$(date +%s); turn $fw $i; [ $fw = expo ] || quick=$(( quick + $(date +%s) - t )); done
  [ "$who" != "$FWS" ] || last=$(( $(date +%s) - s ))
  echo "round $i took $(( $(date +%s) - s ))s"
done
