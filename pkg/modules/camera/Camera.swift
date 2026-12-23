@preconcurrency import AVFoundation
import UIKit

final class CameraModule: Module {
    fileprivate weak var picture: LiveCamera?
    override func setup() {
        on("shoot") { [unowned self] call in
            guard let picture else { return call.fail(.unavailable, "No live camera is on screen.") }
            picture.shoot()
        }
    }
    override func view(_ kind: String) -> NativeView? { kind == "preview" ? CameraView() : nil }
    override func live() -> LivePicture? {
        let made = LiveCamera(self)
        picture = made
        return made
    }
}

/// The camera itself, for the view and for the picture that Blood draws.
@MainActor private final class Lens: NSObject, AVCaptureMetadataOutputObjectsDelegate, AVCapturePhotoCaptureDelegate {
    // Used only on `queue`, apart from what AVFoundation lets any thread do.
    nonisolated(unsafe) let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "blood.camera"), photo = AVCapturePhotoOutput(), scanner = AVCaptureMetadataOutput()
    private var allowed = false, open = true, front: Bool?, code = "", torch = false, codes = false
    /// Frames for Blood, where someone wants them.
    private let frames: AVCaptureVideoDataOutput?
    private let tell: (String, (inout PacketWriter) -> Void) -> Void

    init(frames: AVCaptureVideoDataOutput? = nil, tell: @escaping (String, (inout PacketWriter) -> Void) -> Void) { self.frames = frames; self.tell = tell }

    func set(front: Bool, torch: Bool, codes: Bool) {
        self.torch = torch
        self.codes = codes
        if self.front != front { self.front = front; start() } else if allowed { scan(); light() }
    }
    func shoot() { if allowed, photo.connections.first?.isActive == true { photo.capturePhoto(with: AVCapturePhotoSettings(), delegate: self) } }
    func stop() { open = false; let s = session; queue.async { s.stopRunning() } }
    func problem(_ code: Failure.Code, _ words: String) { tell("problem") { $0.text(code.rawValue); $0.text(words) } }
    func took(_ data: Data, as ending: String) {
        let path = "tmp:camera-\(UUID().uuidString).\(ending)"
        do { try data.write(to: BloodFiles.url(path)); tell("photo") { $0.text(path) } } catch { problem(.failed, error.localizedDescription) }
    }

    private func start() {
        Task {
            guard await AVCaptureDevice.requestAccess(for: .video) else { return problem(.denied, "Camera access is off. You can turn it on in Settings.") }
            guard open else { return }
            guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: front == true ? .front : .back) ?? AVCaptureDevice.default(for: .video),
                  let input = try? AVCaptureDeviceInput(device: camera) else { return problem(.unavailable, "This device has no camera.") }
            session.beginConfiguration()
            // Blood draws sRGB.
            session.automaticallyConfiguresCaptureDeviceForWideColor = frames == nil
            if frames != nil, session.canSetSessionPreset(.photo) { session.sessionPreset = .photo }
            session.inputs.forEach(session.removeInput)
            if session.canAddInput(input) { session.addInput(input) }
            for output in [photo, scanner, frames].compactMap({ $0 }) where !session.outputs.contains(output) && session.canAddOutput(output) { session.addOutput(output) }
            scanner.setMetadataObjectsDelegate(self, queue: .main)
            scan()
            if let c = frames?.connection(with: .video), c.isVideoMirroringSupported {
                c.automaticallyAdjustsVideoMirroring = false
                c.isVideoMirrored = camera.position != .back
            }
            turned = nil
            turn()
            session.commitConfiguration()
            allowed = true
            light()
            let s = session
            queue.async { s.startRunning() }
        }
    }

    private var turned: CGFloat?
    /// Keeps Blood's frames upright as the phone turns. The view's own layer does this by itself.
    func turn() {
        guard let c = frames?.connection(with: .video) else { return }
        #if targetEnvironment(macCatalyst)
        let angle: CGFloat = 0
        #else
        let angle: CGFloat = switch blood_native_surface()?.window?.windowScene?.interfaceOrientation {
        case .landscapeRight: front == true ? 180 : 0
        case .landscapeLeft: front == true ? 0 : 180
        case .portraitUpsideDown: 270
        default: 90
        }
        #endif
        if angle == turned { return }
        turned = angle
        if c.isVideoRotationAngleSupported(angle) { c.videoRotationAngle = angle }
    }
    private func scan() {
        let wanted: [AVMetadataObject.ObjectType] = [.qr, .ean13, .ean8, .code128, .code39, .upce, .pdf417, .aztec, .dataMatrix]
        scanner.metadataObjectTypes = codes ? wanted.filter(scanner.availableMetadataObjectTypes.contains) : []
    }
    private func light() {
        guard let camera = (session.inputs.first as? AVCaptureDeviceInput)?.device, camera.hasTorch, (try? camera.lockForConfiguration()) != nil else { return }
        camera.torchMode = torch ? .on : .off
        camera.unlockForConfiguration()
    }

    nonisolated func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput found: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard let text = (found.first as? AVMetadataMachineReadableCodeObject)?.stringValue else { return }
        MainActor.assumeIsolated { if text != code { code = text; tell("code") { $0.text(text) } } }
    }
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let data = photo.fileDataRepresentation(), words = error?.localizedDescription
        DispatchQueue.main.async {
            guard let data else { return self.problem(.failed, words ?? "The photo was not taken.") }
            self.took(data, as: "heic")
        }
    }
}

/// Apple's own view of the camera, behind Blood's drawing.
private final class CameraView: NativeView {
    private lazy var lens = Lens { [weak self] in self?.say($0, $1) }
    private var shots: Int?
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .black
        let picture = layer as! AVCaptureVideoPreviewLayer
        picture.session = lens.session
        picture.videoGravity = .resizeAspectFill
    }
    required init?(coder: NSCoder) { fatalError() }

    override func update(_ r: PacketReader) {
        lens.set(front: r.flag(), torch: r.flag(), codes: r.flag())
        let shots = r.int()
        if let before = self.shots, shots > before { lens.shoot() }
        self.shots = shots
    }
    override func willMove(toWindow window: UIWindow?) {
        super.willMove(toWindow: window)
        if window == nil { lens.stop() }
    }
}

/// The camera as a picture that Blood draws itself. Frames go from the camera to the graphics card without a copy.
private final class LiveCamera: LivePicture, AVCaptureVideoDataOutputSampleBufferDelegate {
    private let output = AVCaptureVideoDataOutput(), lens: Lens
    private let newest = Newest()
    #if targetEnvironment(simulator)
    private let card = TestCard()
    #endif

    init(_ module: Module) {
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.alwaysDiscardsLateVideoFrames = true
        lens = Lens(frames: output) { [weak module] in module?.emit($0, $1) }
        super.init()
        output.setSampleBufferDelegate(self, queue: DispatchQueue(label: "blood.camera.frames", qos: .userInteractive))
    }
    override func update(_ options: [String]) {
        #if targetEnvironment(simulator)
        card.start(front: options.contains("front")) { [weak self] in self?.show($0) }
        #else
        lens.set(front: options.contains("front"), torch: options.contains("torch"), codes: options.contains("codes"))
        #endif
    }
    override func stop() {
        #if targetEnvironment(simulator)
        card.stop()
        #endif
        lens.stop()
    }
    func shoot() {
        #if targetEnvironment(simulator)
        if let data = card.photo() { lens.took(data, as: "jpg") }
        #else
        lens.shoot()
        #endif
    }

    nonisolated func captureOutput(_ output: AVCaptureOutput, didOutput sample: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let frame = CMSampleBufferGetImageBuffer(sample), newest.put(frame) else { return }
        DispatchQueue.main.async {
            if let frame = self.newest.take() { self.show(frame) }
            self.lens.turn()
        }
    }
}

/// The newest frame. A busy main thread gets this one, not all it missed.
private final class Newest: @unchecked Sendable {
    private let lock = NSLock()
    private var frame: CVPixelBuffer?
    /// True when nobody is on the way to take one yet.
    func put(_ f: CVPixelBuffer) -> Bool { lock.withLock { defer { frame = f }; return frame == nil } }
    func take() -> CVPixelBuffer? { lock.withLock { defer { frame = nil }; return frame } }
}

#if targetEnvironment(simulator)
/// The simulator has no camera. This moves, so everything around it can be tried.
@MainActor private final class TestCard: NSObject {
    private var link: CADisplayLink?, pool: CVPixelBufferPool?, front = false, show: (CVPixelBuffer) -> Void = { _ in }
    private let size = CGSize(width: 720, height: 960)

    func start(front: Bool, show: @escaping (CVPixelBuffer) -> Void) {
        self.front = front
        self.show = show
        if link != nil { return }
        CVPixelBufferPoolCreate(nil, nil, [kCVPixelBufferPixelFormatTypeKey: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey: Int(size.width), kCVPixelBufferHeightKey: Int(size.height), kCVPixelBufferIOSurfacePropertiesKey: [:], kCVPixelBufferMetalCompatibilityKey: true] as CFDictionary, &pool)
        link = CADisplayLink(target: self, selector: #selector(tick))
        link?.preferredFramesPerSecond = 30
        link?.add(to: .main, forMode: .common)
    }
    func stop() { link?.invalidate(); link = nil }
    func photo() -> Data? { UIGraphicsImageRenderer(size: size, format: { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }()).jpegData(withCompressionQuality: 0.9) { paint($0.cgContext) } }

    @objc private func tick() {
        var made: CVPixelBuffer?
        guard let pool, CVPixelBufferPoolCreatePixelBuffer(nil, pool, &made) == kCVReturnSuccess, let frame = made else { return }
        CVPixelBufferLockBaseAddress(frame, [])
        if let c = CGContext(data: CVPixelBufferGetBaseAddress(frame), width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(frame),
                             space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) {
            c.translateBy(x: 0, y: size.height)
            c.scaleBy(x: 1, y: -1)
            UIGraphicsPushContext(c)
            paint(c)
            UIGraphicsPopContext()
        }
        CVPixelBufferUnlockBaseAddress(frame, [])
        show(frame)
    }
    private func paint(_ c: CGContext) {
        let t = CACurrentMediaTime(), (w, h) = (size.width, size.height)
        let sky = front ? [UIColor(red: 0.98, green: 0.62, blue: 0.42, alpha: 1), UIColor(red: 0.55, green: 0.2, blue: 0.5, alpha: 1)] : [UIColor(red: 0.45, green: 0.75, blue: 0.98, alpha: 1), UIColor(red: 0.1, green: 0.3, blue: 0.62, alpha: 1)]
        c.drawLinearGradient(CGGradient(colorsSpace: nil, colors: sky.map(\.cgColor) as CFArray, locations: [0, 1])!, start: .zero, end: CGPoint(x: 0, y: h), options: [])
        for i in 0..<4 {
            let k = Double(i), x = w * (0.5 + 0.42 * sin(t * (0.5 + k * 0.17) + k * 1.9)), y = h * (0.5 + 0.4 * cos(t * (0.42 + k * 0.13) + k * 2.3)), r = 70 + k * 22
            UIColor(hue: 0.12 + k * 0.21, saturation: 0.75, brightness: 1, alpha: 0.95).setFill()
            c.fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
        }
        UIColor.white.withAlphaComponent(0.35).setFill()
        for i in 0..<12 { c.fill(CGRect(x: (Double(i) * 80 + t * 60).truncatingRemainder(dividingBy: 960) - 120, y: h * 0.78, width: 34, height: h * 0.22)) }
        let words = NSAttributedString(string: front ? "Test picture, front" : "Test picture, back", attributes: [.font: UIFont.systemFont(ofSize: 44, weight: .bold), .foregroundColor: UIColor.white])
        words.draw(at: CGPoint(x: (w - words.size().width) / 2, y: h * 0.46))
    }
}
#endif
