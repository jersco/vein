#!/bin/sh
# betterauth's client against a real Better Auth server, pinned in package-lock.json, on this computer only: once with
# the server an Expo app has (`expo()`), once with one that has only `bearer()`. Needs Node 22.5 or newer and a network
# for `npm ci` the first time. The tests are pkg/plugins/betterauth/server_tests.blood.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
cd "$here/../../.."
tmp=$(mktemp -d); pid=
trap '[ -z "$pid" ] || kill "$pid" 2>/dev/null; rm -rf "$tmp"' EXIT
cp "$here/package.json" "$here/package-lock.json" "$here/server.mjs" "$tmp/"
(cd "$tmp" && npm ci --ignore-scripts --no-audit --no-fund >/dev/null)

port=${BETTERAUTH_PORT:-4599}
for mode in expo bearer; do
  node --no-warnings "$tmp/server.mjs" "$port" "$mode" > "$tmp/$mode.log" 2>&1 &
  pid=$!
  for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do curl -s -o /dev/null "http://localhost:$port/api/auth/ok" && break; sleep 0.5; done
  echo "Better Auth with $mode():"
  BETTERAUTH_TEST="http://localhost:$port" BETTERAUTH_MODE=$mode ./vein test betterauth || { cat "$tmp/$mode.log"; exit 1; }
  kill "$pid"; wait "$pid" 2>/dev/null || true; pid=
done
