# Ten installs: the first start after each, and one later start. Only my own app, under the emulator's lock.
. ~/android/env.sh >/dev/null 2>&1
a() { adb -s emulator-5554 "$@" </dev/null; }
O=$HOME/start-trace/out-$1; rm -rf $O; mkdir -p $O; P=com.example.bench; APK=$HOME/start-trace/$1.apk
exec 9>/tmp/emulator.lock; timeout 1800 flock 9 || { echo "emulator busy"; exit 1; }
[ "$(a shell getprop sys.boot_completed | tr -d '\r')" = 1 ] || { echo "no emulator"; exit 1; }
a shell pm list packages | grep -q "package:$P\$" && { echo "somebody's $P is installed: not mine to remove"; exit 1; }
grab() { a logcat -d -v monotonic -s ActivityTaskManager:I ActivityManager:I BloodTrace:I BloodStart:I > $O/$1.log; }
for i in $(seq ${2:-10}); do
  a install $APK >/dev/null || { echo "install failed"; exit 1; }
  sleep 3
  for kind in first later; do
    a logcat -c; load=$(cut -d' ' -f1 /proc/loadavg)
    t=$(a shell am start -W -n $P/blood.BloodActivity | sed -n 's/TotalTime: //p' | tr -d '\r'); sleep 6
    grab $kind-$i; echo "$kind $i total=$t load=$load"
    a shell am force-stop $P; sleep 3
  done
  a uninstall $P >/dev/null
done
a shell getprop ro.build.version.sdk; a shell getprop ro.product.cpu.abilist
