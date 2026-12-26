import { Failure } from 'blood'

export default {
    async about() {
        const more = await navigator.userAgentData?.getHighEntropyValues?.(['model']).catch(() => null), agent = navigator.userAgent
        const browser = agent.match(/(Edg|OPR|Firefox|Chrome|Version)\/([\d.]+)/)
        const name = { Edg: 'Edge', OPR: 'Opera', Version: 'Safari' }[browser?.[1]] ?? browser?.[1] ?? 'Browser'
        const system = navigator.userAgentData?.platform || (/iPhone|iPad/.test(agent) ? 'iOS' : /Android/.test(agent) ? 'Android' : /Mac/.test(agent) ? 'macOS' : /Win/.test(agent) ? 'Windows' : 'Linux')
        const tablet = matchMedia('(pointer: coarse)').matches && Math.min(screen.width, screen.height) >= 600
        return { about: {
            maker: '', modelId: more?.model ?? '', system: `${name} ${parseInt(browser?.[2]) || ''} on ${system}`, tablet, simulator: false,
            memory: (navigator.deviceMemory ?? 0) * 2 ** 30, cores: navigator.hardwareConcurrency ?? 0,
        } }
    },

    networkAddress() { throw new Failure('unavailable', 'A browser does not tell a page its address.') },

    async battery(_, answers) {
        const b = await navigator.getBattery?.()
        const send = () => answers.send({ battery: { level: b ? b.level : -1, charging: !!b?.charging, lowPower: false } }), names = ['levelchange', 'chargingchange']
        answers.onStop(() => names.forEach((n) => b?.removeEventListener(n, send)))
        names.forEach((n) => b?.addEventListener(n, send))
        send()
    },

    network(_, answers) {
        const link = navigator.connection
        const send = () => { const online = navigator.onLine; answers.send({ network: { online, kind: !online ? 'none' : { wifi: 'wifi', cellular: 'cellular', ethernet: 'wired' }[link?.type] ?? 'other', expensive: !!link?.saveData } }) }
        const all = [[window, 'online'], [window, 'offline'], ...(link ? [[link, 'change']] : [])]
        answers.onStop(() => all.forEach(([on, n]) => on.removeEventListener?.(n, send)))
        all.forEach(([on, n]) => on.addEventListener?.(n, send))
        send()
    },
}
