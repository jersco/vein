@preconcurrency import AVFoundation
import ImageIO
import UIKit
import UniformTypeIdentifiers

final class CameraPlugin: Plugin, CameraCalls, CameraViews, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    fileprivate weak var picture: LiveCamera?
    func shoot() throws {
        guard let picture else { throw Failure(.unavailable, "No live camera is on screen.") }
        picture.shoot()
    }
    func record() async throws {
        guard let picture else { throw Failure(.unavailable, "No live camera is on screen.") }
        try await picture.record()
    }
    func finish() throws {
        guard let picture else { throw Failure(.unavailable, "No live camera is on screen.") }
        try picture.finish()
    }
    func preview() -> any CameraPreviewView { CameraView() }
    override func live() -> LivePicture? {
        let made = LiveCamera(self)
        picture = made
        return made
    }

    func here() async throws -> CameraEvent { .here(AVCaptureDevice.default(for: .video) == nil ? .noneHere : .yes) }
    func access() async throws -> CameraEvent {
        let may: NativeAccess = switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .notDetermined: .canAsk
        case .authorized: .allowed
        case .restricted: .forbidden
        default: .settingsOnly
        }
        return .access(may)
    }
    func ask() async throws -> CameraEvent {
        _ = await AVCaptureDevice.requestAccess(for: .video)
        return try await access()
    }

    // The camera app, for one photo or one video.
    private var waiting: CheckedContinuation<CameraEvent, any Error>?
    func take() async throws -> CameraEvent { try await app { $0.cameraCaptureMode = .photo } }
    func takeVideo(seconds: Int) async throws -> CameraEvent {
        // Asking a camera for a kind it does not have is not an error it returns: it ends the app. The simulator's has no video.
        let movies = UIImagePickerController.availableMediaTypes(for: .camera)?.contains(UTType.movie.identifier) == true
        guard !UIImagePickerController.isSourceTypeAvailable(.camera) || movies else { throw Failure(.unavailable, "This camera cannot record video.") }
        return try await app { camera in
            camera.mediaTypes = [UTType.movie.identifier]
            camera.cameraCaptureMode = .video
            camera.videoQuality = .typeHigh
            if seconds > 0 { camera.videoMaximumDuration = TimeInterval(seconds) }
        }
    }
    private func app(_ set: (UIImagePickerController) -> Void) async throws -> CameraEvent {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else { throw Failure(.unavailable, "This device has no camera.") }
        guard await AVCaptureDevice.requestAccess(for: .video) else { throw Failure(.denied, "The app may not use the camera.") }
        try needsWindow()
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        let camera = UIImagePickerController()
        camera.sourceType = .camera
        camera.delegate = self
        set(camera)
        // One at a time: whoever still waited for one hears that nothing came of it.
        nothing()
        return try await withCheckedThrowingContinuation { done in
            waiting = done
            screen.present(camera, animated: true)
        }
    }
    private func nothing() { answered(.failure(Failure(.cancelled, "Nothing was taken."))) }
    private func answered(_ with: Result<CameraEvent, any Error>) {
        waiting?.resume(with: with)
        waiting = nil
    }
    func imagePickerController(_ camera: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        camera.dismiss(animated: true)
        let film = info[.mediaURL] as? URL
        let path = "tmp:camera-\(UUID().uuidString).\(film.map { $0.pathExtension.isEmpty ? "mov" : $0.pathExtension } ?? "jpg")", to = BloodFiles.url(path)
        do {
            try FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
            if let film { try FileManager.default.moveItem(at: film, to: to) }
            else if let data = (info[.originalImage] as? UIImage)?.jpegData(compressionQuality: 0.9) { try data.write(to: to) }
            else { return nothing() }
        } catch { return answered(.failure(Failure(.failed, error.localizedDescription))) }
        answered(.success(film == nil ? CameraPlugin.photo(path) : .video(path)))
    }
    func imagePickerControllerDidCancel(_ camera: UIImagePickerController) {
        camera.dismiss(animated: true)
        nothing()
    }

    /// A photo's answer: where it is, and its size the way up it is shown.
    static func photo(_ path: String) -> CameraEvent {
        var wide = 0, high = 0
        if let source = CGImageSourceCreateWithURL(BloodFiles.url(path) as CFURL, nil), let about = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] {
            let w = about[kCGImagePropertyPixelWidth] as? Int ?? 0, h = about[kCGImagePropertyPixelHeight] as? Int ?? 0
            (wide, high) = (about[kCGImagePropertyOrientation] as? Int ?? 1) >= 5 ? (h, w) : (w, h)
        }
        return .photo(path: path, width: wide, height: high)
    }
}

/// The camera itself, for the view and for the picture that Blood draws.
@MainActor private final class Lens: NSObject, AVCaptureMetadataOutputObjectsDelegate, AVCapturePhotoCaptureDelegate, AVCaptureFileOutputRecordingDelegate {
    // Used only on `queue`, apart from what AVFoundation lets any thread do.
    nonisolated(unsafe) let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "blood.camera"), photo = AVCapturePhotoOutput(), scanner = AVCaptureMetadataOutput()
    private var allowed = false, open = true, front: Bool?, code = "", torch = false, codes = false
    /// True while the view is away and the session is stopped: `resume` starts it again. `stop` is for good.
    private var paused = false
    /// True while a `start` is still on its way, so that nothing starts it twice at once.
    private var starting = false
    /// Which camera the session was set up for, against the front last asked for.
    private var configuredFront: Bool?
    private var flash = CameraFlash.off, zoom = 1.0
    /// Frames for Blood, where someone wants them.
    private let frames: AVCaptureVideoDataOutput?
    fileprivate let tell: (CameraEvent) -> Void

    init(frames: AVCaptureVideoDataOutput? = nil, tell: @escaping (CameraEvent) -> Void) {
        self.frames = frames
        self.tell = tell
        super.init()
        // The app's sound has one owner: the camera is not to set it by itself.
        session.automaticallyConfiguresApplicationAudioSession = false
    }

    func set(front: Bool, torch: Bool, codes: Bool, flash: CameraFlash, zoom: Double) {
        self.torch = torch
        self.codes = codes
        self.flash = flash
        self.zoom = zoom
        if self.front != front { self.front = front; if !paused { start() } } else if allowed { scan(); adjust() }
    }
    func shoot() {
        guard allowed, let c = photo.connection(with: .video), c.isActive else { return }
        level(c)
        // HEVC where the phone makes it, else the JPEG that the usual settings give.
        let settings = photo.availablePhotoCodecTypes.contains(.hevc) ? AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.hevc]) : AVCapturePhotoSettings()
        let burst: AVCaptureDevice.FlashMode = switch flash { case .off: .off; case .on: .on; case .auto: .auto }
        if photo.supportedFlashModes.contains(burst) { settings.flashMode = burst }
        photo.capturePhoto(with: settings, delegate: self)
    }
    /// Let go for good: what is still starting stays off, and `resume` will not bring it back.
    func stop() { open = false; paused = true; film?.stopRecording(); let s = session; queue.async { s.stopRunning() } }
    /// The view is away: the session stops, and `resume` starts it again with the values last set.
    func pause() { paused = true; film?.stopRecording(); let s = session; queue.async { s.stopRunning() } }
    /// The view is back: the session runs again, with no second start while one is still on its way.
    func resume() {
        guard open, front != nil else { return }
        paused = false
        if starting { return }
        if allowed, front == configuredFront {
            scan(); adjust()
            let s = session
            queue.async { s.startRunning() }
        } else { start() }
    }

    /// Apple's view of the camera, where there is one: it is turned as the phone is held.
    var shown: AVCaptureVideoPreviewLayer?
    /// Which way up the camera in use is, by gravity: a phone held sideways takes a picture that is level, also where the
    /// app itself never turns.
    private var upright: AVCaptureDevice.RotationCoordinator?, watched: NSKeyValueObservation?
    private func follow(_ camera: AVCaptureDevice) {
        let coordinator = AVCaptureDevice.RotationCoordinator(device: camera, previewLayer: shown)
        upright = coordinator
        watched = shown == nil ? nil : coordinator.observe(\.videoRotationAngleForHorizonLevelPreview, options: [.initial, .new]) { [weak self] found, _ in
            // Apple says that these arrive on the main queue.
            MainActor.assumeIsolated {
                let angle = found.videoRotationAngleForHorizonLevelPreview
                if let c = self?.shown?.connection, c.isVideoRotationAngleSupported(angle) { c.videoRotationAngle = angle }
            }
        }
    }
    /// Turns what goes into a file so that it is level.
    private func level(_ c: AVCaptureConnection) {
        let angle = upright?.videoRotationAngleForHorizonLevelCapture ?? held
        if c.isVideoRotationAngleSupported(angle) { c.videoRotationAngle = angle }
    }

    /// Added to the camera for one video, with the microphone where the app declares it.
    private var film: AVCaptureMovieFileOutput?, ear: AVCaptureDeviceInput?, listening: AudioHold?
    func record() async throws {
        guard allowed else { throw Failure(.unavailable, "The camera is not ready.") }
        let declared = Bundle.main.object(forInfoDictionaryKey: "NSMicrophoneUsageDescription") != nil
        var sound = false
        if declared { sound = await AVCaptureDevice.requestAccess(for: .audio) }
        guard film == nil else { throw Failure(.unavailable, "It is recording already.") }
        // A call or an alarm ends the video, with what there is.
        if sound { listening = try AudioHold(.microphone) { [weak self] word in if word == .end { try? self?.finish() } } }
        let out = AVCaptureMovieFileOutput()
        session.beginConfiguration()
        // A photo's size is not one a video can have.
        if session.canSetSessionPreset(.high) { session.sessionPreset = .high }
        if sound, let mic = AVCaptureDevice.default(for: .audio), let input = try? AVCaptureDeviceInput(device: mic), session.canAddInput(input) {
            session.addInput(input)
            ear = input
        }
        guard session.canAddOutput(out) else {
            put(back: out)
            session.commitConfiguration()
            throw Failure(.unavailable, "This camera cannot record while it shows.")
        }
        session.addOutput(out)
        film = out
        if let c = out.connection(with: .video) { level(c) }
        session.commitConfiguration()
        // Another preset takes the zoom back to 1.
        adjust()
        out.startRecording(to: URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("camera-\(UUID().uuidString).mov"), recordingDelegate: self)
    }
    func finish() throws {
        guard let film else { throw Failure(.unavailable, "Nothing is being recorded.") }
        film.stopRecording()
    }
    private func put(back out: AVCaptureMovieFileOutput) {
        if session.outputs.contains(out) { session.removeOutput(out) }
        if let ear { session.removeInput(ear) }
        ear = nil
        listening?.release()
        listening = nil
        if frames != nil, session.canSetSessionPreset(.photo) { session.sessionPreset = .photo }
    }
    private func filmed(_ from: URL, _ words: String?) {
        if let film { session.beginConfiguration(); put(back: film); session.commitConfiguration(); adjust() }
        film = nil
        let path = "tmp:\(from.lastPathComponent)"
        do {
            if let words { throw Failure(.failed, words) }
            try FileManager.default.moveItem(at: from, to: BloodFiles.url(path))
            tell(.video(path))
        } catch let e as Failure { tell(.failed(e)) } catch { problem(.failed, error.localizedDescription) }
    }
    nonisolated func fileOutput(_ output: AVCaptureFileOutput, didStartRecordingTo at: URL, from connections: [AVCaptureConnection]) {
        DispatchQueue.main.async { self.tell(.recording) }
    }
    nonisolated func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo at: URL, from connections: [AVCaptureConnection], error: (any Error)?) {
        // An error that says the file was still finished is a video all the same, such as when the disk filled up.
        let kept = (error as NSError?)?.userInfo[AVErrorRecordingSuccessfullyFinishedKey] as? Bool ?? (error == nil)
        let words = kept ? nil : error?.localizedDescription
        DispatchQueue.main.async { self.filmed(at, words) }
    }
    func problem(_ code: Failure.Code, _ words: String) { tell(.failed(Failure(code, words))) }
    func took(_ data: Data) {
        // The name says what is in the file.
        let kind = CGImageSourceCreateWithData(data as CFData, nil).flatMap { CGImageSourceGetType($0) } as String?
        let path = "tmp:camera-\(UUID().uuidString).\(kind == UTType.heic.identifier ? "heic" : "jpg")"
        do { try data.write(to: BloodFiles.url(path)); tell(CameraPlugin.photo(path)) } catch { problem(.failed, error.localizedDescription) }
    }

    private func start() {
        starting = true
        Task {
            defer { starting = false }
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
            follow(camera)
            configuredFront = camera.position == .front
            allowed = true
            adjust()
            tell(.opened(mostZoom: camera.maxAvailableVideoZoomFactor, flash: camera.hasFlash, torch: camera.hasTorch))
            let s = session, away = paused
            queue.async { if !away { s.startRunning() } }
        }
    }

    private var turned: CGFloat?
    /// Keeps Blood's frames upright as the phone turns. The view's own layer does this by itself.
    func turn() {
        guard let c = frames?.connection(with: .video) else { return }
        let angle = held
        if angle == turned { return }
        turned = angle
        if c.isVideoRotationAngleSupported(angle) { c.videoRotationAngle = angle }
    }
    /// How far to turn the camera's picture to be upright as the phone is held.
    private var held: CGFloat {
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
        return angle
    }
    private func scan() {
        let wanted: [AVMetadataObject.ObjectType] = [.qr, .ean13, .ean8, .code128, .code39, .upce, .pdf417, .aztec, .dataMatrix]
        scanner.metadataObjectTypes = codes ? wanted.filter(scanner.availableMetadataObjectTypes.contains) : []
    }
    /// The light and the zoom, as far as this camera has them.
    private func adjust() {
        guard let camera = (session.inputs.first as? AVCaptureDeviceInput)?.device, (try? camera.lockForConfiguration()) != nil else { return }
        if camera.hasTorch { camera.torchMode = torch ? .on : .off }
        camera.videoZoomFactor = min(max(zoom, camera.minAvailableVideoZoomFactor), camera.maxAvailableVideoZoomFactor)
        camera.unlockForConfiguration()
    }

    nonisolated func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput found: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard let seen = found.first as? AVMetadataMachineReadableCodeObject, let text = seen.stringValue, let kind = Lens.kind(of: seen.type) else { return }
        MainActor.assumeIsolated { if text != code { code = text; tell(.code(NativeBarcode(text: text, kind: kind))) } }
    }
    private nonisolated static func kind(of type: AVMetadataObject.ObjectType) -> NativeBarcodeKind? {
        switch type {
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
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let data = photo.fileDataRepresentation(), words = error?.localizedDescription
        DispatchQueue.main.async {
            guard let data else { return self.problem(.failed, words ?? "The photo was not taken.") }
            self.took(data)
        }
    }
}

/// Apple's own view of the camera, behind Blood's drawing.
private final class CameraView: NativeView, CameraPreviewView {
    private lazy var lens = Lens { [weak self] in self?.say($0) }
    private var shots: Int?
    /// The values of the last update, to run with again when the view comes back into a window.
    private var last: (front: Bool, torch: Bool, codes: Bool, flash: CameraFlash, zoom: Double)?
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .black
        let picture = layer as! AVCaptureVideoPreviewLayer
        picture.session = lens.session
        picture.videoGravity = .resizeAspectFill
        lens.shown = picture
    }
    required init?(coder: NSCoder) { fatalError() }

    func update(front: Bool, torch: Bool, codes: Bool, shots: Int, flash: CameraFlash, zoom: Double) {
        last = (front, torch, codes, flash, zoom)
        lens.set(front: front, torch: torch, codes: codes, flash: flash, zoom: zoom)
        if let before = self.shots, shots > before { lens.shoot() }
        self.shots = shots
    }
    override func willMove(toWindow window: UIWindow?) {
        super.willMove(toWindow: window)
        if window == nil { lens.pause() }
        else if let last { lens.set(front: last.front, torch: last.torch, codes: last.codes, flash: last.flash, zoom: last.zoom); lens.resume() }
    }
}

/// The camera as a picture that Blood draws itself. Frames go from the camera to the graphics card without a copy.
private final class LiveCamera: LivePicture, AVCaptureVideoDataOutputSampleBufferDelegate {
    private let output = AVCaptureVideoDataOutput(), lens: Lens
    private let newest = Newest()
    #if targetEnvironment(simulator)
    private let card = TestCard()
    #endif

    init(_ plugin: Plugin) {
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.alwaysDiscardsLateVideoFrames = true
        lens = Lens(frames: output) { [weak plugin] in plugin?.emit($0) }
        super.init()
        output.setSampleBufferDelegate(self, queue: DispatchQueue(label: "blood.camera.frames", qos: .userInteractive))
    }
    override func update(_ options: [String]) {
        let zoom = options.lazy.compactMap { $0.hasPrefix("zoom=") ? Double($0.dropFirst(5)) : nil }.first.map { $0 / 100 } ?? 1
        #if targetEnvironment(simulator)
        // The test picture can be zoomed, so that a pinch can be tried. It has no flash and no light.
        if card.shows != options.contains("front") { lens.tell(.opened(mostZoom: TestCard.mostZoom, flash: false, torch: false)) }
        card.zoom = min(zoom, TestCard.mostZoom)
        card.start(front: options.contains("front")) { [weak self] in self?.show($0) }
        #else
        let flash: CameraFlash = options.contains("flash") ? .on : options.contains("auto") ? .auto : .off
        lens.set(front: options.contains("front"), torch: options.contains("torch"), codes: options.contains("codes"), flash: flash, zoom: zoom)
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
        if let data = card.photo() { lens.took(data) }
        #else
        lens.shoot()
        #endif
    }
    func record() async throws {
        #if targetEnvironment(simulator)
        throw Failure(.unavailable, "The simulator has no camera to record with.")
        #else
        try await lens.record()
        #endif
    }
    func finish() throws { try lens.finish() }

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
    static let mostZoom = 4.0
    var zoom = 1.0
    /// Which side it shows, while it runs.
    var shows: Bool? { link == nil ? nil : front }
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
        c.translateBy(x: w / 2, y: h / 2)
        c.scaleBy(x: zoom, y: zoom)
        c.translateBy(x: -w / 2, y: -h / 2)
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
