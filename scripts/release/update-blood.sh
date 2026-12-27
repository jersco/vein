#!/bin/sh
# Moves Vein to another release of Blood. It changes files and runs nothing of Blood's. docs/design/blood-releases.md says what
# comes around these three steps.
#   scripts/release/update-blood.sh 0.0.23       the pin: the release's checksums, written with the version where they are pinned
#   scripts/release/update-blood.sh ui 0.0.23    what Blood changed in the packages of it we carry, merged into ours
#   scripts/release/update-blood.sh ui-done      once no conflict is left: records the release ours are now merged with
# BLOOD_SRC=folder takes the releases from a clone you already have.
set -eu
cd "$(dirname "$0")/../.."
base_at=pkg/ui/BASE
# The packages of Blood's we carry. ui and abi may hold changes of ours; the others are theirs as they are, and take
# their new files by themselves.
carried="pkg/ui pkg/abi pkg/motion pkg/color pkg/gpu"

# pkg/ui/BASE also names the files that began as theirs and are ours now: "ours <path>". A merge leaves them alone.
ours_now() { sed -n 's/^ours //p' $base_at; }

# A conflict where our side is empty is code we took out and they then changed: it stays out. What they had there is
# written to the report, in case the merged code needs a part of it.
keep_removed() {
  awk -v file="$1" -v rep="$2" '
    !on && /^<<<<<<< ours$/ { on = 1; part = "o"; o = b = t = ""; no = nb = 0; head = $0; next }
    on && part == "o" && /^\|\|\|\|\|\|\| / { part = "b"; bh = $0; next }
    on && part == "b" && /^=======$/ { part = "t"; next }
    on && part == "t" && /^>>>>>>> / {
      if (no == 0 && nb > 0) { printf "### %s\n%s", file, t >>rep }
      else printf "%s\n%s%s\n%s=======\n%s%s\n", head, o, bh, b, t, $0
      on = 0; next
    }
    on && part == "o" { o = o $0 "\n"; no++; next }
    on && part == "b" { b = b $0 "\n"; nb++; next }
    on { t = t $0 "\n"; next }
    { print }
  ' "$1" >"$tmp/kept"
  cat "$tmp/kept" >"$1"
}

markers() { git grep -nIE '^(<<<<<<<|>>>>>>>) ' -- $carried | cut -c1-120; }

if [ "${1:-}" = ui-done ]; then
  [ -f $base_at.next ] || { echo "No merge is waiting to be finished." >&2; exit 1; }
  left=$(markers || true)
  if [ -n "$left" ]; then echo "Still to resolve:" >&2; echo "$left" >&2; exit 1; fi
  mv $base_at.next $base_at
  mv scripts/check/engine-base.txt.next scripts/check/engine-base.txt
  echo "$carried are recorded as merged with $(sed -n 's/^\(v[0-9.]*\) .*/\1/p' $base_at)."
  exit 0
fi

merge_ui() {
  new=v$1
  [ ! -f $base_at.next ] || { echo "A merge is waiting: resolve it, then scripts/release/update-blood.sh ui-done." >&2; exit 1; }
  [ -z "$(git status --porcelain -- $carried)" ] || { echo "Commit $carried first, so that the merge can be undone." >&2; exit 1; }
  base=$(sed -n 's/^\(v[0-9.]*\) .*/\1/p' $base_at); was=$(sed -n 's/^v[0-9.]* //p' $base_at)
  src=${BLOOD_SRC:-}
  if [ -z "$src" ]; then
    src=$tmp/blood
    git init -q "$src"
    git -C "$src" fetch -q --depth 1 https://github.com/anomalyco/blood.git "refs/tags/$base:refs/tags/$base" "refs/tags/$new:refs/tags/$new"
  fi
  at=$(git -C "$src" rev-parse "$base^{commit}")
  case $at in "$was"*) ;; *) echo "$base there is $at, not $was as $base_at says." >&2; exit 1 ;; esac
  to=$(git -C "$src" rev-parse --short=8 "$new^{commit}")

  # One line for each file that either release has: its path, its id in the base, its id in the new one.
  ids() { git -C "$src" ls-tree -r "$1" -- $carried | awk '{ print $4 "\t" $3 }' | LC_ALL=C sort; }
  ids "$base" >"$tmp/base"; ids "$new" >"$tmp/new"
  tab=$(printf '\t')
  LC_ALL=C join -t "$tab" -a 1 -a 2 -e - -o 0,1.2,2.2 "$tmp/base" "$tmp/new" >"$tmp/both"
  : >"$tmp/clean"; : >"$tmp/conflicts"; : >"$tmp/added"; : >"$tmp/gone"; : >"$tmp/dropped"; : >"$tmp/kept_ours"
  removed=$(git rev-parse --git-path vein-ui-removed.txt); : >"$removed"
  ours_now >"$tmp/ours_now"
  theirs() { git -C "$src" cat-file blob "$1"; }
  while IFS=$tab read -r f b n; do
    [ "$b" != "$n" ] || continue
    if grep -qxF "$f" "$tmp/ours_now"; then echo "$f" >>"$tmp/kept_ours"; continue; fi
    # Made from the shaders by build-metallib.sh: never merged.
    case $f in *.metallib|*_metallib.inc) continue ;; esac
    if [ ! -f "$f" ]; then
      case $b$f in -pkg/motion/*|-pkg/color/*|-pkg/gpu/*) mkdir -p "$(dirname "$f")"; theirs "$n" >"$f"; echo "$f" >>"$tmp/clean"; continue ;; esac
      if [ "$b" = - ]; then echo "$f" >>"$tmp/added"; else echo "$f" >>"$tmp/dropped"; fi
      continue
    fi
    ours=$(git hash-object "$f")
    if [ "$n" = - ]; then
      if [ "$ours" = "$b" ]; then git rm -q "$f"; echo "$f" >>"$tmp/clean"; else echo "$f" >>"$tmp/gone"; fi
    elif [ "$ours" = "$b" ]; then
      theirs "$n" >"$f"; echo "$f" >>"$tmp/clean"
    elif [ "$ours" != "$n" ]; then
      if [ "$b" = - ]; then : >"$tmp/b"; else theirs "$b" >"$tmp/b"; fi
      theirs "$n" >"$tmp/n"
      code=0; git merge-file -q --diff3 -L ours -L "Blood $base" -L "Blood $new" "$f" "$tmp/b" "$tmp/n" 2>/dev/null || code=$?
      if [ $code -gt 0 ] && [ $code -le 127 ]; then
        keep_removed "$f" "$removed"
        code=$(grep -c '^<<<<<<< ' "$f" || true)
      fi
      if [ "$code" = 0 ]; then echo "$f" >>"$tmp/clean"
      elif [ "$code" -le 127 ]; then echo "$code $f" >>"$tmp/conflicts"
      else echo "1 $f (not text: ours is kept, take one by hand)" >>"$tmp/conflicts"; fi
    fi
  done <"$tmp/both"
  { sed -n '/^#/p' $base_at; echo "$new $to"; sed -n '/^ours /p' $base_at; } >$base_at.next
  # What the new release's files hold, for scripts/check/engine-line.mjs.
  node scripts/check/engine-line.mjs --record "$src" "$new" scripts/check/engine-base.txt.next

  count() { wc -l <"$1" | tr -d ' '; }
  echo "Blood's ui, $base -> $new: $(count "$tmp/clean") files merged, $(count "$tmp/conflicts") with conflicts in $(awk '{ n += $1 } END { print n + 0 }' "$tmp/conflicts") places."
  sort -rn "$tmp/conflicts" | sed 's/^/  /'
  if [ -s "$tmp/gone" ]; then echo "Theirs removed these, ours are changed:"; sed 's/^/  /' "$tmp/gone"; fi
  if [ -s "$tmp/added" ]; then echo "New in theirs, not taken (copy what the merged code needs):"; sed 's/^/  /' "$tmp/added"; fi
  n=$(grep -c '^### ' "$removed" || true)
  [ "$n" = 0 ] || echo "$n places are code we took out, which stays out. What they have there now: $removed"
  if [ -s "$tmp/kept_ours" ]; then
    echo "Ours now, not merged, though theirs changed (read for fixes we want: git diff $base $new -- FILE, in a clone of Blood):"
    while read -r f; do echo "  $f ($(git -C "$src" diff --numstat "$base" "$new" -- "$f" | awk '{ print "+" $1 " -" $2 }'))"; done <"$tmp/kept_ours"
  fi
  if grep -q 'shaders.metal' "$tmp/clean" "$tmp/conflicts"; then echo "Shaders changed: sh pkg/ui/mac/build-metallib.sh && node pkg/ui/ext/android/make-shaders.mjs"; fi
  echo "$(count "$tmp/dropped") files that changed are ones we do not have."
  echo "Resolve, then read what no conflict says: node scripts/release/left-out.mjs CLONE $base $new"
  echo "Build the hosts and run the tests, then: scripts/release/update-blood.sh ui-done"
}

step=pin
if [ "${1:-}" = ui ]; then step=ui; shift; fi
new=${1:-}
case $new in ''|*[!0-9.]*) echo "Say which release, as in: scripts/release/update-blood.sh 0.0.23" >&2; exit 2 ;; esac
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
if [ $step = ui ]; then merge_ui "$new"; exit; fi
old=$(sed -n 's/^version=//p' vein)
curl -fsSL --retry 3 --proto '=https' -o "$tmp/sums" "https://github.com/anomalyco/blood/releases/download/v$new/SHA256SUMS.txt" ||
  { echo "No checksums for Blood $new. Is it released?" >&2; exit 1; }

# All three are read before anything is written, so that a release without one changes nothing.
sum_of() {
  s=$(awk -v f="blood-$new-$1.tar.gz" '$2 == f && length($1) == 64 && $1 !~ /[^0-9a-f]/ { print $1 }' "$tmp/sums")
  [ -n "$s" ] || { echo "Blood $new lists no checksum for blood-$new-$1.tar.gz. Nothing was changed." >&2; exit 1; }
  echo "$s"
}
mac=$(sum_of macos-arm64); x86=$(sum_of linux-x86_64); arm=$(sum_of linux-arm64)

change() { sed "$2" "$1" >"$tmp/file"; cat "$tmp/file" >"$1"; }
change vein "s/^version=.*/version=$new/
s/\(system=macos-arm64 sha=\)[0-9a-f]*/\1$mac/
s/\(system=linux-x86_64 sha=\)[0-9a-f]*/\1$x86/
s/\(system=linux-arm64 sha=\)[0-9a-f]*/\1$arm/"
change cli/project.blood "s/^pub const BLOOD: str = \".*\"/pub const BLOOD: str = \"$new\"/"
change docs/compared.md "s/(Blood [0-9.]*[0-9])/(Blood $new)/"
for pin in "vein version=$new" "vein sha=$mac" "vein sha=$x86" "vein sha=$arm" "cli/project.blood \"$new\""; do
  grep -qF "${pin#* }" "${pin%% *}" || { echo "${pin%% *} did not take ${pin#* }: the line it is on has changed. Fix this script." >&2; exit 1; }
done

cat <<EOF
Blood $old -> $new. Notes of the release: https://github.com/anomalyco/blood/releases/tag/v$new

Now:
  scripts/release/update-blood.sh ui $new
  ./vein check
  ./vein test
  ./vein test gallery --pictures
  ./vein build gallery web && ./vein build gallery iphone && ./vein build gallery android

Then follow docs/design/blood-releases.md: the bugs we work around, hot reload, and what Blood changed in its ui.
EOF
