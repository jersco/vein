// Android phones only: other browsers have no way to make a device tap, and ignore it.
export default (m) => {
    const buzz = (p) => { navigator.vibrate?.(p) }
    m.on('tap', (call) => buzz([8, 14, 22, 6, 12][call.args.int()] ?? 14))
    m.on('tick', () => buzz(4))
    m.on('outcome', (call) => buzz([[10, 60, 16], [16, 90, 10], [12, 50, 12, 50, 20]][call.args.int()] ?? 14))
}
