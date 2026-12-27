#!/bin/bash
# What a first and a later visit to a deployed `vein build web` app cost, on 10 Mbit/s with a 50 ms round trip: a new app
# (`vein new`, tasks) is built, one word of it is changed and it is built again. Needs playwright, and `tc` with netem.
# AT=/notes/5 visits an address: the app is given addresses of its own.
set -u
. bench/cloud/common.sh
machine
(
  set -e
  W=$B/work/visit; rm -rf $W; mkdir -p $W
  # GitHub now and then answers the compiler's download with a 403: ask again.
  for i in 1 2 3 4; do "$ROOT/vein" help > $B/log/vein.log 2>&1 && break; tail -3 $B/log/vein.log; sleep 45; done
  "$ROOT/vein" new $W/starter --template tasks > /dev/null
  cd $W/starter
  if [ -n "${AT:-}" ]; then
    sed -i 's/^    let done = s.done_count()$/&\n    vein.addresses(mut v, Place.Home) { _a => .None }/' app.blood; grep -q vein.addresses app.blood
    printf '\n@derive(Eq)\npub enum Place { Home }\nimpl vein.Address for Place {\n    fn address(_p: Self) -> vein.Link { vein.link([]) }\n    fn place(_a: vein.At) -> Self { .Home }\n}\n' >> app.blood
  fi
  "$ROOT/vein" build web > $B/log/first.log 2>&1 || { tail -30 $B/log/first.log; exit 1; }
  cp -R build/web/starter $W/first; tail -1 $B/log/first.log
  sed -i 's/title: "Today"/title: "Todax"/' app.blood; grep -q Todax app.blood
  "$ROOT/vein" build web > $B/log/second.log 2>&1 || { tail -30 $B/log/second.log; exit 1; }
  cp -R build/web/starter $W/second

  echo "== _headers"; cat $W/first/_headers
  echo "== files of the first deploy: bytes, gzip"
  (cd $W/first; find . -type f | sort | while read f; do echo "$f $(stat -c %s $f) $(gzip -9c $f | wc -c)"; done)

  cd $W
  # A certificate the browser trusts.
  openssl req -x509 -newkey rsa:2048 -nodes -keyout ca.key -out ca.pem -days 2 -subj /CN=visit-ca \
    -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign" 2>/dev/null
  openssl req -newkey rsa:2048 -nodes -keyout key.pem -out leaf.csr -subj /CN=localhost 2>/dev/null
  printf 'subjectAltName=DNS:localhost\nbasicConstraints=CA:FALSE\nextendedKeyUsage=serverAuth\n' > ext
  openssl x509 -req -in leaf.csr -CA ca.pem -CAkey ca.key -CAcreateserial -days 2 -out cert.pem -extfile ext 2>/dev/null
  command -v certutil > /dev/null || { sudo apt-get update > /dev/null && sudo apt-get install -y libnss3-tools > /dev/null; }
  mkdir -p $REALHOME/.pki/nssdb
  [ -f $REALHOME/.pki/nssdb/cert9.db ] || certutil -d sql:$REALHOME/.pki/nssdb -N --empty-password
  certutil -d sql:$REALHOME/.pki/nssdb -D -n visit 2>/dev/null || true
  certutil -d sql:$REALHOME/.pki/nssdb -A -t "C,," -n visit -i ca.pem

  # The loopback device behaves like a network card: packets of its size, cut by nobody but the kernel.
  sudo modprobe sch_netem 2>/dev/null || { sudo apt-get update > /dev/null && sudo apt-get install -y linux-modules-extra-$(uname -r) > /dev/null && sudo modprobe sch_netem; }
  command -v ethtool > /dev/null || sudo apt-get install -y ethtool > /dev/null
  sudo ip link set dev lo mtu 1500; sudo ethtool -K lo tso off gso off gro off > /dev/null 2>&1 || true
  timeout 1500 node $ROOT/bench/scripts/visit.mjs $W/first $W/second $W/key.pem $W/cert.pem
) | tee .run/out/visit.txt
exit ${PIPESTATUS[0]}
