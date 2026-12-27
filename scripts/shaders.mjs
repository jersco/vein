// Turns the .wgsl files of a folder into shaders.gen.blood beside them, for `View.door`: each file's shader as a
// function `NAME_shader() -> ui.Shader` with its Metal and GLSL ES 3.00 in it. Only whoever changes a shader needs this;
// the written file is committed.
//   node scripts/shaders.mjs FOLDER [--namespace NAME]
// The translator is bnaga (the shader compiler of bgpu, MIT): set BNAGA to it, or have it on the PATH.
import { execFileSync } from 'node:child_process'
import { mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

const fail = (said) => { console.error(said); process.exit(1) }
const [folder, ...rest] = process.argv.slice(2)
if (!folder) fail('node scripts/shaders.mjs FOLDER [--namespace NAME]')
const bnaga = process.env.BNAGA ?? 'bnaga'
const prelude = readFileSync(join(dirname(fileURLToPath(import.meta.url)), '..', 'pkg', 'ui', 'door.wgsl'), 'utf8')
const here = resolve(folder)
const space = rest[0] === '--namespace' ? rest[1]
    : readdirSync(here).filter((f) => f.endsWith('.blood') && f !== 'shaders.gen.blood').map((f) => readFileSync(join(here, f), 'utf8').match(/^namespace ([\w.]+)/m)?.[1]).find(Boolean)
if (!space) fail(`No .blood file in ${folder} says its namespace: give --namespace NAME.`)

// How many bytes one number of a kind takes, and what a shader's type is when no comment says another.
const sizes = { float32: 4, uint32: 4, sint32: 4, uint16: 2, sint16: 2, uint8: 1, sint8: 1, unorm8: 1, snorm8: 1, unorm16: 2, float16: 2 }
const spoken = { u16: 'uint16', i16: 'sint16', u8: 'uint8', i8: 'sint8', unorm8: 'unorm8', snorm8: 'snorm8', unorm16: 'unorm16', f16: 'float16' }
const plain = { f32: 'float32', u32: 'uint32', i32: 'sint32' }

/** The fields `vs` takes, packed one after another: the record's and, of the argument named `shape`, the shape's. */
function layout(name, source) {
    const takes = source.match(/fn vs\s*\(([\s\S]*?)\)\s*->/)?.[1]
    if (takes === undefined) fail(`${name}: no \`fn vs(...) -> ...\`.`)
    const found = { record: { fields: [], size: 0 }, shape: { fields: [], size: 0 } }
    for (const [, argument, type] of takes.matchAll(/(?:^|,)\s*(\w+)\s*:\s*([A-Z]\w*)/g)) {
        const body = source.match(new RegExp(`struct ${type}\\s*\\{((?://.*|[^}])*)\\}`))?.[1]
        if (body === undefined) fail(`${name}: no struct ${type}.`)
        const into = argument === 'shape' ? found.shape : found.record
        // A comment names the type of the field before it on its line, not of the one below.
        for (const field of body.matchAll(/@location\((\d+)\)\s*(?:@interpolate\([^)]*\)\s*)?\w+\s*:\s*(?:vec([234])<(f32|u32|i32)>|(f32|u32|i32))[ \t]*,?[ \t]*(?:\/\/[ \t]*(\w+))?/g)) {
            const [, location, count, of, alone, note] = field
            const kind = spoken[note] ?? plain[of ?? alone], n = +(count ?? 1), one = sizes[kind]
            into.size = Math.ceil(into.size / one) * one
            into.fields.push([+location, `${kind}x${n}`, into.size])
            into.size += one * n
        }
    }
    for (const part of [found.record, found.shape]) part.size = Math.ceil(part.size / 4) * 4
    return found
}

/** What `source` declares at each binding, by name. */
function bindings(source) {
    return new Map([...source.matchAll(/@group\(0\)\s*@binding\((\d+)\)\s*var(?:<uniform>)?\s+(\w+)/g)].map(([, at, name]) => [name, +at]))
}

// Metal numbers buffers, pictures and samplers apart: the records and the shape are buffers 0 and 1, the door's values 2,
// the package's 3.
function metal(source, at) {
    return source.replace(/^(.*?)(\w+) \[\[user\(fake0\)\]\]/gm, (line, before, name) => {
        const binding = at.get(name)
        if (binding === undefined) return line
        const slot = binding === 0 ? 'buffer(2)' : binding === 3 ? 'buffer(3)' : binding < 3 ? `sampler(${binding - 1})` : `texture(${binding - 4})`
        return `${before}${name} [[${slot}]]`
    })
}

// The painters ask for the blocks and the pictures by these names.
function glsl(source) {
    return source
        .replace(/uniform \w+_block_\d+(Vertex|Fragment) \{ (\w+) _group_0_binding_(\d+)_(vs|fs); \};/g,
            (_, _stage, type, binding, stage) => `uniform ${binding === '0' ? 'door' : 'numbers'}_${stage} { ${type} _group_0_binding_${binding}_${stage}; };`)
        .replace(/_group_0_binding_(\d+)_(vs|fs)/g, (whole, binding, stage) => (+binding >= 4 ? `picture${binding - 4}_${stage}` : whole))
}

// OpenGL's clip space has a depth from -1 to 1, WGSL's and Metal's from 0 to 1. Without this the web and Android would
// keep what lies before 0, which Metal cuts away, and use half of a door's depth buffer.
function depth(vertex) {
    const main = /^void main\(\)/m
    if (!main.test(vertex)) fail('A vertex shader without `void main()`: the translator writes another kind of GLSL now.')
    return `${vertex.replace(main, 'void wgsl_main()')}\nvoid main() { wgsl_main(); gl_Position.z = 2.0 * gl_Position.z - gl_Position.w; }\n`
}

const quoted = (s) => `"${s.replace(/\\/g, '\\\\').replace(/"/g, '\\"').replace(/\$/g, '\\$').replace(/\n/g, '\\n')}"`
const hash = (s) => [...Buffer.from(s)].reduce((h, byte) => BigInt.asUintN(64, (h ^ BigInt(byte)) * 0x100000001b3n), 0xcbf29ce484222325n)
// Comments and blank lines weigh in every app that ships them.
const tight = (s) => s.split('\n').filter((line) => line.trim() && !line.trim().startsWith('//')).join('\n')

const temp = mkdtempSync(join(tmpdir(), 'shaders-'))
const made = []
try {
    for (const file of readdirSync(here).filter((f) => f.endsWith('.wgsl') && f !== 'door.wgsl').sort()) {
        const name = file.slice(0, -5), own = readFileSync(join(here, file), 'utf8'), source = prelude + own, all = join(temp, `${name}.wgsl`)
        writeFileSync(all, source)
        const translate = (to, ...options) => {
            try { execFileSync(bnaga, ['--keep-coordinate-space', ...options, all, join(temp, to)], { stdio: ['ignore', 'pipe', 'pipe'] }) }
            catch (e) { fail(e.code === 'ENOENT' ? 'bnaga is not there: set BNAGA to it.' : `${file}: ${e.stderr}${e.stdout}`) }
            return readFileSync(join(temp, to), 'utf8')
        }
        // What `vs` takes is looked for in the file alone: the prelude speaks of `vs` too.
        const at = bindings(source), { record, shape } = layout(file, own)
        const parts = [
            [`record ${record.size}`, `shape ${shape.size}`, ...record.fields.map((f) => `field ${f.join(' ')}`), ...shape.fields.map((f) => `shape_field ${f.join(' ')}`)].join('\n'),
            `--- vertex\n${tight(depth(glsl(translate(`${name}.vert`, '--profile', 'es300', '--entry-point', 'vs'))))}`,
            `--- fragment\n${tight(glsl(translate(`${name}.frag`, '--profile', 'es300', '--entry-point', 'fs')))}`,
            `--- metal\n${tight(metal(translate(`${name}.metal`), at))}`,
        ]
        const code = `${parts.join('\n')}\n`
        made.push(`pub fn ${name}_shader() -> ui.Shader {\n    ui.Shader { id: 0x${hash(code).toString(16)}u64, record: ${record.size}u32, shape: ${shape.size}u32, code: ${quoted(code)} }\n}\n`)
    }
} finally {
    rmSync(temp, { recursive: true, force: true })
}
if (!made.length) fail(`No .wgsl file in ${folder}.`)
writeFileSync(join(here, 'shaders.gen.blood'), `// Written by Vein's scripts/shaders.mjs from the .wgsl files beside it. Do not edit.\nnamespace ${space}\n\n${made.join('\n')}`)
console.log(`${join(folder, 'shaders.gen.blood')}: ${made.length} shader${made.length > 1 ? 's' : ''}`)
