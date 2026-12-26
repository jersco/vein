#!/bin/sh
# What `health.sync` takes out of Health and writes to it (pkg/plugins/health/HealthPlan.*): the same cases on both.
# The iPhone's run where there is a Swift compiler, Android's where there is a Kotlin one. A machine that lacks one says so.
set -eu
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

if command -v swiftc >/dev/null; then
  swiftc -parse-as-library -o "$tmp/swift" pkg/plugins/health/HealthPlan.swift scripts/test/health-test.swift
  "$tmp/swift"
else echo "iPhone: not run, no Swift compiler"; fi

own=.toolchain/android
kotlinc=${KOTLINC:-}
for k in "$own/kotlinc/bin/kotlinc" "$HOME/android/kotlinc/bin/kotlinc"; do [ -z "$kotlinc" ] && [ -x "$k" ] && kotlinc=$k; done
[ -n "$kotlinc" ] || kotlinc=$(command -v kotlinc || true)
for j in "$own/jdk/Contents/Home" "$own/jdk" "$HOME/android/jdk"; do [ -z "${JAVA_HOME:-}" ] && [ -x "$j/bin/java" ] && export JAVA_HOME="$PWD/$j" && case $j in /*) JAVA_HOME=$j ;; esac; done
if [ -n "$kotlinc" ]; then
  "$kotlinc" -nowarn -include-runtime -d "$tmp/health.jar" pkg/plugins/health/HealthPlan.kt scripts/test/health-test.kt
  "${JAVA_HOME:+$JAVA_HOME/bin/}java" -jar "$tmp/health.jar"
else echo "Android: not run, no Kotlin compiler (set KOTLINC)"; fi
