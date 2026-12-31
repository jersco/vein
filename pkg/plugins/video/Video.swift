import AVKit

final class VideoPlugin: Plugin, VideoCalls, VideoViews {
    /// The videos on screen, by the key the app seeks them by.
    fileprivate var shown: [String: Held] = [:]

    func player() -> any VideoPlayerView { VideoView(of: self) }
    func seek(name: String, seconds: Double) async throws { shown[name]?.view?.jump(to: seconds) }
}

private struct Held { weak var view: VideoView? }

private final class VideoView: NativeView, VideoPlayerView {
    private let player = AVPlayer(), screen = AVPlayerViewController()
    private var source = "", loops = false, playing = false, background = false, clock: Any?, watch: NSKeyValueObservation?
    /// Held from when it is first heard until it ends or goes, as `player` holds its track.
    private var sound: AudioHold?
    /// Paused by what the phone or the app's own microphone did, to go on when that is over.
    private var waiting = false, away = false
    private var hearing: [NSKeyValueObservation] = []
    private weak var owner: VideoPlugin?
    private var name = "", volume: Float = 1, quieter = false, speed: Float = 0

    init(of owner: VideoPlugin) {
        self.owner = owner
        super.init(frame: .zero)
        screen.player = player
        screen.view.backgroundColor = .black
        addSubview(screen.view)
        startClock()
        NotificationCenter.default.addObserver(self, selector: #selector(ended), name: AVPlayerItem.didPlayToEndTimeNotification, object: nil)
        // The person's own buttons start and unmute it too.
        hearing = [
            player.observe(\.rate) { [weak self] _, _ in DispatchQueue.main.async { self?.sounding() } },
            player.observe(\.isMuted) { [weak self] _, _ in DispatchQueue.main.async { self?.sounding() } },
        ]
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layoutSubviews() { super.layoutSubviews(); screen.view.frame = bounds }
    override func willMove(toWindow window: UIWindow?) {
        super.willMove(toWindow: window)
        away = window == nil
        // Coming back into a window puts the clock back, which leaving took away.
        guard away else { if clock == nil { startClock() }; return }
        player.pause()
        if let clock { player.removeTimeObserver(clock) }
        clock = nil
        quiet()
    }
    private func startClock() {
        clock = player.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 2), queue: .main) { [weak self] t in
            // Also when it stops, goes on or jumps, which is how the app hears where a paused one is.
            MainActor.assumeIsolated { if let self, self.player.currentItem?.status == .readyToPlay { self.say(VideoEvent.time(t.seconds)) } }
        }
    }

    /// Takes the sound while it can be heard. One that plays behind takes it muted too: it needs the session to go on.
    private func sounding() {
        guard !away else { return }
        guard !player.isMuted || background else {
            quiet()
            return BloodAudio.rest()
        }
        guard player.rate != 0 else { return }
        if sound == nil { sound = try? AudioHold(.media) { [weak self] word in self?.hear(word) } }
        if sound?.paused == true { sound?.again() }
        if sound?.paused == true {
            waiting = true
            player.pause()
        }
    }
    func jump(to seconds: Double) {
        player.seek(to: CMTime(seconds: max(0, seconds), preferredTimescale: 1000), toleranceBefore: .zero, toleranceAfter: .zero)
    }
    /// A spoken notification makes it quieter for as long as it lasts.
    private func loudness() { player.volume = quieter ? volume / 4 : volume }
    private func quiet() {
        sound?.release()
        sound = nil
        waiting = false
    }
    private func hear(_ word: AudioWord) {
        switch word {
        case .pause:
            if player.rate != 0 { waiting = true }
            player.pause()
        case .stop:
            waiting = false
            player.pause()
        case .goOn:
            if waiting { player.play() }
            waiting = false
        case .quieter: quieter = true; loudness()
        case .louder: quieter = false; loudness()
        case .end: break
        }
    }

    func update(name called: String, source next: String, playing play: Bool, controls: Bool, loops again: Bool, muted: Bool, volume loud: Double, speed fast: Double, from: Double, fill: Bool, background on: Bool) {
        if called != name {
            name = called
            owner?.shown = (owner?.shown ?? [:]).filter { $0.value.view != nil }
            owner?.shown[name] = Held(view: self)
        }
        volume = Float(max(0, min(1, loud)))
        loudness()
        // Only a change of the app's mind: the system's buttons have a speed of their own.
        let pace = Float(max(0.5, min(2, fast)))
        if pace != speed {
            speed = pace
            player.defaultRate = pace
            if player.rate != 0 { player.rate = pace }
        }
        screen.showsPlaybackControls = controls
        loops = again
        player.isMuted = muted
        screen.videoGravity = fill ? .resizeAspectFill : .resizeAspect
        // Picture in picture and playing on both need the app to say it plays sound.
        screen.allowsPictureInPicturePlayback = on
        screen.canStartPictureInPictureAutomaticallyFromInline = on
        player.audiovisualBackgroundPlaybackPolicy = on ? .continuesIfPossible : .pauses
        background = on
        // A muted one leaves the person's music alone.
        if muted && !on { BloodAudio.rest() }
        if next != source {
            source = next
            let url = next.hasPrefix("http") ? URL(string: next) : BloodFiles.url(next)
            guard let url else { return say(VideoEvent.failed(Failure(.failed, "\"\(next)\" is not an address."))) }
            let item = AVPlayerItem(url: url)
            item.audioTimePitchAlgorithm = .timeDomain
            watch = item.observe(\.status) { [weak self] item, _ in
                DispatchQueue.main.async {
                    if item.status == .readyToPlay { self?.say(VideoEvent.ready(item.duration.seconds.isFinite ? item.duration.seconds : 0)) }
                    if item.status == .failed { self?.say(VideoEvent.failed(Failure(.failed, next.hasPrefix("http") ? "The video did not open. Check the connection and try again." : item.error?.localizedDescription ?? "The video did not open."))) }
                }
            }
            quiet()
            player.replaceCurrentItem(with: item)
            if from > 0 { jump(to: from) }
            playing = false
        }
        // Only a change of the app's mind: the person may have used the buttons since.
        if play != playing {
            playing = play
            if play { player.play() } else {
                waiting = false
                player.pause()
            }
        }
        sounding()
    }

    @objc private func ended(_ note: Notification) {
        guard note.object as? AVPlayerItem === player.currentItem else { return }
        player.seek(to: .zero)
        if loops { player.play() } else {
            quiet()
            playing = false
            say(VideoEvent.ended)
        }
    }
}
