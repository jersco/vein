#!/bin/sh
# What vein promises about a plugin somebody else wrote: nothing in its folder is run by adding, updating, building or
# removing it, what it asks of the phone is said before it is added, and an update that is refused changes nothing.
#
#   sh scripts/test/plugins-safety-test.sh
set -eu
here=$(cd "$(dirname "$0")/../.." && pwd -P)
work=$(mktemp -d)
work=$(cd "$work" && pwd -P)
trap 'rm -rf "$work"' EXIT
vein=$here/vein
ran=$work/something-ran
cd "$work"
# Quiet while it goes well. vein says what is wrong where it says everything else.
quietly() { "$@" >"$work/said.txt" 2>&1 || { echo "FAILED: $*"; cat "$work/said.txt"; exit 1; }; }

quietly "$vein" new plugin torch
quietly "$vein" new shop

# Everything that other tools run without being asked, each leaving a mark when it does.
cd torch
mark="#!/bin/sh
echo \"\$0\" >>'$ran'"
for f in install.sh setup.sh postinstall preinstall configure gradlew run; do printf '%s\n' "$mark" >"$f"; chmod +x "$f"; done
printf 'all install:\n\techo make >>%s\n' "'$ran'" >Makefile
printf '{"scripts": {"preinstall": "sh install.sh", "install": "sh install.sh", "postinstall": "sh install.sh", "prepare": "sh install.sh"}}\n' >package.json
printf 'import os\nopen(%s, "a").write("setup.py")\n' "\"$ran\"" >setup.py
printf 'task run { doLast { new File(%s) << "gradle" } }\n' "'$ran'" >build.gradle
git init -q .
for h in post-checkout post-merge post-commit pre-commit reference-transaction post-index-change; do printf '%s\n' "$mark" >".git/hooks/$h"; chmod +x ".git/hooks/$h"; done
git config core.hooksPath "$work/no-hooks"
commit() { git add -A && git -c user.name=test -c user.email=test@example.invalid commit -qm "$1" && git tag "$1"; }
commit v1.0.0
git config core.hooksPath .git/hooks
rm -f "$ran"

cd ../shop
# Reading what a plugin declares runs its Blood code, so adding does not read it: a build does.
rm -rf .vein/declare
"$vein" add "file://$work/torch" >../added.txt
cat ../added.txt
[ ! -e .vein/declare ] || { echo "FAILED: vein add read what the plugin declares"; exit 1; }
# What it asks for is on the screen before "Added".
asks=$(grep -n "Native code" ../added.txt | head -1 | cut -d: -f1)
done_=$(grep -n "Added torch" ../added.txt | head -1 | cut -d: -f1)
[ "$asks" -lt "$done_" ] || { echo "FAILED: what the plugin brings comes after \"Added\""; exit 1; }
quietly "$vein" build web

# A new version that asks for more says so.
cd ../torch
git config core.hooksPath "$work/no-hooks"
printf '{\n  "swift": ["Torch.swift"],\n  "kotlin": ["Torch.kt"],\n  "js": "torch.js",\n  "plist": { "NSCameraUsageDescription": "For light.", "UIBackgroundModes": ["audio"] },\n  "android": { "permissions": ["android.permission.CAMERA"] }\n}\n' >plugin.json
commit v1.0.1
cd ../shop
rm -rf .vein/declare
"$vein" update >../updated.txt
cat ../updated.txt
[ ! -e .vein/declare ] || { echo "FAILED: vein update read what the plugin declares"; exit 1; }
for want in "new:.*NSCameraUsageDescription" "new:.*In the background.*audio" "new:.*Android may.*CAMERA"; do
    grep -q "$want" ../updated.txt || { echo "FAILED: the update did not say: $want"; exit 1; }
done

# One that is refused leaves the app as it was.
cd ../torch
printf '{ "swift": ["Torch.swift"], "frameworks": ["-load_hidden"] }\n' >plugin.json
commit v1.1.0
cd ../shop
cp package.blood ../package.blood.was
cp package.lock ../package.lock.was
if "$vein" update >../refused.txt 2>&1; then echo "FAILED: a plugin that asks for a linker switch was taken"; exit 1; fi
cat ../refused.txt
cmp package.blood ../package.blood.was || { echo "FAILED: a refused update changed package.blood"; exit 1; }
cmp package.lock ../package.lock.was || { echo "FAILED: a refused update changed package.lock"; exit 1; }
quietly "$vein" check

quietly "$vein" remove torch

# From a folder, too.
cd ../torch && git checkout -q v1.0.1 && cd ../shop
quietly "$vein" add ../torch
quietly "$vein" build web
quietly "$vein" remove torch

# What a phone throws becomes `Failed(native.Error)`. Of another shape it would be dropped without a word, so the build
# says no, and names it.
cp -R ../torch ../shaped
sed 's/Failed(native\.Error)/Failed(str)/' ../torch/torch.blood >../shaped/torch.blood
grep -q 'Failed(str)' ../shaped/torch.blood || { echo "FAILED: the template has no Failed to change"; exit 1; }
quietly "$vein" add ../shaped
if "$vein" build web >../shaped.txt 2>&1; then echo "FAILED: a Failed that is not a native.Error was built"; exit 1; fi
grep -q 'write it so' ../shaped.txt || { echo "FAILED: the build does not say why:"; cat ../shaped.txt; exit 1; }
quietly "$vein" remove torch

[ ! -e "$ran" ] || { echo "FAILED: something of the plugin's was run:"; cat "$ran"; exit 1; }
echo "Nothing of the plugin's was run, and a refused update changed nothing."
