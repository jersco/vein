#!/bin/sh
# Follows docs/plugins.md to the letter: `vein new plugin`, every file the page gives, checks, tests and builds, and then
# adds the plugin to a new app from git. Whatever fails here is a mistake in the page or in the tool.
#
#   sh scripts/test/guide-test.sh            check, test, web, and Android where its tools are
#   sh scripts/test/guide-test.sh --mac      only what needs a Mac: the two apps for the Mac, which compiles the page's Swift
set -eu
here=$(cd "$(dirname "$0")/../.." && pwd -P)
work=$(mktemp -d)
work=$(cd "$work" && pwd -P)
trap 'rm -rf "$work"' EXIT
vein=$here/vein
cd "$work"

mac=${1:-}
check() { if [ "$mac" != --mac ]; then "$vein" "$1"; fi; }
build() {
    if [ "$mac" = --mac ]; then "$vein" build mac; return; fi
    # A fresh app, and the page's plugin in it, build without a warning.
    "$vein" build web >"$work/web.log" 2>&1 || { cat "$work/web.log"; exit 1; }
    cat "$work/web.log"
    if grep -q "No icon" "$work/web.log"; then echo "FAILED: the web build warns"; exit 1; fi
    if [ -e "$here/.toolchain/android" ] || [ -n "${ANDROID_HOME:-}" ]; then "$vein" build android
    else echo "No Android tools here: the Android build was not tried."; fi
}

# Each `<!-- TAG: PATH -->` of the page, and the block under it.
page() {
    awk -v out="$PWD" -v tag="$1:" '
        $1 == "<!--" && $2 == tag { path = out "/" $3; next }
        path != "" && /^```/ { if (inside) { close(path); path = ""; inside = 0 } else { inside = 1; printf "" > path }; next }
        inside { print >> path }
    ' "$here/docs/plugins.md"
}

# The second plugin of the page, with a short example of each thing more.
"$vein" new plugin vein-pulse
cd vein-pulse
page pulse
if command -v node >/dev/null; then node --input-type=module --check <pulse.js; fi
check check
check test
build
cd "$work"

"$vein" new plugin vein-confetti
cd vein-confetti
page file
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
