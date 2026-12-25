#!/bin/bash
# Times the three long screens of scripts/hunt/big on an Android emulator, without and with the fix, on a Linux machine
# with KVM and Google's SDK (such as GitHub's):   bash scripts/hunt/android.sh RUNS
# ms is what one event took that put up a frame, as the app itself clocks it. The emulator draws on the processor and
# translates the app's ARM code, so compare the two builds, not these numbers with a phone's.
set -eu
runs=$1; top=$PWD; out=$top/.run/out; mkdir -p "$out"
work=$(mktemp -d); cp -R "$top" "$work/before"
(cd "$work/before" && git apply -R scripts/hunt/fix.patch)

sdk=$ANDROID_HOME
echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | sudo tee /etc/udev/rules.d/99-kvm.rules >/dev/null
sudo udevadm control --reload-rules && sudo udevadm trigger --name-match=kvm
image="system-images;android-35;google_apis;x86_64"
yes | "$sdk/cmdline-tools/latest/bin/sdkmanager" emulator platform-tools "$image" >"$out/sdkmanager.log" 2>&1 || true
# The runner's avdmanager and emulator do not agree on where a device lives unless told.
export ANDROID_AVD_HOME="$work/avd"; mkdir -p "$ANDROID_AVD_HOME"
echo no | "$sdk/cmdline-tools/latest/bin/avdmanager" create avd --force -n vein -d pixel_8 -k "$image" >"$out/avdmanager.log" 2>&1
"$sdk/emulator/emulator" -list-avds | grep -qx vein || { cat "$out/avdmanager.log"; tail -5 "$out/sdkmanager.log"; echo "no emulator device was made"; exit 1; }

for tree in before after; do
    dir=$top; [ $tree = after ] || dir=$work/before
    ( cd "$dir"
      sed -i 's#"pkg/\*\*",#"pkg/**", "scripts/hunt/big",#' workspace.blood
      # Every frame says what it took.
      sed -i 's#^\( *\)if (Host.presented()) {$#\1if (Host.presented()) {\n\1    android.util.Log.i("VT", "$kind ${(System.nanoTime() - began) / 1e6}")#' pkg/ui/android/BloodView.kt
      grep -c '"VT"' pkg/ui/android/BloodView.kt
      ./vein setup android
      ./vein build big android
      find build -name '*.apk'
      cp "$(find build -name '*.apk' | head -1)" "$work/$tree.apk" )
done

export PATH=$sdk/platform-tools:$PATH
nohup "$sdk/emulator/emulator" -avd vein -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect -memory 3072 -cores 3 >"$out/emulator.log" 2>&1 &
timeout 300 adb wait-for-device
for i in $(seq 150); do [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] && break; sleep 2; done
[ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] || { tail -20 "$out/emulator.log"; echo "the emulator did not boot"; exit 1; }
sleep 20
adb shell wm size

a() { adb "$@" </dev/null; }
# The middle of the control that says $1, from what Android's own accessibility sees.
where() {
    a shell uiautomator dump /sdcard/t.xml >/dev/null 2>&1; a shell cat /sdcard/t.xml > "$work/t.xml"
    python3 -I - "$work/t.xml" "$1" <<'P'
import re, sys
x = open(sys.argv[1]).read()
for node in re.findall(r'<node [^>]*>', x):
    if f'content-desc="{sys.argv[2]}"' in node or f'text="{sys.argv[2]}"' in node or (sys.argv[2] == 'FIELD' and 'class="android.widget.EditText"' in node):
        l, t, r, b = map(int, re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', node).groups())
        print(r - 40 if sys.argv[2] == 'FIELD' else (l + r) // 2, (t + b) // 2); break
P
}
tree_now() { a shell uiautomator dump /sdcard/t.xml >/dev/null 2>&1; a shell cat /sdcard/t.xml | sed 's/></>\n</g' | grep -o '\(text\|content-desc\)="[^"]*"\|bounds="[^"]*"' || true; }
# "frames median max" of the frames logged since the last clear.
frames() { a logcat -d -v raw -s VT:I | grep -E '^[0-9]+ ' | awk '{print $2}' | sort -g | awk '{v[NR]=$1} END {if (NR) printf "%d,%.2f,%.2f", NR, v[int((NR+1)/2)], v[NR]; else printf "0,,"}'; }

echo "tree,run,scene,what,frames,ms_median,ms_max" | tee "$out/android.csv"
say() { echo "$tree,$run,$scene,$1,$2" | tee -a "$out/android.csv"; }
for run in $(seq "$runs"); do
    for tree in before after; do
        a install -r -t "$work/$tree.apk" >/dev/null
        for scene in Code Chat Rows; do
            a shell am force-stop com.example.big
            a shell am start -W -n com.example.big/blood.BloodActivity >/dev/null
            sleep 8
            at=$(where $scene); [ -n "$at" ] || { echo "no button $scene"; a exec-out screencap -p > "$out/nobutton.png"; exit 1; }
            a logcat -c; a shell input tap $at; sleep 10
            say open "$(frames)"
            [ $run != 1 ] || tree_now > "$out/tree-$tree-$scene-open.txt"
            a logcat -c
            for i in 1 2 3; do a shell input swipe 540 1600 540 1000 400; sleep 1.5; done
            for i in 1 2 3; do a shell input swipe 540 1000 540 1600 400; sleep 1.5; done
            sleep 3
            say scroll "$(frames)"
            if [ $scene != Code ]; then
                at=$(where FIELD); a shell input tap $at; sleep 4
                a logcat -c
                for i in $(seq 10); do a shell input text a; sleep 1; done
                sleep 3
                say type "$(frames)"
                [ $run != 1 ] || tree_now > "$out/tree-$tree-$scene-typed.txt"
            fi
            say memory_kb "$(a shell dumpsys meminfo com.example.big | awk '/TOTAL PSS:/{print $3}'),,"
        done
        a uninstall com.example.big >/dev/null
    done
done
for f in "$out"/tree-before-*; do g=${f/tree-before/tree-after}; if cmp -s "$f" "$g"; then echo "same tree: $(basename "$f") ($(wc -l < "$f") lines)"; else echo "DIFFERENT: $(basename "$f")"; diff "$f" "$g" | head -20; fi; done
a emu kill || true
