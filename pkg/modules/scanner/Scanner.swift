import UIKit
import VisionKit

final class ScannerModule: Module {
    #if !targetEnvironment(macCatalyst)
    private var keeper: Keeper?
    #endif

    override func setup() {
        on("here") { call in
            #if targetEnvironment(macCatalyst)
            let yes = false
            #else
            let yes = VNDocumentCameraViewController.isSupported
            #endif
            call.reply("here") { $0.flag(yes) }
        }
        on("scan") { [unowned self] call in
            #if targetEnvironment(macCatalyst)
            throw Failure(.unavailable, "A Mac has no document scanner.")
            #else
            guard VNDocumentCameraViewController.isSupported, let screen else { throw Failure(.unavailable, "This device cannot scan.") }
            guard keeper == nil else { throw Failure(.failed, "The scanner is open already.") }
            let camera = VNDocumentCameraViewController()
            keeper = Keeper(call, most: call.args.int()) { [weak self] in self?.keeper = nil }
            camera.delegate = keeper
            screen.present(camera, animated: true)
            #endif
        }
    }
}

#if !targetEnvironment(macCatalyst)
/// Hears how the person left the scanner.
@MainActor private final class Keeper: NSObject, @preconcurrency VNDocumentCameraViewControllerDelegate {
    private let call: Call, most: Int, done: () -> Void
    init(_ call: Call, most: Int, done: @escaping () -> Void) { self.call = call; self.most = most; self.done = done }

    private func close(_ camera: VNDocumentCameraViewController, _ paths: [String]) {
        camera.dismiss(animated: true)
        call.reply("pages") { $0.list(paths) { $0.text($1) } }
        done()
    }
    func documentCameraViewController(_ camera: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
        var paths: [String] = []
        let run = UUID().uuidString
        for n in 0..<(most > 0 ? min(most, scan.pageCount) : scan.pageCount) {
            let path = "tmp:scan-\(run)-\(n + 1).jpg", file = BloodFiles.url(path)
            try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            do { try scan.imageOfPage(at: n).jpegData(compressionQuality: 0.85)?.write(to: file) } catch { camera.dismiss(animated: true); call.fail(error); return done() }
            paths.append(path)
        }
        close(camera, paths)
    }
    func documentCameraViewControllerDidCancel(_ camera: VNDocumentCameraViewController) {
        camera.dismiss(animated: true)
        call.fail(.cancelled, "Nothing was scanned.")
        done()
    }
    func documentCameraViewController(_ camera: VNDocumentCameraViewController, didFailWithError error: Error) {
        camera.dismiss(animated: true)
        call.fail(error)
        done()
    }
}
#endif
