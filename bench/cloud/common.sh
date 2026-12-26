# Sourced by the jobs that run on GitHub's machines, from the root of a checkout of Vein. `setup` fetches the other
# frameworks' toolchains into ~/bench; `app FW` makes one app of each kind there, in work/FW-5.
export B=$HOME/bench REALHOME=$HOME
mkdir -p $B/dl $B/work $B/log $B/homes $B/out .run/out
cp -r bench/scripts bench/apps $B/
ROOT=$PWD
machine() { echo "MACHINE $(nproc) cores, $(awk '/MemTotal/{printf "%.0f", $2/1048576}' /proc/meminfo) GB, $(lscpu | sed -n 's/^Model name: *//p'), $(. /etc/os-release; echo $PRETTY_NAME), image ${ImageOS:-?} ${ImageVersion:-?}"; }
setup() {
  $B/scripts/install.sh > $B/log/install.log 2>&1 || { tail -20 $B/log/install.log; return 1; }
  ( . $B/scripts/env.sh flutter; $B/scripts/toolchains.sh ) > $B/log/toolchains.log 2>&1 || { tail -20 $B/log/toolchains.log; return 1; }
  mkdir -p $B/vein && git -C $ROOT archive HEAD | tar x -C $B/vein && rm -rf $B/vein/bench $B/vein/.run
  tar czf $B/dl/vein.tar.gz -C $B/vein .
  # In a shell of its own: the jobs `wait` for the apps, and would wait for the proxy for ever.
  ( python3 $B/scripts/proxy.py 38123 $B/proxy-count.txt > $B/log/proxy.log 2>&1 & )
  sleep 1; echo "setup done after ${SECONDS}s"
}
app() { # framework: the app is created and our screens copied in; nothing is built
  local fw=$1 W=$B/work/$1-5 A=$B/apps/$1
  ( . $B/scripts/env.sh $fw; rm -rf $W; mkdir -p $W; cd $W; set -e
    case $fw in
      flutter) flutter create bench; cp "$A/lib/main.dart" bench/lib/; mkdir -p bench/assets; cp "$B"/apps/pictures/*.png bench/assets/; rm -rf bench/test
        printf '  assets:\n    - assets/\n' >> bench/pubspec.yaml ;;
      compose) android create --no-metrics empty-activity --name=Cbench -o bench
        src=bench/app/src; rm -rf $src/main/kotlin/com/example/cbench/{ui/main,data} $src/test $src/androidTest; cp -r "$A/app/src/main/." $src/main/; mkdir -p $src/main/assets; cp "$B"/apps/pictures/*.png $src/main/assets/ ;;
      vein) unset JAVA_HOME ANDROID_HOME ANDROID_SDK_ROOT; "$B/vein/vein" new bench Bench
        cp "$A/app.blood" bench/; mkdir -p bench/assets; cp "$B"/apps/pictures/*.png bench/assets/; rm bench/app_tests.blood
        cd bench; "$B/vein/vein" setup android --agree-to-google-sdk-licence ;;
      expo) npx --yes create-expo-app@latest bench; cd bench; echo n | npm run reset-project
        rm -rf src/app; cp -r "$A/src/." src/; mkdir -p assets/bench; cp "$B"/apps/pictures/*.png assets/bench/ ;;
    esac ) > $B/log/app-$fw.log 2>&1 || { echo "FAILED app $fw"; tail -15 $B/log/app-$fw.log; return 1; }
}
# An emulator like the one of the shared machine: Android 15 x86_64, 4 cores, a software GPU, 540x1200 at 210.
emulator_up() {
  ( . $B/scripts/env.sh run; export ANDROID_AVD_HOME=$B/avd; mkdir -p $ANDROID_AVD_HOME
    yes | sdkmanager --install emulator "system-images;android-35;google_apis;x86_64" >/dev/null 2>&1
    echo no | avdmanager create avd -n bench -k "system-images;android-35;google_apis;x86_64" -d pixel_8 --force >/dev/null
    echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | sudo tee /etc/udev/rules.d/99-kvm4all.rules >/dev/null
    sudo udevadm control --reload-rules; sudo udevadm trigger --name-match=kvm
    PATH=$PATH:$B/sdk/emulator nohup $B/sdk/emulator/emulator -avd bench -port 5554 -no-window -no-audio -no-boot-anim -no-snapshot \
      -gpu swiftshader_indirect -cores 4 -memory 3072 > $B/log/emulator.log 2>&1 &
    for i in $(seq 200); do [ "$(adb -s emulator-5554 shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; sleep 3; done
    adb -s emulator-5554 shell wm size 540x1200; adb -s emulator-5554 shell wm density 210; sleep 20
    [ "$(adb -s emulator-5554 shell getprop sys.boot_completed | tr -d '\r')" = 1 ] ) || { echo "FAILED emulator"; tail -20 $B/log/emulator.log; return 1; }
  echo "emulator up after ${SECONDS}s"
}
