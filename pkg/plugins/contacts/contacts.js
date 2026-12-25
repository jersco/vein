import { Failure } from 'blood'

export default {
    here: () => ({ here: 'noneHere' }),
    // A browser gives a page no leave to read them all, only the ones the person picks.
    access: () => ({ access: 'forbidden' }),
    ask: () => ({ access: 'forbidden' }),
    async pick() {
        if (!navigator.contacts) throw new Failure('unavailable', 'This browser does not show contacts.')
        const [c] = await navigator.contacts.select(['name', 'tel', 'email'])
        if (!c) throw new Failure('cancelled', 'Nothing was picked.')
        return { picked: { name: c.name?.[0] ?? '', phones: c.tel ?? [], emails: c.email ?? [] } }
    },
    all() { throw new Failure('unavailable', 'A browser lets a page have only the contacts the person picks.') },
}
