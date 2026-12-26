#!/bin/sh
# What a purchase is told as, one thing after another (../StoreRules.*, and ../store.js). The iPhone's run where there is
# a Swift compiler, Android's where there is a Kotlin one (`vein setup android`). A machine that lacks one says so.
set -eu
cd "$(dirname "$0")/.."
out=$(mktemp -d); trap 'rm -rf "$out"' EXIT

node test/web.mjs
if command -v swiftc >/dev/null; then
    swiftc -parse-as-library -o "$out/swift" StoreRules.swift test/Rules.swift
    "$out/swift"
else echo "iPhone: not run, no Swift compiler"; fi

T=$PWD/../../../.toolchain/android
kotlinc=${KOTLINC:-$T/kotlinc/bin/kotlinc}
[ -x "$kotlinc" ] || kotlinc=$(command -v kotlinc || true)
[ -n "$kotlinc" ] || { echo "Android: not run, no Kotlin compiler (vein setup android, or set KOTLINC)"; exit 0; }
# The JDK `vein setup` fetched, or else the computer's own.
if [ -d "$T/jdk" ]; then
    export JAVA_HOME="$T/jdk"
    [ -d "$JAVA_HOME/Contents/Home" ] && JAVA_HOME=$JAVA_HOME/Contents/Home
fi
"$kotlinc" -nowarn -include-runtime -d "$out/store.jar" StoreRules.kt test/Rules.kt
"${JAVA_HOME:+$JAVA_HOME/bin/}java" -jar "$out/store.jar"
