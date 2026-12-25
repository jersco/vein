set -u
sh scripts/release/package.sh out >/dev/null 2>&1; export HOME=$(mktemp -d); T=$HOME/w; mkdir -p $T $HOME/.vein/toolchain
for b in $PWD/.toolchain/blood-*; do ln -s $b $HOME/.vein/toolchain/; done
V=$(sed -n 's/^pub const VERSION: str = "\(.*\)"/\1/p' cli/project.blood)
mkdir -p $T/r/download/v$V; cp out/vein-*.tar.gz $T/r/download/v$V/; (cd $T/r/download/v$V; shasum -a 256 vein-*.tar.gz > SHA256SUMS)
VEIN_RELEASES=file://$T/r VEIN_VERSION=$V sh install.sh $V; vein=$HOME/.vein/bin/vein; sysctl -n hw.memsize hw.ncpu
cd $T; $vein new notes >/dev/null; mkdir plain; cp -R notes/app.json notes/assets notes/package.blood notes/app.blood plain/
bad=0
for i in 1 2 3 4 5 6 7 8; do rm -rf two; mkdir two; echo 'Workspace { members: [] }' > two/workspace.blood
for app in alpha beta; do mkdir -p two/$app/words; cp -R plain/app.json plain/assets two/$app/
sed "s/name: \"notes\"/name: \"$app\"/" plain/package.blood > two/$app/package.blood
sed -e "s/^namespace notes\$/namespace $app/" -e "s/notes\./$app./g" -e 's/"Nothing yet"/e.say("Nothing yet")/' plain/app.blood > two/$app/app.blood
printf '{ "Nothing yet": "noch nichts in %s" }\n' $app > two/$app/words/de.json
printf 'namespace %s.words_tests\n\ntest "German is this app'"'"'s own" {\n    let p: testing.Phone<%s.Msg> = testing.phone()\n    p.words_of("%s")\n    p.language("de")\n    let app = %s.App { system: p.system }\n    p.show(mut app)\n    assert p.sees("noch nichts in %s")\n}\n// %s\n' $app $app $app $app $app $i > two/$app/words_tests.blood
done; cd two; [ $((i % 2)) = 1 ] && $vein check
$vein test alpha > a 2>&1 & f=$!; $vein test beta > b 2>&1 || { bad=1; echo "== $i beta"; cut -c1-3000 b; }; wait $f || { bad=1; echo "== $i alpha"; cut -c1-3000 a; }; tail -n 1 a b | cut -c1-200; cd ..; done
ls -t ~/Library/Logs/DiagnosticReports /Library/Logs/DiagnosticReports 2>/dev/null | head; exit $bad
