#!/bin/sh
# Measures loading pictures on the web, from BloodApp on Linux with Node, Playwright's Chromium, openssl and sudo (for
# the `net` condition): `sh scripts/hunt/pictures/run.sh NAME [COND:PROTO …]` builds the probe as the tree is now and
# runs each condition five times. NAME is what the rows are called, such as `before` or `after`. See drive.mjs.
# To compare two trees: run it on each. Output: .run/out/pictures-NAME.txt
set -eu
name=$1
shift
top=$(pwd)
app=memprobe
work=$top/.run/pictures
mkdir -p "$work" .run/out
[ -f "$work/cert.pem" ] || openssl req -x509 -newkey rsa:2048 -nodes -keyout "$work/key.pem" -out "$work/cert.pem" -days 2 -subj /CN=localhost -addext subjectAltName=DNS:localhost 2>/dev/null
export KEY="$work/key.pem" CERT="$work/cert.pem"
export SPKI="$(openssl x509 -pubkey -noout -in "$CERT" | openssl pkey -pubin -outform der | openssl dgst -sha256 -binary | base64)"
if [ ! -d "$work/$name" ]; then
    rm -rf "$app"
    mkdir -p "$app"
    cp scripts/hunt/pictures/app/app.blood scripts/hunt/pictures/app/app.json "$app/"
    cp scripts/hunt/pictures/app/package.blood.in "$app/package.blood"
    cp workspace.blood .run/workspace.keep
    trap 'rm -rf "$top/$app"; cp "$top/.run/workspace.keep" "$top/workspace.blood"' EXIT
    ./vein build "$app" web >/dev/null
    cp -R "build/web/$app" "$work/$name"
    rm -rf "$top/$app"
    cp "$top/.run/workspace.keep" "$top/workspace.blood"
    trap - EXIT
fi
[ $# -gt 0 ] || set -- fast:h1 fast:h2 slow:h1 slow:h2 net:h1 net:h2 hang:h1 drop:h1 cpu:h1 back:h1 grid:h1
for cell in "$@"; do
    cond=${cell%:*} proto=${cell#*:}
    pin=
    [ "$cond" = cpu ] && command -v taskset >/dev/null && pin="taskset -c 0"
    timeout 900 $pin node scripts/hunt/pictures/drive.mjs "$work/$name" "$name" "$cond" "$proto" || echo "FAILED $name $cell"
done 2>&1 | tee -a ".run/out/pictures-$name.txt"
