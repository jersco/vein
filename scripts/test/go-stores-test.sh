# Vein Go's list of web storage to take away, tried on this Mac. Nothing of WebKit is in it.
set -eu
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
xcrun swiftc -swift-version 5 -parse-as-library -o "$tmp/test" apps/go/host/OwedStores.swift scripts/test/go-stores-test.swift
"$tmp/test"
