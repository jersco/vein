#!/bin/sh
# What a request's redirect takes along: Apple's half on a Mac, Android's where there is a Kotlin compiler, the
# browser's where there is Playwright. A machine that lacks one says so and goes on.
set -eu
cd "$(dirname "$0")/../.."
command -v node >/dev/null || { echo "not run, no Node"; exit 0; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

status=0; node scripts/test/redirect-test.mjs || status=$?
# 3 is what browser.mjs ends with where there is no browser.
[ "$status" = 0 ] || [ "$status" = 3 ] || exit "$status"

if [ "$(uname)" = Darwin ]; then
  xcrun swiftc -parse-as-library -swift-version 5 -o "$tmp/swift" pkg/plugins/http/Redirects.swift scripts/test/redirect-test.swift
  node scripts/test/redirect-test.mjs "$tmp/swift"
else echo "iPhone and Mac: not run, this is no Mac"; fi

own=.toolchain/android
kotlinc=${KOTLINC:-}
for k in "$own/kotlinc/bin/kotlinc" "$HOME/android/kotlinc/bin/kotlinc"; do [ -z "$kotlinc" ] && [ -x "$k" ] && kotlinc=$k; done
[ -n "$kotlinc" ] || kotlinc=$(command -v kotlinc || true)
for j in "$PWD/$own/jdk/Contents/Home" "$PWD/$own/jdk" "$HOME/android/jdk"; do [ -z "${JAVA_HOME:-}" ] && [ -x "$j/bin/java" ] && export JAVA_HOME="$j"; done
if [ -n "$kotlinc" ]; then
  "$kotlinc" -nowarn -include-runtime -d "$tmp/redirects.jar" pkg/plugins/http/Redirects.kt scripts/test/redirect-test.kt
  node scripts/test/redirect-test.mjs "${JAVA_HOME:+$JAVA_HOME/bin/}java" -jar "$tmp/redirects.jar"
else echo "Android: not run, no Kotlin compiler (set KOTLINC)"; fi
