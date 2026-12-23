// A small map of square pictures. They come from OpenStreetMap, whose servers are for light use: put your own in app.json,
// "tiles": { "standard": "https://…/{z}/{x}/{y}.png", "satellite": "…", "credit": "© …" }.
const side = 256, world = 40075016.686
const x = (lon) => (lon + 180) / 360, y = (lat) => { const s = Math.sin(Math.max(-85.05, Math.min(85.05, lat)) * Math.PI / 180); return 0.5 - Math.log((1 + s) / (1 - s)) / (4 * Math.PI) }
const lon = (x) => x * 360 - 180, lat = (y) => Math.atan(Math.sinh(Math.PI * (1 - 2 * y))) * 180 / Math.PI
export default (m) => {
    const tiles = { standard: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', credit: '© OpenStreetMap', ...m.config.tiles }
    m.view('map', ({ say }) => {
        const e = document.createElement('div'), ground = document.createElement('div'), marks = document.createElement('div'), credit = document.createElement('div')
        e.style.cssText = 'position:relative;width:100%;height:100%;overflow:hidden;background:#dfe5e0;touch-action:none;cursor:grab;user-select:none;-webkit-user-select:none;'
        ground.style.cssText = marks.style.cssText = 'position:absolute;left:50%;top:50%;width:0;height:0;'
        credit.style.cssText = 'position:absolute;right:0;bottom:0;padding:2px 6px;font:11px system-ui;color:#333;background:#fffb;'
        credit.textContent = tiles.credit
        e.dataset.scrolls = ''
        e.append(ground, marks, credit)
        let cx = 0.5, cy = 0.5, zoom = 2, asked = '', pins = [], me = null, watch = 0, moves = true, source = tiles.standard, shown = new Map(), telling = 0, asking = null
        const meters = () => e.clientHeight / (side * 2 ** zoom) * world * Math.cos(lat(cy) * Math.PI / 180)
        const draw = () => {
            const w = e.clientWidth, h = e.clientHeight
            if (!w || !h) return
            if (asking !== null) { zoom = Math.max(1, Math.min(19, Math.log2(h * world * Math.cos(lat(cy) * Math.PI / 180) / (asking * side)))); asking = null }
            cy = Math.max(0, Math.min(1, cy)); cx = (cx % 1 + 1) % 1
            const z = Math.max(0, Math.min(19, Math.round(zoom))), n = 2 ** z, s = side * 2 ** (zoom - z), next = new Map()
            for (let i = Math.floor(cx * n - w / 2 / s); i <= cx * n + w / 2 / s; i++) for (let j = Math.max(0, Math.floor(cy * n - h / 2 / s)); j <= Math.min(n - 1, cy * n + h / 2 / s); j++) {
                const key = `${source} ${z}/${i}/${j}`
                let t = shown.get(key)
                if (!t) {
                    t = Object.assign(new Image(), { draggable: false, alt: '', decoding: 'async', referrerPolicy: 'strict-origin-when-cross-origin', src: source.replace('{z}', z).replace('{x}', (i % n + n) % n).replace('{y}', j) })
                    t.style.cssText = 'position:absolute;left:0;top:0;transform-origin:0 0;width:256px;height:256px;'
                    ground.append(t)
                }
                t.style.transform = `translate(${(i - cx * n) * s}px,${(j - cy * n) * s}px) scale(${s / side + 0.002})`
                next.set(key, t)
            }
            for (const [k, t] of shown) if (!next.has(k)) t.remove()
            shown = next
            for (const p of [...pins, ...(me ? [me] : [])]) p.element.style.transform = `translate(${(x(p.lon) - cx - Math.round(x(p.lon) - cx)) * side * 2 ** zoom}px,${(y(p.lat) - cy) * side * 2 ** zoom}px)`
        }
        const told = () => { clearTimeout(telling); telling = setTimeout(() => { const at = [lat(cy), lon(cx), meters()]; asked = at.join(); say('moved', (w) => at.forEach((v) => w.num(v))) }, 250) }
        const place = (ev) => { const b = e.getBoundingClientRect(); return [ev.clientX - b.left - b.width / 2, ev.clientY - b.top - b.height / 2] }
        const grow = (by, [px, py]) => { const old = side * 2 ** zoom; zoom = Math.max(1, Math.min(19, zoom + by)); const now = side * 2 ** zoom; cx += px / old - px / now; cy += py / old - py / now; draw(); told() }
        const fingers = new Map()
        let hold = 0
        e.addEventListener('pointerdown', (ev) => {
            if (!moves || ev.target.closest('button')) return
            e.setPointerCapture(ev.pointerId)
            fingers.set(ev.pointerId, place(ev))
            clearTimeout(hold)
            if (fingers.size === 1) { const [px, py] = place(ev); hold = setTimeout(() => { fingers.clear(); const s = side * 2 ** zoom; say('held', (w) => w.num(lat(cy + py / s)).num(lon(cx + px / s))) }, 500) }
        })
        e.addEventListener('pointermove', (ev) => {
            const old = fingers.get(ev.pointerId), now = place(ev)
            if (!old || (hold && Math.hypot(now[0] - old[0], now[1] - old[1]) < 4)) return
            clearTimeout(hold)
            hold = 0
            const s = side * 2 ** zoom * fingers.size
            cx -= (now[0] - old[0]) / s; cy -= (now[1] - old[1]) / s
            const other = [...fingers].find(([id]) => id !== ev.pointerId)?.[1]
            fingers.set(ev.pointerId, now)
            if (other) grow(Math.log2(Math.max(1, Math.hypot(now[0] - other[0], now[1] - other[1])) / Math.max(1, Math.hypot(old[0] - other[0], old[1] - other[1]))), [(now[0] + other[0]) / 2, (now[1] + other[1]) / 2])
            else { draw(); told() }
        })
        for (const n of ['pointerup', 'pointercancel']) e.addEventListener(n, (ev) => { clearTimeout(hold); hold = 0; fingers.delete(ev.pointerId) })
        e.addEventListener('wheel', (ev) => { if (moves) { ev.preventDefault(); grow(-ev.deltaY * (ev.deltaMode ? 0.05 : ev.ctrlKey ? 0.02 : 0.004), place(ev)) } }, { passive: false })
        e.addEventListener('dblclick', (ev) => { if (moves) grow(1, place(ev)) })
        const size = new ResizeObserver(draw)
        size.observe(e)
        const mark = (p, i) => {
            const b = document.createElement('button')
            b.style.cssText = 'position:absolute;left:0;top:0;width:0;height:0;border:0;padding:0;background:none;'
            b.innerHTML = '<svg width="30" height="38" viewBox="0 0 30 38" style="position:absolute;left:-15px;top:-37px;filter:drop-shadow(0 2px 3px #0005)"><path d="M15 37C13 30 2 25 2 14a13 13 0 0 1 26 0c0 11-11 16-13 23z" fill="#ff3b30"/><circle cx="15" cy="14" r="5" fill="#fff"/></svg><span style="position:absolute;top:3px;transform:translateX(-50%);white-space:nowrap;font:600 12px system-ui;color:#222;text-shadow:0 0 3px #fff,0 0 3px #fff"></span>'
            b.lastChild.textContent = p.title
            b.setAttribute('aria-label', p.title || `Pin ${i + 1}`)
            b.onclick = () => say('tapped', (w) => w.int(i))
            marks.append(b)
            return { ...p, element: b }
        }
        return {
            element: e,
            update(r) {
                const a = [r.num(), r.num(), r.num()], style = r.int(), here = r.flag()
                moves = r.flag()
                source = style && tiles.satellite ? tiles.satellite : tiles.standard
                const next = r.list(() => ({ lat: r.num(), lon: r.num(), title: r.text(), symbol: r.text() }))
                if (JSON.stringify(next) !== marks.pins) { marks.pins = JSON.stringify(next); pins.forEach((p) => p.element.remove()); pins = next.map(mark) }
                if (here && !watch && navigator.geolocation) watch = navigator.geolocation.watchPosition(({ coords: c }) => {
                    if (!me) { const dot = document.createElement('div'); dot.style.cssText = 'position:absolute;left:-9px;top:-9px;width:12px;height:12px;border:3px solid #fff;border-radius:50%;background:#007aff;box-shadow:0 1px 4px #0006;'; marks.append(dot); me = { element: dot } }
                    Object.assign(me, { lat: c.latitude, lon: c.longitude })
                    draw()
                }, () => {})
                // The app may answer a move with the place it was just told.
                if (a.join() !== asked) { asked = a.join(); cy = y(a[0]); cx = x(a[1]); asking = Math.max(20, a[2]) }
                draw()
            },
            gone() { size.disconnect(); clearTimeout(telling); if (watch) navigator.geolocation.clearWatch(watch) },
        }
    })
}
