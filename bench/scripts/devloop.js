// devloop.js FRAMEWORK android|web APPDIR [RUNS]: a change, from the file being saved to the screen showing it.
// CHANGE=word (the title, the default) or CHANGE=logic (what number a row shows, which has to be compiled).
// The first save of the session is timed by itself, two more changes teach what the screen looks like before and after,
// and then RUNS changes are timed.
const { spawn, execFileSync, spawnSync } = require('child_process');
const fs = require('fs');
const [fw, where, dir, runs = '5'] = process.argv.slice(2);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const now = () => Number(process.hrtime.bigint()) / 1e9;
const change_ = process.env.CHANGE || 'word';
const FILES = {
  word: { vein: ['app.blood', 'title: "Bench"', 'title: "Benched"'], flutter: ['lib/main.dart', "title: const Text('Bench')", "title: const Text('Benched')"],
    expo: ['src/app/index.tsx', "title: 'Bench'", "title: 'Benched'"], compose: ['app/src/main/kotlin/com/example/cbench/Navigation.kt', 'Text("Bench")', 'Text("Benched")'] },
  logic: { vein: ['app.blood', 'title: "Row ${r.row}"', 'title: "Row ${r.row + 1}"'], flutter: ['lib/main.dart', "Text('Row $i')", "Text('Row ${i + 1}')"],
    expo: ['src/app/index.tsx', 'Row {i}</Text>', 'Row {i + 1}</Text>'] },
}[change_];
const [file, old, next] = FILES[fw];
const path = `${dir}/${file}`;
const original = fs.readFileSync(path, 'utf8');
if (!original.includes(old)) throw new Error(`no ${old} in ${path}`);
// A number is another line of logic than `true` gives. Each timed one is new: Blood (and Metro) keep what they have
// compiled by content, so a line switched back and forth is only loaded again.
const save = (changed) => fs.writeFileSync(path, !changed ? original
  : original.replace(old, () => (typeof changed === 'number' ? next.replace('+ 1', `+ ${changed}`) : next)));
const vein = `${process.env.B}/vein/vein`;
const port = 8700 + Math.floor(Math.random() * 90);
const command = {
  vein: where === 'android' ? [vein, ['dev', 'android']] : [vein, ['dev', 'web']],
  flutter: where === 'android' ? ['flutter', ['run', '-d', 'emulator-5554']] : ['flutter', ['run', '-d', 'web-server', `--web-port=${port}`]],
  expo: ['npx', ['expo', 'start', ...(where === 'android' ? ['--android', '--localhost'] : ['--web'])]],
  compose: ['./gradlew', ['-q', 'installDebug']],
}[fw];

let server, output = '';
function start() {
  if (fw === 'compose') { execFileSync(command[0], command[1], { cwd: dir }); relaunch(); return; }
  server = spawn(command[0], command[1], { cwd: dir, detached: true, stdio: ['pipe', 'pipe', 'pipe'] });
  for (const s of [server.stdout, server.stderr]) s.on('data', (d) => { output += d; });
}
// The emulator now and then drops off `adb` for a moment: it is waited for, and a time taken across that is taken again.
let lost = 0;
function adb(...args) {
  for (let i = 0; ; i++) {
    try { return execFileSync('adb', ['-s', 'emulator-5554', ...args], { maxBuffer: 64 * 1024 * 1024, stdio: ['ignore', 'pipe', 'pipe'] }); } catch (e) {
      const why = String(e.stderr || e.message).trim().split('\n').pop();
      if (i >= 5 || !/offline|not found|closed/.test(why)) throw e;
      lost++; console.log(`LOST ${new Date().toISOString()} ${why}`);
      try { console.log(fs.readFileSync(`${process.env.B}/log/emulator.log`, 'utf8').trim().split('\n').slice(-3).map((l) => `EMULATOR ${l.slice(0, 200)}`).join('\n')); } catch {}
      execFileSync('adb', ['-s', 'emulator-5554', 'wait-for-device'], { timeout: 60000 });
    }
  }
}
function relaunch() { adb('shell', 'am', 'force-stop', 'com.example.cbench'); adb('shell', 'am', 'start', '-n', 'com.example.cbench/.MainActivity'); }
// After a save: what a person has to do for the change to show.
function nudge() {
  if (fw === 'flutter') server.stdin.write('r');
  if (fw === 'compose') { execFileSync(command[0], command[1], { cwd: dir }); relaunch(); }
}

let page, browser;
async function capture() {
  // Expo makes a page of HTML elements: its words are read, as two pictures of the same page need not be the same.
  if (where === 'web' && fw === 'expo') return Buffer.from(await page.evaluate(() => document.body.innerText));
  if (where === 'web') return page.screenshot({ clip: { x: 0, y: 0, width: 400, height: change_ === 'logic' ? 500 : 150 } });
  // A screen that comes cut short is the same drop off `adb`, without an error said.
  for (let i = 0; ; i++) {
    const raw = adb('exec-out', 'screencap');
    const w = raw.length > 8 ? raw.readUInt32LE(0) : 0, h = raw.length > 8 ? raw.readUInt32LE(4) : 0;
    if (w && h && raw.length >= w * h * 4) return { w, h, px: raw.subarray(raw.length - w * h * 4) };
    if (i >= 20) throw new Error(`the screen came as ${raw.length} bytes`);
    lost++; console.log(`LOST ${new Date().toISOString()} a screen of ${raw.length} bytes`);
    await sleep(500);
  }
}
let box;
function cut(shot) {
  if (where === 'web') return shot;
  const rows = [];
  for (let y = box.y0; y <= box.y1; y++) rows.push(shot.px.subarray((y * shot.w + box.x0) * 4, (y * shot.w + box.x1 + 1) * 4));
  return Buffer.concat(rows);
}
// Where the two screens differ, below the status bar.
function differing(a, b) {
  const r = { x0: a.w, y0: a.h, x1: -1, y1: -1 };
  for (let y = 60; y < a.h; y++) for (let x = 0; x < a.w; x++) {
    const i = (y * a.w + x) * 4;
    if (a.px.readUInt32LE(i) !== b.px.readUInt32LE(i)) { r.x0 = Math.min(r.x0, x); r.y0 = Math.min(r.y0, y); r.x1 = Math.max(r.x1, x); r.y1 = Math.max(r.y1, y); }
  }
  return r;
}
async function settled(seconds = 5) {
  let last = await capture(), since = now(), end = now() + 600;
  while (now() < end) {
    await sleep(500);
    const next = await capture();
    if (!same(next, last)) since = now();
    last = next;
    if (now() - since > seconds) return last;
  }
  throw new Error('the screen never stood still');
}
const same = (a, b) => where === 'web' ? a.equals(b) : a.px.subarray(a.w * 60 * 4).equals(b.px.subarray(b.w * 60 * 4));
// The first save: how long until the screen that then stays, for ten seconds, came up.
async function first_save() {
  const original = await capture(), began = now();
  save(true); nudge();
  let shown = original, at = 0;
  while (now() - began < 600) {
    const shot = await capture(), t = now() - began;
    if (!same(shot, shown)) { shown = shot; at = t; }
    if (at && t - at > 10 && !same(shown, original)) return at;
  }
  throw new Error('the first change did not show');
}
async function until(want, limit = 600) {
  const end = now() + limit;
  while (now() < end) if (cut(await capture()).equals(want)) return now();
  throw new Error('never saw the change');
}
// A new text has no picture to wait for: the first that is not the old one.
let shown;
async function other(than, limit = 600) {
  const end = now() + limit;
  while (now() < end) {
    const shot = cut(await capture());
    if (!shot.equals(than)) { shown = shot; return now(); }
  }
  throw new Error('never saw the change');
}

(async () => {
  save(false);
  const began = now();
  start();
  if (where === 'web') {
    const { chromium } = require('playwright');
    browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-webgl', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader'] });
    page = await browser.newPage({ viewport: { width: 400, height: 800 } });
    let url;
    for (let i = 0; i < 1200 && !url; i++) { await sleep(500); url = (output.match(/https?:\/\/(localhost|127\.0\.0\.1|0\.0\.0\.0):\d+[^\s"']*/) || [])[0]; if (fw === 'flutter' && !/being served/.test(output)) url = undefined; }
    if (!url) throw new Error(`no address:\n${output.slice(-2000)}`);
    await page.goto(url.replace('0.0.0.0', 'localhost'), { timeout: 600000 });
    await sleep(20000);
  } else if (fw !== 'compose') {
    // The build comes first: until the app is in front, a still screen is only the launcher.
    const app = fw === 'expo' ? 'host.exp.exponent' : 'com.example.bench';
    const front = () => new RegExp(`(mResumedActivity|topResumedActivity).*${app}`).test(adb('shell', 'dumpsys', 'activity', 'activities').toString());
    for (let i = 0; i < 300 && !front(); i++) {
      // Expo Go is installed and then not always opened: open the address in it, as a person would.
      if (fw === 'expo' && i % 60 === 59) { adb('reverse', 'tcp:8081', 'tcp:8081'); adb('shell', 'am', 'start', '-a', 'android.intent.action.VIEW', '-d', 'exp://127.0.0.1:8081'); console.log('OPENED by hand'); }
      await sleep(1000);
    }
    if (!front()) throw new Error(`the app never came up:\n${output.slice(-2000)}`);
    const ready = { vein: /./, flutter: /Flutter run key commands/, expo: /BENCH drawn/ }[fw];
    for (let i = 0; i < 1200 && !ready.test(output); i++) await sleep(500);
    await sleep(20000);
  }
  await settled(8);
  console.log(`START ${fw} ${where} first=${(now() - began).toFixed(1)}`);
  // Changed, back, and changed again: the first screen of an app may hold something that never comes back.
  const change = async (to) => { save(to); nudge(); await sleep(3000); return settled(8); };
  console.log(`FIRST ${change_} ${fw} ${where} seconds=${(await first_save()).toFixed(2)}`);
  await sleep(5000);
  const restored = await change(false);
  const after = await change(true);
  let wantNew, wantOld;
  if (where === 'web') { wantNew = after; wantOld = restored; if (after.equals(restored)) throw new Error('the change did not show'); }
  else { box = differing(restored, after); if (box.x1 < 0) throw new Error(`the change did not show:\n${output.slice(-2000)}`); console.log(`BOX ${JSON.stringify(box)}`); wantNew = cut(after); wantOld = cut(restored); }
  let t = now(); for (let i = 0; i < 5; i++) await capture();
  console.log(`CAPTURE ${((now() - t) / 5).toFixed(3)}`);
  save(false); nudge(); await until(wantOld); await sleep(5000);
  for (let i = 1, again = 0, text = 100; i <= Number(runs); i++) {
    const load = fs.readFileSync('/proc/loadavg', 'utf8').split(' ')[0], before = lost;
    t = now(); save(change_ === 'logic' ? ++text : true); nudge();
    const came = change_ === 'logic' ? await other(wantOld) : await until(wantNew);
    if (lost > before && again++ < 5) { console.log(`AGAIN ${change_} ${fw} ${where} ${i}`); i--; }
    else console.log(`DEV ${change_} ${fw} ${where} ${i} seconds=${(came - t).toFixed(2)} load=${load}`);
    await sleep(5000);
    // What came first has to be what stayed, or the time was taken of something on the way there.
    if (shown && !cut(await capture()).equals(shown)) console.log(`FLASH ${change_} ${fw} ${where} ${i}`); save(false); nudge(); await until(wantOld); await sleep(5000);
  }
  // Vein says how long each part took.
  if (fw === 'vein') for (const line of output.split('\n')) if (/on screen in|already/.test(line)) console.log(`SAID ${line.replace(/\x1b\[[0-9;]*m/g, '')}`);
})().catch((e) => {
  console.log(`ERROR ${e.message}\n${output.slice(-1500)}`); process.exitCode = 1;
  if (where === 'android') try {
    fs.writeFileSync(`.run/out/dev-${fw}.png`, adb('exec-out', 'screencap', '-p'));
    console.log(adb('shell', 'dumpsys', 'activity', 'activities').toString().split('\n').filter((l) => /ResumedActivity/.test(l)).join('\n'));
    console.log(adb('logcat', '-d', '-t', '2000').toString().split('\n').filter((l) => /expo|exponent|FATAL/i.test(l)).slice(-40).join('\n'));
  } catch {}
}).finally(async () => {
  save(false);
  if (browser) await browser.close();
  if (server) try { process.kill(-server.pid); } catch {}
  process.exit();
});
