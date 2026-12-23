// Writes shaders.h from the web renderer's shaders: OpenGL ES 3 and WebGL 2 speak the same language.
// Run it after a change there: node pkg/ui/android/make-shaders.mjs
import { writeFileSync } from 'fs'
import * as all from '../web/shaders.js'
const parts = Object.entries(all).filter(([, s]) => s.vertex)
let out = '// Made by make-shaders.mjs from ../web/shaders.js. Do not edit.\n#pragma once\n'
out += `constexpr int PIECES = ${all.PIECES};\nstruct ShaderSource { const char *name, *vertex, *fragment; };\nstatic const ShaderSource SHADERS[] = {\n`
for (const [name, s] of parts) out += `{ "${name}", R"glsl(${s.vertex})glsl",\nR"glsl(${s.fragment})glsl" },\n`
writeFileSync(new URL('./host/shaders.h', import.meta.url), out + '};\n')
console.log(parts.map(([n]) => n).join(' '))
