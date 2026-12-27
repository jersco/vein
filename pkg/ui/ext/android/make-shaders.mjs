// Writes Android's shaders from the web renderer's, so that a shader is written once:
//   host/shaders.h      for the OpenGL ES painter, which speaks the same language as WebGL 2, with soften.js's passes
//   host/shaders_spv.h  for the Vulkan painter: the same source compiled to SPIR-V, where the compiler defines VULKAN
// Run it after a change to pkg/ui/ext/web/shaders.js, soften.js or turn.js: node pkg/ui/ext/android/make-shaders.mjs
// The second needs glslc, which is in the Android NDK (`vein setup android`), or named by GLSLC.
// --check writes nothing and fails when a header was not made from what is there now; it needs no glslc.
import { execFileSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { existsSync, readdirSync, readFileSync, writeFileSync } from 'node:fs'
import { homedir } from 'node:os'
import { join } from 'node:path'
import * as all from '../web/shaders.js'
import { passes } from '../web/soften.js'

const root = new URL('../../../../', import.meta.url).pathname
const host = new URL('./host/', import.meta.url).pathname
const parts = Object.entries(all).filter(([, s]) => s.vertex)
const made = '// Made by make-shaders.mjs from ../web/shaders.js. Do not edit.\n'

let gles = `${made}#pragma once\nstruct ShaderSource { const char *name, *vertex, *fragment; };\nstatic const ShaderSource SHADERS[] = {\n`
const listed = (all) => all.map(([name, s]) => `{ "${name}", R"glsl(${s.vertex})glsl",\nR"glsl(${s.fragment})glsl" },\n`).join('')
gles += `${listed(parts)}};\n`
// What blurs behind a gradient, in the order gl.cpp names them. Vulkan has none: it draws such a box as its gradient.
gles += `static const ShaderSource SOFTENS[] = {\n${listed(Object.entries(passes))}};\n`

// Vulkan wants to be told where everything is, which ES 3.00 cannot say. So it is said here, by name. The texture units
// of the OpenGL backend are sets here: 0 the clips, 1 what a kind of instance reads besides.
const SAMPLERS = { clips: [0, 0], picture: [1, 0], masks: [1, 0], colors: [1, 1] }
const DECLARED = /(?<=^[ \t]*|;[ \t]*)(flat )?(in|out) (float|int|uint|vec[234]|uvec[234]) ([\w, ]+);/gm

function vulkan(source, stage, places) {
    const names = (list) => list.split(',').map((n) => n.trim())
    return source
        .replace('#version 300 es', '#version 450')
        .replace(/uniform (?:highp )?sampler2D ([\w, ]+);/g, (_, list) => names(list).map((n) => {
            if (!SAMPLERS[n]) throw new Error(`where is sampler ${n}? Say it in make-shaders.mjs`)
            return `layout(set=${SAMPLERS[n][0]}, binding=${SAMPLERS[n][1]}) uniform highp sampler2D ${n};`
        }).join(' '))
        .replace(DECLARED, (_, flat = '', way, type, list) => names(list).map((n) => {
            if (stage === 'vert') places.set(n, places.size)
            const at = stage === 'frag' && way === 'out' ? 0 : places.get(n)
            if (at === undefined) throw new Error(`${n} is read but no vertex shader writes it`)
            return `layout(location=${at}) ${flat}${way} ${type} ${n};`
        }).join(' '))
}

const sources = parts.flatMap(([name, s]) => {
    const places = new Map()
    return [[name, 'vert', vulkan(s.vertex, 'vert', places)], [name, 'frag', vulkan(s.fragment, 'frag', places)]]
})
const digest = createHash('sha256').update(JSON.stringify(sources)).digest('hex')

if (process.argv.includes('--check')) {
    const there = (file) => (existsSync(host + file) ? readFileSync(host + file, 'utf8') : '')
    const stale = [there('shaders.h') !== gles && 'shaders.h', !there('shaders_spv.h').includes(`// source ${digest}\n`) && 'shaders_spv.h'].filter(Boolean)
    if (!stale.length) process.exit(0)
    console.error(`${stale.join(' and ')} not made from the shaders as they are: node pkg/ui/ext/android/make-shaders.mjs`)
    process.exit(1)
}
writeFileSync(host + 'shaders.h', gles)

function glslc() {
    if (process.env.GLSLC) return process.env.GLSLC
    const ndk = readFileSync(root + 'cli/android/build.blood', 'utf8').match(/const NDK: str = "([^"]+)"/)[1]
    const sdks = [process.env.ANDROID_HOME, process.env.ANDROID_SDK_ROOT, root + '.toolchain/android/sdk', join(homedir(), 'Library/Android/sdk'), join(homedir(), 'Android/Sdk')]
    for (const sdk of sdks.filter(Boolean)) {
        const tools = join(sdk, 'ndk', ndk, 'shader-tools')
        if (!existsSync(tools)) continue
        for (const system of readdirSync(tools)) if (existsSync(join(tools, system, 'glslc'))) return join(tools, system, 'glslc')
    }
    console.error('shaders.h is written, shaders_spv.h is not: no glslc. Get the NDK with vein setup android, or name one with GLSLC.')
    process.exit(1)
}

const compiler = glslc()
let spv = `${made}// source ${digest}\n#pragma once\n#include <cstddef>\n#include <cstdint>\n`
for (const [name, stage, source] of sources) {
    const bytes = execFileSync(compiler, [`-fshader-stage=${stage}`, '--target-env=vulkan1.1', '-O', '-o', '-', '-'], { input: source, maxBuffer: 1 << 24 })
    const words = []
    for (let i = 0; i < bytes.length; i += 4) words.push(`0x${bytes.readUInt32LE(i).toString(16)}`)
    spv += `static const uint32_t ${name}_${stage}[] = {\n`
    for (let i = 0; i < words.length; i += 12) spv += `${words.slice(i, i + 12).join(',')},\n`
    spv += '};\n'
}
spv += `struct SpirvSource { const char *name; const uint32_t *vertex; size_t vertexBytes; const uint32_t *fragment; size_t fragmentBytes; };\nstatic const SpirvSource SPIRV[] = {\n`
for (const [name] of parts) spv += `{ "${name}", ${name}_vert, sizeof ${name}_vert, ${name}_frag, sizeof ${name}_frag },\n`
spv += `};\n// Of the source, for what has to know when the shaders changed.\nstatic const char SHADERS_DIGEST[] = "${digest}";\n`
writeFileSync(host + 'shaders_spv.h', spv)
console.log(parts.map(([n]) => n).join(' '))
