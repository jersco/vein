set +e
./vein test testing; a=$?
here=$PWD; tmp=$(mktemp -d)
for t in tasks blank; do ./vein new "$tmp/$t" --template $t > /dev/null; (cd "$tmp/$t" && $here/vein build web > said 2>&1; grep 'KB to load' said | sed "s/^/SIZE $t: /" || cat said); done
exit $a
