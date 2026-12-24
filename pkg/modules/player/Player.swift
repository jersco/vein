import AVFoundation
import MediaPlayer
import UIKit

/// One track at a time, as the lock screen shows one.
final class PlayerModule: Module {
    private var player: AVPlayer?
    private var call: Call?
    private var job = 0
    private var speed = 1.0
    /// What the person wants, which the player may be a moment behind.
    private var playing = false
    private var about: [String: Any] = [:]
    private var ticker: Any?
    private var watching: [NSObjectProtocol] = []
    private var state: NSKeyValueObservation?
    private var wired = false

    override func setup() {
        on("play") { [unowned self] call in try start(call) }
        on("pause") { [unowned self] call in if mine(call) { set(playing: false) } }
        on("go") { [unowned self] call in if mine(call) { set(playing: true) } }
        on("seek") { [unowned self] call in if mine(call) { seek(call.args.num()) } }
        on("speed") { [unowned self] call in
            if mine(call) { speed = max(0.5, min(2, call.args.num())); set(playing: playing) }
        }
    }

    private func mine(_ command: Call) -> Bool { UInt64(command.args.int()) == call?.id }

    private func start(_ call: Call) throws {
        let source = call.args.text(), title = call.args.text(), artist = call.args.text(), album = call.args.text(), artwork = call.args.text()
        let from = call.args.num(), speed = call.args.num(), skips = call.args.flag()
        let url: URL
        if source.hasPrefix("https://") || source.hasPrefix("http://") {
            guard let there = URL(string: source) else { throw Failure(.failed, "\(source) is not an address.") }
            url = there
        } else {
            url = BloodFiles.url(source)
            guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file \(source).") }
        }
        end()
        try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try AVAudioSession.sharedInstance().setActive(true)
        let item = AVPlayerItem(url: url)
        item.audioTimePitchAlgorithm = .timeDomain
        let player = AVPlayer(playerItem: item)
        if from > 0 { player.seek(to: CMTime(seconds: from, preferredTimescale: 1000)) }
        self.player = player
        self.call = call
        self.speed = max(0.5, min(2, speed))
        about = [MPMediaItemPropertyTitle: title, MPMediaItemPropertyArtist: artist, MPMediaItemPropertyAlbumTitle: album]
        if !artwork.isEmpty, let picture = UIImage(contentsOfFile: BloodFiles.url(artwork).path) { about[MPMediaItemPropertyArtwork] = Self.cover(picture) }
        wire()
        let remote = MPRemoteCommandCenter.shared()
        remote.nextTrackCommand.isEnabled = skips
        remote.previousTrackCommand.isEnabled = skips
        ticker = player.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.5, preferredTimescale: 1000), queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.report() }
        }
        let center = NotificationCenter.default
        watching = [
            center.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification, object: item, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.finished() }
            },
            center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
                let kind = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
                let resume = (note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt).map { AVAudioSession.InterruptionOptions(rawValue: $0).contains(.shouldResume) } ?? false
                // A phone call stops it, and it goes on after if iOS says it may.
                MainActor.assumeIsolated { if kind == AVAudioSession.InterruptionType.began.rawValue { self?.set(playing: false) } else if resume { self?.set(playing: true) } }
            },
            center.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] note in
                // Headphones pulled out: it should not go on aloud.
                let why = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
                if why == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue { MainActor.assumeIsolated { self?.set(playing: false) } }
            },
        ]
        state = item.observe(\.status) { [weak self] item, _ in
            let failed = item.status == .failed, ready = item.status == .readyToPlay
            DispatchQueue.main.async { if failed { self?.broke(source) } else if ready { self?.report() } }
        }
        // Answers reach the app while it is not on screen, so that it can go to the next track.
        job = hold()
        call.onStop = { [weak self] in self?.end() }
        set(playing: true)
    }

    private func set(playing: Bool) {
        guard let player else { return }
        self.playing = playing
        if playing { player.playImmediately(atRate: Float(speed)) } else { player.pause() }
        report()
    }

    private func seek(_ seconds: Double) {
        player?.seek(to: CMTime(seconds: max(0, seconds), preferredTimescale: 1000), toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
            DispatchQueue.main.async { self?.report() }
        }
    }

    private var place: (at: Double, length: Double) {
        let at = player?.currentTime().seconds ?? 0, length = player?.currentItem?.duration.seconds ?? 0
        return (at.isFinite ? at : 0, length.isFinite ? length : 0)
    }

    private func report() {
        guard let call else { return }
        let (at, length) = place
        var now = about
        now[MPMediaItemPropertyPlaybackDuration] = length
        now[MPNowPlayingInfoPropertyElapsedPlaybackTime] = at
        now[MPNowPlayingInfoPropertyPlaybackRate] = playing ? speed : 0
        MPNowPlayingInfoCenter.default().nowPlayingInfo = now
        MPNowPlayingInfoCenter.default().playbackState = playing ? .playing : .paused
        call.reply("at") { $0.num(at); $0.num(length); $0.flag(self.playing) }
    }

    private func finished() {
        guard let call else { return }
        // The app may `play` the next one as it hears this, so this one is put away first.
        let held = job
        job = 0
        close()
        call.reply("finished")
        finish(held)
    }

    private func broke(_ source: String) {
        guard let call else { return }
        end()
        call.fail(.failed, "\(source) cannot be played.")
    }

    private func end() {
        let held = job
        job = 0
        close()
        if held != 0 { finish(held) }
    }

    private func close() {
        guard let player else { return }
        if let ticker { player.removeTimeObserver(ticker) }
        ticker = nil
        state = nil
        watching.forEach(NotificationCenter.default.removeObserver)
        watching = []
        player.pause()
        self.player = nil
        playing = false
        call?.onStop = nil
        call = nil
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        MPNowPlayingInfoCenter.default().playbackState = .stopped
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    /// The buttons of the lock screen and of headphones, set up once and only if the app plays something.
    private func wire() {
        if wired { return }
        wired = true
        let remote = MPRemoteCommandCenter.shared()
        func on(_ command: MPRemoteCommand, _ body: @escaping @MainActor (PlayerModule, MPRemoteCommandEvent) -> Void) {
            command.addTarget { [weak self] event in
                MainActor.assumeIsolated {
                    guard let self, self.player != nil else { return .noSuchContent }
                    body(self, event)
                    return .success
                }
            }
        }
        on(remote.playCommand) { me, _ in me.set(playing: true) }
        on(remote.pauseCommand) { me, _ in me.set(playing: false) }
        on(remote.togglePlayPauseCommand) { me, _ in me.set(playing: !me.playing) }
        on(remote.changePlaybackPositionCommand) { me, event in if let to = event as? MPChangePlaybackPositionCommandEvent { me.seek(to.positionTime) } }
        on(remote.nextTrackCommand) { me, _ in me.call?.reply("next") }
        on(remote.previousTrackCommand) { me, _ in me.call?.reply("previous") }
    }

    /// iOS asks for the picture from a thread of its own.
    private nonisolated static func cover(_ picture: UIImage) -> MPMediaItemArtwork { MPMediaItemArtwork(boundsSize: picture.size) { _ in picture } }
}
