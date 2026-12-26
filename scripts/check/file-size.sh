#!/bin/sh
# A file of code stays under 800 lines, so that a person or an agent can hold it in mind. Files that were already longer
# are listed in file-size-exceptions.txt with the most they may have. That number only goes down.
#   scripts/check/file-size.sh            check
#   scripts/check/file-size.sh --update   write the list again after files became shorter; longer ones still fail
set -eu
cd "$(dirname "$0")/../.."
most=800 list=scripts/check/file-size-exceptions.txt
files() { find cli pkg gallery templates -type f \( -name '*.blood' -o -name '*.m' -o -name '*.h' -o -name '*.swift' -o -name '*.kt' -o -name '*.cpp' -o -name '*.js' -o -name '*.mjs' -o -name '*.metal.inc' \) \
  ! -path '*/build/*' ! -path '*/.*' ! -name '*_tests.blood' ! -name 'shaders.h' ! -name 'shaders_spv.h' ! -name sqlite3.mjs ! -path '*/web/zxing/*' ! -path '*/web/purchases/*' | LC_ALL=C sort; }
now=$(mktemp); trap 'rm -f "$now"' EXIT
files | while read -r f; do echo "$f $(wc -l <"$f" | tr -d ' ')"; done >"$now"
bad=$(awk -v most=$most 'NR == FNR { if ($1 !~ /^#/) may[$1] = $2; next }
  $2 > most && !($1 in may) { print $1 " has " $2 " lines, more than " most ". Split it by what its parts do." }
  $2 > most && ($1 in may) && $2 > may[$1] { print $1 " grew from " may[$1] " to " $2 " lines. Put what is new into a file of its own." }' "$list" "$now")
if [ -n "$bad" ]; then echo "$bad" >&2; exit 1; fi
# A merge that was committed half solved.
half=$(git grep -nIE '^(<<<<<<<|>>>>>>>) ' -- . | cut -c1-120 || true)
if [ -n "$half" ]; then echo "Both sides of a merge are still in:" >&2; echo "$half" >&2; exit 1; fi
if [ "${1:-}" = --update ]; then
  { echo "# Files longer than $most lines and the most each may have. Made by scripts/check/file-size.sh --update."; awk -v most=$most '$2 > most' "$now"; } >"$now.new"; mv "$now.new" "$list"
fi
echo "ok: $(awk -v most=$most '$2 > most' "$now" | wc -l | tr -d ' ') files over $most lines, none longer than before"
