#!/bin/sh
# Who has a drag on an iPhone's editor, the editor or the page (pkg/native/ios/ScrollRules.swift), run on this Mac.
# Android asks its own views the same (pkg/native/android/Views.kt). A machine with no Swift compiler says so.
set -eu
cd "$(dirname "$0")/../.."
command -v swiftc >/dev/null || { echo "iPhone: not run, no Swift compiler"; exit 0; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
swiftc -parse-as-library -o "$tmp/scroll" pkg/native/ios/ScrollRules.swift scripts/test/scroll-test.swift
"$tmp/scroll"
