import AudioToolbox
import Foundation

/// A recording is written as AAC with a header on every frame (ADTS), which plays to its last frame however it was cut
/// off, where an .m4a that was never closed does not play at all. This makes the .m4a of it: the same sound, not
/// encoded again. False when it could not: `to` is then as it was, and `from` is left alone.
func bloodRewrap(_ from: URL, to: URL) -> Bool {
    var input: AudioFileID?
    guard AudioFileOpenURL(from as CFURL, .readPermission, kAudioFileAAC_ADTSType, &input) == noErr, let input else { return false }
    defer { AudioFileClose(input) }
    var format = AudioStreamBasicDescription()
    var size = UInt32(MemoryLayout.size(ofValue: format))
    guard AudioFileGetProperty(input, kAudioFilePropertyDataFormat, &size, &format) == noErr else { return false }

    // Beside it first, so that what is at `to` is only ever a whole file.
    let part = to.appendingPathExtension("part")
    var made: AudioFileID?
    guard AudioFileCreateWithURL(part as CFURL, kAudioFileM4AType, &format, .eraseFile, &made) == noErr, let output = made else { return false }
    var whole = copy(input, to: output, format)
    // What is still in memory goes to the disk here, so a full one can say so only now.
    whole = AudioFileClose(output) == noErr && whole
    whole = whole && rename(part.path, to.path) == 0
    if !whole { try? FileManager.default.removeItem(at: part) }
    return whole
}

private func copy(_ input: AudioFileID, to output: AudioFileID, _ format: AudioStreamBasicDescription) -> Bool {
    var cookieSize: UInt32 = 0
    if AudioFileGetPropertyInfo(input, kAudioFilePropertyMagicCookieData, &cookieSize, nil) == noErr && cookieSize > 0 {
        var cookie = [UInt8](repeating: 0, count: Int(cookieSize))
        guard AudioFileGetProperty(input, kAudioFilePropertyMagicCookieData, &cookieSize, &cookie) == noErr,
              AudioFileSetProperty(output, kAudioFilePropertyMagicCookieData, cookieSize, cookie) == noErr else { return false }
    }
    var at: Int64 = 0
    var buffer = [UInt8](repeating: 0, count: 1 << 16)
    var descriptions = [AudioStreamPacketDescription](repeating: AudioStreamPacketDescription(), count: 256)
    while true {
        var bytes = UInt32(buffer.count), packets = UInt32(descriptions.count)
        let read = AudioFileReadPacketData(input, false, &bytes, &descriptions, at, &packets, &buffer)
        // A last frame that was cut off ends it, like the end of the file.
        if packets == 0 { if read != noErr && read != kAudioFileEndOfFileError && at == 0 { return false }; break }
        guard AudioFileWritePackets(output, false, bytes, &descriptions, at, &packets, buffer) == noErr else { return false }
        at += Int64(packets)
    }
    // The encoder's lead-in, which ADTS has no place to say: without it the sound starts 48 ms late.
    let frames = at * Int64(format.mFramesPerPacket)
    let lead = min(frames, 2112)
    var table = AudioFilePacketTableInfo(mNumberValidFrames: frames - lead, mPrimingFrames: Int32(lead), mRemainderFrames: 0)
    return at == 0 || AudioFileSetProperty(output, kAudioFilePropertyPacketTableInfo, UInt32(MemoryLayout.size(ofValue: table)), &table) == noErr
}
