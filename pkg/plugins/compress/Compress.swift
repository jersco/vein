import AVFoundation

final class CompressPlugin: Plugin, CompressCalls {
    func here() async throws -> CompressEvent { .here(.yes) }

    func video(path: String, bytes: Int, seconds: Double, sizes: [CompressSize], answers: Answers<CompressEvent>) async throws {
        let from = BloodFiles.url(path)
        guard FileManager.default.fileExists(atPath: from.path) else { throw Failure(.missing, "There is no file \(path).") }
        let made = "tmp:compress/\(UUID().uuidString).mp4"
        let to = BloodFiles.url(made)
        try FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
        let work = Task.detached {
            try await Shrink.make(from, to: to, named: made, bytes: bytes, seconds: seconds, sizes: sizes) { value in
                Task { @MainActor in answers.send(.progress(value)) }
            }
        }
        answers.onStop { work.cancel() }
        do {
            let answer = try await work.value
            // Stopped just as it finished: it is thrown away.
            if work.isCancelled { try? FileManager.default.removeItem(at: to) } else { answers.send(answer) }
        } catch {
            try? FileManager.default.removeItem(at: to)
            if !work.isCancelled { throw error }
        }
        answers.end()
    }
}

/// Makes the MP4. All of it happens away from the main thread.
private enum Shrink {
    /// The video's picture and first sound, upright and ready to be read.
    struct Source {
        let asset: AVURLAsset
        let pictures: [AVAssetTrack]
        let sound: AVAssetTrack?
        /// Turns the picture the way up it was filmed, and makes HDR ordinary.
        let composition: AVVideoComposition
        let length: Double
        let channels: Int
    }

    static func make(_ from: URL, to: URL, named: String, bytes: Int, seconds: Double, sizes: [CompressSize],
                     progress: @escaping @Sendable (Double) -> Void) async throws -> CompressEvent {
        let source = try await source(from, seconds: seconds)
        let shown = source.composition.renderSize
        let longest = max(shown.width, shown.height)
        // What the bytes allow each second, with a little kept for the file's own tables.
        var budget = Double(bytes) * 8 / source.length * 0.92
        for size in sizes {
            let picture = min(Double(size.most), budget - Double(size.sound))
            if picture < Double(size.least) { continue }
            let scale = min(1, Double(size.side) / longest)
            // A picture's sides are even.
            let width = max(2, Int((shown.width * scale / 2).rounded()) * 2), height = max(2, Int((shown.height * scale / 2).rounded()) * 2)
            try? FileManager.default.removeItem(at: to)
            try await write(source, to: to, width: width, height: height, picture: Int(picture), sound: size.sound, progress: progress)
            let made = (try? to.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? Int.max
            if made <= bytes {
                return .made(CompressVideo(path: named, size: made, width: width, height: height, length: source.length))
            }
            budget *= Double(bytes) / Double(made) * 0.95
        }
        try? FileManager.default.removeItem(at: to)
        return .tooLong
    }

    private static func source(_ from: URL, seconds: Double) async throws -> Source {
        let not = Failure(.failed, "That is not a video that can be read.")
        let asset = AVURLAsset(url: from)
        guard let tracks = try? await asset.loadTracks(withMediaType: .video), !tracks.isEmpty,
              let duration = try? await asset.load(.duration).seconds, duration.isFinite, duration > 0,
              let composition = try? await AVMutableVideoComposition.videoComposition(withPropertiesOf: asset),
              composition.renderSize.width > 0, composition.renderSize.height > 0 else { throw not }
        composition.colorPrimaries = AVVideoColorPrimaries_ITU_R_709_2
        composition.colorTransferFunction = AVVideoTransferFunction_ITU_R_709_2
        composition.colorYCbCrMatrix = AVVideoYCbCrMatrix_ITU_R_709_2
        // One that is off is another take of one that is on, such as an iPhone's spatial sound.
        var sound: AVAssetTrack?
        var channels = 2
        for track in (try? await asset.loadTracks(withMediaType: .audio)) ?? [] where (try? await track.load(.isEnabled)) == true {
            sound = track
            if let format = try? await track.load(.formatDescriptions).first,
               let about = CMAudioFormatDescriptionGetStreamBasicDescription(format) { channels = min(2, max(1, Int(about.pointee.mChannelsPerFrame))) }
            break
        }
        return Source(asset: asset, pictures: tracks, sound: sound, composition: composition,
                      length: seconds > 0 ? min(seconds, duration) : duration, channels: channels)
    }

    private static func write(_ source: Source, to: URL, width: Int, height: Int, picture: Int, sound: Int,
                              progress: @Sendable (Double) -> Void) async throws {
        let reader = try AVAssetReader(asset: source.asset)
        reader.timeRange = CMTimeRange(start: .zero, duration: CMTime(seconds: source.length, preferredTimescale: 600))
        let pictures = AVAssetReaderVideoCompositionOutput(videoTracks: source.pictures,
            videoSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange])
        pictures.videoComposition = source.composition
        pictures.alwaysCopiesSampleData = false
        reader.add(pictures)
        let sounds = source.sound.map { AVAssetReaderTrackOutput(track: $0, outputSettings: [AVFormatIDKey: kAudioFormatLinearPCM]) }
        if let sounds { reader.add(sounds) }

        // Nothing of where, when or on what it was filmed is given to the writer, so none of it is written.
        let writer = try AVAssetWriter(outputURL: to, fileType: .mp4)
        writer.shouldOptimizeForNetworkUse = true
        let video = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
            AVVideoScalingModeKey: AVVideoScalingModeResizeAspect,
            AVVideoColorPropertiesKey: [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
                AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2, AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2],
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: picture, AVVideoMaxKeyFrameIntervalDurationKey: 4,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel],
        ])
        video.expectsMediaDataInRealTime = false
        writer.add(video)
        // Two channels need more than 64,000 bits.
        let channels = sound < 96_000 ? 1 : source.channels
        let audio = sounds.map { _ in AVAssetWriterInput(mediaType: .audio, outputSettings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44_100, AVNumberOfChannelsKey: channels, AVEncoderBitRateKey: sound]) }
        if let audio { writer.add(audio) }
        guard reader.startReading() else { throw reader.error ?? Failure(.failed, "That is not a video that can be read.") }
        guard writer.startWriting() else { throw writer.error ?? Failure(.failed, "The video could not be made.") }
        writer.startSession(atSourceTime: .zero)

        var pairs: [(AVAssetReaderOutput, AVAssetWriterInput)] = [(pictures, video)]
        if let sounds, let audio { pairs.append((sounds, audio)) }
        var said = 0.0
        while !pairs.isEmpty {
            if Task.isCancelled {
                reader.cancelReading()
                writer.cancelWriting()
                throw CancellationError()
            }
            if writer.status != .writing || reader.status == .failed { break }
            var moved = false
            for (i, pair) in pairs.enumerated().reversed() where pair.1.isReadyForMoreMediaData {
                moved = true
                guard let sample = pair.0.copyNextSampleBuffer(), pair.1.append(sample) else {
                    pair.1.markAsFinished()
                    pairs.remove(at: i)
                    continue
                }
                if pair.1 === video {
                    let at = min(1, max(0, CMSampleBufferGetPresentationTimeStamp(sample).seconds / source.length))
                    if at - said >= 0.01 { said = at; progress(at) }
                }
            }
            if !moved { try? await Task.sleep(for: .milliseconds(3)) }
        }
        if let error = reader.error ?? (writer.status == .failed ? writer.error : nil) {
            writer.cancelWriting()
            throw error
        }
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? Failure(.failed, "The video could not be made.") }
    }
}
