import { Failure } from 'blood'
// Chrome, Edge and Safari can turn speech into words. Firefox cannot.
const ears = new Map()
const hear = (answers, make) => {
    // One microphone, one listener.
    for (const e of ears.values()) e.stop()
    ears.clear()
    let over = false
    const close = () => { over = true; ears.delete(answers.id); answers.end() }
    const e = make({
        level: (db) => { if (!over) answers.send({ level: db }) },
        words: (settled, unsure, language) => { if (!over) answers.send({ words: { settled, unsure, language } }) },
        end: (f) => { if (over) return; close(); if (f) answers.fail(f); else answers.send('ended') },
    })
    ears.set(answers.id, e)
    answers.onStop(() => { close(); e.stop() })
}

const access = async () => {
    if (!(globalThis.SpeechRecognition ?? globalThis.webkitSpeechRecognition)) throw new Failure('unavailable', 'This browser cannot turn speech into words.')
    const state = (await navigator.permissions?.query({ name: 'microphone' }).catch(() => null))?.state
    return { access: { granted: 'allowed', denied: 'settingsOnly' }[state] ?? 'canAsk' }
}

export default {
    here() {
        return { here: (this.config.dev && this.config.dictation) || (globalThis.SpeechRecognition ?? globalThis.webkitSpeechRecognition) ? 'yes' : 'noneHere' }
    },
    access,
    async ask() {
        // Opening the microphone is what shows the question; what came of it is `access`'s to say.
        try { (await navigator.mediaDevices.getUserMedia({ audio: true })).getTracks().forEach((t) => t.stop()) } catch { /* A no. */ }
        return access()
    },
    listen({ language }, answers) {
        const spoken = language || navigator.language, practice = this.config.dev && this.config.dictation
        if (practice) return hear(answers, (to) => rehearse(practice, spoken, to))
        const Recognition = globalThis.SpeechRecognition ?? globalThis.webkitSpeechRecognition
        if (!Recognition) throw new Failure('unavailable', 'This browser cannot turn speech into words.')
        hear(answers, (to) => recognize(Recognition, spoken, to))
    },
    finish({ id }) { ears.get(id)?.finish() },
}

const recognize = (Recognition, language, to) => {
    let settled = '', unsure = '', finishing = false, stopped = false, timer, stream, context, late
    const r = new Recognition()
    r.lang = language
    r.continuous = true
    r.interimResults = true
    const quiet = () => { clearInterval(timer); stream?.getTracks().forEach((t) => t.stop()); context?.close(); stream = context = undefined }
    const stop = () => { stopped = true; clearTimeout(late); quiet(); r.abort() }
    const keep = () => { if (unsure) { settled = [settled, unsure].filter(Boolean).join(' '); unsure = ''; to.words(settled, '', language) } }
    // The recognizer does not say how loud it is, so the microphone is opened beside it. Without that the words still come.
    const meter = async () => {
        try {
            const s = await navigator.mediaDevices.getUserMedia({ audio: true })
            if (stopped || finishing) return s.getTracks().forEach((t) => t.stop())
            stream = s
            context = new AudioContext()
            const a = context.createAnalyser(), data = new Float32Array(1024)
            context.createMediaStreamSource(s).connect(a)
            timer = setInterval(() => { a.getFloatTimeDomainData(data); to.level(20 * Math.log10(Math.max(1e-6, Math.sqrt(data.reduce((x, y) => x + y * y, 0) / data.length)))) }, 33)
        } catch { /* It is not needed. */ }
    }
    r.onstart = () => { to.level(-50); if (!timer) meter() }
    r.onresult = (e) => {
        unsure = ''
        for (let i = e.resultIndex; i < e.results.length; i++) {
            const words = e.results[i][0].transcript.trim()
            if (e.results[i].isFinal) settled = [settled, words].filter(Boolean).join(' ')
            else unsure = [unsure, words].filter(Boolean).join(' ')
        }
        to.words(settled, unsure, language)
    }
    r.onerror = (e) => {
        if (stopped || e.error === 'no-speech' || e.error === 'aborted') return
        const why = e.error === 'not-allowed' ? new Failure('denied', 'The app may not use the microphone.') : e.error === 'language-not-supported' ? new Failure('missing', 'Speech in this language cannot be recognized.') : e.error === 'service-not-allowed' || e.error === 'audio-capture' ? new Failure('unavailable', 'Speech cannot be recognized here.') : new Failure('failed', 'Speech recognition stopped.')
        stop()
        to.end(why)
    }
    // It ends by itself after a pause. Someone who did not finish is still talking.
    r.onend = () => {
        if (stopped) return
        keep()
        if (!finishing) return r.start()
        stop()
        to.end()
    }
    r.start()
    return { stop, finish: () => { if (finishing) return; finishing = true; quiet(); r.stop(); late = setTimeout(() => r.onend(), 3000) } }
}

/** The voice app.json names: each word unsure until two more came. It finishes by itself. */
const rehearse = (text, language, to) => {
    let until = 0.35, at = -1, late, finishing = false
    const said = text.split(/\s+/).filter(Boolean).map((word) => { const start = until, length = 0.2 + 0.035 * word.length; until += length + (word.endsWith(',') ? 0.26 : 0.07); return { word, start, length } })
    until += 0.55
    const began = performance.now(), join = (a, b) => said.slice(a, b).map((s) => s.word).join(' ')
    const finish = () => { if (finishing) return; finishing = true; clearInterval(timer); late = setTimeout(() => { if (at >= 0) to.words(join(0, at + 1), '', language); to.end() }, 900) }
    const timer = setInterval(() => {
        const now = (performance.now() - began) / 1000
        if (now >= until) return finish()
        const w = said.find((s) => now >= s.start && now < s.start + s.length), quiet = -52 + 3 * Math.sin(now * 9)
        to.level(w ? quiet + (38 + 6 * Math.sin(w.start * 5)) * Math.sin((now - w.start) / w.length * Math.PI) * (0.75 + 0.25 * Math.sin(now * 38) * Math.sin(now * 13.7)) : quiet)
        const saying = said.findLastIndex((s) => s.start <= now)
        if (saying !== at) { at = saying; const from = Math.max(0, saying - 1); to.words(join(0, from), join(from, saying + 1), language) }
    }, 33)
    return { finish, stop: () => { clearInterval(timer); clearTimeout(late) } }
}
