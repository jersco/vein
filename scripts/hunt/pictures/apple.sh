#!/bin/sh
# On a Mac: the iPhone's picture loader, built for Mac Catalyst, against the slow server.
#   sh scripts/hunt/pictures/apple.sh [runs], on each of two trees to compare them
set -eu
here=$(cd "$(dirname "$0")" && pwd -P); top=$(cd "$here/../../.." && pwd -P)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
sdk=$(xcrun --sdk macosx --show-sdk-path)
swiftc -swift-version 5 -target arm64-apple-ios17.0-macabi -sdk "$sdk" -Fsystem "$sdk/System/iOSSupport/System/Library/Frameworks" \
    "$top/pkg/native/ios/Pictures.swift" "$top/pkg/native/ios/Packet.swift" "$here/apple/main.swift" -o "$work/pictures"
node "$here/apple.mjs" "$work/pictures" "${1:-5}"
