#!/bin/sh
# Android's camera reads codes with ../Codes.kt: this tries it on the pictures beside it, in pictures/.
# `sh pkg/modules/barcodes/test/run.sh make` draws the pictures again first. Needs `vein setup android`.
set -eu
cd "$(dirname "$0")/../../../.."
T=.toolchain/android
[ -x $T/kotlinc/bin/kotlinc ] || { echo "Run ./vein setup android first."; exit 1; }
# The library the camera module names, taken with its checksum.
line=$(grep -o 'com.google.zxing:core:[^"]*' pkg/modules/barcodes/module.json)
version=$(echo "$line" | cut -d: -f3); sum=$(echo "$line" | cut -d: -f5)
jar=$T/files/com/google/zxing/core/$version/core-$version.jar
[ -f $jar ] || { mkdir -p "$(dirname $jar)"; curl -fsSL -o $jar https://repo1.maven.org/maven2/com/google/zxing/core/$version/core-$version.jar; }
echo "$sum  $jar" | sha256sum -c --quiet 2>/dev/null || [ "$(shasum -a 256 $jar | cut -d' ' -f1)" = "$sum" ] || { echo "$jar is not the expected file."; exit 1; }
out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
# The JDK `vein setup` fetched, or else the computer's own.
if [ -d $T/jdk ]; then
    export JAVA_HOME=$PWD/$T/jdk
    [ -d "$JAVA_HOME/Contents/Home" ] && JAVA_HOME=$JAVA_HOME/Contents/Home
fi
java=${JAVA_HOME:+$JAVA_HOME/bin/}java
# $2 is split into its files.
build() { $T/kotlinc/bin/kotlinc -nowarn -cp $jar -include-runtime -d "$out/$1.jar" $2; }
if [ "${1:-}" = make ]; then
    build make pkg/modules/barcodes/test/Make.kt
    "$java" -cp "$out/make.jar:$jar" MakeKt pkg/modules/barcodes/test/pictures
fi
build try "pkg/modules/barcodes/Codes.kt pkg/modules/barcodes/test/Try.kt"
"$java" -cp "$out/try.jar:$jar" TryKt pkg/modules/barcodes/test/pictures
