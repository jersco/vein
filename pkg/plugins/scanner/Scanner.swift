import UIKit
import VisionKit

final class ScannerPlugin: Plugin, ScannerCalls {
    #if !targetEnvironment(macCatalyst)
    private var keeper: Keeper?
    #endif

    func here() async throws -> ScannerEvent {
        #if targetEnvironment(macCatalyst)
        return .here(.noneHere)
        #else
        return .here(VNDocumentCameraViewController.isSupported ? .yes : .noneHere)
        #endif
    }
    func scan(most: Int) async throws -> ScannerEvent {
        #if targetEnvironment(macCatalyst)
        throw Failure(.unavailable, "A Mac has no document scanner.")
        #else
        try needsWindow()
        guard VNDocumentCameraViewController.isSupported, let screen else { throw Failure(.unavailable, "This device cannot scan.") }
        guard keeper == nil else { throw Failure(.failed, "The scanner is open already.") }
        let camera = VNDocumentCameraViewController()
        return try await withCheckedThrowingContinuation { done in
            keeper = Keeper(done, most: most) { [weak self] in self?.keeper = nil }
            camera.delegate = keeper
            screen.present(camera, animated: true)
        }
        #endif
    }
}

#if !targetEnvironment(macCatalyst)
/// Hears how the person left the scanner.
@MainActor private final class Keeper: NSObject, @preconcurrency VNDocumentCameraViewControllerDelegate {
    private let call: CheckedContinuation<ScannerEvent, Error>, most: Int, done: () -> Void
    init(_ call: CheckedContinuation<ScannerEvent, Error>, most: Int, done: @escaping () -> Void) { self.call = call; self.most = most; self.done = done }

    private func close(_ camera: VNDocumentCameraViewController, _ result: Result<ScannerEvent, Error>) {
        camera.dismiss(animated: true)
        call.resume(with: result)
        done()
    }
    func documentCameraViewController(_ camera: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
        var paths: [String] = []
        let run = UUID().uuidString
        for n in 0..<(most > 0 ? min(most, scan.pageCount) : scan.pageCount) {
            let path = "tmp:scan-\(run)-\(n + 1).jpg", file = BloodFiles.url(path)
            try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            do { try scan.imageOfPage(at: n).jpegData(compressionQuality: 0.85)?.write(to: file) } catch { return close(camera, .failure(error)) }
            paths.append(path)
        }
        close(camera, .success(.pages(paths)))
    }
    func documentCameraViewControllerDidCancel(_ camera: VNDocumentCameraViewController) { close(camera, .failure(Failure(.cancelled, "Nothing was scanned."))) }
    func documentCameraViewController(_ camera: VNDocumentCameraViewController, didFailWithError error: Error) { close(camera, .failure(error)) }
}
#endif
