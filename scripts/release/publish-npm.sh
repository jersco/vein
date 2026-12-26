# Puts the packed files on npm. Each system's package goes first, so that `vein` never asks for one that is not there yet.
# Packages that npm already has at this version are left, so it can run again after a failure.
# Usage: scripts/release/publish-npm.sh FOLDER   (FOLDER holds the three files of a release)
set -eu
here=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
for s in macos-arm64 linux-x86_64 linux-arm64; do [ -f "$1/vein-$s.tar.gz" ] || { echo "no $1/vein-$s.tar.gz" >&2; exit 1; }; done
node "$here/scripts/release/package-npm.mjs" "$1" "$tmp"
for s in macos-arm64 linux-x86_64 linux-arm64 vein; do
  id=$(node -p "const p = require('$tmp/$s/package.json'); p.name + '@' + p.version")
  if [ "$(npm view "$id" version 2>/dev/null)" ]; then echo "npm has $id"; else npm publish "$tmp/$s"; fi
done
