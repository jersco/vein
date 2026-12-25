import AVKit

final class VideoPlugin: Plugin, VideoViews {
    func player() -> any VideoPlayerView { VideoView() }
}

private final class VideoView: NativeView, VideoPlayerView {
    private let player = AVPlayer(), screen = AVPlayerViewController()
    private var source = "", loops = false, playing = false, background = false, clock: Any?, watch: NSKeyValueObservation?

    override init(frame: CGRect) {
        super.init(frame: frame)
        screen.player = player
        screen.view.backgroundColor = .black
        addSubview(screen.view)
        clock = player.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 2), queue: .main) { [weak self] t in
            MainActor.assumeIsolated { if let self, self.player.rate != 0 { self.self.say(VideoEvent.time(t.seconds)) } }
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

    func update(source next: String, playing play: Bool, controls: Bool, loops again: Bool, muted: Bool, fill: Bool, background on: Bool) {
        screen.showsPlaybackControls = controls
        loops = again
        player.isMuted = muted
        screen.videoGravity = fill ? .resizeAspectFill : .resizeAspect
        // Picture in picture and playing on both need the app to say it plays sound.
        screen.allowsPictureInPicturePlayback = on
        screen.canStartPictureInPictureAutomaticallyFromInline = on
        player.audiovisualBackgroundPlaybackPolicy = on ? .continuesIfPossible : .pauses
        if on && !background { try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback) }
        background = on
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
            player.replaceCurrentItem(with: item)
            playing = false
        }
        // Only a change of the app's mind: the person may have used the buttons since.
        if play != playing { playing = play; if play { player.play() } else { player.pause() } }
    }

    @objc private func ended(_ note: Notification) {
        guard note.object as? AVPlayerItem === player.currentItem else { return }
        player.seek(to: .zero)
        if loops { player.play() } else { playing = false; say(VideoEvent.ended) }
    }
}
