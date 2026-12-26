#!/bin/sh
# What reads a PNG's own colors on an iPhone reads them right, against ImageIO on a Mac. A machine without Swift says so.
set -eu
cd "$(dirname "$0")/../.."
command -v swiftc >/dev/null || { echo "no Swift compiler here: not tried"; exit 0; }
[ "$(uname)" = Darwin ] || { echo "ImageIO is on Apple's machines only: not tried"; exit 0; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
swiftc -O -parse-as-library -o "$tmp/try" pkg/native/ios/PNGPixels.swift scripts/test/png-test.swift
"$tmp/try" scripts/test/door/proof/assets/four.png "$@"
