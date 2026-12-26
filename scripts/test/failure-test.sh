#!/bin/sh
# A failure with a kit's own code, as each host packs it: the browser's in Node, the iPhone's and the Mac's on a Mac,
# Android's where there is a Kotlin compiler. A machine that lacks one says so and goes on.
set -eu
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

if command -v node >/dev/null; then node scripts/test/failure-test.mjs
else echo "browser: not run, no Node"; fi

if [ "$(uname)" = Darwin ]; then
  xcrun swiftc -parse-as-library -swift-version 5 -o "$tmp/swift" pkg/native/ios/Packet.swift scripts/test/failure-test.swift
  "$tmp/swift"
else echo "iPhone and Mac: not run, this is no Mac"; fi

own=.toolchain/android
kotlinc=${KOTLINC:-}
for k in "$own/kotlinc/bin/kotlinc" "$HOME/android/kotlinc/bin/kotlinc"; do [ -z "$kotlinc" ] && [ -x "$k" ] && kotlinc=$k; done
[ -n "$kotlinc" ] || kotlinc=$(command -v kotlinc || true)
for j in "$own/jdk/Contents/Home" "$own/jdk" "$HOME/android/jdk"; do [ -z "${JAVA_HOME:-}" ] && [ -x "$j/bin/java" ] && export JAVA_HOME="$PWD/$j" && case $j in /*) JAVA_HOME=$j ;; esac; done
if [ -n "$kotlinc" ]; then
  "$kotlinc" -nowarn -include-runtime -d "$tmp/failure.jar" pkg/native/android/Packets.kt scripts/test/failure-test.kt
  "${JAVA_HOME:+$JAVA_HOME/bin/}java" -jar "$tmp/failure.jar"
else echo "Android: not run, no Kotlin compiler (set KOTLINC)"; fi
