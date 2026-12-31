#!/bin/sh
# Every package says which of the system's own powers it may use. The packages of `pkg/` are the framework and use none:
# they reach the phone through `native`, so a component or a plugin that starts reading files, the network or the clock
# is refused when it is checked. An app's package says its own list in `caps`.
#   scripts/check/caps.sh            check
set -eu
cd "$(dirname "$0")/../.."
bad=$(find pkg apps gallery templates docs cli -name package.blood -not -path '*/build/*' -not -path '*/.*' | LC_ALL=C sort | while read -r f; do
  if ! grep -q '^[[:space:]]*caps:' "$f"; then
    echo "$f names no caps"
    continue
  fi
  if [ "${f#pkg/}" != "$f" ] && ! grep -q '^[[:space:]]*caps:[[:space:]]*\[\]' "$f"; then
    echo "$f is a package of the framework and must have caps: []"
  fi
done)
if [ -n "$bad" ]; then echo "$bad" >&2; exit 1; fi
echo "ok: every package names its capabilities, and the framework's use none"
