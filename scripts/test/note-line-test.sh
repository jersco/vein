#!/bin/sh
# What is asked of the iPhone's notification service (pkg/plugins/notify/NoteLine.swift): in the order asked, and off the
# main thread. A machine that is no Mac says so.
set -eu
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

if command -v swiftc >/dev/null && [ "$(uname)" = Darwin ]; then
  xcrun --sdk macosx swiftc -parse-as-library -o "$tmp/line" pkg/plugins/notify/NoteLine.swift scripts/test/note-line-test.swift
  "$tmp/line"
else echo "not run, this is no Mac"; fi
