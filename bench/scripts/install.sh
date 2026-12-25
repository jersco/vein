#!/bin/bash
# Fetches Java, the Android command line tools, Node and Flutter into ~/bench-vein, each checked against the checksum
# its maker publishes. Prints seconds and bytes of each.
set -euo pipefail
B=${B:-$HOME/bench-vein}; S=$(cd "$(dirname "$0")" && pwd); mkdir -p "$B/dl"; cd "$B/dl"
get() { # name url sum-tool sum
  local s=$(date +%s); curl -fsSL --retry 5 -o "$1" "$2"; echo "$4  $1" | $3 -c - >/dev/null
  echo "$1 $(stat -c %s "$1") bytes, $(( $(date +%s) - s )) s"; }
get jdk.tar.gz "https://github.com/adoptium/temurin21-binaries/releases/download/jdk-21.0.13.1%2B2/OpenJDK21U-jdk_x64_linux_hotspot_21.0.13.1_2.tar.gz" sha256sum bb8a93f9ae6e7a693b2b721e85dbeff26ae1a77447985a8d7afcdd9c7cf6222e
get cmdline.zip https://dl.google.com/android/repository/commandlinetools-linux-17093898_latest.zip sha1sum 004febf4fc1c08a429c3a8bb9811ce5b48c69652
NODE=v26.15.1
get node.tar.xz https://nodejs.org/dist/$NODE/node-$NODE-linux-x64.tar.xz sha256sum "$(curl -fsSL https://nodejs.org/dist/$NODE/SHASUMS256.txt | awk -v f=node-$NODE-linux-x64.tar.xz '$2==f{print $1}')"
FLUTTER=$(curl -fsSL https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json | python3 -c 'import json,sys; d=json.load(sys.stdin); r=[x for x in d["releases"] if x["version"]=="3.50.4" and x["channel"]=="stable"][0]; print(r["sha256"])')
get flutter.tar.xz https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.4-stable.tar.xz sha256sum "$FLUTTER"
unpack() { local s=$(date +%s); rm -rf "$B/$2"; mkdir -p "$B/$2"; tar xf "$1" -C "$B/$2" --strip-components=1; echo "unpack $2 $(( $(date +%s) - s )) s, $(du -sm "$B/$2" | cut -f1) MB"; }
unpack jdk.tar.gz jdk; unpack node.tar.xz node; unpack flutter.tar.xz flutter
rm -rf "$B/sdk"; mkdir -p "$B/sdk/cmdline-tools"; python3 "$S/unzip.py" cmdline.zip "$B/sdk/cmdline-tools"; mv "$B/sdk/cmdline-tools/cmdline-tools" "$B/sdk/cmdline-tools/latest"
