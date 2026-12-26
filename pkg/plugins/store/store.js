import { Failure } from 'blood'

// There is no App Store in a browser. While you develop, the practice products of app.json stand in for it.
const all = (config) => {
    const found = config.store ?? []
    if (!found.length) throw new Failure('unavailable', 'The App Store is only on Apple devices.')
    return found
}
const key = (config) => `blood:${config.bundle}:practice`
const owned = (config) => JSON.parse(localStorage.getItem(key(config)) ?? '[]').filter((id) => all(config).some((p) => p.id === id && !p.consumable))
// What the app has said is used up, and the payments for it that are not finished.
const kept = (config, what) => JSON.parse(localStorage.getItem(`${key(config)}:${what}`) ?? '[]')
const keep = (config, what, list) => localStorage.setItem(`${key(config)}:${what}`, JSON.stringify(list))
const owed = (config) => kept(config, 'owed').filter((o) => all(config).some((p) => p.id === o.product && p.consumable))
const paid = (o) => ({ paid: { product: o.product, payment: o.payment, proof: o.payment, count: 1 } })
/** Why `buy` must not ask, so that a list that was forgotten costs nobody anything. */
const refusal = (p, listed) => p.consumable && !listed.includes(p.id) ? `"${p.id}" is used up: name it with \`store.consumables\` before buying it.`
    : !p.consumable && listed.includes(p.id) ? `"${p.id}" is kept, not used up: take it out of \`store.consumables\`.` : ''
const money = (n, p) => new Intl.NumberFormat(undefined, { style: 'currency', currency: p.currency ?? 'USD' }).format(n)

export default {
    products({ ids }) {
        const had = owned(this.config)
        const found = ids.map((id) => all(this.config).find((p) => p.id === id)).filter(Boolean)
        return {
            products: found.map((p) => {
                const [count, unit] = had.includes(p.id) || !p.trial ? [0, ''] : p.trial.split(' ')
                return {
                    id: p.id, name: p.name ?? p.id, about: p.about ?? '', price: money(p.price, p), period: p.period ?? '',
                    monthly: p.period === 'year' ? money(Math.floor(p.price / 12 * 100) / 100, p) : '',
                    trial: Number(count) > 0 ? { count: Number(count), unit: unit.replace(/s$/, '') } : null,
                }
            }),
        }
    },
    buy({ id }) {
        const config = this.config, p = all(config).find((p) => p.id === id)
        if (!p) throw new Failure('missing', 'app.json has no such practice product.')
        const why = refusal(p, kept(config, 'consumables'))
        if (why) throw new Failure('failed', why)
        // As at a shop: a payment that was never finished is what there is to have.
        const unfinished = owed(config).find((o) => o.product === p.id)
        if (unfinished) return paid(unfinished)
        const box = document.createElement('dialog'), words = document.createElement('p')
        words.textContent = `Practice purchase: ${p.name ?? p.id}, ${money(p.price, p)}${p.period ? ` a ${p.period}` : ''}. No money moves.`
        box.append(words)
        for (const name of ['Buy', 'Fail', 'Cancel']) { const b = document.createElement('button'); b.textContent = name; b.onclick = () => box.close(name); box.append(b, ' ') }
        return new Promise((done, fail) => {
            box.onclose = () => {
                box.remove()
                if (box.returnValue === 'Buy' && p.consumable) {
                    const made = { product: p.id, payment: `practice-${crypto.randomUUID()}` }
                    keep(config, 'owed', [...owed(config), made])
                    done(paid(made))
                } else if (box.returnValue === 'Buy') { localStorage.setItem(key(config), JSON.stringify([...new Set([...owned(config), p.id])])); done({ bought: p.id }) }
                else if (box.returnValue === 'Fail') fail(new Failure('failed', 'The practice purchase failed, as you asked.'))
                else fail(new Failure('cancelled', 'Cancelled.'))
            }
            document.body.append(box)
            box.showModal()
        })
    },
    consumables({ ids }) {
        const config = this.config, mine = { owned: owned(config) }
        keep(config, 'consumables', ids)
        for (const o of owed(config)) if (ids.includes(o.product)) this.emit(paid(o))
        return mine
    },
    finish({ payment }) {
        keep(this.config, 'owed', owed(this.config).filter((o) => o.payment !== payment))
        return { finished: payment }
    },
    owned() { return { owned: owned(this.config) } },
    restore() { return { owned: owned(this.config) } },
}
