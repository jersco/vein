#!/bin/sh
# Fails when our Kotlin calls something newer than the oldest Android we promise without asking for its version first:
# such a call closes the app on an older phone. Google's lint reads every file a Gallery build compiles, which is all of
# them, since the Gallery uses every plugin.
# usage, in the framework's folder after `./vein build gallery android`: sh scripts/android-lint.sh
set -eu
cd "$(dirname "$0")/.."
built=.vein/android/gallery
[ -f "$built/libs.txt" ] || { echo "Build the Gallery first: ./vein build gallery android"; exit 1; }
of() { sed -n "s/^const $1: str = \"\(.*\)\"/\1/p" cli/android.blood; }
oldest=$(of OLDEST)
newest=$(of PLATFORM)
kit=.toolchain/android
sdk=${ANDROID_HOME:-$PWD/$kit/sdk}
[ ! -x "$kit/jdk/bin/java" ] || export JAVA_HOME="$PWD/$kit/jdk"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT

# A call of the kind that once closed every touch: ours by name, Android 14's in fact. Lint has to report it, or it has
# stopped looking and its silence about the rest means nothing.
cat > "$d/Canary.kt" <<'K'
package canary

private val android.view.MotionEvent.eventTimeNanos get() = if (android.os.Build.VERSION.SDK_INT >= 34) getEventTimeNanos() else eventTime * 1_000_000
fun canary(e: android.view.MotionEvent) = e.eventTimeNanos
K
echo "<manifest xmlns:android=\"http://schemas.android.com/apk/res/android\" package=\"blood.lint\"><uses-sdk android:minSdkVersion=\"$oldest\" android:targetSdkVersion=\"$newest\"/><application/></manifest>" > "$d/AndroidManifest.xml"

{
    echo '<project>'
    echo "<module name=\"vein\" android=\"true\" compile-sdk-version=\"$newest\">"
    echo "<manifest file=\"$d/AndroidManifest.xml\"/>"
    echo "<src file=\"$d/Canary.kt\"/>"
    # Layouts, styles and drawings too: an older Android may stop at one it cannot read.
    find "$PWD/pkg/ui/android/res" "$PWD/$built/res" -name '*.xml' | while read -r f; do echo "<resource file=\"$f\"/>"; done
    for f in pkg/ui/android/*.kt pkg/native/android/*.kt pkg/widget/android/*.kt pkg/modules/*/*.kt templates/plugin/*.kt .vein/made/gallery/*.kt; do
        echo "<src file=\"$PWD/$f\"/>"
    done
    while read -r jar || [ -n "$jar" ]; do [ -z "$jar" ] || echo "<classpath jar=\"$jar\"/>"; done < "$built/libs.txt"
    [ ! -f "$built/r.jar" ] || echo "<classpath jar=\"$PWD/$built/r.jar\"/>"
    echo "<classpath jar=\"$PWD/$kit/kotlinc/lib/kotlin-stdlib.jar\"/>"
    echo '</module>'
    echo '</project>'
} > "$d/project.xml"

"$sdk/cmdline-tools/latest/bin/lint" --project "$d/project.xml" --sdk-home "$sdk" --check NewApi,InlinedApi,Override --text "$d/report" >"$d/said" 2>&1 || true
[ -s "$d/report" ] || { echo "Lint did not run:"; cat "$d/said"; exit 1; }
if ! grep -q "Canary.kt:.*\[NewApi\]" "$d/report"; then
    echo "Lint did not see the call planted for it, so it proves nothing:"
    cat "$d/said" "$d/report"
    exit 1
fi
if grep -E '\[(NewApi|InlinedApi|Override)\]' "$d/report" | grep -v '/Canary\.kt:' >/dev/null; then
    echo "Newer than Android API $oldest, and not asked for first:"
    # Each finding with the line of code under it.
    awk '/: (Error|Warning): / { on = !/\/Canary\.kt:/ } /^[0-9]+ errors?/ { on = 0 } on' "$d/report"
    exit 1
fi
echo "No call newer than Android API $oldest goes unasked."
