#!/bin/sh
# Installs vein, or another version of it:
#
#   curl -fsSL https://github.com/jersco/vein/releases/latest/download/install.sh | sh
#   curl -fsSL https://github.com/jersco/vein/releases/latest/download/install.sh | sh -s -- 0.1.0
#
# Everything goes into ~/.vein, and one line into your shell's settings, so that `vein` is found. To choose otherwise:
#   VEIN_INSTALL=/some/folder     another folder than ~/.vein
#   VEIN_NO_PATH=1                leaves your shell's settings alone
# To take it away again: remove ~/.vein and that line, which has "# vein" behind it.
set -eu

stop() { echo "vein: $*" >&2; exit 1; }
fetch() { curl -fsSL --proto "$protocols" --retry 5 --retry-delay 2 "$@" </dev/null; }

# One function, called at the end: half a download runs nothing.
main() {
  # Where releases are. A test points it to a folder.
  from=${VEIN_RELEASES:-https://github.com/jersco/vein/releases}
  protocols='=https'
  case $from in file://*) protocols='=file' ;; esac

  for need in curl tar; do command -v $need >/dev/null || stop "this needs $need."; done
  [ -n "${HOME:-}" ] || stop "there is no HOME to install in."
  to=${VEIN_INSTALL:-$HOME/.vein}
  case $to in /*) ;; *) stop "VEIN_INSTALL has to be a whole path, such as $HOME/.vein" ;; esac

  machine=$(uname -sm)
  # A terminal that runs for Intel on an Apple chip.
  if [ "$machine" = "Darwin x86_64" ] && [ "$(sysctl -n sysctl.proc_translated 2>/dev/null || true)" = 1 ]; then machine="Darwin arm64"; fi
  case $machine in
    "Darwin arm64") system=macos-arm64 ;;
    "Linux x86_64") system=linux-x86_64 ;;
    "Linux aarch64" | "Linux arm64") system=linux-arm64 ;;
    *) stop "there is a vein for a Mac with an Apple chip, and for Linux. This is $machine." ;;
  esac

  version=${1:-${VEIN_VERSION:-}}
  if [ -z "$version" ]; then
    # The page of the newest version has its name in the address.
    at=$(curl -fsSL --proto '=https' --retry 5 --retry-delay 2 -o /dev/null -w '%{url_effective}' "$from/latest" </dev/null) || stop "$from cannot be reached."
    version=${at##*/}
  fi
  version=${version#v}
  case $version in ''|*[!0-9A-Za-z.-]*|[!0-9]*) stop "\"$version\" is not a version, such as 0.1.0." ;; esac

  if [ "$(readlink "$to/bin/vein" 2>/dev/null)" = "../versions/$version/vein" ] && "$to/bin/vein" version >/dev/null 2>&1 </dev/null; then
    echo "vein $version is already installed in $to"
    ready; return
  fi

  name=vein-$system.tar.gz
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  trap 'exit 130' INT TERM HUP
  echo "Downloading vein $version for $system..."
  fetch -o "$tmp/$name" "$from/download/v$version/$name" || stop "there is no vein $version for $system at $from."
  fetch -o "$tmp/sums" "$from/download/v$version/SHA256SUMS" || stop "the checksums of vein $version cannot be read."
  want=$(awk -v n="$name" '$2 == n { print $1 }' "$tmp/sums")
  if command -v shasum >/dev/null; then got=$(shasum -a 256 "$tmp/$name"); else got=$(sha256sum "$tmp/$name"); fi
  [ -n "$want" ] && [ "$want" = "${got%% *}" ] || stop "the download is damaged: its checksum is not the one of vein $version. Nothing was changed."

  mkdir "$tmp/vein"
  tar xzf "$tmp/$name" -C "$tmp/vein" --strip-components 1
  mkdir -p "$to/versions" "$to/bin" "$to/toolchain"
  # Compilers and Google's tools are large, so all versions share them.
  ln -s ../../toolchain "$tmp/vein/.toolchain"
  before=$(readlink "$to/bin/vein" 2>/dev/null || true)
  before=${before#../versions/}; before=${before%/vein}
  # First beside it, as the folder for downloads may be on another disk, and then in one step.
  new=$to/versions/.new.$$
  rm -rf "$new"
  mv "$tmp/vein" "$new"
  rm -rf "$to/versions/$version"
  mv "$new" "$to/versions/$version"

  # Gets Blood's compiler too, so that the first app does not have to wait for it.
  "$to/versions/$version/vein" version </dev/null || stop "vein $version does not start here. Nothing else was changed."
  ln -sf "../versions/$version/vein" "$to/bin/.vein.new"
  mv -f "$to/bin/.vein.new" "$to/bin/vein"
  # The one before stays, for what still runs with it. Older ones go.
  for old in "$to"/versions/*; do
    old=${old##*/}
    if [ "$old" != "$version" ] && [ "$old" != "$before" ]; then rm -rf "$to/versions/$old"; fi
  done

  shown=$to
  case $to in "$HOME"/*) shown="~${to#"$HOME"}" ;; esac
  echo "Installed vein $version in $shown"
  ready
}

# Says how to start, and has vein found.
ready() {
  # A step of GitHub Actions: the ones after it find vein.
  if [ -n "${GITHUB_PATH:-}" ]; then echo "$to/bin" >>"$GITHUB_PATH"; fi
  case ":$PATH:" in
    *":$to/bin:"*) ;;
    *) put_on_path ;;
  esac
  # Blood uses it to put programs together. A Mac's comes with Xcode.
  if [ "$(uname -s)" = Linux ] && ! command -v clang >/dev/null; then echo; echo "vein also needs clang: sudo apt install clang, or as your Linux has it."; fi
  echo; echo "Make an app:"; echo; echo "  vein new notes"
}

# Has new terminals find vein.
put_on_path() {
  line="export PATH=\"$to/bin:\$PATH\" # vein"
  case ${SHELL:-} in
    */zsh) file=${ZDOTDIR:-$HOME}/.zshrc ;;
    */bash) if [ "$(uname -s)" = Darwin ]; then file=$HOME/.bash_profile; else file=$HOME/.bashrc; fi ;;
    */fish) file=${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d/vein.fish; line="set -gx PATH \"$to/bin\" \$PATH # vein" ;;
    *) file= ;;
  esac
  if [ -z "$file" ] || [ -n "${VEIN_NO_PATH:-}" ]; then
    echo; echo "To use it from every folder, put this in your shell's settings:"; echo; echo "  $line"; return
  fi
  if ! grep -qsF "$line" "$file"; then
    mkdir -p "$(dirname "$file")"
    printf '\n%s\n' "$line" >>"$file" || { echo "To use it, add this to $file: $line"; return; }
    echo "Added it to your PATH in $file"
  fi
  echo; echo "Open a new terminal, or run this in the one you have:"; echo; echo "  ${line% # vein}"
}

main "$@"
