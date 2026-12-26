set +e +o pipefail; unset BLOOD_TEST_TIMEOUT_MS
./vein check gallery >/tmp/why-v.log 2>&1 || tail -5 /tmp/why-v.log
cp workspace.blood /tmp/ws
for p in zz0 zz1; do mkdir -p zz/$p; echo "Package { name: \"$p\" }" > zz/$p/package.blood; printf 'namespace %s\npub fn all(x: u64) -> u64 { x + 1u64 }\nfn main() {}\n' $p > zz/$p/a.blood; done
cat > /tmp/bisect.py <<'P'
import glob, re, os, subprocess, shutil
packs = {}
for f in glob.glob('pkg/**/package.blood', recursive=True):
    s = re.sub(r'//.*', '', open(f).read())
    name = re.search(r'name: "([^"]+)"', s).group(1)
    packs[name] = (os.path.dirname(f), re.findall(r'Dep \{ name: "([^"]+)"', s))
def closure(names):
    seen, todo = set(), list(names)
    while todo:
        n = todo.pop()
        if n in packs and n not in seen: seen.add(n); todo += packs[n][1]
    return seen
def over(names):
    m = ['"zz/*"', '".vein/words"', '".vein/fonts"'] + ['"%s"' % packs[n][0] for n in sorted(closure(names))]
    open('workspace.blood', 'w').write('Workspace { members: [%s] }\n' % ', '.join(m))
    shutil.rmtree('/tmp/dbx', ignore_errors=True)
    out = []
    for p in ('zz0', 'zz1', 'zz0'):
        r = subprocess.run([os.getcwd() + '/.toolchain/blood-0.0.23/blood', 'check', p + '.all', '--db', '/tmp/dbx', '--self-profile-json'], capture_output=True, text=True)
        a = re.search(r'"fresh":(\d+)', r.stderr)
        if not a: print('  error', r.stderr[-300:]); return None
        out.append(int(a.group(1)))
    return out[2] == 1
left = sorted(packs)
print(len(left), 'packages; all of them start over:', over(left))
while len(left) > 1:
    a, b = left[:len(left)//2], left[len(left)//2:]
    if over(a): left = a
    elif over(b): left = b
    else: break
    print('  starts over with', len(left), 'of them:', ' '.join(left[:8]), '…' if len(left) > 8 else '')
print('smallest found:', left, 'closure', sorted(closure(left))[:20])
for n in ['ui', 'abi', 'ui.tokens', 'widget', 'markdown', 'native', 'vein', 'testing']:
    if n in packs: print(' ', n, 'alone:', over([n]), len(closure([n])), 'packages')
P
python3 /tmp/bisect.py
cp /tmp/ws workspace.blood; rm -rf zz /tmp/dbx
