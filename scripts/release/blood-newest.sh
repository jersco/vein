#!/bin/sh
# Is there a release of Blood newer than the one Vein pins, and how many places would merging their ui leave to resolve?
# .github/workflows/blood.yml asks this once a day. It leaves the checkout as it found it and runs nothing of Blood's.
#   scripts/release/blood-newest.sh           asks GitHub for their newest release
#   scripts/release/blood-newest.sh 0.0.23    takes this one for the newest
# It tells GitHub's run `newer`, `version` and `places`, and writes what it found to the run's summary.
set -eu
cd "$(dirname "$0")/../.."
touched="vein cli/project.blood docs/compared.md pkg/ui pkg/abi"
summary=${GITHUB_STEP_SUMMARY:-/dev/stdout}
tell() { echo "$1" >>"${GITHUB_OUTPUT:-/dev/null}"; }

pin=$(sed -n 's/^version=//p' vein)
newest=${1:-}
if [ -z "$newest" ]; then
  # Their page of the newest release sends on to its tag. Unlike GitHub's API, it does not run out of answers for a
  # machine that others share.
  at=$(curl -fsSL --retry 3 --proto '=https' -o /dev/null -w '%{url_effective}' https://github.com/anomalyco/blood/releases/latest)
  newest=${at##*/tag/v}
fi
case $newest in ''|*[!0-9.]*) echo "Their newest release has a name this does not know: $newest" >&2; exit 1 ;; esac

if [ "$(printf '%s\n%s\n' "$pin" "$newest" | sort -V | tail -1)" = "$pin" ]; then
  tell newer=false
  echo "Vein pins Blood $pin, and there is no newer release." >>"$summary"
  exit 0
fi

# Everything below is undone at the end, so it must not meet work that is not committed.
# shellcheck disable=SC2086
[ -z "$(git status --porcelain -- $touched)" ] || { echo "Commit first: $touched" >&2; exit 1; }
# shellcheck disable=SC2086
undo() { git checkout -q HEAD -- $touched; git clean -fdq -- pkg/ui pkg/abi; }
trap undo EXIT

tell newer=true
tell "version=$newest"
report=$(mktemp)
places="not known"
if sh scripts/release/update-blood.sh "$newest" >"$report" 2>&1 && sh scripts/release/update-blood.sh ui "$newest" >"$report" 2>&1; then
  places=$(sed -n "s/^Blood's ui, .* with conflicts in \([0-9]*\) places\.$/\1/p" "$report")
fi
tell "places=$places"
{
  echo "## Blood $newest is out, and Vein pins $pin"
  echo
  echo "Places in \`pkg/ui\` and \`pkg/abi\` that merging theirs leaves to resolve: **$places**."
  echo "What to do: docs/design/blood-releases.md. Their notes: <https://github.com/anomalyco/blood/releases/tag/v$newest>"
  echo
  echo '```'
  cat "$report"
  echo '```'
} >>"$summary"
rm -f "$report"
