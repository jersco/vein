#!/bin/sh
# Every script of ours that a browser loads parses, as the module it is loaded as. An app's author never edits them, so
# `vein check` does not look, and a slip in one that is loaded late leaves a part of a page empty.
set -eu
cd "$(dirname "$0")/../.."
bad=0
for file in pkg/*/ext/web/*.js pkg/plugins/*/*.js; do
    node --check --input-type=module <"$file" || { echo "✗ $file does not parse" >&2; bad=1; }
done
exit $bad
