#!/bin/sh
# Files, the database and secrets, asked for in a real app: every host has to give the same answers. From BloodApp:
#   sh scripts/test/storage/run.sh web|sim|android|mac [what `vein test` takes, such as --device NAME]
set -eu
what=${1:-web}; [ $# -eq 0 ] || shift
# Playwright's WebKit on a Mac never finishes keeping an encryption key, which secrets need: on Linux it does.
if [ "$what ${VEIN_BROWSER:-} $(uname)" = "web webkit Darwin" ]; then echo "- webkit: skipped on a Mac: Playwright's WebKit never finishes keeping the key secrets are locked with"; exit 0; fi
kept=$(mktemp); cp workspace.blood "$kept"
trap 'cp "$kept" workspace.blood; rm -rf storing "$kept"' EXIT
rm -rf storing; cp -R scripts/test/storage/app storing; mv storing/package.blood.in storing/package.blood
sed -i.bak 's/members: \["gallery"/members: ["storing", "gallery"/' workspace.blood && rm -f workspace.blood.bak
./vein test storing --on "$what" "$@"
