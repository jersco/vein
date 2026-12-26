#!/bin/sh
# The three queues behind `report`, each run on its own: the browser's in Node, the iPhone's on a Mac, Android's where
# there is a Kotlin compiler. A machine that lacks one says so and goes on.
set -eu
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

if command -v node >/dev/null; then echo "browser:"; node scripts/test/report-test.mjs
else echo "browser: not run, no Node"; fi

if [ "$(uname)" = Darwin ]; then
  echo "iPhone and Mac:"
  sdk=$(xcrun --sdk macosx --show-sdk-path)
  # A program for the Mac that has UIKit, with no app around it. Its files go into a folder of its own.
  xcrun swiftc -sdk "$sdk" -target "$(uname -m)-apple-ios17.0-macabi" -Fsystem "$sdk/System/iOSSupport/System/Library/Frameworks" \
    -parse-as-library -swift-version 5 -o "$tmp/swift" pkg/plugins/report/Report.swift scripts/test/report-test.swift
  mkdir "$tmp/home"; CFFIXED_USER_HOME="$tmp/home" "$tmp/swift"
else echo "iPhone and Mac: not run, this is no Mac"; fi

own=.toolchain/android
kotlinc=${KOTLINC:-}
for k in "$own/kotlinc/bin/kotlinc" "$HOME/android/kotlinc/bin/kotlinc"; do [ -z "$kotlinc" ] && [ -x "$k" ] && kotlinc=$k; done
[ -n "$kotlinc" ] || kotlinc=$(command -v kotlinc || true)
for j in "$own/jdk/Contents/Home" "$own/jdk" "$HOME/android/jdk"; do [ -z "${JAVA_HOME:-}" ] && [ -x "$j/bin/java" ] && export JAVA_HOME="$PWD/$j" && case $j in /*) JAVA_HOME=$j ;; esac; done
if [ -n "$kotlinc" ]; then
  echo "Android:"
  "$kotlinc" -nowarn -include-runtime -d "$tmp/queue.jar" pkg/plugins/report/ReportQueue.kt scripts/test/report-test.kt
  "${JAVA_HOME:+$JAVA_HOME/bin/}java" -jar "$tmp/queue.jar"
else echo "Android: not run, no Kotlin compiler (set KOTLINC)"; fi
