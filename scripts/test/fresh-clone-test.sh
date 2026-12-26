#!/bin/sh
# An app with a package from git, cloned to a computer that has neither the app's .vein nor the package: `vein check`
# fetches the package and checks the app. Needs no network: the package is a repository beside the app.
#
#   sh scripts/test/fresh-clone-test.sh
set -eu
here=$(cd "$(dirname "$0")/../.." && pwd -P)
work=$(mktemp -d)
work=$(cd "$work" && pwd -P)
trap 'rm -rf "$work"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com

mkdir "$work/steps"
cd "$work/steps"
echo 'Package { name: "steps", version: "0.1.0", deps: [] }' >package.blood
printf '/// Counts.\nnamespace steps\n\n/// One more than `n`.\npub fn next(n: u64) -> u64 { n + 1 }\n' >steps.blood
git init -q && git add . && git commit -qm "A package" && git tag v0.1.0

cd "$work"
"$here/vein" new shop >/dev/null
cd shop
"$here/vein" add "file://$work/steps@v0.1.0"
printf '\nfn two() -> u64 { steps.next(1) }\n' >>app.blood

mkdir "$work/clone"
for x in ./* ; do cp -R "$x" "$work/clone/"; done
cd "$work/clone"
[ ! -e .vein ]
XDG_CACHE_HOME="$work/cache" "$here/vein" check
echo "A fresh clone fetches its packages."
