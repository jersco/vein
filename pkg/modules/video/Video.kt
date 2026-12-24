package blood

import android.annotation.SuppressLint
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.SurfaceTexture
import android.media.MediaPlayer
import android.net.Uri
import android.view.Gravity
import android.view.Surface
import android.view.TextureView
import android.widget.MediaController
import kotlin.math.max
import kotlin.math.min

class VideoModule : Module() { override fun view(kind: String) = if (kind == "player") VideoView(this) else null }

@SuppressLint("ViewConstructor")
class VideoView(module: Module) : NativeView(module), TextureView.SurfaceTextureListener, MediaController.MediaPlayerControl {
    private val screen = TextureView(context)
    private val buttons = MediaController(context)
    private var player: MediaPlayer? = null
    private var ready = false
    /** Whether it goes on while the app is away. */
    private var behind = false
    private var source = ""; private var loops = false; private var playing = false; private var mute = false; private var fills = false; private var shows = false
    private val clock = object : Runnable { override fun run() { if (ready && isPlaying) say("time") { num(currentPosition / 1000.0) }; postDelayed(this, 500) } }

    init {
        setBackgroundColor(Color.BLACK)
        screen.surfaceTextureListener = this
        addView(screen, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT, Gravity.CENTER))
        buttons.setAnchorView(this)
        buttons.setMediaPlayer(this)
        setOnClickListener { if (shows && ready) { if (buttons.isShowing) buttons.hide() else buttons.show(3000) } }
        post(clock)
    }
    override fun update(r: Reads) {
        val next = r.text(); val play = r.flag()
        shows = r.flag(); loops = r.flag(); mute = r.flag(); fills = r.flag(); behind = r.flag()
        if (!shows) buttons.hide()
        if (next != source) {
            source = next
            playing = false
            player?.release()
            ready = false
            player = MediaPlayer().also { p ->
                p.setOnPreparedListener { ready = true; fit(); volume(); say("ready") { num(max(0, p.duration) / 1000.0) }; if (playing) p.start() else p.seekTo(1) }
                p.setOnVideoSizeChangedListener { _, _, _ -> fit() }
                p.setOnErrorListener { _, _, _ -> ready = false; say("problem") { text("The video did not open.") }; true }
                p.setOnCompletionListener { p.seekTo(0); if (loops) p.start() else { playing = false; say("ended") } }
                screen.surfaceTexture?.let { p.setSurface(Surface(it)) }
                try { if (next.startsWith("http")) p.setDataSource(context, Uri.parse(next)) else p.setDataSource(module.files.at(next).path); p.prepareAsync() } catch (_: Exception) { say("problem") { text("There is no video $next.") } }
            }
        }
        fit(); volume()
        // Only a change of the app's mind: the person may have used the buttons since.
        if (play != playing) { playing = play; if (ready) if (play) player?.start() else player?.pause() }
    }
    private fun volume() { val v = if (mute) 0f else 1f; player?.setVolume(v, v) }
    private fun fit() {
        val p = player ?: return; val w = width.toFloat(); val h = height.toFloat()
        if (!ready || p.videoWidth == 0 || w == 0f || h == 0f) return
        val x = w / p.videoWidth; val y = h / p.videoHeight; val s = if (fills) max(x, y) else min(x, y)
        screen.setTransform(Matrix().apply { setScale(p.videoWidth * s / w, p.videoHeight * s / h, w / 2, h / 2) })
    }
    override fun onSizeChanged(w: Int, h: Int, a: Int, b: Int) { super.onSizeChanged(w, h, a, b); fit() }
    // Without this Android would go on playing the sound of a video nobody can see.
    override fun onWindowVisibilityChanged(visibility: Int) {
        super.onWindowVisibilityChanged(visibility)
        if (visibility != VISIBLE && !behind) { if (ready && player?.isPlaying == true) { player?.pause(); paused = true } }
        else if (visibility == VISIBLE && paused) { paused = false; player?.start() }
    }
    private var paused = false
    override fun gone() { removeCallbacks(clock); buttons.hide(); player?.release(); player = null }

    override fun onSurfaceTextureAvailable(t: SurfaceTexture, w: Int, h: Int) { player?.setSurface(Surface(t)); fit() }
    override fun onSurfaceTextureSizeChanged(t: SurfaceTexture, w: Int, h: Int) = fit()
    override fun onSurfaceTextureDestroyed(t: SurfaceTexture): Boolean { player?.setSurface(null); return true }
    override fun onSurfaceTextureUpdated(t: SurfaceTexture) {}

    override fun start() { player?.start() }
    override fun pause() { player?.pause() }
    override fun getDuration() = if (ready) player?.duration ?: 0 else 0
    override fun getCurrentPosition() = if (ready) player?.currentPosition ?: 0 else 0
    override fun seekTo(ms: Int) { player?.seekTo(ms) }
    override fun isPlaying() = ready && player?.isPlaying == true
    override fun getBufferPercentage() = 0
    override fun canPause() = true
    override fun canSeekBackward() = true
    override fun canSeekForward() = true
    override fun getAudioSessionId() = player?.audioSessionId ?: 0
}
