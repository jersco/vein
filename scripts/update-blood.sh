#!/bin/sh
# Moves Vein to another release of Blood: takes the release's checksums and writes the version and them where they are
# pinned. It changes files and runs nothing of Blood's. What comes after is in docs/blood-releases.md.
#   scripts/update-blood.sh 0.0.23
set -eu
cd "$(dirname "$0")/.."
new=${1:-}
case $new in ''|*[!0-9.]*) echo "Say which release, as in: scripts/update-blood.sh 0.0.23" >&2; exit 2 ;; esac
old=$(sed -n 's/^version=//p' vein)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
curl -fsSL --retry 3 --proto '=https' -o "$tmp/sums" "https://github.com/anomalyco/blood/releases/download/v$new/SHA256SUMS.txt" ||
  { echo "No checksums for Blood $new. Is it released?" >&2; exit 1; }

# All three are read before anything is written, so that a release without one changes nothing.
sum_of() {
  s=$(awk -v f="blood-$new-$1.tar.gz" '$2 == f && length($1) == 64 && $1 !~ /[^0-9a-f]/ { print $1 }' "$tmp/sums")
  [ -n "$s" ] || { echo "Blood $new lists no checksum for blood-$new-$1.tar.gz. Nothing was changed." >&2; exit 1; }
  echo "$s"
}
mac=$(sum_of macos-arm64); x86=$(sum_of linux-x86_64); arm=$(sum_of linux-arm64)

change() { sed "$2" "$1" >"$tmp/file"; cat "$tmp/file" >"$1"; }
change vein "s/^version=.*/version=$new/
s/\(system=macos-arm64 sha=\)[0-9a-f]*/\1$mac/
s/\(system=linux-x86_64 sha=\)[0-9a-f]*/\1$x86/
s/\(system=linux-arm64 sha=\)[0-9a-f]*/\1$arm/"
change cli/project.blood "s/^pub const BLOOD: str = \".*\"/pub const BLOOD: str = \"$new\"/"
change docs/compared.md "s/(Blood [0-9.]*[0-9])/(Blood $new)/"
for pin in "vein version=$new" "vein sha=$mac" "vein sha=$x86" "vein sha=$arm" "cli/project.blood \"$new\""; do
  grep -qF "${pin#* }" "${pin%% *}" || { echo "${pin%% *} did not take ${pin#* }: the line it is on has changed. Fix this script." >&2; exit 1; }
done

cat <<EOF
Blood $old -> $new. Notes of the release: https://github.com/anomalyco/blood/releases/tag/v$new

Now:
  ./vein check
  ./vein test
  ./vein test gallery --pictures
  ./vein build gallery web && ./vein build gallery iphone && ./vein build gallery android

Then follow docs/blood-releases.md: the bugs we work around, hot reload, and what Blood changed in its ui.
EOF
