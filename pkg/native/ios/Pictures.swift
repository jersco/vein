import ImageIO
import UIKit

/// A picture that moves: the camera, say. Blood draws it like any other picture, so it can be clipped, zoomed, faded and
/// lie under a panel. Subclass it, and return it from your plugin's `live()`. It lasts as long as something on screen shows it.
@MainActor class LivePicture: NSObject {
    fileprivate var slot: UInt32 = 0, host: UInt64 = 0, name = "", open = true

    /// Starts, and comes again whenever the words after `?` in `live:plugin?words` change.
    func update(_ options: [String]) {}
    /// It left the screen.
    func stop() {}

    /// Shows a frame: one 8-bit BGRA plane in an IOSurface, as cameras and video decoders make them. Nothing is copied.
    final func show(_ frame: CVPixelBuffer) { if open { _ = blood_native_frame(host, slot, frame) } }
}

/// Loads the pictures `View.picture` names, away from the main thread, no larger than the screen needs.
@MainActor enum Pictures {
    /// A slot of the app that `host` is: a seat (BloodSeats.inc) has slots of its own.
    private struct Place: Hashable { let host: UInt64, slot: UInt32 }
    private static var running: [Place: Task<Void, Never>] = [:]
    private static var live: [Place: LivePicture] = [:]

    /// How many pictures `host` waits for.
    static func loading(_ host: UInt64) -> Int { running.keys.filter { $0.host == host }.count }

    /// Web pictures stay on disk between launches, for as long as their server allows.
    private static let web: URLSession = {
        let c = URLSessionConfiguration.default
        #if BLOOD_GUEST
        // One project's pictures are not kept where the next one could ask for them.
        c.urlCache = URLCache(memoryCapacity: 16 << 20, diskCapacity: 0)
        #else
        c.urlCache = URLCache(memoryCapacity: 16 << 20, diskCapacity: 256 << 20)
        #endif
        c.httpMaximumConnectionsPerHost = 8
        return URLSession(configuration: c)
    }()

    /// Of `host` alone, or of all but the seats.
    static func stop(of host: UInt64? = nil) {
        let goes = { (p: Place) in host.map { $0 == p.host } ?? !BloodNative.isSeat(p.host) }
        for (place, task) in running where goes(place) { task.cancel(); running[place] = nil }
        for place in Array(live.keys) where goes(place) { end(place) }
        #if BLOOD_GUEST
        web.configuration.urlCache?.removeAllCachedResponses()
        #endif
    }

    private static func end(_ place: Place) {
        guard let p = live.removeValue(forKey: place) else { return }
        p.open = false
        p.stop()
        _ = blood_native_picture(p.host, p.slot, 0, 0, nil)
    }

    /// `rest` is `plugin` or `plugin?words,with,commas`.
    private static func start(_ place: Place, _ rest: Substring) -> Bool {
        let parts = rest.split(separator: "?", maxSplits: 1), name = String(parts.first ?? "")
        let options = parts.count > 1 ? parts[1].split(separator: ",").map(String.init) : []
        if let p = live[place], p.name == name { p.update(options); return true }
        end(place)
        guard let p = BloodNative.of(place.host).plugin(name)?.live() else { return false }
        (p.slot, p.host, p.name) = (place.slot, place.host, name)
        live[place] = p
        p.update(options)
        return true
    }

    static func load(host: UInt64, args: PacketReader) {
        let slot = UInt32(args.int()), source = args.text(), w = args.num(), h = args.num()
        let place = Place(host: host, slot: slot)
        running.removeValue(forKey: place)?.cancel()
        if source.hasPrefix("live:"), start(place, source.dropFirst(5)) { return }
        end(place)
        if source.isEmpty { _ = blood_native_picture(host, slot, 0, 0, nil); return }
        let scale = UIScreen.main.scale
        running[place] = Task {
            // Off the main thread, and told when this task is cancelled, so that the download stops with it.
            let work = Task.detached(priority: .userInitiated) { () -> (Pixels?, unreached: Bool) in
                let size = CGSize(width: w * scale, height: h * scale)
                let (data, unreached) = await bytes(source, of: host, covering: size)
                guard let data, !Task.isCancelled else { return (nil, unreached) }
                return (Pixels(data, covering: size), false)
            }
            let (pixels, unreached) = await withTaskCancellationHandler { await work.value } onCancel: { work.cancel() }
            if Task.isCancelled { return }
            let ok = pixels?.bytes.withUnsafeBufferPointer { blood_native_picture(host, slot, UInt32(pixels!.width), UInt32(pixels!.height), $0.baseAddress) } ?? false
            // An app in the background takes no events, so this waits until it is back.
            // Without a picture, a height of 1 says the server was not reached, so another try is worth it.
            while !blood_native_pictured(host, slot, ok ? Int32(pixels!.width) : 0, ok ? Int32(pixels!.height) : unreached ? 1 : 0) {
                try? await Task.sleep(for: .milliseconds(200))
                if Task.isCancelled { return }
            }
            running[place] = nil
        }
    }

    private nonisolated static func bytes(_ source: String, of host: UInt64, covering size: CGSize) async -> (Data?, unreached: Bool) {
        if source.hasPrefix("plugin:") {
            let parts = source.dropFirst(7).split(separator: ":", maxSplits: 1).map(String.init)
            return (parts.count == 2 ? await BloodNative.of(host).plugin(parts[0])?.picture(parts[1], covering: size) : nil, false)
        }
        if source.hasPrefix("https:") || source.hasPrefix("http:") {
            guard let url = URL(string: source) else { return (nil, false) }
            do {
                let (data, answer) = try await web.data(from: url)
                return ((answer as? HTTPURLResponse)?.statusCode == 200 ? data : nil, false)
            } catch {
                let lost: [URLError.Code] = [.notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed, .timedOut, .dataNotAllowed, .internationalRoamingOff, .callIsActive]
                return (nil, (error as? URLError).map { lost.contains($0.code) } ?? false)
            }
        }
        return (try? Data(contentsOf: BloodFiles.url(source), options: .mappedIfSafe), false)
    }
}

/// A decoded picture: sRGB, 4 bytes a pixel, straight alpha, as the shader wants it.
private struct Pixels: Sendable {
    let bytes: [UInt8], width: Int, height: Int

    /// Small enough to be quick and large enough to cover `size`, turned the way the camera was held.
    init?(_ data: Data, covering size: CGSize) {
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
              let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              var w = info[kCGImagePropertyPixelWidth] as? Double, var h = info[kCGImagePropertyPixelHeight] as? Double, w > 0, h > 0 else { return nil }
        let turn = info[kCGImagePropertyOrientation] as? Int ?? 1
        if turn >= 5 { swap(&w, &h) }
        let shrink = min(1, max(size.width / w, size.height / h))
        if shrink == 1, turn == 1, let kept = Pixels.untouched(source, data) { self = kept; return }
        let side = min(4096, max(1, (max(w, h) * shrink).rounded(.up)))
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true, kCGImageSourceThumbnailMaxPixelSize: side] as CFDictionary) else { return nil }
        let (width, height) = (image.width, image.height)
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = bytes.withUnsafeMutableBytes { raw -> Bool in
            guard let c = CGContext(data: raw.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            c.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return nil }
        if ![.none, .noneSkipFirst, .noneSkipLast].contains(image.alphaInfo) {
            for i in stride(from: 0, to: bytes.count, by: 4) where bytes[i + 3] != 255 && bytes[i + 3] != 0 {
                let a = Int(bytes[i + 3])
                for k in 0..<3 { bytes[i + k] = UInt8(min(255, (Int(bytes[i + k]) * 255 + a / 2) / a)) }
            }
        }
        self.bytes = bytes; self.width = width; self.height = height
    }

    private init(bytes: [UInt8], width: Int, height: Int) { self.bytes = bytes; self.width = width; self.height = height }

    /// The file's own pixels, where nothing has to be done to them. Drawing into a context multiplies colors by their
    /// alpha, which loses the color of what is nearly clear, and a door's texture may keep something else than opacity there.
    private static func untouched(_ source: CGImageSource, _ file: Data) -> Pixels? {
        guard let image = CGImageSourceCreateImageAtIndex(source, 0, nil), image.width <= 4096, image.height <= 4096,
              image.bitsPerComponent == 8, image.bitsPerPixel == 32, image.colorSpace?.name == CGColorSpace.sRGB else { return nil }
        // An iPhone multiplies a PNG's colors as it reads them, whatever it is asked. It leaves those of a WebP alone.
        if image.alphaInfo == .premultipliedLast { return PNGPixels.read(file).map { Pixels(bytes: $0, width: image.width, height: image.height) } }
        guard image.alphaInfo == .last, image.byteOrderInfo == .orderDefault || image.byteOrderInfo == .order32Big,
              let data = image.dataProvider?.data, let from = CFDataGetBytePtr(data),
              CFDataGetLength(data) >= image.bytesPerRow * image.height else { return nil }
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        bytes.withUnsafeMutableBytes { to in
            for row in 0..<image.height { to.baseAddress!.advanced(by: row * image.width * 4).copyMemory(from: from + row * image.bytesPerRow, byteCount: image.width * 4) }
        }
        return Pixels(bytes: bytes, width: image.width, height: image.height)
    }
}
