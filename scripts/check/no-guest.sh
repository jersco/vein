#!/bin/sh
# The loader of another app's code is in Vein Go and in no other app that vein makes for release, and Vein Go's release
# has no hot reload, which listens for code of its own. Run on a Mac, after
# `./vein build gallery mac`, which makes a release:
#
#   sh scripts/check/no-guest.sh
set -eu
cd "$(dirname "$0")/../.."

# How many of the loader's functions, and of hot reload's, the program at $1 has.
loader() { nm "$1" | grep -c 'blood_guest' || true; }
reload() { nm "$1" | grep -c 'BloodReload' || true; }

gallery=build/mac/Gallery.app/Contents/MacOS/Gallery
[ -f "$gallery" ] || { echo "No $gallery. Run ./vein build gallery mac first." >&2; exit 1; }
found=$(loader "$gallery")
[ "$found" = 0 ] || { echo "The released Gallery has $found functions of the loader of other code." >&2; exit 1; }

# Vein Go's release has it, or the count above would pass whatever the app holds.
./vein build go mac >/dev/null
go=$(find "build/mac/Vein Go.app/Contents/MacOS" -type f | head -1)
[ "$(loader "$go")" != 0 ] || { echo "Vein Go has no loader: this check looks for the wrong thing." >&2; exit 1; }
listens=$(reload "$go")
[ "$listens" = 0 ] || { echo "Vein Go's release has $listens symbols of hot reload." >&2; exit 1; }
echo "The released Gallery loads no other code, Vein Go does, and it has no hot reload."
