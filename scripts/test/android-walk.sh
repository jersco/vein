#!/bin/bash
# Uses the built Gallery on the phone or emulator adb sees, as a person would, and fails when the app dies.
# Java and native crashes and "not responding" count; what Android writes about each is printed and kept in OUT.
# A Gallery that is on the phone already goes first, with all it kept.
# usage: bash scripts/test/android-walk.sh APK OUT [quick|full|"pages press rows outside fingers"]
#   quick (what the check of every push does): a few pages, tapped, scrolled, held, typed into, turned, left and reopened.
#   full: every page by its link, everything that can be pressed on the busy ones, and what the
#   phone does to an app from outside (a share, a widget, a tile, memory running low, dark mode, large text).
#   fingers, only when named: random touches, pinches and turns on every page (with "pages"). A software GPU draws so
#   slowly that they pile up and Android says "not responding" of an app that is only behind.
# With CODE=TEXT, quick also waits for the Camera page to say TEXT: the emulator's camera looks at a code that holds it.
set -uo pipefail
apk=$1
out=$(mkdir -p "$2" && cd "$2" && pwd)
mode=${3:-quick}
P=com.example.bloodgallery
tool=${ADB:-${ANDROID_HOME:+$ANDROID_HOME/platform-tools/adb}}
tool=${tool:-adb}
command -v "$tool" >/dev/null || { echo "There is no adb: set ANDROID_HOME, or ADB."; exit 1; }
adb() { timeout 120 "$tool" "$@"; }
dead=0
unread=0
step=""

adb wait-for-device
size=$(adb shell wm size | tr -d '\r' | sed -n 's/.*: \([0-9]*\)x\([0-9]*\)/\1 \2/p' | tail -1)
W=${size% *} H=${size#* }
adb shell settings put system screen_off_timeout 1800000
adb shell svc power stayon true >/dev/null 2>&1
adb shell input keyevent 82
adb uninstall $P >/dev/null 2>&1
adb install -g "$apk" >/dev/null || { echo "The app did not install."; exit 1; }
adb logcat -G 16M
adb logcat -b all -c
# Every warning and worse, for the whole walk: a caught error is logged as a warning and ends nothing.
"$tool" logcat -v threadtime '*:W' > "$out/logcat.txt" 2>/dev/null &
log=$!
trap 'kill $log 2>/dev/null' EXIT

# At a share of the screen's width and height, in thousandths, so that one script fits every screen.
x() { echo $((W * $1 / 1000)); }
y() { echo $((H * $1 / 1000)); }
tap() { adb shell input tap "$(x "$1")" "$(y "$2")"; }
swipe() { adb shell input swipe "$(x "$1")" "$(y "$2")" "$(x "$3")" "$(y "$4")" "${5:-200}"; }
hold() { swipe "$1" "$2" "$1" "$2" 900; }
rotate() { adb shell settings put system accelerometer_rotation 0; adb shell settings put system user_rotation "$1"; sleep "${2:-2}"; }
start() { adb shell am start -W -n $P/blood.BloodActivity >/dev/null 2>&1; sleep 2; }
# A page of the Gallery by its address: see gallery/addresses.blood.
page() { adb shell cmd statusbar collapse >/dev/null 2>&1; adb shell am start -W -a android.intent.action.VIEW -d "bloodgallery://$1" -n $P/blood.BloodActivity >/dev/null 2>&1; sleep "${2:-4}"; }
ours() { adb shell dumpsys activity activities | grep -m1 -E "mResumedActivity|topResumedActivity|mFocusedActivity" | grep -q "$P"; }
# Whatever took the screen (a question of the system, another app) is sent away.
back_to_ours() {
    local i
    for i in 1 2 3; do ours && return; adb shell input keyevent 4; sleep 1; done
    ours || start
}

# Whether it is still alive. Says what was done last, and what Android wrote, and opens it again.
alive() {
    local said
    said=$( { adb logcat -b crash -d; adb logcat -b events -d -s am_anr:I; adb logcat -b main -d -s AndroidRuntime:E Blood:E libc:F DEBUG:F; } 2>/dev/null | grep -v '^-----' )
    if printf '%s\n' "$said" | grep -E "FATAL EXCEPTION|Fatal signal|am_anr.*$P|>>> $P|Process: $P" >/dev/null; then
        dead=$((dead + 1))
        if printf '%s\n' "$said" | grep -E "FATAL EXCEPTION|Fatal signal|>>> $P|Process: $P" >/dev/null; then
            echo "DIED #$dead after: $step"
        else
            echo "NOT RESPONDING #$dead after: $step"
        fi
        printf 'after: %s\n%s\n' "$step" "$said" > "$out/crash-$dead.txt"
        printf '%s\n' "$said" | grep -E "Exception|Error|Fatal signal|am_anr|signal [0-9]+|#0[0-9] pc|at blood\." | head -25 | sed 's/^/    /'
        adb logcat -b all -c
        adb shell am force-stop $P
        start
    elif printf '%s\n' "$said" | grep -E " E Blood|E/Blood" >/dev/null; then
        echo "The app said, after: $step"
        printf '%s\n' "$said" | grep -E " E Blood|E/Blood" | head -5 | sed 's/^/    /'
        adb logcat -b all -c
    fi
}
did() { step="$1"; alive; }
pid() { local p; p=$(adb shell pidof $P | tr -d '\r'); echo "${p:-none}"; }
# What a part of the walk was done to: the process before it and after it, which is the same one if the app lived.
lived() { local now; now=$(pid); echo "$1: pid $was -> $now"; was=$now; }

# Every thing on screen a finger or a screen reader can press, as "x y name".
pressable() {
    adb shell uiautomator dump /sdcard/walk.xml >/dev/null 2>&1
    adb shell cat /sdcard/walk.xml | python3 -I -c '
import re, sys
for n in re.findall(r"<node [^>]*>", sys.stdin.read()):
    a = dict(re.findall(r"([\w-]+)=\"([^\"]*)\"", n))
    if a.get("package") != sys.argv[1] or not (a.get("clickable") == "true" or a.get("class") == "android.widget.EditText"):
        continue
    x1, y1, x2, y2 = map(int, re.findall(r"\d+", a.get("bounds", "[0,0][0,0]")))
    if x2 > x1 and y2 > y1:
        name = (a.get("text") or a.get("content-desc") or a.get("class", "?")).replace("\n", " ")[:40]
        print((x1 + x2) // 2, (y1 + y2) // 2, a.get("class", "?").split(".")[-1], name)
' $P
}

# Whether the screen says this, to a screen reader, within about a minute.
says() {
    local _
    for _ in $(seq 20); do
        adb shell rm -f /sdcard/walk.xml
        adb shell uiautomator dump /sdcard/walk.xml >/dev/null 2>&1
        adb shell cat /sdcard/walk.xml 2>/dev/null | grep -F -- "$1" >/dev/null && return 0
        sleep 2
    done
    return 1
}

# The first field on screen: tap it, tap keys of the keyboard that opens, send words, close it.
type_in() {
    local field
    field=$(pressable | grep -m1 " EditText ")
    [ -n "$field" ] || { echo "No field to type in on: $1"; return 1; }
    fx=${field%% *} fy=${field#* }; fy=${fy%% *}
    adb shell input tap "$fx" "$fy"; sleep 2
    # Where letters are on a keyboard at the bottom of the screen, which go through the keyboard itself.
    # Not lower: under the keyboard is the system's bar, with Home in the middle.
    for at in "150 770" "450 770" "750 830" "300 830" "600 890" "500 890"; do tap $at; done
    did "$1: tapped keys of the keyboard"
    adb shell input text "hello%sworld"; did "$1: typed"
    adb shell input keyevent 67; adb shell input keyevent 67; adb shell input keyevent 66; did "$1: deleted and entered"
    adb shell input keyevent 4; sleep 1; did "$1: keyboard closed"
}

handle() { # name of the page
    swipe 500 750 500 250; swipe 500 750 500 250; did "$1: scrolled down"
    swipe 500 300 500 800; swipe 500 300 500 800; sleep 1; did "$1: scrolled up"
    swipe 850 500 150 500; did "$1: swiped left"
    swipe 150 500 850 500; sleep 1; back_to_ours; did "$1: swiped right"
    tap 500 500; sleep 1; back_to_ours; did "$1: tapped the middle"
    hold 500 400; sleep 1; did "$1: held"
    adb shell input keyevent 4; sleep 1; back_to_ours; did "$1: back"
}

# Random fingers: touches, drags, two-finger pinches and turns of the phone.
fingers() { # name, seed, how many
    adb shell monkey -p $P -s "$2" --throttle 30 --pct-touch 40 --pct-motion 25 --pct-pinchzoom 20 --pct-rotation 5 \
        --pct-majornav 5 --pct-nav 0 --pct-syskeys 0 --pct-appswitch 0 --pct-trackball 0 --pct-flip 0 --pct-anyevent 5 "$3" >/dev/null 2>&1
    rotate 0 1; back_to_ours; did "$1: random fingers (seed $2)"
}

# Something pressed may have locked the app on its side, where swipes meant for an upright screen miss it.
upright() {
    local size
    size=$(adb shell dumpsys window displays | tr -d '\r' | sed -n 's/.*cur=\([0-9]*\)x\([0-9]*\).*/\1 \2/p' | head -1)
    [ -n "$size" ] && [ "${size% *}" -gt "${size#* }" ] || return 0
    echo "  (the app was left on its side: opened again)"
    adb shell am force-stop $P
    start
    was=$(pid)
}

# Presses everything that can be pressed in a place, screen by screen.
press_all() { # name, screens, how to open the place (again)
    local name=$1 screens=$2 seen="$out/pressed.txt" s px py kind what
    shift 2
    : > "$seen"
    "$@"
    for s in $(seq 1 "$screens"); do
        pressable > "$out/now.txt"
        while read -r px py kind what <&3; do
            grep -qxF "$kind $what" "$seen" && continue
            echo "$kind $what" >> "$seen"
            # The tab bar and, under it, the system's are left alone.
            [ "$py" -lt $((H * 870 / 1000)) ] || continue
            adb shell input tap "$px" "$py" </dev/null; sleep 1
            did "$name: pressed $kind \"$what\""
            if ! ours; then adb shell input keyevent 4; sleep 1; did "$name: came back from \"$what\""; back_to_ours; fi
            if [ "$kind" = EditText ]; then adb shell input text abc; adb shell input keyevent 4; fi
        done 3< "$out/now.txt"
        upright
        "$@"
        for _ in $(seq 1 "$s"); do swipe 500 750 500 300 400; done
        sleep 1
    done
    echo "$name: $(grep -c . "$seen") different things pressed"
}

# A row of the list of lists, which has no address: scrolled to, and tapped.
open_row() { # its words
    local found="" way at
    upright
    page "lists" 3
    # In the margin: a finger on a picker or a row in the middle moves that, and not the list.
    for way in "750 350" "350 750"; do
        for at in $(seq 30); do
            found=$(pressable | grep -m1 " $1") && break 2
            swipe 985 "${way% *}" 985 "${way#* }" 300; sleep 1
        done
    done
    [ -n "$found" ] || return 1
    at=${found#* }
    adb shell input tap "${found%% *}" "${at%% *}"; sleep 3
}

echo "Android $(adb shell getprop ro.build.version.release | tr -d '\r') (API $(adb shell getprop ro.build.version.sdk | tr -d '\r')), ${W}x$H, $mode"
start; sleep 3; did "started"
was=$(pid)
echo "started: pid $was"
adb exec-out screencap -p > "$out/start.png"

has() { case " $mode " in *" $1 "*|*" full "*) return 0 ;; esac; return 1; }
if has quick; then
    tap 500 300; did "Controls: tapped"
    handle "Controls"; lived "Controls"
    for p in "lists/Mail" "lists/Big%20list" "lists/Charts" "overlays"; do page "$p"; handle "$p"; lived "$p"; done
    page "lists/Writing"; type_in "Writing"; lived "Writing"
    page "lists/Chat"; type_in "Chat"; lived "Chat"
    if [ -n "${CODE:-}" ]; then
        page "lists/Camera" 5; did "Camera opened"
        if says "$CODE"; then echo "Camera: read the code \"$CODE\""; else echo "Camera: did NOT read the code \"$CODE\""; unread=1; fi
        did "Camera: looked at a code"; lived "Camera"
    fi
    page ""; rotate 1; did "turned on its side"; swipe 500 750 500 250; rotate 0; did "turned back"; lived "turned"
    adb shell input keyevent 3; sleep 2; start; did "left and returned"; lived "left and returned"
fi
if has pages; then
    n=0
    for p in "" lists overlays overlays/new-task device style \
        lists/Pictures "lists/100,000%20rows" "lists/A%20wall" lists/General lists/Privacy lists/Mail lists/Rows lists/Pages \
        lists/Order lists/Wheels lists/Charts lists/Turning lists/Text "lists/What%20fits" lists/Cards lists/Questions lists/Map \
        "lists/Web%20page" lists/Browser lists/Video "lists/Live%20camera" lists/Camera "lists/Photo%20library" lists/Bluetooth \
        "lists/NFC%20tags" lists/Writing lists/Inbox lists/Groups "lists/Big%20list" lists/Layout "lists/Fonts%20and%20icons" \
        lists/Clocks lists/Markdown lists/Chat lists/Table; do
        n=$((n + 1))
        echo "page $p"
        page "$p"
        adb exec-out screencap -p > "$out/page-$n.png"
        did "opened $p"
        handle "$p"
        page "$p"
        if pressable | grep -q " EditText "; then type_in "$p"; page "$p"; fi
        case " $mode " in *" fingers "*) fingers "$p" "$n" 120 ;; esac
        lived "$p"
    done
fi
if has press; then
    for p in "" overlays device style; do echo "press all of /$p"; press_all "/$p" 5 page "$p"; lived "pressed all of /$p"; done
fi
if has rows; then
    # The components, and the settings window, which have no address.
    n=0
    for row in Components "Settings window"; do
        n=$((n + 1))
        # A new start: what one row opened lies over the list until it is left.
        adb shell am force-stop $P; start; was=$(pid)
        open_row "$row" || { echo "No row \"$row\""; adb exec-out screencap -p > "$out/no-row-$n.png"; unread=1; continue; }
        did "opened $row"
        adb exec-out screencap -p > "$out/row-$n.png"
        handle "$row"
        case " $mode " in *" fingers "*) fingers "$row" 99 200 ;; esac
        press_all "$row" 4 true
        lived "$row"
    done
fi
if has outside; then
    echo "from outside"
    page ""
    was=$(pid)
    adb shell input keyevent 3; sleep 2; start; did "left and returned"; lived "left and returned"
    # Android ends an app in the background to have its memory, but not one with a service running, as what was pressed
    # may have left. So it is started afresh, and it is checked that it was ended: reopening it shows nothing otherwise.
    adb shell am force-stop $P; start; page lists; was=$(pid)
    adb shell input keyevent 3; sleep 2; adb shell am kill $P; sleep 2
    [ "$(pid)" = none ] || { echo "FAILED: the app was not ended in the background"; exit 1; }
    start; did "ended in the background and reopened"; lived "ended by the walk and reopened (a new pid is right)"
    adb shell am send-trim-memory $P RUNNING_CRITICAL >/dev/null 2>&1; sleep 2; did "memory running low"
    adb shell input keyevent 3; adb shell am send-trim-memory $P COMPLETE >/dev/null 2>&1; sleep 2; start; did "back after its memory was asked for"
    adb shell cmd uimode night yes >/dev/null 2>&1; sleep 3; did "dark"
    adb shell settings put system font_scale 1.5; sleep 3; did "large text"
    adb shell wm density 280; sleep 3; did "another density"
    adb shell wm density reset; adb shell settings put system font_scale 1.0; adb shell cmd uimode night no >/dev/null 2>&1; sleep 3; did "back to light"
    adb shell am start -W -a android.intent.action.SEND -t text/plain --es android.intent.extra.TEXT "shared%swords" -n $P/blood.BloodActivity >/dev/null 2>&1; sleep 3; did "words shared to it"
    adb shell am start -W -a android.intent.action.VIEW -d "https://example.com/x" -n $P/blood.BloodActivity >/dev/null 2>&1; sleep 2; did "a web link sent to it"
    for i in 0 1 2; do adb shell am broadcast -a android.appwidget.action.APPWIDGET_UPDATE -n "$P/blood.widget.Widget$i" --eia appWidgetIds $((i + 1)) >/dev/null 2>&1; sleep 2; did "widget $i asked to draw"; done
    # A tile for each control of gallery/app.json, in its order: the second opens the app on the Camera page.
    for i in 0 1 2; do
        adb shell cmd statusbar add-tile "$P/blood.widget.Tile$i" >/dev/null 2>&1; sleep 1
        adb shell cmd statusbar expand-settings >/dev/null 2>&1; sleep 2
        adb shell cmd statusbar click-tile "$P/blood.widget.Tile$i" >/dev/null 2>&1; sleep 2; did "tile $i added and pressed"
        # By the page's title, and by the list of pages being gone: its own button stands under a tall picture.
        if [ $i = 1 ] && ! { says 'content-desc="Camera"' && ! adb shell cat /sdcard/walk.xml | grep "Photo library" >/dev/null; }; then echo "The tile that opens the app did not open its Camera page."; unread=1; adb exec-out screencap -p > "$out/tile.png"; fi
        adb shell cmd statusbar collapse >/dev/null 2>&1; adb shell cmd statusbar remove-tile "$P/blood.widget.Tile$i" >/dev/null 2>&1
    done
    start; did "after the tiles"; lived "shares, widgets, tiles, memory, looks"
    # Without the leaves given at install, so that the questions come up.
    adb uninstall $P >/dev/null; adb install "$apk" >/dev/null; start; did "installed again, nothing allowed"
    press_all "device, nothing allowed yet" 5 page device
    adb shell input keyevent 4; adb shell input keyevent 4; adb shell input keyevent 4; sleep 2; did "back out of the app"
    start; did "opened after back"; lived "installed again, pressed, back out and in (a new pid is right)"
fi

rm -f "$out/now.txt"
adb exec-out screencap -p > "$out/end.png"
adb shell am force-stop $P
kill $log 2>/dev/null
echo "Lines in the whole walk's log that name the app's tag or its package with an exception:"
grep -E " [WEF] Blood|$P.*Exception|Process: $P" "$out/logcat.txt" | cut -c1-220 | sed -E 's/^[0-9-]+ [0-9:.]+ +[0-9]+ +[0-9]+ //' | sort | uniq -c | sort -rn | head -30
echo "(end of those)"
echo "The walk took $SECONDS s."
if [ $dead -gt 0 ]; then echo "The app died or stopped responding $dead time(s). See above."; exit 1; fi
echo "The app lived through all of it."
[ $unread = 0 ] || { echo "But something the walk looked for was not there: see above."; exit 1; }
