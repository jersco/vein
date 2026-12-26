// Draws proof/assets/four.png, 64 pixels square: four squares of a colour each, with an alpha of 255, 128, 8 and 1.
//   node scripts/test/door/picture.mjs
import { writeFileSync } from 'node:fs'
import { crc32, deflateSync } from 'node:zlib'
const side = 64, colors = [[200, 100, 50, 255], [40, 160, 90, 128], [70, 90, 210, 8], [220, 200, 60, 1]]
const rows = Buffer.alloc((side * 4 + 1) * side)
for (let y = 0; y < side; y++) for (let x = 0; x < side; x++) rows.set(colors[(x >= side / 2) + 2 * (y >= side / 2)], y * (side * 4 + 1) + 1 + x * 4)
const chunk = (name, data) => {
    const body = Buffer.concat([Buffer.from(name), data]), all = Buffer.alloc(body.length + 8)
    all.writeUInt32BE(data.length, 0)
    body.copy(all, 4)
    all.writeUInt32BE(crc32(body), body.length + 4)
    return all
}
const head = Buffer.alloc(13)
head.writeUInt32BE(side, 0)
head.writeUInt32BE(side, 4)
head.set([8, 6], 8)
writeFileSync(new URL('proof/assets/four.png', import.meta.url), Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', head), chunk('IDAT', deflateSync(rows)), chunk('IEND', Buffer.alloc(0))]))
