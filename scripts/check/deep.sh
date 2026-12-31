#!/bin/sh
# The tests of the packages that work with raw bytes, text and layout, again under each sanitizer, with memory
# poisoned and no cache: `ui` (its text, slab and gpu parts), `gpu`, `markdown`, `color`, `chart`, `tool.live`
# and `drive` with its `drive.wire` and `drive.door`. A mistake in memory or in a number then traps where it
# happens, in our code or in what it calls. With no argument the C++ painter test of Android's painter runs too
# (scripts/test/android-painter-test.sh), compiled with DEEP=1, which adds the same sanitizers to its compile.
#   scripts/check/deep.sh            every deep package, both sanitizers, and the painter test
#   scripts/check/deep.sh ui         one package, both sanitizers
# The compiler is ${BLOOD:-blood}: set BLOOD to use another, as on a machine without one on the path.
set -eu
cd "$(dirname "$0")/../.."
BLOOD_BIN="${BLOOD:-${B:-blood}}"
PACKAGES="ui gpu markdown color chart tool.live drive drive.wire drive.door"
if [ -n "${1:-}" ]; then
    case " $PACKAGES " in
        *" $1 "*) PACKAGES="$1" ;;
        *) echo "no deep package named $1. One of: $PACKAGES" >&2; exit 1 ;;
    esac
    painter=""
else
    painter=1
fi
for san in asan ubsan; do
    echo "test --$san $PACKAGES"
    BLOOD_RT_POISON=1 BLOOD_RT_NOCACHE=1 "$BLOOD_BIN" test --release --timeout=60 --$san $PACKAGES
done
if [ -n "$painter" ]; then
    echo "test C++ with DEEP=1"
    DEEP=1 sh scripts/test/android-painter-test.sh
fi
echo "ok: deep tests passed under asan and ubsan"
