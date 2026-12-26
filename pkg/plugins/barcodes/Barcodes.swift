import Foundation
import ImageIO
import Vision

/// Reads the QR and bar codes in a picture with Vision. The answers are those of Barcodes.kt.
final class BarcodesPlugin: Plugin, BarcodesCalls {
    /// One read at a time, on a queue of its own: Vision waits inside for work it starts itself.
    private static let reading = DispatchQueue(label: "barcodes", qos: .userInitiated)

    func read(path: String) async throws -> BarcodesEvent {
        let url = BloodFiles.url(path)
        guard FileManager.default.fileExists(atPath: url.path) else { throw Failure(.missing, "There is no file \(path).") }
        return .codes(try await withCheckedThrowingContinuation { done in
            BarcodesPlugin.reading.async { done.resume(with: Result { try BarcodesPlugin.codes(url) }) }
        })
    }

    private nonisolated static func codes(_ url: URL) throws -> [NativeBarcode] {
        // Upright, and no finer than a code needs: a photo's every pixel takes much memory.
        let how: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 4096]
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil), let picture = CGImageSourceCreateThumbnailAtIndex(source, 0, how as CFDictionary) else {
            throw Failure(.failed, "That picture can't be read.")
        }
        let request = VNDetectBarcodesRequest()
        #if targetEnvironment(simulator)
        // A simulator has no neural engine, which the newer readings need: they find nothing there.
        request.revision = VNDetectBarcodesRequestRevision1
        #endif
        // The kinds the live camera looks for. A UPC-A is found as the EAN-13 it is, with a 0 in front.
        request.symbologies = [.qr, .ean13, .ean8, .upce, .code39, .code128, .pdf417, .aztec, .dataMatrix]
        try VNImageRequestHandler(cgImage: picture).perform([request])
        return (request.results ?? []).compactMap { found in
            guard let text = found.payloadStringValue, let kind = kind(of: found.symbology) else { return nil }
            return NativeBarcode(text: text, kind: kind)
        }
    }

    private nonisolated static func kind(of symbology: VNBarcodeSymbology) -> NativeBarcodeKind? {
        switch symbology {
        case .qr: .qr
        case .ean13: .ean13
        case .ean8: .ean8
        case .upce: .upcE
        case .code39: .code39
        case .code128: .code128
        case .pdf417: .pdf417
        case .aztec: .aztec
        case .dataMatrix: .dataMatrix
        default: nil
        }
    }
}
