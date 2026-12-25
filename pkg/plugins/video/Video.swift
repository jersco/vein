import AVKit

final class VideoPlugin: Plugin, VideoViews {
    func player() -> any VideoPlayerView { VideoView() }
}

private final class VideoView: NativeView, VideoPlayerView {
    private let player = AVPlayer(), screen = AVPlayerViewController()
    private var source = "", loops = false, playing = false, background = false, clock: Any?, watch: NSKeyValueObservation?
    /// Held from when it is first heard until it ends or goes, as `player` holds its track.
    private var sound: AudioHold?
    /// Paused by what the phone or the app's own microphone did, to go on when that is over.
    private var waiting = false, away = false
    private var hearing: [NSKeyValueObservation] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        screen.player = player
        screen.view.backgroundColor = .black
        addSubview(screen.view)
        clock = player.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 2), queue: .main) { [weak self] t in
            MainActor.assumeIsolated { if let self, self.player.rate != 0 { self.self.say(VideoEvent.time(t.seconds)) } }
        }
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
        guard away else { return }
        player.pause()
        if let clock { player.removeTimeObserver(clock) }
        clock = nil
        quiet()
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
        case .quieter: player.volume = 0.25
        case .louder: player.volume = 1
        case .end: break
        }
    }

    func update(source next: String, playing play: Bool, controls: Bool, loops again: Bool, muted: Bool, fill: Bool, background on: Bool) {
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
            watch = item.observe(\.status) { [weak self] item, _ in
                DispatchQueue.main.async {
                    if item.status == .readyToPlay { self?.say(VideoEvent.ready(item.duration.seconds.isFinite ? item.duration.seconds : 0)) }
                    if item.status == .failed { self?.say(VideoEvent.failed(Failure(.failed, item.error?.localizedDescription ?? "The video did not open."))) }
                }
            }
            quiet()
            player.replaceCurrentItem(with: item)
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
