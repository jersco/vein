import Compression
import Foundation

/// Reads the pixels of a PNG file as they are in it, colors not multiplied by their alpha, which ImageIO on an iPhone
/// does not give. Only the plain kind with alpha: 8 bits a channel and not interlaced. `nil` for any other.
/// `scripts/test/png-test.sh` tries it.
enum PNGPixels {
    static func read(_ file: Data) -> [UInt8]? {
        let file = [UInt8](file)
        guard file.count > 33, file.starts(with: [137, 80, 78, 71, 13, 10, 26, 10]) else { return nil }
        func long(_ at: Int) -> Int { Int(file[at]) << 24 | Int(file[at + 1]) << 16 | Int(file[at + 2]) << 8 | Int(file[at + 3]) }
        let width = long(16), height = long(20)
        guard (1...4096).contains(width), (1...4096).contains(height), file[24] == 8, file[25] == 6, file[26] == 0, file[27] == 0, file[28] == 0 else { return nil }
        var packed: [UInt8] = [], at = 8
        while at + 12 <= file.count {
            let count = long(at)
            guard at + 12 + count <= file.count else { return nil }
            if file[at + 4..<at + 8].elementsEqual("IDAT".utf8) { packed += file[at + 8..<at + 8 + count] }
            at += 12 + count
        }
        // Each row begins with the way it was filtered. The data has two bytes before what Apple calls zlib.
        let across = width * 4, size = (across + 1) * height
        guard packed.count > 2 else { return nil }
        var rows = [UInt8](repeating: 0, count: size)
        guard packed.withUnsafeBufferPointer({ compression_decode_buffer(&rows, size, $0.baseAddress! + 2, $0.count - 2, nil, COMPRESSION_ZLIB) }) == size else { return nil }
        var out = [UInt8](repeating: 0, count: across * height)
        let known = rows.withUnsafeBufferPointer { from in
            out.withUnsafeMutableBufferPointer { to -> Bool in
                for y in 0..<height {
                    let row = y * across, coded = y * (across + 1) + 1, way = from[coded - 1]
                    guard way <= 4 else { return false }
                    for x in 0..<across {
                        let left = x < 4 ? 0 : Int(to[row + x - 4]), up = y == 0 ? 0 : Int(to[row + x - across])
                        var add = 0
                        switch way {
                        case 1: add = left
                        case 2: add = up
                        case 3: add = (left + up) / 2
                        case 4:
                            let corner = x < 4 || y == 0 ? 0 : Int(to[row + x - across - 4])
                            let a = abs(up - corner), b = abs(left - corner), c = abs(left + up - 2 * corner)
                            add = a <= b && a <= c ? left : b <= c ? up : corner
                        default: break
                        }
                        to[row + x] = from[coded + x] &+ UInt8(add)
                    }
                }
                return true
            }
        }
        return known ? out : nil
    }
}
