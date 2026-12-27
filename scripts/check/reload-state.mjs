// Hot reload hands the running app's state to new code by the names and sizes pkg/ui/ext/ios/BloodState.c lists. A Blood
// release that adds, drops or grows a runtime global breaks that, at link time on a good day. This compares the list
// with a library built by the pinned compiler: this computer's, and on a Mac also Linux arm64's, which is Android's and
// whose symbols carry exact sizes.
//
//   node scripts/check/reload-state.mjs [path/to/blood]
import { execFileSync } from 'node:child_process'
import { chmodSync, mkdtempSync, readFileSync, rmSync, writeFileSync, mkdirSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join, resolve } from 'node:path'

const root = join(import.meta.dirname, '../..')
const pin = readFileSync(join(root, 'vein'), 'utf8').match(/^version=(.*)$/m)[1]
const blood = resolve(process.argv[2] ?? join(root, '.toolchain', `blood-${pin}`, 'blood'))
const state = readFileSync(join(root, 'pkg/ui/ext/ios/BloodState.c'), 'utf8').replace(/\\\n/g, ' ')

// What the file lists on Apple's systems or elsewhere: `handed` is swapped, `left` is known and stays behind.
function listed(apple) {
  const handed = new Map(), left = new Map()
  let skip = false
  for (const line of state.split('\n')) {
    if (line.startsWith('#ifdef __APPLE__')) skip = !apple
    else if (line === '#else') skip = apple
    else if (line === '#endif') skip = false
    else if (!skip && line.startsWith('#define '))
      for (const [, name, size] of line.matchAll(/\b[XY]\((\w+), (\d+)\)/g))
        (line.startsWith('#define LEFT') ? left : handed).set(name, Number(size))
  }
  return { handed, left }
}

// The runtime's writable globals in a library, by name, with their sizes where the format has them (ELF).
function built(dir, target) {
  const out = join(dir, `${target ?? 'host'}.a`)
  execFileSync(blood, ['build', 'main', '--emit', 'staticlib', '--dev', ...(target ? ['--target', target] : []), '-o', out],
    { cwd: join(dir, 'm'), env: { ...process.env, BLOOD_LLVM_BIN: join(dir, 'bin') }, stdio: ['ignore', 'ignore', 'inherit'] })
  const mach = !target && process.platform === 'darwin'
  const lines = execFileSync('nm', mach ? ['-m', out] : ['--defined-only', '--print-size', out], { encoding: 'utf8', maxBuffer: 1 << 26 })
  const found = new Map()
  for (const line of lines.split('\n')) {
    const m = mach ? line.match(/\((?:__DATA),__(?:data|bss|common|thread_vars)\).* l?_*__blood_(\w+)$/)
      : line.match(/^[0-9a-f]+ ([0-9a-f]+) [bBdDC] _*__blood_(\w+)$/)
    if (m) found.set(mach ? m[1] : m[2], mach ? null : parseInt(m[1], 16))
  }
  return found
}

const dir = mkdtempSync(join(tmpdir(), 'reload-state-'))
let wrong = 0
const say = words => { wrong++; console.log(words) }
try {
  mkdirSync(join(dir, 'm'))
  writeFileSync(join(dir, 'm/package.blood'), 'Package {\n    name: "m"\n    ffi: Ffi { symbols: ["m_start"] }\n}\n')
  // A library has to hand something out, or the compiler builds none.
  writeFileSync(join(dir, 'm/m.blood'), '@export("m_start") pub fn start() -> u64 { let v: Vec<u64> = [1u64]; v.len() }\nfn main() {\n}\n')
  // Blood archives with llvm-ar, which Xcode does not have; the system's ar does, once the list is read for it.
  mkdirSync(join(dir, 'bin'))
  writeFileSync(join(dir, 'bin/llvm-ar'), '#!/bin/sh\nshift 2; out=$1; list=${2#@}\nxargs ar -rcS "$out" < "$list"\n')
  chmodSync(join(dir, 'bin/llvm-ar'), 0o755)

  const apple = process.platform === 'darwin'
  const libs = apple ? [['this Mac', true, built(dir)], ['Linux arm64', false, built(dir, 'linux-arm64')]]
    : [['this computer', false, built(dir)]]
  for (const [on, isApple, found] of libs) {
    const { handed, left } = listed(isApple)
    for (const [name, size] of found) {
      const want = handed.get(name) ?? left.get(name)
      if (want === undefined) say(`new on ${on}: __blood_${name}${size === null ? '' : `, ${size} bytes`}`)
      else if (size !== null && size !== want) say(`another size on ${on}: __blood_${name} is ${size} bytes, listed as ${want}`)
    }
    for (const name of handed.keys()) if (!found.has(name)) say(`gone on ${on}: __blood_${name}`)
  }
  for (const name of listed(apple).left.keys())
    if (!libs.some(([, , found]) => found.has(name))) say(`gone everywhere: __blood_${name}, listed as left behind`)
} finally {
  rmSync(dir, { recursive: true, force: true })
}
if (wrong) { console.log(`pkg/ui/ext/ios/BloodState.c does not match Blood's runtime in ${wrong} places.`); process.exit(1) }
console.log('pkg/ui/ext/ios/BloodState.c matches the runtime.')
