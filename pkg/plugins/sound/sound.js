import { Failure } from 'blood'

let context
const playing = new Map(), pending = new Map()
const audio = async () => { context ??= new AudioContext(); if (context.state === 'suspended') await context.resume(); return context }
const within = (volume) => Math.max(0, Math.min(1, volume))
/** Brings a gain node to `to` at once or over `secs`, from where it is now. */
const ramp = ({ gain, context }, to, secs) => {
    const now = context.currentTime, level = within(to)
    if (gain.cancelAndHoldAtTime) gain.cancelAndHoldAtTime(now)
    else { gain.cancelScheduledValues(now); gain.setValueAtTime(gain.value, now) }
    if (secs > 0) gain.linearRampToValueAtTime(level, now + secs)
    else gain.setValueAtTime(level, now)
}
/** How loud it is now, 0 to 1. */
const meter = (node) => { const a = node.context.createAnalyser(), data = new Float32Array(1024); node.connect(a); return () => { a.getFloatTimeDomainData(data); return Math.min(1, Math.sqrt(data.reduce((s, x) => s + x * x, 0) / data.length)) } }
const follow = (answers, now, stop) => {
    const timer = setInterval(() => { const [seconds, length, level] = now(); answers.send({ at: { seconds, length, level } }) }, 100)
    const end = () => { clearInterval(timer); answers.end() }
    answers.onStop(() => { end(); stop() })
    return end
}
const utterance = (words) => {
    if (!globalThis.speechSynthesis) throw new Failure('unavailable', 'This browser does not speak.')
    return new SpeechSynthesisUtterance(words)
}
// A browser may gather its voices a moment after the page is up.
const speakers = () => new Promise((done) => {
    const now = speechSynthesis.getVoices()
    if (now.length) return done(now)
    const answer = () => { speechSynthesis.removeEventListener('voiceschanged', answer); done(speechSynthesis.getVoices()) }
    speechSynthesis.addEventListener('voiceschanged', answer)
    setTimeout(answer, 1500)
})
const read = (answers, speech) => {
    let said = false
    const over = () => { if (said) return; said = true; answers.end(); answers.send('finished') }
    speech.onend = speech.onerror = over
    let begun = false
    answers.onStop(() => { speech.onend = speech.onerror = null; if (begun) speechSynthesis.cancel(); over() })
    if (said) return
    begun = true
    speechSynthesis.speak(speech)
}

export default {
    async play({ path, volume, loops }, answers) {
        const url = await this.files.url(path), player = new Audio()
        player.loop = loops
        player.crossOrigin = 'anonymous'
        player.src = url
        const c = await audio(), source = c.createMediaElementSource(player), gain = c.createGain(), level = meter(gain)
        gain.gain.value = within(volume)
        source.connect(gain)
        gain.connect(c.destination)
        const over = () => { playing.delete(answers.id); pending.delete(answers.id); URL.revokeObjectURL(url); source.disconnect(); gain.disconnect(); answers.send('finished') }
        playing.set(answers.id, { gain })
        const asked = pending.get(answers.id)
        if (asked) { pending.delete(answers.id); ramp(gain, asked.to, asked.secs) }
        try { await player.play() } catch (e) {
            playing.delete(answers.id); pending.delete(answers.id); source.disconnect(); gain.disconnect()
            throw e.name === 'NotAllowedError' ? new Failure('denied', 'The browser plays sound only after a tap.') : new Failure('failed', `${path} cannot be played.`)
        }
        const end = follow(answers, () => [player.currentTime, Number.isFinite(player.duration) ? player.duration : 0, level()], () => { player.pause(); over() })
        player.onended = () => { end(); over() }
    },
    async volume({ id, to, secs }) {
        const gain = playing.get(id)?.gain
        if (!gain) { pending.set(id, { to, secs }); return }
        ramp(gain, to, secs)
    },
    async speak({ words, voice: { id, language, rate, pitch, volume } }, answers) {
        const speech = utterance(words)
        speech.lang = language
        speech.rate = rate
        speech.pitch = pitch
        speech.volume = Math.max(0, Math.min(1, volume))
        if (id) {
            speech.voice = (await speakers()).find((v) => v.voiceURI === id) ?? null
            if (!speech.voice) throw new Failure('missing', 'This browser has no such voice.')
        }
        read(answers, speech)
    },
    async voices() {
        utterance('')
        return { voices: (await speakers()).map((v) => ({ id: v.voiceURI, name: v.name, language: v.lang })) }
    },
}
