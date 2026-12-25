#!/bin/sh
# Which files `files.pick` lets a person choose (../FilesRules.swift). It needs a Swift compiler, and says so where there
# is none. Android and the web take a MIME type as it is.
set -eu
cd "$(dirname "$0")/.."
out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
if command -v swiftc >/dev/null; then
    swiftc -parse-as-library -o "$out/swift" FilesRules.swift test/Rules.swift
    "$out/swift"
else echo "iPhone: not run, no Swift compiler"; fi
