import { Failure } from 'blood'

let context
const audio = async () => { context ??= new AudioContext(); if (context.state === 'suspended') await context.resume(); return context }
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
    async play({ path, volume, repeats }, answers) {
        const url = await this.files.url(path), player = new Audio()
        player.volume = Math.max(0, Math.min(1, volume))
        player.loop = repeats
        player.crossOrigin = 'anonymous'
        player.src = url
        const c = await audio(), source = c.createMediaElementSource(player), level = meter(source), over = () => { URL.revokeObjectURL(url); source.disconnect(); answers.send('finished') }
        source.connect(c.destination)
        try { await player.play() } catch (e) { throw e.name === 'NotAllowedError' ? new Failure('denied', 'The browser plays sound only after a tap.') : new Failure('failed', `${path} cannot be played.`) }
        const end = follow(answers, () => [player.currentTime, Number.isFinite(player.duration) ? player.duration : 0, level()], () => { player.pause(); over() })
        player.onended = () => { end(); over() }
    },
    async record({ path }, answers) {
        if (!navigator.mediaDevices || !globalThis.MediaRecorder) throw new Failure('unavailable', 'This browser cannot record.')
        const c = await audio(), stream = await navigator.mediaDevices.getUserMedia({ audio: true }).catch((e) => { throw e.name === 'NotAllowedError' ? new Failure('denied', 'The app may not use the microphone.') : e })
        // Safari records what phones do. Others have their own format, under the name the app chose.
        const type = ['audio/mp4', 'audio/webm'].find((t) => MediaRecorder.isTypeSupported(t)), recorder = new MediaRecorder(stream, { mimeType: type }), parts = [], began = performance.now(), level = meter(c.createMediaStreamSource(stream))
        recorder.ondataavailable = (e) => parts.push(e.data)
        recorder.onstop = async () => {
            stream.getTracks().forEach((t) => t.stop())
            try { await this.files.write(path, new Blob(parts, { type: recorder.mimeType })); answers.send({ recorded: path }) } catch (e) { answers.fail(e) }
        }
        recorder.start()
        follow(answers, () => [(performance.now() - began) / 1000, 0, level()], () => recorder.stop())
    },
    say({ words, language }, answers) {
        const speech = utterance(words)
        speech.lang = language
        read(answers, speech)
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
