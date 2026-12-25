#!/bin/bash
# Web builds of Vein, Flutter and Expo and what their first load fetches, compressed; then Compose's release APK (r8.sh
# builds it shrunk).
set -u
BEGAN=$(date +%s); . bench/cloud/common.sh
export NODE_PATH_OF_PLAYWRIGHT=${NODE_PATH:-}
machine; setup || exit 1
for fw in vein flutter expo compose; do app $fw & done; wait
BEGAN=$BEGAN BUDGET=1500 TARGET=web FWS="vein flutter expo" $B/scripts/release.sh | tee .run/out/web-builds.txt
port=8800
for fw in vein flutter expo; do
  port=$((port + 1))
  case $fw in
    vein|flutter) d=build/web; [ $fw != vein ] || d=build/web/bench
      setsid python3 -m http.server $port --bind 127.0.0.1 --directory $B/work/$fw-5/bench/$d > $B/log/serve-$fw.log 2>&1 & server=$! ;;
    # Expo's export has a client and a server half, which its own server puts together.
    expo) ( . $B/scripts/env.sh expo; cd $B/work/expo-5/bench && CI=1 exec setsid npx expo serve --port $port ) > $B/log/serve-$fw.log 2>&1 & server=$! ;;
  esac
  sleep 15
  NODE_PATH=$NODE_PATH_OF_PLAYWRIGHT node $B/scripts/web.js http://127.0.0.1:$port/ $PWD/.run/out/web-$fw.png > .run/out/web-$fw.txt 2>&1
  echo "WEB $fw $(grep TOTAL .run/out/web-$fw.txt || tail -3 .run/out/web-$fw.txt)"
  grep -q 'TOTAL files=1 ' .run/out/web-$fw.txt && tail -15 $B/log/serve-$fw.log
  kill -- -$server
done
BEGAN=$BEGAN BUDGET=2400 ROUNDS=3 FWS=compose $B/scripts/release.sh | tee .run/out/compose.txt
ls -l $B/out | awk 'NR>1 {print "SIZE", $NF, $5}' | tee .run/out/sizes-compose.txt
