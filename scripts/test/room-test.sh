#!/bin/sh
# What an iPhone takes for a full phone and for a lost connection (pkg/native/ios/AppFiles.swift), run on this Mac.
# Android's half is in refusals-test.sh. A machine with no Swift compiler says so.
set -eu
cd "$(dirname "$0")/../.."
command -v swiftc >/dev/null || { echo "iPhone: not run, no Swift compiler"; exit 0; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
swiftc -parse-as-library -o "$tmp/room" pkg/native/ios/AppFiles.swift scripts/test/room-test.swift
"$tmp/room"
