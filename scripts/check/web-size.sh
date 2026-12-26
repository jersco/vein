# The web build of a new app stays near the size written in scripts/check/web-size, in KB as `vein build web` says it.
# Growth of more than 5 % fails: make it smaller again, or raise the number there and say why in CHANGELOG.md.
set -eu
here=$(cd "$(dirname "$0")/../.." && pwd)
limit=$(cat "$here/scripts/check/web-size")
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
"$here/vein" new "$tmp/blank" >/dev/null
cd "$tmp/blank"
"$here/vein" build web >"$tmp/said" 2>&1 || { cat "$tmp/said"; exit 1; }
size=$(sed -n 's/.* \([0-9][0-9]*\) KB to load.*/\1/p' "$tmp/said")
[ -n "$size" ] || { cat "$tmp/said"; echo "FAILED: no size in what vein said" >&2; exit 1; }
if [ $((size * 100)) -gt $((limit * 105)) ]; then
  echo "FAILED: a new app loads $size KB on the web, more than 5 % over the $limit KB in scripts/check/web-size" >&2
  exit 1
fi
echo "ok: a new app loads $size KB on the web (scripts/check/web-size: $limit)"
