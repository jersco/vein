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

class VideoPlugin : Plugin(), VideoViews { override fun player(): VideoPlayerView = VideoView(this) }

@SuppressLint("ViewConstructor")
class VideoView(plugin: Plugin) : VideoPlayerView(plugin), TextureView.SurfaceTextureListener, MediaController.MediaPlayerControl {
    private val screen = TextureView(context)
    private val buttons = MediaController(context)
    private var player: MediaPlayer? = null
    private var ready = false
    /** Whether it goes on while the app is away. */
    private var behind = false
    private var source = ""; private var loops = false; private var playing = false; private var mute = false; private var fills = false; private var shows = false
    private val clock = object : Runnable {
        override fun run() {
            float()
            // The app hears nothing while the window is small, so what comes twice a second is not kept for it.
            if (ready && isPlaying && !plugin.native.view.small) say(VideoEvent.Time(currentPosition / 1000.0))
            postDelayed(this, 500)
        }
    }
    /** A video that may go on behind, and plays, goes along in a small window when the app is left. */
    private fun float() {
        val p = player
        floats = if (behind && ready && p != null && p.isPlaying && p.videoHeight > 0) p.videoWidth.toFloat() / p.videoHeight else 0f
    }
    override fun closed() { player?.pause(); paused = false; float() }

    init {
        setBackgroundColor(Color.BLACK)
        screen.surfaceTextureListener = this
        addView(screen, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT, Gravity.CENTER))
        buttons.setAnchorView(this)
        buttons.setMediaPlayer(this)
        setOnClickListener { if (shows && ready) { if (buttons.isShowing) buttons.hide() else buttons.show(3000) } }
        post(clock)
    }
    override fun update(source: String, playing: Boolean, controls: Boolean, loops: Boolean, muted: Boolean, fill: Boolean, background: Boolean) {
        val next = source; val play = playing
        shows = controls; this.loops = loops; mute = muted; fills = fill; behind = background
        if (!shows) buttons.hide()
        if (next != this.source) {
            this.source = next
            this.playing = false
            player?.release()
            ready = false
            player = MediaPlayer().also { p ->
                p.setOnPreparedListener { ready = true; fit(); volume(); say(VideoEvent.Ready(max(0, p.duration) / 1000.0)); if (this.playing) p.start() else p.seekTo(1); float() }
                p.setOnVideoSizeChangedListener { _, _, _ -> fit() }
                p.setOnErrorListener { _, _, _ -> ready = false; say(VideoEvent.Failed(Failure("failed", "The video did not open."))); true }
                p.setOnCompletionListener { p.seekTo(0); if (this.loops) p.start() else { this.playing = false; say(VideoEvent.Ended) } }
                screen.surfaceTexture?.let { p.setSurface(Surface(it)) }
                try { if (next.startsWith("http")) p.setDataSource(context, Uri.parse(next)) else p.setDataSource(plugin.files.at(next).path); p.prepareAsync() } catch (_: Exception) { say(VideoEvent.Failed(Failure("missing", "There is no video $next."))) }
            }
        }
        fit(); volume()
        // Only a change of the app's mind: the person may have used the buttons since.
        if (play != this.playing) { this.playing = play; if (ready) if (play) player?.start() else player?.pause() }
        float()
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
    override fun gone() { floats = 0f; removeCallbacks(clock); buttons.hide(); player?.release(); player = null }

    override fun onSurfaceTextureAvailable(t: SurfaceTexture, w: Int, h: Int) { player?.setSurface(Surface(t)); fit() }
    override fun onSurfaceTextureSizeChanged(t: SurfaceTexture, w: Int, h: Int) = fit()
    override fun onSurfaceTextureDestroyed(t: SurfaceTexture): Boolean { player?.setSurface(null); return true }
    override fun onSurfaceTextureUpdated(t: SurfaceTexture) {}

    override fun start() { player?.start(); float() }
    override fun pause() { player?.pause(); float() }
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
