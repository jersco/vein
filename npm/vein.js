#!/usr/bin/env node
// `vein` from npm. The package for this computer holds the same file that install.sh downloads. The first start unpacks it
// into ~/.vein, beside other versions, and each start runs it from there. Nothing runs while npm installs.
'use strict'
const { spawn, spawnSync } = require('node:child_process')
const fs = require('node:fs')
const os = require('node:os')
const path = require('node:path')

const { name, version } = require('./package.json')
const systems = { 'darwin arm64': 'macos-arm64', 'linux x64': 'linux-x86_64', 'linux arm64': 'linux-arm64' }

function stop(words) {
    console.error(`vein: ${words}`)
    process.exit(1)
}

function unpacked() {
    const place = process.env.VEIN_INSTALL || path.join(os.homedir(), '.vein')
    const at = path.join(place, 'versions', version)
    if (fs.existsSync(path.join(at, 'vein'))) return at
    const system = systems[`${process.platform} ${process.arch}`]
    if (!system) stop(`there is a vein for a Mac with an Apple chip and for Linux. This is ${process.platform} ${process.arch}.`)
    let file
    try { file = path.join(path.dirname(require.resolve(`${name}-${system}/package.json`)), 'vein.tar.gz') } catch {
        stop(`npm left out ${name}-${system}. Install again without --omit=optional: npm install -g ${name}`)
    }
    fs.mkdirSync(path.join(place, 'versions'), { recursive: true })
    fs.mkdirSync(path.join(place, 'toolchain'), { recursive: true })
    const next = path.join(place, 'versions', `.new.${process.pid}`)
    fs.rmSync(next, { recursive: true, force: true })
    fs.mkdirSync(next)
    const tar = spawnSync('tar', ['xzf', file, '-C', next, '--strip-components', '1'], { stdio: ['ignore', 'ignore', 'inherit'] })
    if (tar.status !== 0) { fs.rmSync(next, { recursive: true, force: true }); stop(`${file} cannot be unpacked.`) }
    // Compilers and Google's tools are large, so all versions share them.
    fs.symlinkSync('../../toolchain', path.join(next, '.toolchain'))
    try { fs.renameSync(next, at) } catch (e) {
        // Another start was faster.
        fs.rmSync(next, { recursive: true, force: true })
        if (!fs.existsSync(path.join(at, 'vein'))) stop(e.message)
    }
    return at
}

const child = spawn(path.join(unpacked(), 'vein'), process.argv.slice(2), { stdio: 'inherit', env: { ...process.env, VEIN_BY: name } })
// Ctrl-C reaches vein by itself, and vein ends in its own time.
process.on('SIGINT', () => {})
for (const signal of ['SIGTERM', 'SIGHUP']) process.on(signal, () => child.kill(signal))
child.on('error', (e) => stop(e.message))
child.on('exit', (code, signal) => {
    if (!signal) process.exit(code)
    process.removeAllListeners(signal)
    process.kill(process.pid, signal)
})
