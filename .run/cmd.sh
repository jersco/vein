python3 - <<'PY'
p='pkg/ui/ios/BloodViewController.m'; s=open(p).read()
old='    watchSaved();\n'
assert s.count(old)==1
s=s.replace(old, old+'''    for (NSString *n in @[@"UIApplicationWillResignActiveNotification", @"UIApplicationDidBecomeActiveNotification", @"UISceneWillDeactivateNotification", @"UISceneDidActivateNotification", @"UIApplicationDidEnterBackgroundNotification", @"NSApplicationWillResignActiveNotification", @"NSApplicationDidResignActiveNotification", @"NSApplicationDidBecomeActiveNotification", @"NSWindowDidResignKeyNotification", @"NSWindowDidBecomeKeyNotification", @"UIWindowDidResignKeyNotification"])
        [NSNotificationCenter.defaultCenter addObserverForName:n object:nil queue:nil usingBlock:^(NSNotification *note) { NSLog(@"PROBE %@ %@", note.name, [note.object class]); }];
''')
open(p,'w').write(s)
PY
rm -rf savingapp; cp -R scripts/saving/app savingapp; mv savingapp/package.blood.in savingapp/package.blood
sed -i.bak 's/members: \["gallery"/members: ["savingapp", "gallery"/' workspace.blood
./vein build savingapp mac 2>&1 | tail -3
dir="$HOME/Library/Application Support/com.example.saving"; mkdir -p "$dir"
echo '{"n":0,"until":1000000,"left":0,"filler":""}' > "$dir/state.txt"
step() { echo "STEP $1 front: $(lsappinfo info -only name "$(lsappinfo front)" 2>&1)" >> /tmp/probe.log; }
open --stderr /tmp/probe.log --stdout /tmp/probe.out build/mac/Saving.app; sleep 10; step started
open -a TextEdit; sleep 5; step textedit
open build/mac/Saving.app; sleep 4; step back
osascript -e 'tell application "Finder" to activate'; sleep 4; step finder
open build/mac/Saving.app; sleep 4; step back
pkill -9 -f Saving.app/Contents/MacOS
grep -E "STEP|PROBE" /tmp/probe.log | sed -E "s/^.*(PROBE|STEP)/\1/"
