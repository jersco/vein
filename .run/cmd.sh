./vein setup android && ./vein build gallery android && mkdir -p .run/out && bash scripts/android-emulator.sh 30 && bash scripts/android-walk.sh build/android/Gallery.apk .run/out/walk "pages"
