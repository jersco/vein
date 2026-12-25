import AVFoundation
import MediaPlayer
import UIKit

/// One track at a time, as the lock screen shows one.
final class PlayerPlugin: Plugin, PlayerCalls {
    private var player: AVPlayer?
    private var answers: Answers<PlayerEvent>?
    private var job = 0
    private var speed = 1.0, volume: Float = 1, loops = false, quiet = false
    /// What the person wants, which the player may be a moment behind.
    private var playing = false
    private var sound: AudioHold?
    /// Paused by what the phone or the app's own microphone did, to go on when that is over.
    private var stopped = false
    private var about: [String: Any] = [:]
    private var ticker: Any?
    private var watching: [NSObjectProtocol] = []
    private var state: NSKeyValueObservation?
    private var wired = false

    func play(track: PlayerTrack, answers: Answers<PlayerEvent>) async throws { try start(track, answers) }
    func pause(id: Int) async throws { if mine(id) { set(playing: false) } }
    func resume(id: Int) async throws { if mine(id) { sound?.again(); set(playing: true) } }
    func seek(id: Int, seconds: Double) async throws { if mine(id) { jump(to: seconds) } }
    func setSpeed(id: Int, speed: Double) async throws {
        if mine(id) { self.speed = max(0.5, min(2, speed)); set(playing: playing || stopped) }
    }
    func setVolume(id: Int, volume: Double) async throws { if mine(id) { self.volume = Float(max(0, min(1, volume))); loudness() } }
    func setLoops(id: Int, loops: Bool) async throws { if mine(id) { self.loops = loops } }
    /// A spoken notification makes it quieter for as long as it lasts.
    private func loudness() { player?.volume = quiet ? volume / 4 : volume }

    private func mine(_ id: Int) -> Bool { id == answers?.id }

    private func start(_ track: PlayerTrack, _ answers: Answers<PlayerEvent>) throws {
        let source = track.source
        let url: URL
        if source.hasPrefix("https://") || source.hasPrefix("http://") {
            guard let there = URL(string: source) else { throw Failure(.failed, "\(source) is not an address.") }
            url = there
        } else {
            url = BloodFiles.url(source)
            guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file \(source).") }
        }
        over()
        sound = try answers.hold(.media) { [weak self] word in self?.hear(word) }
        // The person asks to hear it: it claims the sound, and the phone says whether a call is still on.
        if sound?.paused == true { sound?.again() }
        let item = AVPlayerItem(url: url)
        item.audioTimePitchAlgorithm = .timeDomain
        let player = AVPlayer(playerItem: item)
        if track.from > 0 { player.seek(to: CMTime(seconds: track.from, preferredTimescale: 1000)) }
        self.player = player
        self.answers = answers
        speed = max(0.5, min(2, track.speed))
        volume = Float(max(0, min(1, track.volume)))
        loops = track.loops
        quiet = false
        loudness()
        about = [MPMediaItemPropertyTitle: track.title, MPMediaItemPropertyArtist: track.artist, MPMediaItemPropertyAlbumTitle: track.album]
        if !track.artwork.isEmpty, let picture = UIImage(contentsOfFile: BloodFiles.url(track.artwork).path) { about[MPMediaItemPropertyArtwork] = Self.cover(picture) }
        wire()
        let remote = MPRemoteCommandCenter.shared()
        remote.nextTrackCommand.isEnabled = track.skips
        remote.previousTrackCommand.isEnabled = track.skips
        ticker = player.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.5, preferredTimescale: 1000), queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.report() }
        }
        let center = NotificationCenter.default
        watching = [
            center.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification, object: item, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.finished() }
            },
        ]
        state = item.observe(\.status) { [weak self] item, _ in
            let failed = item.status == .failed, ready = item.status == .readyToPlay
            DispatchQueue.main.async { if failed { self?.broke(source) } else if ready { self?.report() } }
        }
        // Answers reach the app while it is not on screen, so that it can go to the next track.
        job = hold()
        answers.onStop { [weak self] in self?.over() }
        set(playing: true)
    }

    private func hear(_ word: AudioWord) {
        switch word {
        case .pause: if playing { set(playing: false); stopped = true }
        case .stop: set(playing: false)
        case .goOn: if stopped { set(playing: true) }
        case .quieter: quiet = true; loudness()
        case .louder: quiet = false; loudness()
        case .end: break
        }
    }

    private func set(playing: Bool) {
        guard let player else { return }
        // Asked to play while the microphone is open or a call is on: it begins when that is over.
        let wait = playing && sound?.paused == true
        stopped = wait
        let playing = playing && !wait
        self.playing = playing
        if playing { player.playImmediately(atRate: Float(speed)) } else { player.pause() }
        report()
    }

    private func jump(to seconds: Double) {
        player?.seek(to: CMTime(seconds: max(0, seconds), preferredTimescale: 1000), toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
            DispatchQueue.main.async { self?.report() }
        }
    }

    private var place: (at: Double, length: Double) {
        let at = player?.currentTime().seconds ?? 0, length = player?.currentItem?.duration.seconds ?? 0
        return (at.isFinite ? at : 0, length.isFinite ? length : 0)
    }

    private func report() {
        guard let answers else { return }
        let (at, length) = place
        var now = about
        now[MPMediaItemPropertyPlaybackDuration] = length
        now[MPNowPlayingInfoPropertyElapsedPlaybackTime] = at
        now[MPNowPlayingInfoPropertyPlaybackRate] = playing ? speed : 0
        MPNowPlayingInfoCenter.default().nowPlayingInfo = now
        MPNowPlayingInfoCenter.default().playbackState = playing ? .playing : .paused
        answers.send(.at(seconds: at, length: length, playing: playing))
    }

    private func finished() {
        guard let answers else { return }
        if loops {
            player?.seek(to: .zero)
            return set(playing: true)
        }
        // The app may `play` the next one as it hears this, so this one is put away first.
        let held = job
        job = 0
        close()
        answers.send(.ended)
        finish(held)
    }

    private func broke(_ source: String) {
        guard let answers else { return }
        over()
        answers.fail(Failure(.failed, "\(source) cannot be played."))
    }

    private func over() {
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
        answers?.end()
        answers = nil
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        MPNowPlayingInfoCenter.default().playbackState = .stopped
        sound = nil
        stopped = false
    }

    /// The buttons of the lock screen and of headphones, set up once and only if the app plays something.
    private func wire() {
        if wired { return }
        wired = true
        let remote = MPRemoteCommandCenter.shared()
        func on(_ command: MPRemoteCommand, _ body: @escaping @MainActor (PlayerPlugin, MPRemoteCommandEvent) -> Void) {
            command.addTarget { [weak self] event in
                MainActor.assumeIsolated {
                    guard let self, self.player != nil else { return .noSuchContent }
                    body(self, event)
                    return .success
                }
            }
        }
        on(remote.playCommand) { me, _ in me.sound?.again(); me.set(playing: true) }
        on(remote.pauseCommand) { me, _ in me.set(playing: false) }
        on(remote.togglePlayPauseCommand) { me, _ in if !me.playing { me.sound?.again() }; me.set(playing: !me.playing) }
        on(remote.changePlaybackPositionCommand) { me, event in if let to = event as? MPChangePlaybackPositionCommandEvent { me.jump(to: to.positionTime) } }
        on(remote.nextTrackCommand) { me, _ in me.answers?.send(.next) }
        on(remote.previousTrackCommand) { me, _ in me.answers?.send(.previous) }
    }

    /// iOS asks for the picture from a thread of its own.
    private nonisolated static func cover(_ picture: UIImage) -> MPMediaItemArtwork { MPMediaItemArtwork(boundsSize: picture.size) { _ in picture } }
}
