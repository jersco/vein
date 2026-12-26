// Makes the npm packages from what scripts/release/package.sh packed: one for each system with the packed file in it, and `vein`
// itself, which has npm take the one that fits. Usage: node scripts/release/package-npm.mjs FOLDER OUT
import fs from 'node:fs'
import path from 'node:path'

const [from, out] = process.argv.slice(2)
const here = path.join(import.meta.dirname, '../..')
const version = /^pub const VERSION: str = "(.*)"/m.exec(fs.readFileSync(path.join(here, 'cli/project.blood'), 'utf8'))[1]
const name = process.env.VEIN_NPM_NAME || '@jersco/vein'
const systems = { 'macos-arm64': ['darwin', 'arm64'], 'linux-x86_64': ['linux', 'x64'], 'linux-arm64': ['linux', 'arm64'] }
const about = { version, license: 'MIT', repository: { type: 'git', url: 'git+https://github.com/jersco/vein.git' }, homepage: 'https://github.com/jersco/vein', publishConfig: { access: 'public' } }

const make = (folder, json, files) => {
    const to = path.join(out, folder)
    fs.mkdirSync(to, { recursive: true })
    fs.writeFileSync(path.join(to, 'package.json'), `${JSON.stringify(json, null, 2)}\n`)
    for (const [file, content] of Object.entries(files)) fs.writeFileSync(path.join(to, file), content)
    fs.copyFileSync(path.join(here, 'LICENSE'), path.join(to, 'LICENSE'))
}

const parts = {}
for (const [system, [os, cpu]] of Object.entries(systems)) {
    const packed = path.join(from, `vein-${system}.tar.gz`)
    if (!fs.existsSync(packed)) { console.log(`no ${packed}`); continue }
    parts[`${name}-${system}`] = version
    make(system, { name: `${name}-${system}`, description: `Vein for ${system}. Install ${name} instead.`, ...about, os: [os], cpu: [cpu], files: ['vein.tar.gz'] }, {
        'vein.tar.gz': fs.readFileSync(packed), 'README.md': `The part of [${name}](https://www.npmjs.com/package/${name}) for ${system}.\n`,
    })
}
make('vein', {
    name, description: 'Makes apps in Blood for iPhone, iPad, Android, Mac and the web', ...about, keywords: ['blood', 'mobile', 'ios', 'android', 'ui', 'framework', 'cli'],
    bin: { vein: 'vein.js' }, files: ['vein.js'], engines: { node: '>=18' }, optionalDependencies: parts,
}, { 'vein.js': fs.readFileSync(path.join(here, 'npm/vein.js')), 'README.md': fs.readFileSync(path.join(here, 'npm/README.md'), 'utf8').replace('NAME', name) })
console.log(`${name} ${version}: ${Object.keys(parts).length} systems`)
