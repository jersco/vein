#!/bin/sh
# The space between parts comes from one scale (pkg/vein/tokens/space.blood), so no component types a gap or a padding
# of its own: it asks `e.space(.Near)` or the like. Files that still type numbers are listed in spacing-exceptions.txt
# with how many they may have. That number only goes down.
#   scripts/check/spacing.sh            check
#   scripts/check/spacing.sh --list     show every number typed, with its line
#   scripts/check/spacing.sh --update   write the list again after some are gone; more still fails
set -eu
cd "$(dirname "$0")/../.."
list=scripts/check/spacing-exceptions.txt
now=$(mktemp); trap 'rm -f "$now"' EXIT
find pkg/vein pkg/chart pkg/chat pkg/board -type f -name '*.blood' ! -name '*_tests.blood' ! -path '*/tokens/*' | LC_ALL=C sort | while read -r f; do
  awk -v file="$f" -v show="${1:-}" '
    # A number that is not zero, after `before`, each time it is found.
    function typed(line, before,   n, rest) {
      rest = line
      while (match(rest, before "[0-9]+(\\.[0-9]+)?")) {
        n = substr(rest, RSTART, RLENGTH); sub("^" before, "", n)
        if (n + 0 != 0) found++
        rest = substr(rest, RSTART + RLENGTH)
      }
    }
    {
      line = $0; sub(/\/\/.*/, "", line); was = found
      typed(line, "gap: *")
      if (line ~ /Insets/) {
        typed(line, "(left|top|right|bottom): *"); typed(line, "Insets\\.all\\( *"); typed(line, "Insets\\.xy\\( *")
        typed(line, "Insets\\.xy\\([^,()]*, *")
      }
      if (line ~ /\.spacer\(/) typed(line, "\\.Fixed\\( *")
      if (show == "--list" && found > was) printf "%s:%d: %s\n", file, NR, $0 > "/dev/stderr"
    }
    END { if (found) print file, found }' "$f"
done >"$now"
bad=$(awk 'NR == FNR { if ($1 !~ /^#/) may[$1] = $2; next }
  $2 > (may[$1] + 0) { print $1 " types " $2 " gaps or paddings, " (may[$1] + 0) " allowed. Take a step of the scale: e.space(.Near)." }' "$list" "$now" 2>/dev/null || true)
if [ "${1:-}" = --update ] && { [ -z "$bad" ] || [ ! -s "$list" ]; }; then
  { echo "# Files that still type a gap or padding, and how many each may. Made by scripts/check/spacing.sh --update."; cat "$now"; } >"$list"; bad=""
fi
if [ -n "$bad" ]; then echo "$bad" >&2; exit 1; fi
echo "ok: $(awk '{ n += $2 } END { print n + 0 }' "$now") typed gaps and paddings left in pkg/vein, pkg/chart, pkg/chat and pkg/board, none more than before"
