#!/bin/sh
# Which files `files.pick` lets a person choose (../FilesRules.swift). It needs a Mac, as Apple's list of kinds is not
# in the Swift that Linux has, and says so elsewhere. Android and the web take a MIME type as it is.
set -eu
cd "$(dirname "$0")/.."
out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
if [ "$(uname)" = Darwin ]; then
    swiftc -parse-as-library -o "$out/swift" FilesRules.swift test/Rules.swift
    "$out/swift"
else echo "iPhone: not run, this is not a Mac"; fi
