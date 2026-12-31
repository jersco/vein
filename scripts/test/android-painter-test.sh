#!/bin/sh
# What Android's painter decides, and which backend an app gets, with no phone and no graphics chip:
# pkg/ui/ext/android/replay/painter_test.cpp and choose_test.cpp.
# A machine without a C++ compiler says so. With DEEP=1 (scripts/check/deep.sh) the same code is compiled
# with the address and undefined-behaviour sanitizers.
set -eu
san=""
[ "${DEEP:-}" = 1 ] && san="-fsanitize=address,undefined"
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cxx=${CXX:-$(command -v clang++ || command -v g++ || true)}
[ -n "$cxx" ] || { echo "not run, no C++ compiler (set CXX)"; exit 0; }
host=pkg/ui/ext/android/host
"$cxx" -std=c++20 -Wall -Wextra -Werror $san -I $host pkg/ui/ext/android/replay/painter_test.cpp $host/painter.cpp $host/text.cpp $host/trust.cpp -o "$tmp/painter_test"
"$tmp/painter_test"
"$cxx" -std=c++20 -Wall -Wextra -Werror $san -pthread -I $host -I pkg/ui/ext/android/replay/stubs pkg/ui/ext/android/replay/choose_test.cpp $host/choose.cpp $host/trust.cpp -o "$tmp/choose_test"
TMPDIR="$tmp" "$tmp/choose_test"
# choose_test.cpp's Vulkan is a stand-in: the real one must still tell its note what the stand-in does.
for call in starting importing showed; do
    grep -q "note->$call(" $host/vulkan_draw.cpp || { echo "vulkan_draw.cpp no longer calls Note::$call, which choose_test.cpp's stand-in does"; exit 1; }
done
