#!/bin/bash
# Vein, Flutter and Expo take turns building their release APK on one machine.
set -u
BEGAN=$(date +%s); . bench/cloud/common.sh
machine; setup || exit 1
for fw in vein flutter expo; do app $fw & done; wait
echo "apps made after $(( $(date +%s) - BEGAN ))s"
BEGAN=$BEGAN BUDGET=2520 EXTRA=2740 FWS="vein flutter expo" $B/scripts/release.sh | tee .run/out/release.txt
ls -l $B/out | awk 'NR>1 {print "SIZE", $NF, $5}' | tee .run/out/sizes.txt
