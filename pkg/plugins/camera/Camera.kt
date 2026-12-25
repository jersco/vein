package blood

import android.Manifest
import android.annotation.SuppressLint
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.ImageFormat
import android.graphics.Matrix
import android.graphics.SurfaceTexture
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CameraMetadata
import android.hardware.camera2.CaptureRequest
import android.hardware.camera2.params.OutputConfiguration
import android.hardware.camera2.params.SessionConfiguration
import android.content.ClipData
import android.content.Intent
import android.graphics.BitmapFactory
import android.media.ExifInterface
import android.provider.MediaStore
import android.media.ImageReader
import android.media.MediaRecorder
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.SystemClock
import android.util.Size
import android.view.Surface
import android.view.TextureView
import java.util.UUID
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

class CameraPlugin : Plugin(), CameraCalls, CameraViews {
    internal var picture: LiveCamera? = null
    private fun shown() = picture ?: throw Failure("unavailable", "No live camera is on screen.")
    override suspend fun shoot() { shown().shoot() }
    override suspend fun record() {
        val camera = shown()
        val declared = context.packageManager.getPackageInfo(context.packageName, PackageManager.GET_PERMISSIONS).requestedPermissions.orEmpty()
        // Sound where the app declares the microphone, and the person allows it.
        camera.record(Manifest.permission.RECORD_AUDIO in declared && allow(Manifest.permission.RECORD_AUDIO))
    }
    override suspend fun finish() { shown().finish() }
    override fun preview(): CameraPreviewView = CameraView(this)
    override fun live(): LivePicture = LiveCamera(this).also { picture = it }

    override suspend fun here(): CameraEvent = CameraEvent.Here(if (context.packageManager.hasSystemFeature(PackageManager.FEATURE_CAMERA_ANY)) NativeHere.Yes else NativeHere.NoneHere)
    override suspend fun access(): CameraEvent = CameraEvent.Access(when {
        has(Manifest.permission.CAMERA) -> NativeAccess.Allowed
        canAsk(Manifest.permission.CAMERA) -> NativeAccess.CanAsk
        else -> NativeAccess.SettingsOnly
    })
    override suspend fun ask(): CameraEvent { allow(Manifest.permission.CAMERA); return access() }

    override suspend fun take(): CameraEvent {
        val path = shot("jpg", Intent(MediaStore.ACTION_IMAGE_CAPTURE))
        return aside { photo(path) }
    }
    override suspend fun takeVideo(seconds: Long): CameraEvent {
        val camera = Intent(MediaStore.ACTION_VIDEO_CAPTURE)
        if (seconds > 0) camera.putExtra(MediaStore.EXTRA_DURATION_LIMIT, seconds.toInt())
        return CameraEvent.Video(shot("mp4", camera))
    }
    /** Sends the camera app to write one file, and waits for it. */
    private suspend fun shot(kind: String, camera: Intent): String {
        // An app that names the camera permission has to have it, even to open the camera app.
        if (!allow(Manifest.permission.CAMERA)) throw Failure("denied", "The app may not use the camera.")
        val path = "tmp:camera-${UUID.randomUUID()}.$kind"
        files.write(path, ByteArray(0))
        val at = files.share(path)
        camera.putExtra(MediaStore.EXTRA_OUTPUT, at).apply { clipData = ClipData.newRawUri("", at); addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION) }
        if (visit(camera) == null || files.at(path).length() == 0L) throw Failure("cancelled", "Nothing was taken.")
        return path
    }
    /** A photo's answer: where it is, and its size the way up it is shown. */
    internal fun photo(path: String): CameraEvent {
        val at = files.at(path).path; val size = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(at, size)
        val turned = try { ExifInterface(at).getAttributeInt(ExifInterface.TAG_ORIENTATION, 1) >= 5 } catch (_: java.io.IOException) { false }
        val (w, h) = if (turned) size.outHeight to size.outWidth else size.outWidth to size.outHeight
        return CameraEvent.Photo(path, maxOf(0, w).toLong(), maxOf(0, h).toLong())
    }
}

/** The camera itself, for the view and for the picture that Blood draws. */
internal class Lens(private val plugin: Plugin, private val tell: (CameraEvent) -> Unit) {
    private val manager = plugin.activity.getSystemService(CameraManager::class.java)
    private val thread = HandlerThread("camera").apply { start() }
    private val aside = Handler(thread.looper)
    private val main = plugin.native.view.later
    private var front: Boolean? = null; private var torch = false; private var open = true; private var turn = 0
    // Codes are read on a thread of their own, from grey frames the camera sends beside the live picture.
    private val scanning = HandlerThread("codes").apply { start() }
    private val looking = Handler(scanning.looper)
    @Volatile private var codes = false
    private var grey: ImageReader? = null; private var frame = Size(1280, 960)
    /** The surface of `grey` while the camera sends to it. */
    private var greyed: Surface? = null
    private var device: CameraDevice? = null; private var session: CameraCaptureSession? = null; private var photo: ImageReader? = null; private var surface: Surface? = null
    private var target: SurfaceTexture? = null
    /** The size of a frame as the camera makes it, before it is turned upright. */
    var size = Size(1440, 1080); private set
    /** How far the camera is turned from the phone's natural way up, in degrees. */
    var angle = 90; private set
    var mirrored = false; private set
    /** Runs when the size, the angle or the camera changed. */
    var changed: () -> Unit = {}

    private fun problem(code: String, words: String) = main.post { tell(CameraEvent.Failed(Failure(code, words))) }
    fun set(to: SurfaceTexture?, front: Boolean, torch: Boolean, codes: Boolean) {
        val other = this.codes != codes
        this.torch = torch
        this.codes = codes
        if (codes && reader == null && !warned) { warned = true; problem("unavailable", "To read codes on Android, add a package that reads them, such as `barcodes`, to package.blood.") }
        val still = photo
        if (this.front != front || target !== to) { this.front = front; target = to; start() }
        // While it records, the frames for codes come or go when the recording ends.
        else if (other && recorder == null && session != null && still != null) join(listOf(surface!!, still.surface), turn) {}
        else preview()
    }
    private var warned = false
    /** What reads codes, from a package that provides "codes": it takes a grey picture, its width, height and bytes in a row. */
    @Suppress("UNCHECKED_CAST")
    private val reader by lazy { plugin.provided("codes") as? ((ByteArray, Int, Int, Int) -> String?) }
    private fun start() {
        close()
        val to = target ?: return; val mine = ++turn
        plugin.ask(Manifest.permission.CAMERA) { yes ->
            if (!open || mine != turn) return@ask
            if (!yes) { problem("denied", "Camera access is off. You can turn it on in Settings."); return@ask }
            try { begin(to, mine) } catch (e: Exception) { problem("unavailable", e.message ?: "The camera did not start.") }
        }
    }
    @SuppressLint("MissingPermission")
    private fun begin(to: SurfaceTexture, mine: Int) {
        val wants = if (front == true) CameraMetadata.LENS_FACING_FRONT else CameraMetadata.LENS_FACING_BACK; val all = manager.cameraIdList
        val id = all.find { manager.getCameraCharacteristics(it).get(CameraCharacteristics.LENS_FACING) == wants } ?: all.firstOrNull() ?: throw Failure("unavailable", "This device has no camera.")
        val about = manager.getCameraCharacteristics(id); val sizes = about.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)!!
        // The camera's own shape, large enough for a screen and no larger. A photo has all it can give.
        size = sizes.getOutputSizes(SurfaceTexture::class.java).filter { max(it.width, it.height) <= 1920 }.minByOrNull { abs(it.width * 3 - it.height * 4) * 4 + abs(it.width - 1440) } ?: size
        val still = sizes.getOutputSizes(ImageFormat.JPEG).maxByOrNull { it.width.toLong() * it.height }!!
        // The live picture's shape, and no larger than a code needs.
        frame = sizes.getOutputSizes(ImageFormat.YUV_420_888).filter { max(it.width, it.height) <= 1280 }.minByOrNull { abs(it.width * size.height - it.height * size.width) * 4 + abs(it.width - 1280) } ?: Size(640, 480)
        angle = about.get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 90
        mirrored = about.get(CameraCharacteristics.LENS_FACING) == CameraMetadata.LENS_FACING_FRONT
        to.setDefaultBufferSize(size.width, size.height)
        changed()
        val out = Surface(to); val reader = ImageReader.newInstance(still.width, still.height, ImageFormat.JPEG, 2)
        surface = out
        photo = reader
        reader.setOnImageAvailableListener({ r -> r.acquireLatestImage()?.use { i -> val b = i.planes[0].buffer; val bytes = ByteArray(b.remaining()).also(b::get); took(bytes) } }, aside)
        this.id = id
        manager.openCamera(id, { main.post(it) }, object : CameraDevice.StateCallback() {
            override fun onOpened(d: CameraDevice) {
                if (mine != turn || !open) { d.close(); return }
                device = d
                join(listOf(out, reader.surface), mine) {}
            }
            override fun onDisconnected(d: CameraDevice) { d.close(); if (device === d) { device = null; session = null } }
            override fun onError(d: CameraDevice, code: Int) { d.close(); if (device === d) { device = null; session = null }; problem("unavailable", "The camera stopped.") }
        })
    }
    /** Sends the camera to `outputs`. A new set takes the place of the old one. */
    private fun join(outputs: List<Surface>, mine: Int, then: () -> Unit) {
        val d = device ?: return
        fun setup(to: List<Surface>, frames: Surface?) = SessionConfiguration(SessionConfiguration.SESSION_REGULAR, to.map { OutputConfiguration(it) }, { main.post(it) }, object : CameraCaptureSession.StateCallback() {
            override fun onConfigured(s: CameraCaptureSession) { if (mine == turn && open) { session = s; greyed = frames; preview(); then() } }
            override fun onConfigureFailed(s: CameraCaptureSession) { problem("unavailable", "The camera did not start.") }
        })
        // Not every camera has a stream to spare for codes beside a recording: then they wait until it ends.
        val more = if (codes) reader?.let(::frames) else null
        val wide = more?.let { setup(outputs + it, it) }?.takeIf { runCatching { d.isSessionConfigurationSupported(it) }.getOrDefault(recorder == null) }
        greyed = null
        d.createCaptureSession(wide ?: setup(outputs, null))
    }

    private fun frames(read: (ByteArray, Int, Int, Int) -> String?): Surface {
        grey?.let { return it.surface }
        val from = ImageReader.newInstance(frame.width, frame.height, ImageFormat.YUV_420_888, 2)
        var pixels = ByteArray(0); var last = 0L
        // On the codes thread. Only the newest frame is looked at, and no more than ten a second.
        from.setOnImageAvailableListener({ r ->
            r.acquireLatestImage()?.use { image ->
                val now = SystemClock.elapsedRealtime()
                if (!codes || now - last < 100) return@use
                last = now
                val light = image.planes[0]
                if (pixels.size != light.rowStride * image.height) pixels = ByteArray(light.rowStride * image.height)
                light.buffer.get(pixels, 0, min(light.buffer.remaining(), pixels.size))
                val text = read(pixels, image.width, image.height, light.rowStride) ?: return@use
                main.post { if (open && codes && text != told) { told = text; tell(CameraEvent.Code(text)) } }
            }
        }, looking)
        grey = from
        return from.surface
    }
    /** The code last said: the same one is not said twice running, as on the iPhone. */
    private var told = ""

    private var id = ""
    private var recorder: MediaRecorder? = null; private var film = ""; private var rolling = false
    fun record(sound: Boolean) {
        if (device == null || session == null) throw Failure("unavailable", "The camera is not ready.")
        if (recorder != null) throw Failure("unavailable", "It is recording already.")
        val sizes = manager.getCameraCharacteristics(id).get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)!!.getOutputSizes(MediaRecorder::class.java)
        // The shape of the live picture where the recorder can make it.
        val fit = sizes.filter { max(it.width, it.height) <= 1920 }.minByOrNull { abs(it.width * size.height - it.height * size.width) * 4 + abs(it.width - size.width) } ?: size
        @Suppress("DEPRECATION") val r = if (Build.VERSION.SDK_INT >= 31) MediaRecorder(plugin.context) else MediaRecorder()
        val path = "tmp:camera-${UUID.randomUUID()}.mp4"
        try {
            val file = plugin.files.at(path).apply { parentFile?.mkdirs() }
            if (sound) r.setAudioSource(MediaRecorder.AudioSource.CAMCORDER)
            r.setVideoSource(MediaRecorder.VideoSource.SURFACE)
            r.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            r.setOutputFile(file.path)
            r.setVideoEncoder(MediaRecorder.VideoEncoder.H264)
            r.setVideoSize(fit.width, fit.height)
            r.setVideoFrameRate(30)
            r.setVideoEncodingBitRate(fit.width * fit.height * 5)
            if (sound) { r.setAudioEncoder(MediaRecorder.AudioEncoder.AAC); r.setAudioEncodingBitRate(128_000); r.setAudioSamplingRate(44_100) }
            r.setOrientationHint(upright())
            r.prepare()
        } catch (e: Exception) { r.release(); throw Failure("unavailable", "This phone did not start a recording: ${e.message}") }
        recorder = r
        film = path
        join(listOf(surface!!, r.surface), turn) {
            if (recorder === r) try { r.start(); rolling = true; tell(CameraEvent.Recording) } catch (e: RuntimeException) { finish(); problem("failed", "The recording did not start.") }
        }
    }
    fun finish() {
        val r = recorder ?: throw Failure("unavailable", "Nothing is being recorded.")
        val path = film
        val kept = rolling && runCatching { r.stop() }.isSuccess
        r.release()
        recorder = null
        rolling = false
        if (kept) tell(CameraEvent.Video(path)) else { plugin.files.at(path).delete(); problem("failed", "Nothing was recorded.") }
        // Back to the pictures a photo needs.
        val out = surface; val still = photo
        if (out != null && still != null && session != null) join(listOf(out, still.surface), turn) {}
    }

    private fun CaptureRequest.Builder.look() {
        set(CaptureRequest.CONTROL_MODE, CameraMetadata.CONTROL_MODE_AUTO)
        set(CaptureRequest.CONTROL_AF_MODE, CameraMetadata.CONTROL_AF_MODE_CONTINUOUS_PICTURE)
        set(CaptureRequest.FLASH_MODE, if (torch) CameraMetadata.FLASH_MODE_TORCH else CameraMetadata.FLASH_MODE_OFF)
    }
    private fun preview() {
        val s = session ?: return; val d = device ?: return
        val to = recorder?.surface
        try { s.setRepeatingRequest(d.createCaptureRequest(if (to == null) CameraDevice.TEMPLATE_PREVIEW else CameraDevice.TEMPLATE_RECORD).apply { addTarget(surface!!); to?.let(::addTarget); if (codes) greyed?.let(::addTarget); look() }.build(), null, aside) } catch (_: Exception) {}
    }
    /** How far to turn a frame so it is upright on the screen as the phone is held now. */
    fun upright(): Int {
        @Suppress("DEPRECATION") val held = plugin.activity.windowManager.defaultDisplay.rotation * 90
        return (if (mirrored) angle + held else angle - held + 360) % 360
    }
    fun shoot() {
        val s = session ?: return; val d = device ?: return
        s.capture(d.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE).apply { addTarget(photo!!.surface); look(); set(CaptureRequest.JPEG_ORIENTATION, upright()); set(CaptureRequest.JPEG_QUALITY, 92) }.build(), null, aside)
    }
    private fun took(bytes: ByteArray) {
        val path = "tmp:camera-${UUID.randomUUID()}.jpg"
        try { plugin.files.write(path, bytes); val photo = (plugin as CameraPlugin).photo(path); main.post { tell(photo) } } catch (e: Exception) { problem("failed", e.message ?: "The photo was not saved.") }
    }
    private fun close() {
        turn++; session = null
        if (recorder != null) finish()
        device?.close(); device = null; photo?.close(); photo = null; surface?.release(); surface = null
        greyed = null
        // On its own thread, after any frame that is being read there.
        grey?.let { looking.post(it::close) }
        grey = null
    }
    fun stop() { open = false; close(); thread.quitSafely(); scanning.quitSafely() }
}

/** The camera as a picture that Blood draws itself. Frames stay on the graphics card all the way. */
internal class LiveCamera(private val plugin: CameraPlugin) : LivePicture() {
    private val lens = Lens(plugin) { plugin.emit(it) }
    private var texture = 0; private var frames: SurfaceTexture? = null
    private val turned = FloatArray(16); private val from = FloatArray(16)

    override fun update(options: List<String>) {
        if (frames == null) {
            texture = texture()
            if (texture == 0) return
            frames = SurfaceTexture(texture).apply { setOnFrameAvailableListener({ came() }, plugin.native.view.later) }
        }
        lens.set(frames, "front" in options, "torch" in options, "codes" in options)
    }
    private fun came() {
        val f = frames ?: return
        if (!open || plugin.native.view.suspended) return
        f.updateTexImage()
        f.getTransformMatrix(from)
        // The matrix already turns the picture for the phone's natural way up. What is left is how it is held.
        @Suppress("DEPRECATION") val held = plugin.activity.windowManager.defaultDisplay.rotation * 90
        android.opengl.Matrix.setIdentityM(turned, 0)
        android.opengl.Matrix.translateM(turned, 0, 0.5f, 0.5f, 0f)
        android.opengl.Matrix.rotateM(turned, 0, held.toFloat(), 0f, 0f, 1f)
        if (lens.mirrored) android.opengl.Matrix.scaleM(turned, 0, -1f, 1f, 1f)
        android.opengl.Matrix.translateM(turned, 0, -0.5f, -0.5f, 0f)
        val m = FloatArray(16)
        android.opengl.Matrix.multiplyMM(m, 0, from, 0, turned, 0)
        val sideways = lens.upright() % 180 != 0
        show(texture, m, if (sideways) lens.size.height else lens.size.width, if (sideways) lens.size.width else lens.size.height)
    }
    fun shoot() = lens.shoot()
    fun record(sound: Boolean) = lens.record(sound)
    fun finish() = lens.finish()
    override fun stop() {
        lens.stop()
        frames?.release()
        frames = null
        if (texture != 0) drop(texture)
        texture = 0
        if (plugin.picture === this) plugin.picture = null
    }
}

/** Android's own view of the camera, behind Blood's drawing. */
@SuppressLint("ViewConstructor")
internal class CameraView(plugin: Plugin) : CameraPreviewView(plugin), TextureView.SurfaceTextureListener {
    private val lens = Lens(plugin) { say(it) }
    private val screen = TextureView(context)
    private var shots: Long? = null; private var now = Triple(false, false, false)
    init {
        setBackgroundColor(Color.BLACK)
        lens.changed = ::fit
        screen.surfaceTextureListener = this
        addView(screen, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
    }
    override fun update(front: Boolean, torch: Boolean, codes: Boolean, shots: Long) {
        now = Triple(front, torch, codes)
        screen.surfaceTexture?.let { set(it) }
        val n = shots; val before = this.shots
        if (before != null && n > before) lens.shoot()
        this.shots = n
    }
    private fun set(t: SurfaceTexture) = lens.set(t, now.first, now.second, now.third)
    private fun fit() {
        val w = width.toFloat(); val h = height.toFloat(); val sideways = lens.upright() % 180 != 0
        if (w == 0f || h == 0f) return
        val pw = (if (sideways) lens.size.height else lens.size.width).toFloat(); val ph = (if (sideways) lens.size.width else lens.size.height).toFloat(); val s = max(w / pw, h / ph)
        screen.setTransform(Matrix().apply { setScale(pw * s / w, ph * s / h, w / 2, h / 2) })
    }
    override fun gone() = lens.stop()
    override fun onSurfaceTextureAvailable(t: SurfaceTexture, w: Int, h: Int) { set(t); fit() }
    override fun onSurfaceTextureSizeChanged(t: SurfaceTexture, w: Int, h: Int) = fit()
    override fun onSurfaceTextureDestroyed(t: SurfaceTexture) = true
    override fun onSurfaceTextureUpdated(t: SurfaceTexture) {}
}
