# Packs what people install, for the system this runs on: the tool, compiled, with the framework and the starters.
# Usage: scripts/release/package.sh FOLDER [macos-arm64], the second to pack for a Mac on a Linux: a release then waits for no Mac.
set -eu
cd "$(dirname "$0")/../.."
out=$1
mkdir -p "$out"; out=$(cd "$out" && pwd)
case $(uname -sm) in "Darwin arm64") system=macos-arm64 ;; "Linux x86_64") system=linux-x86_64 ;; "Linux aarch64") system=linux-arm64 ;; *) echo "not a system vein runs on" >&2; exit 1 ;; esac
# Zig makes a program that older Linuxes run too.
VEIN_ZIG=1 ./vein version
tool=.toolchain/bin/vein
if [ "${2:-$system}" != "$system" ]; then
  [ "$2" = macos-arm64 ] || { echo "only macos-arm64 is packed on another system" >&2; exit 1; }
  # `vein` has laid out the sources and the compiler for its own build. Without them it had nothing to build.
  [ -d .toolchain/tool-src ] && [ -x .toolchain/zig-cc/clang ] || { rm -rf .toolchain/bin; VEIN_ZIG=1 ./vein version; }
  system=$2; tool=.toolchain/vein-$system; here=$PWD; blood=$here/.toolchain/blood-$(sed -n 's/^version=//p' vein)
  (cd .toolchain/tool-src && VEIN_ZIG_FOR=Darwin BLOOD_CC="$here/.toolchain/zig-cc/clang" "$blood/blood" build tool.start.main --target aarch64-apple-darwin -o "$here/$tool")
fi
version=$(sed -n 's/^pub const VERSION: str = "\(.*\)"/\1/p' cli/project.blood)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
to=$tmp/vein-$version
mkdir -p "$to/bin"
# Only what is in git. The framework's own tests stay here, and the starters keep theirs.
git ls-files vein LICENSE README.md GLOSSARY.md install.sh docs pkg templates gallery/widget apps/go apps/desktop | grep -v -e '^pkg/.*_tests\.blood$' -e '^apps/.*_tests\.blood$' | tar cf - -T - | tar xf - -C "$to"
cp "$tool" "$to/bin/vein"
COPYFILE_DISABLE=1 tar czf "$out/vein-$system.tar.gz" -C "$tmp" "vein-$version"
ls -l "$out/vein-$system.tar.gz"
