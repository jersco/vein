package blood

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.app.Application
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.ImageFormat
import android.graphics.Matrix
import android.graphics.Rect
import android.graphics.SurfaceTexture
import android.hardware.camera2.CameraAccessException
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CameraMetadata
import android.hardware.camera2.CaptureRequest
import android.hardware.camera2.CaptureResult
import android.hardware.camera2.TotalCaptureResult
import android.hardware.camera2.params.OutputConfiguration
import android.hardware.camera2.params.SessionConfiguration
import android.content.ClipData
import android.content.Intent
import android.graphics.BitmapFactory
import android.media.ExifInterface
import android.provider.MediaStore
import android.media.Image
import android.media.ImageReader
import android.media.MediaRecorder
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.SystemClock
import android.util.Log
import android.util.Size
import android.view.Surface
import android.view.TextureView
import java.util.UUID
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

class CameraPlugin : Plugin(), CameraCalls, CameraViews {
    internal var picture: LiveCamera? = null
    /** The cameras there are, on screen or behind it. */
    internal val lenses = HashSet<Lens>()
    internal var front = false
    override fun active(on: Boolean) {
        front = on
        // Android takes the camera from an app that is left, some time later. What was taken opens again with the app.
        if (on) for (lens in lenses.toList()) lens.again()
    }
    /** A video ends as soon as the app is no longer shown, as on an iPhone. A pause is not that: a link brings one. */
    private val hidden = object : Application.ActivityLifecycleCallbacks {
        override fun onActivityStopped(a: Activity) { if (a === native.screen?.activity) for (lens in lenses.toList()) lens.leave() }
        override fun onActivityCreated(a: Activity, state: android.os.Bundle?) {}
        override fun onActivityStarted(a: Activity) {}
        override fun onActivityResumed(a: Activity) {}
        override fun onActivityPaused(a: Activity) {}
        override fun onActivitySaveInstanceState(a: Activity, state: android.os.Bundle) {}
        override fun onActivityDestroyed(a: Activity) {}
    }
    private val app get() = context.applicationContext as Application
    override fun setup() = app.registerActivityLifecycleCallbacks(hidden)
    override fun end() = app.unregisterActivityLifecycleCallbacks(hidden)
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
    init { (plugin as CameraPlugin).lenses.add(this) }
    private var front: Boolean? = null; private var torch = false; private var open = true; private var turn = 0
    private var flash = CameraFlash.Off; private var zoom = 1.0
    /** What the camera in use can do. */
    private var about: CameraCharacteristics? = null
    private val lamp get() = about?.get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
    private val most get() = about?.get(CameraCharacteristics.SCALER_AVAILABLE_MAX_DIGITAL_ZOOM)?.toDouble() ?: 1.0
    // Codes are read on a thread of their own, from grey frames the camera sends beside the live picture.
    private val scanning = HandlerThread("codes").apply { start() }
    private val looking = Handler(scanning.looper)
    @Volatile private var codes = false
    private var grey: Frames? = null; private var frame = Size(1280, 960)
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
    fun set(to: SurfaceTexture?, front: Boolean, torch: Boolean, codes: Boolean, flash: CameraFlash, zoom: Double) {
        val other = this.codes != codes
        this.flash = flash
        this.zoom = zoom
        this.torch = torch
        this.codes = codes
        if (codes && reader == null && !warned) { warned = true; problem("unavailable", unread) }
        val still = photo
        if (this.front != front || target !== to) { this.front = front; target = to; start() }
        // While it records, the frames for codes come or go when the recording ends.
        else if (other && recorder == null && session != null && still != null) join(listOf(surface!!, still.surface), turn) {}
        else preview()
    }
    private var warned = false
    private var unread = "To read codes on Android, add a package that reads them, such as `barcodes`, to package.blood."
    /**
     * What reads codes, from a package that provides "codes". It gets a frame as the camera made it, how far to turn it
     * clockwise to stand upright, and what to call once, on any thread, with the code read or with null. Until then
     * the frame is the reader's: it is closed after, and no other frame is given. A reader that is `Closeable` is closed
     * with the camera. One that cannot work here throws a `Failure` when it is made, which the app is told.
     */
    @Suppress("UNCHECKED_CAST")
    private val provider = lazy {
        try { plugin.provided("codes") as? ((Image, Int, (NativeBarcode?) -> Unit) -> Unit) } catch (e: Failure) { unread = e.message.orEmpty(); null }
    }
    private val reader by provider
    private fun start() {
        close()
        lost = false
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
        val about = manager.getCameraCharacteristics(id).also { this.about = it }; val sizes = about.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)!!
        // The camera's own shape, large enough for a screen and no larger. A photo has all it can give.
        size = sizes.getOutputSizes(SurfaceTexture::class.java).filter { max(it.width, it.height) <= 1920 }.minByOrNull { abs(it.width * 3 - it.height * 4) * 4 + abs(it.width - 1440) } ?: size
        val still = sizes.getOutputSizes(ImageFormat.JPEG).maxByOrNull { it.width.toLong() * it.height }!!
        // For codes: the live picture's shape, as fine as 1920 by 1080 allows, which is what a narrow bar code needs.
        frame = sizes.getOutputSizes(ImageFormat.YUV_420_888).filter { it.width <= 1920 && it.height <= 1080 }
            .minWithOrNull(compareBy<Size> { abs(it.width * size.height - it.height * size.width) }.thenByDescending { it.width * it.height }) ?: Size(640, 480)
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
                tell(CameraEvent.Opened(most, lamp, lamp))
            }
            override fun onDisconnected(d: CameraDevice) { d.close(); taken(d) }
            // Leaving the app is no fault to tell of.
            override fun onError(d: CameraDevice, code: Int) { d.close(); taken(d); if ((plugin as CameraPlugin).front) problem("unavailable", "The camera stopped.") }
        })
    }
    /** Android took the camera. A video under way ends here, with what there is. */
    private var lost = false
    private fun taken(d: CameraDevice) {
        if (device !== d) return
        device = null; session = null; lost = true
        if (recorder != null) finish()
    }
    fun again() { if (open && lost) start() }
    fun leave() { if (recorder != null) finish() }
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
        // Another app, or another view of this one, can take the camera at any moment.
        try { d.createCaptureSession(wide ?: setup(outputs, null)) }
        catch (e: CameraAccessException) { problem("unavailable", "The camera stopped.") }
        catch (e: IllegalStateException) { problem("unavailable", "The camera stopped.") }
    }

    private fun frames(read: (Image, Int, (NativeBarcode?) -> Unit) -> Unit): Surface {
        grey?.let { return it.from.surface }
        // Three, so that the newest can be taken while one is still being read.
        val to = Frames(ImageReader.newInstance(frame.width, frame.height, ImageFormat.YUV_420_888, 3))
        var last = 0L
        // On the codes thread. No more than ten a second are read, and none while one is being read.
        to.from.setOnImageAvailableListener({ r ->
            val image = to.take(r) ?: return@setOnImageAvailableListener
            val now = SystemClock.elapsedRealtime()
            if (!codes || now - last < 100) return@setOnImageAvailableListener to.done(image)
            last = now
            val answer = { read: NativeBarcode? ->
                to.done(image)
                if (read != null) main.post { if (open && codes && read.text != told) { told = read.text; tell(CameraEvent.Code(read)) } }
                Unit
            }
            try { read(image, upright(), answer) } catch (e: Exception) { Log.w("Blood", "The code reader failed.", e); to.done(image) }
        }, looking)
        grey = to
        return to.from.surface
    }
    /** The frames for codes. At most one is out to be read, and they are not let go of while it is. */
    private class Frames(val from: ImageReader) {
        private var out: Image? = null
        private var gone = false
        @Synchronized fun take(r: ImageReader): Image? {
            if (gone) return null
            val image = r.acquireLatestImage() ?: return null
            if (out != null) { image.close(); return null }
            out = image
            return image
        }
        @Synchronized fun done(image: Image) {
            if (out !== image) return
            out = null
            image.close()
            if (gone) from.close()
        }
        @Synchronized fun drop() { gone = true; if (out == null) from.close() }
    }
    /** The code last said: the same one is not said twice running, as on the iPhone. */
    private var told = ""

    private var id = ""
    private var recorder: MediaRecorder? = null; private var film = ""; private var rolling = false
    private var listening: AudioHold? = null
    fun record(sound: Boolean) {
        if (device == null || session == null) throw Failure("unavailable", "The camera is not ready.")
        if (recorder != null) throw Failure("unavailable", "It is recording already.")
        val sizes = manager.getCameraCharacteristics(id).get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)!!.getOutputSizes(MediaRecorder::class.java)
        // The shape of the live picture where the recorder can make it.
        val fit = sizes.filter { max(it.width, it.height) <= 1920 }.minByOrNull { abs(it.width * size.height - it.height * size.width) * 4 + abs(it.width - size.width) } ?: size
        val path = "tmp:camera-${UUID.randomUUID()}.mp4"
        val room = plugin.files.at(path).apply { parentFile?.mkdirs() }.parentFile!!.usableSpace
        if (room < 20L shl 20) throw Failure("failed", NO_ROOM)
        @Suppress("DEPRECATION") val r = if (Build.VERSION.SDK_INT >= 31) MediaRecorder(plugin.context) else MediaRecorder()
        // A call or an alarm ends the video, with what there is.
        if (sound) try { listening = BloodAudio.hold(plugin.context, AudioNeed.microphone) { if (it == AudioWord.end && recorder != null) finish() } }
        catch (e: Failure) { r.release(); throw e }
        try {
            val file = plugin.files.at(path)
            if (sound) r.setAudioSource(MediaRecorder.AudioSource.CAMCORDER)
            r.setVideoSource(MediaRecorder.VideoSource.SURFACE)
            r.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            r.setOutputFile(file.path)
            // It ends while there is still room to finish the file.
            r.setMaxFileSize(room - (10L shl 20))
            r.setOnInfoListener { _, what, _ -> if (what == MediaRecorder.MEDIA_RECORDER_INFO_MAX_FILESIZE_REACHED && recorder === r) { finish(); problem("failed", "The phone has no room left, so the video ended.") } }
            r.setVideoEncoder(MediaRecorder.VideoEncoder.H264)
            r.setVideoSize(fit.width, fit.height)
            r.setVideoFrameRate(30)
            r.setVideoEncodingBitRate(fit.width * fit.height * 5)
            if (sound) { r.setAudioEncoder(MediaRecorder.AudioEncoder.AAC); r.setAudioEncodingBitRate(128_000); r.setAudioSamplingRate(44_100) }
            r.setOrientationHint(upright())
            r.prepare()
        } catch (e: Exception) { deaf(); r.release(); throw Failure("unavailable", "This phone did not start a recording: ${e.message}") }
        recorder = r
        film = path
        join(listOf(surface!!, r.surface), turn) {
            if (recorder === r) try { r.start(); rolling = true; tell(CameraEvent.Recording) } catch (e: RuntimeException) { finish(); problem("failed", "The recording did not start.") }
        }
    }
    private fun deaf() { listening?.release(); listening = null }
    fun finish() {
        val r = recorder ?: throw Failure("unavailable", "Nothing is being recorded.")
        val path = film
        val kept = rolling && runCatching { r.stop() }.isSuccess
        r.release()
        recorder = null
        rolling = false
        deaf()
        if (kept) tell(CameraEvent.Video(path)) else { plugin.files.at(path).delete(); problem("failed", "Nothing was recorded.") }
        // Back to the pictures a photo needs.
        val out = surface; val still = photo
        if (out != null && still != null && session != null) join(listOf(out, still.surface), turn) {}
    }

    private fun CaptureRequest.Builder.look() {
        set(CaptureRequest.CONTROL_MODE, CameraMetadata.CONTROL_MODE_AUTO)
        set(CaptureRequest.CONTROL_AF_MODE, CameraMetadata.CONTROL_AF_MODE_CONTINUOUS_PICTURE)
        // A flash is asked of the part that measures the light, which fires it for a photo and not for the live picture.
        set(CaptureRequest.CONTROL_AE_MODE, when {
            !bursts -> CameraMetadata.CONTROL_AE_MODE_ON
            flash == CameraFlash.On -> CameraMetadata.CONTROL_AE_MODE_ON_ALWAYS_FLASH
            else -> CameraMetadata.CONTROL_AE_MODE_ON_AUTO_FLASH
        })
        set(CaptureRequest.FLASH_MODE, if (torch && lamp) CameraMetadata.FLASH_MODE_TORCH else CameraMetadata.FLASH_MODE_OFF)
        // The middle of what the sensor sees, as far in as `zoom` says.
        about?.get(CameraCharacteristics.SENSOR_INFO_ACTIVE_ARRAY_SIZE)?.let { whole ->
            val z = zoom.coerceIn(1.0, most)
            val w = (whole.width() / z).toInt(); val h = (whole.height() / z).toInt()
            set(CaptureRequest.SCALER_CROP_REGION, Rect((whole.width() - w) / 2, (whole.height() - h) / 2, (whole.width() + w) / 2, (whole.height() + h) / 2))
        }
    }
    private val bursts get() = lamp && !torch && flash != CameraFlash.Off
    private fun showing(d: CameraDevice): CaptureRequest.Builder {
        val to = recorder?.surface
        return d.createCaptureRequest(if (to == null) CameraDevice.TEMPLATE_PREVIEW else CameraDevice.TEMPLATE_RECORD).apply { addTarget(surface!!); to?.let(::addTarget); if (codes) greyed?.let(::addTarget); look() }
    }
    private fun preview() {
        val s = session ?: return; val d = device ?: return
        try { s.setRepeatingRequest(showing(d).build(), null, aside) } catch (_: Exception) {}
    }
    /** How far to turn a frame so it is upright on the screen as the phone is held now. */
    fun upright(): Int {
        @Suppress("DEPRECATION") val held = plugin.activity.windowManager.defaultDisplay.rotation * 90
        return (if (mirrored) angle + held else angle - held + 360) % 360
    }
    fun shoot() {
        val s = session ?: return; val d = device ?: return
        if (!bursts) return still()
        // The camera measures with a flash of its own first, or the picture comes out too bright or too dark.
        var measuring = false; var frames = 0; var taken = false
        val watch = object : CameraCaptureSession.CaptureCallback() {
            override fun onCaptureCompleted(s: CameraCaptureSession, r: CaptureRequest, result: TotalCaptureResult) {
                val measures = result.get(CaptureResult.CONTROL_AE_STATE) == CaptureResult.CONTROL_AE_STATE_PRECAPTURE
                if (measures) measuring = true
                // Not every camera says that it measured: after a second or so the picture is taken all the same.
                if (taken || !((measuring && !measures) || ++frames > 40)) return
                taken = true
                still()
                preview()
            }
        }
        try {
            s.setRepeatingRequest(showing(d).build(), watch, main)
            s.capture(showing(d).apply { set(CaptureRequest.CONTROL_AE_PRECAPTURE_TRIGGER, CameraMetadata.CONTROL_AE_PRECAPTURE_TRIGGER_START) }.build(), watch, main)
        } catch (_: Exception) { still() }
    }
    private fun still() {
        val s = session ?: return; val d = device ?: return
        s.capture(d.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE).apply { addTarget(photo!!.surface); look(); set(CaptureRequest.JPEG_ORIENTATION, upright()); set(CaptureRequest.JPEG_QUALITY, 92) }.build(), null, aside)
    }
    private fun took(bytes: ByteArray) {
        val path = "tmp:camera-${UUID.randomUUID()}.jpg"
        try { plugin.files.write(path, bytes); val photo = (plugin as CameraPlugin).photo(path); main.post { tell(photo) } } catch (e: Exception) { problem("failed", if (full(e)) NO_ROOM else e.message ?: "The photo was not saved.") }
    }
    private fun close() {
        turn++; session = null
        if (recorder != null) finish()
        device?.close(); device = null; photo?.close(); photo = null; surface?.release(); surface = null
        greyed = null
        grey?.drop()
        grey = null
    }
    fun stop() {
        (plugin as CameraPlugin).lenses.remove(this)
        open = false; close(); thread.quitSafely(); scanning.quitSafely()
        if (provider.isInitialized()) (reader as? java.io.Closeable)?.close()
    }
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
        val flash = if ("flash" in options) CameraFlash.On else if ("auto" in options) CameraFlash.Auto else CameraFlash.Off
        val zoom = options.firstNotNullOfOrNull { if (it.startsWith("zoom=")) it.substring(5).toDoubleOrNull() else null }?.div(100) ?: 1.0
        lens.set(frames, "front" in options, "torch" in options, "codes" in options, flash, zoom)
    }
    private fun came() {
        val f = frames ?: return
        if (!open || plugin.native.view.suspended) return
        // A frame that was on its way when painting fell back to the other backend: the GL context of its texture is gone, and
        // the pictures are about to be asked for again.
        try { f.updateTexImage() } catch (e: RuntimeException) { Log.w("Blood", "A camera frame came for a texture that is gone.", e); return }
        f.getTransformMatrix(from)
        // The matrix already turns the picture for the phone's natural way up. What is left is how it is held. This
        // turns where the picture is read from, which turns what is seen the other way; a mirror undoes that.
        @Suppress("DEPRECATION") val held = plugin.activity.windowManager.defaultDisplay.rotation * 90
        android.opengl.Matrix.setIdentityM(turned, 0)
        android.opengl.Matrix.translateM(turned, 0, 0.5f, 0.5f, 0f)
        android.opengl.Matrix.rotateM(turned, 0, (if (lens.mirrored) held else -held).toFloat(), 0f, 0f, 1f)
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
internal class CameraView(private val owner: Plugin) : CameraPreviewView(owner), TextureView.SurfaceTextureListener {
    private val lens = Lens(owner) { say(it) }
    private val screen = TextureView(context)
    private var shots: Long? = null
    /** What the app says now, for a surface that comes later. */
    private var aim: (SurfaceTexture) -> Unit = {}
    init {
        setBackgroundColor(Color.BLACK)
        lens.changed = ::fit
        screen.surfaceTextureListener = this
        addView(screen, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
    }
    override fun update(front: Boolean, torch: Boolean, codes: Boolean, shots: Long, flash: CameraFlash, zoom: Double) {
        aim = { lens.set(it, front, torch, codes, flash, zoom) }
        screen.surfaceTexture?.let(aim)
        val n = shots; val before = this.shots
        if (before != null && n > before) lens.shoot()
        this.shots = n
    }
    /** The `Display.rotation` the picture was last fitted to. */
    private var fitted = 0
    @Suppress("DEPRECATION") private fun turned() = owner.activity.windowManager.defaultDisplay.rotation
    private fun fit() {
        val w = width.toFloat(); val h = height.toFloat()
        if (w == 0f || h == 0f) return
        // The view gets the picture the way up of the phone held its natural way, stretched to the view's shape. So: give
        // it its own shape back, large enough to cover the view, and turn it by as much as the screen is turned.
        val upright = lens.angle % 180 != 0
        val pw = (if (upright) lens.size.height else lens.size.width).toFloat(); val ph = (if (upright) lens.size.width else lens.size.height).toFloat()
        fitted = turned()
        val s = if (fitted % 2 == 0) max(w / pw, h / ph) else max(w / ph, h / pw)
        screen.setTransform(Matrix().apply { setScale(pw * s / w, ph * s / h, w / 2, h / 2); postRotate(fitted * -90f, w / 2, h / 2) })
    }
    override fun gone() = lens.stop()
    override fun onSurfaceTextureAvailable(t: SurfaceTexture, w: Int, h: Int) { aim(t); fit() }
    override fun onSurfaceTextureSizeChanged(t: SurfaceTexture, w: Int, h: Int) = fit()
    override fun onSurfaceTextureDestroyed(t: SurfaceTexture) = true
    // From one landscape to the other no size changes, so each picture looks.
    override fun onSurfaceTextureUpdated(t: SurfaceTexture) { if (turned() != fitted) fit() }
}
