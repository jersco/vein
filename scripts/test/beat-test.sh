#!/bin/sh
# When an iPhone pings a socket and when it gives one up (pkg/native/ios/SocketBeat.swift), run on this Mac. Android's
# half is in refusals-test.sh. A machine with no Swift compiler says so.
set -eu
cd "$(dirname "$0")/../.."
command -v swiftc >/dev/null || { echo "iPhone: not run, no Swift compiler"; exit 0; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
swiftc -parse-as-library -o "$tmp/beat" pkg/native/ios/SocketBeat.swift scripts/test/beat-test.swift
"$tmp/beat"
