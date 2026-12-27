#!/bin/sh
# Vein knows no package of game graphics: what such a package needs is `View.door`, which anybody's package can use
# (docs/design/door.md). Nothing in the framework, the tool, the templates or the Gallery names `life` or its types.
#   sh scripts/check/no-life.sh
set -eu
cd "$(dirname "$0")/../.."
named=$(git grep -nIE '(^|[^A-Za-z0-9_./-])life\.[A-Za-z_]|jersco/life|^ *(use|namespace) life\b|"life"' -- pkg cli templates gallery ':!pkg/THIRD-PARTY-NOTICES.md' | cut -c1-160 || true)
if [ -n "$named" ]; then
  echo "These name the package life, and Vein is not to know it:" >&2
  echo "$named" >&2
  exit 1
fi
echo "ok: nothing in pkg, cli, templates or gallery names life"
