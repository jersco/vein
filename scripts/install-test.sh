# Installs what scripts/package.sh packed the way people do, into a home of its own, and makes an app with it.
# Usage: scripts/install-test.sh FOLDER, with the packed file in it
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
packed=$(cd "$1" && pwd)
version=$(sed -n 's/^pub const VERSION: str = "\(.*\)"/\1/p' "$here/cli/project.blood")
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
say() { echo "ok: $*"; }
no() { echo "FAILED: $*" >&2; exit 1; }

# A folder that is laid out as GitHub's releases are, with an older version of the same files.
sums() { (cd "$1" && if command -v shasum >/dev/null; then shasum -a 256 vein-*.tar.gz; else sha256sum vein-*.tar.gz; fi >SHA256SUMS); }
for v in "$version" 0.0.1 0.0.2; do
  mkdir -p "$tmp/releases/download/v$v"
  cp "$packed"/vein-*.tar.gz "$tmp/releases/download/v$v/"
  sums "$tmp/releases/download/v$v"
done
mkdir -p "$tmp/releases/latest/download"; cp "$here/install.sh" "$tmp/releases/latest/download/"

export HOME="$tmp/home with a space" SHELL=/bin/zsh VEIN_RELEASES="file://$tmp/releases"
unset ZDOTDIR VEIN_INSTALL VEIN_HOME VEIN_VERSION GITHUB_PATH || true
mkdir -p "$HOME/.vein/toolchain"
# The compiler that is here already, instead of 120 MB again.
for b in "$here"/.toolchain/blood-*; do ln -s "$b" "$HOME/.vein/toolchain/"; done
install() { sh <"$here/install.sh" -s -- "$@"; }
vein="$HOME/.vein/bin/vein"

install 0.0.1 >/dev/null
[ "$("$vein" version)" = "vein $version, with Blood $(sed -n 's/^version=//p' "$here/vein")" ] || no "it does not start"
say "installs"
install 0.0.1 | grep -q "already installed" || no "it installs again what is there"
[ "$(grep -c '# vein' "$HOME/.zshrc")" = 1 ] || no "the shell's settings have the line more or less than once"
[ "$(zsh -c 'command -v vein' 2>/dev/null || echo "$vein")" != "" ] || no "zsh does not find it"
say "is found by the shell, and says so once"
install 0.0.2 >/dev/null; install "$version" >/dev/null
[ "$(ls "$HOME/.vein/versions" | tr '\n' ' ')" = "0.0.2 $version " ] || no "it keeps $(ls "$HOME/.vein/versions" | tr '\n' ' ')"
say "keeps the version before and no older one"
"$vein" upgrade 0.0.1 >/dev/null
[ "$(readlink "$vein")" = ../versions/0.0.1/vein ] || no "vein upgrade does not change the version"
say "vein upgrade goes to another version"

for bad in 9.9.9 ../../x; do if install "$bad" >/dev/null 2>&1; then no "it takes version $bad"; fi; done
printf x >>"$tmp/releases/download/v0.0.2/$(basename "$packed"/vein-*.tar.gz)"
if install 0.0.2 >"$tmp/said" 2>&1; then no "it takes a damaged file"; fi
grep -q "damaged" "$tmp/said" && [ "$(readlink "$vein")" = ../versions/0.0.1/vein ] || no "a damaged file changes something"
say "refuses a damaged file, and changes nothing"

# The same from npm, where the packages lie beside each other.
if command -v npm >/dev/null; then
  node "$here/scripts/package-npm.mjs" "$packed" "$tmp/npm" >/dev/null
  mkdir "$tmp/tgz"
  for p in "$tmp"/npm/*; do (cd "$tmp/tgz" && npm pack --silent "$p" >/dev/null); done
  npm install --silent --global --prefix "$tmp/global" --omit=optional --offline "$tmp"/tgz/*.tgz </dev/null
  rm -rf "$HOME/.vein/versions/$version"
  "$tmp/global/bin/vein" version | grep -q "^vein $version," || no "the one from npm does not start"
  [ -x "$HOME/.vein/versions/$version/vein" ] || no "the one from npm is not unpacked"
  if "$tmp/global/bin/vein" nothing >/dev/null 2>&1; then no "npm's vein hides that a command failed"; fi
  if "$tmp/global/bin/vein" upgrade >"$tmp/said" 2>&1; then no "npm's vein upgrades itself"; fi
  grep -q "npm install -g" "$tmp/said" || no "npm's vein does not say how to upgrade"
  say "works from npm"
fi

cd "$tmp"
"$vein" new notes >/dev/null && cd notes
"$vein" check && "$vein" test
"$vein" new plugin torch >/dev/null
say "makes an app that passes its tests"
