#!/bin/sh
# The Android host's count of refused permissions and its line of questions (pkg/native/android/Refusals.kt), and what it
# says of a lost connection or a full phone (Network.kt) and when it pings a socket (SocketBeat.kt), run on this computer's Java.
# Needs what `vein setup android` fetches, or a `kotlinc` and a `java` of your own.
set -eu
cd "$(dirname "$0")/../.."
kotlinc=.toolchain/android/kotlinc/bin/kotlinc
[ -x "$kotlinc" ] || kotlinc=$(command -v kotlinc) || { echo "No Kotlin: ./vein setup android"; exit 1; }
for j in "$PWD/.toolchain/android/jdk/Contents/Home" "$PWD/.toolchain/android/jdk"; do
    if [ -x "$j/bin/java" ]; then export JAVA_HOME="$j" PATH="$j/bin:$PATH"; break; fi
done
made=$(mktemp -d); trap 'rm -rf "$made"' EXIT
"$kotlinc" -nowarn pkg/native/android/Refusals.kt pkg/native/android/Network.kt pkg/native/android/SocketBeat.kt scripts/test/refusals-test.kt -include-runtime -d "$made/refusals.jar"
java -jar "$made/refusals.jar"
