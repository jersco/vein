#!/bin/sh
# When a repeating note comes (pkg/plugins/notify): the same dates asked of the web's code, of Android's and of iOS's own
# trigger, around the ends of short months and both clock changes. A machine that lacks one says so.
set -eu
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
export TZ=America/New_York

# Runs a command with the cases after it. Each: name | hour minute weekday(1 = Sunday) day | asked at noon of this day of 2027 | what comes
with_cases() {
  "$@" \
    "monthly on the 31st | 9 0 0 31 | 01-15 | 01-31 09:00, 03-01 09:00, 03-31 09:00, 05-01 09:00, 05-31 09:00" \
    "monthly on the 30th | 9 0 0 30 | 01-15 | 01-30 09:00, 03-01 09:00, 03-30 09:00, 04-30 09:00" \
    "monthly on the 1st | 8 5 0 1 | 01-15 | 02-01 08:05, 03-01 08:05, 04-01 08:05" \
    "Sundays at 9 into summer time | 9 0 1 0 | 03-05 | 03-07 09:00, 03-14 09:00, 03-21 09:00" \
    "Sundays at the hour summer time skips | 2 30 1 0 | 03-05 | 03-07 02:30, 03-14 03:30, 03-21 02:30" \
    "Sundays at the hour that comes twice | 1 30 1 0 | 11-05 | 11-07 01:30, 11-14 01:30, 11-21 01:30" \
    "Mondays at 9 out of summer time | 9 0 2 0 | 10-30 | 11-01 09:00, 11-08 09:00" \
    "daily at the skipped hour | 2 30 0 0 | 03-12 | 03-13 02:30, 03-14 03:30, 03-15 02:30"
}

if command -v node >/dev/null; then echo "browser:"; with_cases node scripts/test/note-times-test.mjs
else echo "browser: not run, no Node"; fi

if command -v swiftc >/dev/null && [ "$(uname)" = Darwin ]; then
  echo "iPhone and Mac:"
  xcrun --sdk macosx swiftc -parse-as-library -o "$tmp/swift" pkg/plugins/notify/NoteTimes.swift scripts/test/note-times-test.swift
  with_cases "$tmp/swift"
else echo "iPhone and Mac: not run, this is no Mac"; fi

own=.toolchain/android
kotlinc=${KOTLINC:-}
for k in "$own/kotlinc/bin/kotlinc" "$HOME/android/kotlinc/bin/kotlinc"; do [ -z "$kotlinc" ] && [ -x "$k" ] && kotlinc=$k; done
[ -n "$kotlinc" ] || kotlinc=$(command -v kotlinc || true)
for j in "$own/jdk/Contents/Home" "$own/jdk" "$HOME/android/jdk"; do [ -z "${JAVA_HOME:-}" ] && [ -x "$j/bin/java" ] && export JAVA_HOME="$PWD/$j" && case $j in /*) JAVA_HOME=$j ;; esac; done
if [ -n "$kotlinc" ]; then
  echo "Android:"
  "$kotlinc" -nowarn -include-runtime -d "$tmp/times.jar" pkg/plugins/notify/NoteTimes.kt scripts/test/note-times-test.kt
  with_cases "${JAVA_HOME:+$JAVA_HOME/bin/}java" -jar "$tmp/times.jar"
else echo "Android: not run, no Kotlin compiler (set KOTLINC)"; fi
