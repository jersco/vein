#!/bin/sh
# What `vein do` is for, shown on the Gallery: ten usual tasks with what each costs an agent beside screenshots and
# coordinates, then a bug planted in gallery/app.blood, found with `why` and fixed while the app runs.
#   sh scripts/test/drive-proof.sh android      (or sim, mac: one device or simulator, nothing else running `vein dev`)
# It runs `vein dev` itself, puts gallery/app.blood back, and fails when a step does not come out as it should.
# Tokens are estimates: 4 letters each for text, width x height / 750 for a picture. The screenshot column counts one
# picture for every step of the task, and leaves out what it takes to read coordinates off it.
set -eu
place=${1:-android}
cd "$(dirname "$0")/../../gallery"
out=$(mktemp -d)
cp app.blood "$out/app.blood"
dev=
finish() {
    cp "$out/app.blood" app.blood
    [ -z "$dev" ] || { kill "$dev" 2>/dev/null || true; wait "$dev" 2>/dev/null || true; }
    rm -rf "$out"
}
trap finish EXIT
trap 'exit 1' INT TERM

now() { perl -MTime::HiRes=time -e 'printf "%.0f", time() * 1000'; }
die() { echo "FAILED: $*"; tail -20 "$out/dev.log"; exit 1; }
vein() { ../vein do --on "$place" "$@"; }

../vein dev "$place" >"$out/dev.log" 2>&1 </dev/null &
dev=$!
i=0
until vein see >/dev/null 2>&1; do
    kill -0 "$dev" 2>/dev/null || die "vein dev ended"
    i=$((i + 1)); [ $i -lt 1200 ] || die "the app did not answer"
    sleep 1
done

# A screenshot as an agent that goes by coordinates would take it.
shot() {
    if [ "$place" = android ]; then adb exec-out screencap -p >"$out/shot.png"
    else vein picture --out "$out/shot.png" >/dev/null; fi
}
t=$(now); shot; shot_ms=$(($(now) - t))
shot_tokens=$(perl -e 'open F, "<", $ARGV[0]; binmode F; read F, $h, 24; ($w, $h) = unpack "x16 N N", $h;
    $s = 1; $long = $w > $h ? $w : $h; $s = 1568 / $long if $long > 1568;
    $s = sqrt(1150000 / ($w * $h)) if $w * $h * $s * $s > 1150000;
    printf "%.0f", $w * $s * $h * $s / 750' "$out/shot.png")

total=0; total_ms=0; shots=0
printf '%-36s %14s %8s   %s\n' task "vein do tokens" seconds "screenshots: tokens, seconds"
# task NAME STEPS_BY_SCREENSHOT TOOL...; 0 steps: pictures cannot tell it.
task() {
    name=$1; steps=$2; shift 2
    t=$(now)
    vein "$@" >"$out/said" 2>&1 || die "$name: $(cat "$out/said")"
    ms=$(($(now) - t))
    tokens=$((($(printf '%s ' vein do "$@" | wc -c) + $(wc -c <"$out/said")) / 4))
    total=$((total + tokens)); total_ms=$((total_ms + ms)); shots=$((shots + steps))
    if [ "$steps" = 0 ]; then other="cannot tell"; else other="$((steps * shot_tokens)), $(perl -e "printf '%.1f', $steps * $shot_ms / 1000")"; fi
    printf '%-36s %14s %8s   %s\n' "$name" "$tokens" "$(perl -e "printf '%.1f', $ms / 1000")" "$other"
}

vein tap Controls >/dev/null 2>&1 || die "no Controls tab"
task "see what is on the screen" 1 see
task "open another tab" 1 tap Lists
task "type into a field" 2 type "Search fruit" an
task "read what a field holds" 1 find "Search fruit"
task "go to a tab again" 1 tap Controls
task "flip a switch" 1 tap Wi-Fi
task "step a number up" 1 tap "Increment Guests"
task "bring something far down into view" 3 scroll_to "Shown on your profile."
task "open a menu and choose" 2 run 'tap "Size, Medium"' 'tap Large'
task "learn what the last tap did" 0 why
echo "Ten tasks: $total tokens and $(perl -e "printf '%.1f', $total_ms / 1000") s with vein do. By screenshot the nine it can do:" \
    "$shots pictures of $shot_tokens tokens, $((shots * shot_tokens)) tokens, before any coordinates."

echo
echo "A planted bug: the Guests stepper's minus button does nothing."
# The app takes new code and says so.
saved() {
    i=0
    until [ "$(grep -c 'on screen in' "$out/dev.log")" -ge "$1" ]; do
        i=$((i + 1)); [ $i -lt 300 ] || die "the save did not reach the app"
        sleep 1
    done
}
sed 's/\.Guests(n) => s\.guests = n$/.Guests(n) => s.guests = n + 1/' "$out/app.blood" >app.blood
cmp -s app.blood "$out/app.blood" && die "the line to plant the bug in is gone"
saved 1
step() { echo "\$ vein do $*"; vein "$@" >"$out/said" 2>&1 || die "$(cat "$out/said")"; sed 's/^/    /' "$out/said"; }
step tap Controls
step tap "Decrement Guests"
grep -q "nothing on the screen changed" "$out/said" || die "the bug does not show"
step why
grep -q "Guests" "$out/said" || die "why does not name the message"
grep -q "state: unchanged" "$out/said" || die "why does not say that the state stayed"
echo "The tap sent Guests and the state stayed as it was, so look at what handles Guests."
echo '$ grep -n "\.Guests(" app.blood'
grep -n '\.Guests(n) =>' app.blood | sed 's/^/    /'
cp "$out/app.blood" app.blood
saved 2
step tap "Decrement Guests"
grep -q "Guests: " "$out/said" || die "the fix did not work"
echo "Fixed."
