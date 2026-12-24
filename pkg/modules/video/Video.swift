import AVKit

final class VideoModule: Module {
    override func view(_ kind: String) -> NativeView? { kind == "player" ? VideoView() : nil }
}

private final class VideoView: NativeView {
    private let player = AVPlayer(), screen = AVPlayerViewController()
    private var source = "", loops = false, playing = false, background = false, clock: Any?, watch: NSKeyValueObservation?

    override init(frame: CGRect) {
        super.init(frame: frame)
        screen.player = player
        screen.view.backgroundColor = .black
        addSubview(screen.view)
        clock = player.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 2), queue: .main) { [weak self] t in
            MainActor.assumeIsolated { if let self, self.player.rate != 0 { self.say("time") { $0.num(t.seconds) } } }
        }
        NotificationCenter.default.addObserver(self, selector: #selector(ended), name: AVPlayerItem.didPlayToEndTimeNotification, object: nil)
    }
    required init?(coder: NSCoder) { fatalError() }
    override func layoutSubviews() { super.layoutSubviews(); screen.view.frame = bounds }
    override func willMove(toWindow window: UIWindow?) {
        super.willMove(toWindow: window)
        guard window == nil else { return }
        player.pause()
        if let clock { player.removeTimeObserver(clock) }
        clock = nil
    }

    override func update(_ r: PacketReader) {
        let next = r.text(), play = r.flag()
        screen.showsPlaybackControls = r.flag()
        loops = r.flag()
        player.isMuted = r.flag()
        screen.videoGravity = r.flag() ? .resizeAspectFill : .resizeAspect
        let on = r.flag()
        // Picture in picture and playing on both need the app to say it plays sound.
        screen.allowsPictureInPicturePlayback = on
        screen.canStartPictureInPictureAutomaticallyFromInline = on
        player.audiovisualBackgroundPlaybackPolicy = on ? .continuesIfPossible : .pauses
        if on && !background { try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback) }
        background = on
        if next != source {
            source = next
            let url = next.hasPrefix("http") ? URL(string: next) : BloodFiles.url(next)
            guard let url else { return say("problem") { $0.text("\"\(next)\" is not an address.") } }
            let item = AVPlayerItem(url: url)
            watch = item.observe(\.status) { [weak self] item, _ in
                DispatchQueue.main.async {
                    if item.status == .readyToPlay { self?.say("ready") { $0.num(item.duration.seconds.isFinite ? item.duration.seconds : 0) } }
                    if item.status == .failed { self?.say("problem") { $0.text(item.error?.localizedDescription ?? "The video did not open.") } }
                }
            }
            player.replaceCurrentItem(with: item)
            playing = false
        }
        // Only a change of the app's mind: the person may have used the buttons since.
        if play != playing { playing = play; if play { player.play() } else { player.pause() } }
    }

    @objc private func ended(_ note: Notification) {
        guard note.object as? AVPlayerItem === player.currentItem else { return }
        player.seek(to: .zero)
        if loops { player.play() } else { playing = false; say("ended") }
    }
}
