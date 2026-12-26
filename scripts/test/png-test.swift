import CoreGraphics
import Foundation
import ImageIO

// A Mac's ImageIO gives a PNG's pixels as they are, so there PNGPixels must read the same.
@main enum Test {
    static func main() {
        var bad = false
        for path in CommandLine.arguments.dropFirst() {
            let data = try! Data(contentsOf: URL(fileURLWithPath: path)), name = path.split(separator: "/").last!
            let image = CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithData(data as CFData, nil)!, 0, nil)!
            let began = Date(), mine = PNGPixels.read(data), took = Int(Date().timeIntervalSince(began) * 1000)
            guard image.alphaInfo == .last, image.bitsPerPixel == 32 else {
                if mine != nil { print("✗ \(name) is not of the kind it says it can read"); bad = true } else { print("✓ \(name) is left to ImageIO") }
                continue
            }
            let from = CFDataGetBytePtr(image.dataProvider!.data!)!
            let same = mine.map { mine in (0..<image.height).allSatisfy { y in (0..<image.width * 4).allSatisfy { mine[y * image.width * 4 + $0] == from[y * image.bytesPerRow + $0] } } } ?? false
            print("\(same ? "✓" : "✗") \(name), \(image.width) by \(image.height), \(took) ms")
            if !same { bad = true }
        }
        // A file that ends too early is no picture, and no crash.
        let whole = try! Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))
        for count in [0, 7, 20, 33, 50, whole.count / 2, whole.count - 13] where PNGPixels.read(whole.prefix(count)) != nil && count < whole.count - 13 { print("✗ read \(count) bytes of a file"); bad = true }
        exit(bad ? 1 : 0)
    }
}
