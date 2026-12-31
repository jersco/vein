#!/bin/sh
# A component names a colour by its token (`e.of(e.theme.colors.card)`, `e.color(.Primary)`), and never types one of
# its own: in pkg/vein, pkg/chart, pkg/chat and pkg/board a typed colour is a `ui.Color { r: ... }` with numbers, a
# `from_rgb`/`srgb` (or `rgb`/`hex`-like) call whose first number is typed, a `0xRRGGBB`, or a `"#..."` colour.
# `ui.Color { a: 0.5, ..c }` only changes the alpha of a token and is allowed, as the tokens in `tokens/` are.
# Files that still type colours are listed in colors-exceptions.txt with how many they may have. That number only goes down.
#   scripts/check/colors.sh            check
#   scripts/check/colors.sh --list     show every colour typed, with its line
#   scripts/check/colors.sh --update   write the list again after some are gone; more still fails
set -eu
cd "$(dirname "$0")/../.."
list=scripts/check/colors-exceptions.txt
now=$(mktemp); trap 'rm -f "$now"' EXIT
find pkg/vein pkg/chart pkg/chat pkg/board -type f -name '*.blood' ! -name '*_tests.blood' ! -path '*/tokens/*' | LC_ALL=C sort | while read -r f; do
  awk -v file="$f" -v show="${1:-}" '
    # Blank the span at `at` of length `n` in the global `s`, so one colour is not counted twice.
    function blank(at, len,   i, pad) {
      pad = ""
      for (i = 0; i < len; i++) pad = pad " "
      s = substr(s, 1, at - 1) pad substr(s, at + len)
    }
    {
      line = $0; sub(/\/\/.*/, "", line); was = found; s = line
      # A colour made from typed numbers: from_rgb(0x...), from_rgb(0u32, ...), srgb(1, ...), rgb(...), hex...(...).
      while (match(s, /(from_rgb|srgb|rgb|hex[A-Za-z_]*)[(][ ]*[0-9][0-9a-fA-FxX._]*/)) { found++; blank(RSTART, RLENGTH) }
      # A ui.Color { r: ..., g: ..., b: ... } with numbers, on one line or over several. Only the alpha is allowed.
      if (incolor) {
        if (!counted && line ~ /[,{][[:space:]]*[rgb]:[[:space:]]*[0-9]/) { found++; counted = 1 }
        if (line ~ /}/) { incolor = 0; counted = 0 }
      }
      while (match(s, /Color[[:space:]]*[{]/)) {
        at = RSTART; rest = substr(s, at); stop = index(rest, "}")
        if (stop == 0) {
          if (substr(rest, 1) ~ /[,{][[:space:]]*[rgb]:[[:space:]]*[0-9]/ && !counted) { found++; counted = 1 }
          blank(at, length(s) - at + 1); incolor = 1; break
        }
        if (substr(rest, 1, stop) ~ /[,{][[:space:]]*[rgb]:[[:space:]]*[0-9]/) found++
        blank(at, stop); counted = 0
      }
      # A 0xRRGGBB anywhere else (a longer 0x... is a flag or a mask, not a colour).
      while (match(s, /0[xX][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F]/)) {
        if (substr(s, RSTART + RLENGTH, 1) !~ /[0-9a-fA-F]/) found++
        blank(RSTART, RLENGTH)
      }
      # A "#..." colour in a string: 3, 4, 6 or 8 figures, as a page would write it.
      while (match(s, /"#[0-9a-fA-F]+"/)) {
        n = RLENGTH - 3
        if (n == 3 || n == 4 || n == 6 || n == 8) found++
        blank(RSTART, RLENGTH)
      }
      if (show == "--list" && found > was) printf "%s:%d: %s\n", file, NR, $0 > "/dev/stderr"
    }
    END { if (found) print file, found }' "$f"
done >"$now"
bad=$(awk 'NR == FNR { if ($1 !~ /^#/) may[$1] = $2; next }
  $2 > (may[$1] + 0) { print $1 " types " $2 " colours, " (may[$1] + 0) " allowed. Name it from the tokens: e.of(e.theme.colors....) or e.color(...)." }' "$list" "$now" 2>/dev/null || true)
if [ "${1:-}" = --update ] && { [ -z "$bad" ] || [ ! -s "$list" ]; }; then
  { echo "# Files that still type a colour, and how many each may. Made by scripts/check/colors.sh --update."; cat "$now"; } >"$list"; bad=""
fi
if [ -n "$bad" ]; then echo "$bad" >&2; exit 1; fi
echo "ok: $(awk '{ n += $2 } END { print n + 0 }' "$now") typed colours left in pkg/vein, pkg/chart, pkg/chat and pkg/board, none more than before"
