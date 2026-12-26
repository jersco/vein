#!/bin/sh
# What an iPhone makes of a recording that was cut off (pkg/plugins/recorder/Rewrap.swift), run on this Mac.
set -eu
cd "$(dirname "$0")/../.."
command -v swiftc >/dev/null || { echo "iPhone: not run, no Swift compiler"; exit 0; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
swiftc -parse-as-library -o "$tmp/rewrap" pkg/plugins/recorder/Rewrap.swift scripts/test/rewrap-test.swift
"$tmp/rewrap" "$tmp"
