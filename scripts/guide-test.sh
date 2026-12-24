#!/bin/sh
# Follows docs/plugins.md to the letter: `vein new plugin`, every file the page gives, checks, tests and builds, and then
# adds the plugin to a new app from git. Whatever fails here is a mistake in the page or in the tool.
#
#   sh scripts/guide-test.sh            check, test, web, and Android where its tools are
#   sh scripts/guide-test.sh --mac      only what needs a Mac: the two apps for the Mac, which compiles the page's Swift
set -eu
here=$(cd "$(dirname "$0")/.." && pwd -P)
work=$(mktemp -d)
work=$(cd "$work" && pwd -P)
trap 'rm -rf "$work"' EXIT
vein=$here/vein
cd "$work"

mac=${1:-}
check() { if [ "$mac" != --mac ]; then "$vein" "$1"; fi; }
build() {
    if [ "$mac" = --mac ]; then "$vein" build mac; return; fi
    "$vein" build web
    if [ -e "$here/.toolchain/android" ] || [ -n "${ANDROID_HOME:-}" ]; then "$vein" build android
    else echo "No Android tools here: the Android build was not tried."; fi
}

"$vein" new plugin vein-confetti
cd vein-confetti
# Each `<!-- file: PATH -->` of the page, and the block under it.
awk -v out="$PWD" '
    /^<!-- file: / { path = out "/" $3; next }
    path != "" && /^```/ { if (inside) { close(path); path = ""; inside = 0 } else { inside = 1; printf "" > path }; next }
    inside { print >> path }
' "$here/docs/plugins.md"
if command -v node >/dev/null; then node --input-type=module --check <confetti.js; fi
check check
check test
build

git init -q . && git add -A && git -c user.name=test -c user.email=test@example.invalid commit -qm Confetti && git tag v0.1.0
cd "$work"
"$vein" new shop
cd shop
"$vein" add "file://$work/vein-confetti"
check check
build
"$vein" remove confetti
echo "The page was followed to the end."
