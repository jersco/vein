import { Failure } from 'blood'
export default (m) => {
    let context
    const audio = async () => { context ??= new AudioContext(); if (context.state === 'suspended') await context.resume(); return context }
    /** How loud it is now, 0 to 1. */
    const meter = (node) => { const a = node.context.createAnalyser(), data = new Float32Array(1024); node.connect(a); return () => { a.getFloatTimeDomainData(data); return Math.min(1, Math.sqrt(data.reduce((s, x) => s + x * x, 0) / data.length)) } }
    const follow = (call, now, stop) => {
        const timer = setInterval(() => { const [at, length, level] = now(); call.reply('at', (w) => w.num(at).num(length).num(level)) }, 100)
        call.onStop = () => { end(); stop() }
        const end = () => { clearInterval(timer); call.onStop = null }
        return end
    }
    m.on('play', async (call) => {
        const path = call.args.text(), url = await m.files.url(path), player = new Audio()
        player.volume = Math.max(0, Math.min(1, call.args.num()))
        player.loop = call.args.flag()
        player.crossOrigin = 'anonymous'
        player.src = url
        const c = await audio(), source = c.createMediaElementSource(player), level = meter(source), over = () => { URL.revokeObjectURL(url); source.disconnect(); call.reply('finished') }
        source.connect(c.destination)
        try { await player.play() } catch (e) { throw e.name === 'NotAllowedError' ? new Failure('denied', 'The browser plays sound only after a tap.') : new Failure('failed', `${path} cannot be played.`) }
        const end = follow(call, () => [player.currentTime, Number.isFinite(player.duration) ? player.duration : 0, level()], () => { player.pause(); over() })
        player.onended = () => { end(); over() }
    })
    m.on('record', async (call) => {
        if (!navigator.mediaDevices || !globalThis.MediaRecorder) throw new Failure('unavailable', 'This browser cannot record.')
        const path = call.args.text(), c = await audio(), stream = await navigator.mediaDevices.getUserMedia({ audio: true }).catch((e) => { throw e.name === 'NotAllowedError' ? new Failure('denied', 'The app may not use the microphone.') : e })
        // Safari records what phones do. Others have their own format, under the name the app chose.
        const type = ['audio/mp4', 'audio/webm'].find((t) => MediaRecorder.isTypeSupported(t)), recorder = new MediaRecorder(stream, { mimeType: type }), parts = [], began = performance.now(), level = meter(c.createMediaStreamSource(stream))
        recorder.ondataavailable = (e) => parts.push(e.data)
        recorder.onstop = async () => {
            stream.getTracks().forEach((t) => t.stop())
            try { await m.files.write(path, new Blob(parts, { type: recorder.mimeType })); call.reply('recorded', (w) => w.text(path)) } catch (e) { call.fail(e) }
        }
        recorder.start()
        follow(call, () => [(performance.now() - began) / 1000, 0, level()], () => recorder.stop())
    })
    m.on('say', (call) => {
        if (!globalThis.speechSynthesis) throw new Failure('unavailable', 'This browser does not speak.')
        const speech = new SpeechSynthesisUtterance(call.args.text())
        speech.lang = call.args.text()
        const over = () => { if (call.onStop) { call.onStop = null; call.reply('finished') } }
        speech.onend = speech.onerror = over
        call.onStop = () => { speech.onend = speech.onerror = null; speechSynthesis.cancel(); call.reply('finished') }
        speechSynthesis.speak(speech)
    })
}
