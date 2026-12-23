package blood

import android.Manifest
import android.annotation.SuppressLint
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
import android.media.ImageReader
import android.os.Handler
import android.os.HandlerThread
import android.util.Size
import android.view.Surface
import android.view.TextureView
import java.util.UUID
import kotlin.math.abs
import kotlin.math.max

class CameraModule : Module() {
    internal var picture: LiveCamera? = null
    override fun setup() { on("shoot") { (picture ?: throw Failure("unavailable", "No live camera is on screen.")).shoot() } }
    override fun view(kind: String): NativeView? = if (kind == "preview") CameraView(this) else null
    override fun live(): LivePicture = LiveCamera(this).also { picture = it }
}

/** The camera itself, for the view and for the picture that Blood draws. */
internal class Lens(private val module: Module, private val tell: (String, Writes.() -> Unit) -> Unit) {
    private val manager = module.activity.getSystemService(CameraManager::class.java)
    private val thread = HandlerThread("camera").apply { start() }
    private val aside = Handler(thread.looper)
    private val main = module.native.view.later
    private var front: Boolean? = null; private var torch = false; private var open = true; private var turn = 0
    private var device: CameraDevice? = null; private var session: CameraCaptureSession? = null; private var photo: ImageReader? = null; private var surface: Surface? = null
    private var target: SurfaceTexture? = null
    /** The size of a frame as the camera makes it, before it is turned upright. */
    var size = Size(1440, 1080); private set
    /** How far the camera is turned from the phone's natural way up, in degrees. */
    var angle = 90; private set
    var mirrored = false; private set
    /** Runs when the size, the angle or the camera changed. */
    var changed: () -> Unit = {}

    private fun problem(code: String, words: String) = main.post { tell("problem") { text(code); text(words) } }
    fun set(to: SurfaceTexture?, front: Boolean, torch: Boolean, codes: Boolean) {
        this.torch = torch
        if (codes && !warned) { warned = true; problem("unavailable", "Android reads codes only with a library from Google.") }
        if (this.front != front || target !== to) { this.front = front; target = to; start() } else preview()
    }
    private var warned = false
    private fun start() {
        close()
        val to = target ?: return; val mine = ++turn
        module.ask(Manifest.permission.CAMERA) { yes ->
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
        angle = about.get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 90
        mirrored = about.get(CameraCharacteristics.LENS_FACING) == CameraMetadata.LENS_FACING_FRONT
        to.setDefaultBufferSize(size.width, size.height)
        changed()
        val out = Surface(to); val reader = ImageReader.newInstance(still.width, still.height, ImageFormat.JPEG, 2)
        surface = out
        photo = reader
        reader.setOnImageAvailableListener({ r -> r.acquireLatestImage()?.use { i -> val b = i.planes[0].buffer; val bytes = ByteArray(b.remaining()).also(b::get); took(bytes) } }, aside)
        manager.openCamera(id, { main.post(it) }, object : CameraDevice.StateCallback() {
            override fun onOpened(d: CameraDevice) {
                if (mine != turn || !open) { d.close(); return }
                device = d
                d.createCaptureSession(SessionConfiguration(SessionConfiguration.SESSION_REGULAR, listOf(OutputConfiguration(out), OutputConfiguration(reader.surface)), { main.post(it) }, object : CameraCaptureSession.StateCallback() {
                    override fun onConfigured(s: CameraCaptureSession) { if (mine == turn && open) { session = s; preview() } }
                    override fun onConfigureFailed(s: CameraCaptureSession) { problem("unavailable", "The camera did not start.") }
                }))
            }
            override fun onDisconnected(d: CameraDevice) { d.close(); if (device === d) { device = null; session = null } }
            override fun onError(d: CameraDevice, code: Int) { d.close(); if (device === d) { device = null; session = null }; problem("unavailable", "The camera stopped.") }
        })
    }
    private fun CaptureRequest.Builder.look() {
        set(CaptureRequest.CONTROL_MODE, CameraMetadata.CONTROL_MODE_AUTO)
        set(CaptureRequest.CONTROL_AF_MODE, CameraMetadata.CONTROL_AF_MODE_CONTINUOUS_PICTURE)
        set(CaptureRequest.FLASH_MODE, if (torch) CameraMetadata.FLASH_MODE_TORCH else CameraMetadata.FLASH_MODE_OFF)
    }
    private fun preview() {
        val s = session ?: return; val d = device ?: return
        try { s.setRepeatingRequest(d.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW).apply { addTarget(surface!!); look() }.build(), null, aside) } catch (_: Exception) {}
    }
    /** How far to turn a frame so it is upright on the screen as the phone is held now. */
    fun upright(): Int {
        @Suppress("DEPRECATION") val held = module.activity.windowManager.defaultDisplay.rotation * 90
        return (if (mirrored) angle + held else angle - held + 360) % 360
    }
    fun shoot() {
        val s = session ?: return; val d = device ?: return
        s.capture(d.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE).apply { addTarget(photo!!.surface); look(); set(CaptureRequest.JPEG_ORIENTATION, upright()); set(CaptureRequest.JPEG_QUALITY, 92) }.build(), null, aside)
    }
    private fun took(bytes: ByteArray) {
        val path = "tmp:camera-${UUID.randomUUID()}.jpg"
        try { module.files.write(path, bytes); main.post { tell("photo") { text(path) } } } catch (e: Exception) { problem("failed", e.message ?: "The photo was not saved.") }
    }
    private fun close() { turn++; session = null; device?.close(); device = null; photo?.close(); photo = null; surface?.release(); surface = null }
    fun stop() { open = false; close(); thread.quitSafely() }
}

/** The camera as a picture that Blood draws itself. Frames stay on the graphics card all the way. */
internal class LiveCamera(private val module: CameraModule) : LivePicture() {
    private val lens = Lens(module) { event, fill -> module.emit(event, fill) }
    private var texture = 0; private var frames: SurfaceTexture? = null
    private val turned = FloatArray(16); private val from = FloatArray(16)

    override fun update(options: List<String>) {
        if (frames == null) {
            texture = texture()
            if (texture == 0) return
            frames = SurfaceTexture(texture).apply { setOnFrameAvailableListener({ came() }, module.native.view.later) }
        }
        lens.set(frames, "front" in options, "torch" in options, "codes" in options)
    }
    private fun came() {
        val f = frames ?: return
        if (!open || module.native.view.suspended) return
        f.updateTexImage()
        f.getTransformMatrix(from)
        // The matrix already turns the picture for the phone's natural way up. What is left is how it is held.
        @Suppress("DEPRECATION") val held = module.activity.windowManager.defaultDisplay.rotation * 90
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
    override fun stop() {
        lens.stop()
        frames?.release()
        frames = null
        if (texture != 0) drop(texture)
        texture = 0
        if (module.picture === this) module.picture = null
    }
}

/** Android's own view of the camera, behind Blood's drawing. */
@SuppressLint("ViewConstructor")
internal class CameraView(module: Module) : NativeView(module), TextureView.SurfaceTextureListener {
    private val lens = Lens(module) { event, fill -> say(event, fill) }
    private val screen = TextureView(context)
    private var shots: Int? = null; private var now = Triple(false, false, false)
    init {
        setBackgroundColor(Color.BLACK)
        lens.changed = ::fit
        screen.surfaceTextureListener = this
        addView(screen, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT))
    }
    override fun update(r: Reads) {
        now = Triple(r.flag(), r.flag(), r.flag())
        screen.surfaceTexture?.let { set(it) }
        val n = r.int(); val before = shots
        if (before != null && n > before) lens.shoot()
        shots = n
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
