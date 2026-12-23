import { Failure } from 'blood'
// There is no App Store in a browser. While you develop, the practice products of app.json stand in for it.
export default (m) => {
    const all = m.config.store ?? [], key = `blood:${m.config.bundle}:practice`
    const owned = () => JSON.parse(localStorage.getItem(key) ?? '[]').filter((id) => all.some((p) => p.id === id))
    const need = () => { if (!all.length) throw new Failure('unavailable', 'The App Store is only on Apple devices.') }
    const money = (n, p) => new Intl.NumberFormat(undefined, { style: 'currency', currency: p.currency ?? 'USD' }).format(n)
    const find = (id) => all.find((p) => p.id === id)
    const tell = (call) => call.reply('owned', (w) => w.list(owned(), (w, id) => w.text(id)))
    m.on('products', (call) => {
        need()
        const found = call.args.list(() => call.args.text()).map(find).filter(Boolean)
        call.reply('products', (w) => w.list(found, (w, p) => {
            const [count, unit] = owned().includes(p.id) || !p.trial ? [0, ''] : p.trial.split(' ')
            w.text(p.id).text(p.name ?? p.id).text(p.about ?? '').text(money(p.price, p)).text(p.period ?? '')
            w.text(p.period === 'year' ? money(Math.floor(p.price / 12 * 100) / 100, p) : '').int(Number(count)).text(unit.replace(/s$/, ''))
        }))
    })
    m.on('buy', (call) => {
        need()
        const p = find(call.args.text())
        if (!p) throw new Failure('missing', 'app.json has no such practice product.')
        const box = document.createElement('dialog'), words = document.createElement('p')
        words.textContent = `Practice purchase: ${p.name ?? p.id}, ${money(p.price, p)}${p.period ? ` a ${p.period}` : ''}. No money moves.`
        box.append(words)
        for (const name of ['Buy', 'Fail', 'Cancel']) { const b = document.createElement('button'); b.textContent = name; b.onclick = () => box.close(name); box.append(b, ' ') }
        box.onclose = () => {
            box.remove()
            if (box.returnValue === 'Buy') { localStorage.setItem(key, JSON.stringify([...new Set([...owned(), p.id])])); call.reply('bought', (w) => w.text(p.id)) }
            else if (box.returnValue === 'Fail') call.fail('failed', 'The practice purchase failed, as you asked.')
            else call.fail('cancelled', 'Cancelled.')
        }
        document.body.append(box); box.showModal()
    })
    m.on('owned', (call) => { need(); tell(call) })
    m.on('restore', (call) => { need(); tell(call) })
}
