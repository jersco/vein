#!/bin/sh
# The rules of the one owner of the app's sound (pkg/native/*/AudioRules.*): what the session is for all that is held.
# The iPhone's run where there is a Swift compiler, Android's where there is a Kotlin one. A machine that lacks one says so.
set -eu
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

if command -v swiftc >/dev/null; then
  swiftc -parse-as-library -o "$tmp/swift" pkg/native/ios/AudioRules.swift scripts/test/audio-test.swift
  "$tmp/swift"
else echo "iPhone: not run, no Swift compiler"; fi

own=.toolchain/android
kotlinc=${KOTLINC:-}
for k in "$own/kotlinc/bin/kotlinc" "$HOME/android/kotlinc/bin/kotlinc"; do [ -z "$kotlinc" ] && [ -x "$k" ] && kotlinc=$k; done
[ -n "$kotlinc" ] || kotlinc=$(command -v kotlinc || true)
for j in "$own/jdk/Contents/Home" "$own/jdk" "$HOME/android/jdk"; do [ -z "${JAVA_HOME:-}" ] && [ -x "$j/bin/java" ] && export JAVA_HOME="$PWD/$j" && case $j in /*) JAVA_HOME=$j ;; esac; done
if [ -n "$kotlinc" ]; then
  "$kotlinc" -nowarn -include-runtime -d "$tmp/audio.jar" pkg/native/android/AudioRules.kt scripts/test/audio-test.kt
  "${JAVA_HOME:+$JAVA_HOME/bin/}java" -jar "$tmp/audio.jar"
else echo "Android: not run, no Kotlin compiler (set KOTLINC)"; fi
