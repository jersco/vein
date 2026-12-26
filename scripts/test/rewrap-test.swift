// The .m4a made of a recording that was cut off (pkg/plugins/recorder/Rewrap.swift).
import AVFoundation

/// A rising tone, so that where a decoded stretch belongs can be told.
func signal(_ n: Int) -> Int16 { let t = Double(n) / 44100; return Int16(8000 * sin(2 * .pi * (200 * t + 40 * t * t).truncatingRemainder(dividingBy: 1))) }

func write(_ url: URL, seconds: Int) throws {
    let file = try AVAudioFile(forWriting: url, settings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 1], commonFormat: .pcmFormatInt16, interleaved: false)
    let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(seconds * 44100))!
    buffer.frameLength = buffer.frameCapacity
    for i in 0..<Int(buffer.frameLength) { buffer.int16ChannelData![0][i] = signal(i) }
    try file.write(from: buffer)
}

func read(_ url: URL) throws -> [Int16] {
    let file = try AVAudioFile(forReading: url, commonFormat: .pcmFormatInt16, interleaved: false)
    let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length))!
    try file.read(into: buffer)
    return (0..<Int(buffer.frameLength)).map { buffer.int16ChannelData![0][$0] }
}

@main struct Tests {
    static func main() throws {
        let folder = URL(filePath: CommandLine.arguments[1])
        let aac = folder.appending(path: "a.m4a.recording.aac"), m4a = folder.appending(path: "a.m4a")
        try write(aac, seconds: 5)
        // Cut off in the middle of a frame, as when the app dies while it records.
        let all = try Data(contentsOf: aac)
        try all.prefix(all.count * 4 / 5).write(to: aac)

        precondition(bloodRewrap(aac, to: m4a))
        let sound = try read(m4a)
        precondition(sound.count > 3 * 44100 && sound.count < 5 * 44100, "\(sound.count) frames")
        // It starts where it started: no lead-in of silence.
        let off = stride(from: 4000, to: 8000, by: 1).map { abs(Int(sound[$0]) - Int(signal($0))) }.reduce(0, +) / 4000
        precondition(off < 500, "\(off) off")
        let plays = try AVAudioPlayer(contentsOf: m4a).duration
        precondition(plays > 3, "\(plays) s")
        precondition(!FileManager.default.fileExists(atPath: m4a.path + ".part"))
        print("✓ a recording that was cut off")

        // What cannot be made or written touches nothing.
        let before = try Data(contentsOf: m4a)
        precondition(!bloodRewrap(folder.appending(path: "none.aac"), to: m4a))
        try Data("not sound at all".utf8).write(to: folder.appending(path: "bad.aac"))
        _ = bloodRewrap(folder.appending(path: "bad.aac"), to: folder.appending(path: "bad.m4a"))
        precondition(!bloodRewrap(aac, to: folder.appending(path: "no-folder/a.m4a")))
        let after = try Data(contentsOf: m4a)
        precondition(after == before)
        precondition(FileManager.default.fileExists(atPath: aac.path))
        print("✓ nothing lost where it cannot be written")
    }
}
