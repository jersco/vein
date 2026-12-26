package blood

import android.annotation.SuppressLint
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.SurfaceTexture
import java.lang.ref.WeakReference
import android.media.MediaPlayer
import android.net.Uri
import android.view.Gravity
import android.view.Surface
import android.view.TextureView
import android.widget.MediaController
import kotlin.math.max
import kotlin.math.min

class VideoPlugin : Plugin(), VideoCalls, VideoViews {
    /** The videos on screen, by the key the app seeks them by. */
    internal val shown = HashMap<String, WeakReference<VideoView>>()
    override fun player(): VideoPlayerView = VideoView(this)
    override suspend fun seek(name: String, seconds: Double) { shown[name]?.get()?.jump(seconds) }
}

@SuppressLint("ViewConstructor")
class VideoView(private val videos: VideoPlugin) : VideoPlayerView(videos), TextureView.SurfaceTextureListener, MediaController.MediaPlayerControl {
    private val screen = TextureView(context)
    private val buttons = MediaController(context)
    private var player: MediaPlayer? = null
    private var ready = false
    /** Whether it goes on while the app is away. */
    private var behind = false
    private var source = ""; private var loops = false; private var playing = false; private var mute = false; private var fills = false; private var shows = false
    /** Held from when it is first heard until it ends or goes, as `player` holds its track. */
    private var sound: AudioHold? = null
    /** Paused by what the phone or the app's own microphone did, to go on when that is over. */
    private var waiting = false
    private var name = ""; private var volume = 1f; private var quieter = false; private var speed = 1f
    /** While a jump is on its way the player does not yet say where it is. */
    private var seeking = false
    /** The last place the app was told. */
    private var told = -1
    private val clock = object : Runnable {
        override fun run() {
            float()
            // The app hears nothing while the window is small, so what comes twice a second is not kept for it. A paused
            // one says where it is once, when it has stopped or been moved.
            if (ready && !seeking && !plugin.native.view.small && (isPlaying || currentPosition != told)) { told = currentPosition; say(VideoEvent.Time(told / 1000.0)) }
            postDelayed(this, 500)
        }
    }
    /** A video that may go on behind, and plays, goes along in a small window when the app is left. */
    private fun float() {
        // The screen stays on while a video plays, and no longer: an iPhone does that by itself.
        keepScreenOn = ready && player?.isPlaying == true
        val p = player
        floats = if (behind && ready && p != null && p.isPlaying && p.videoHeight > 0) p.videoWidth.toFloat() / p.videoHeight else 0f
    }
    override fun closed() { player?.pause(); paused = false; quiet(); float() }

    /** Starts it, and takes the sound first where it can be heard. */
    private fun play() {
        if (!mute) {
            val held = sound ?: BloodAudio.hold(context, AudioNeed.media) { hear(it) }.also { sound = it }
            if (held.paused) held.again()
            if (held.paused) { waiting = true; return }
        }
        player?.start()
        pace()
    }
    /** Setting a speed starts a paused player too, so it is set on one that plays. */
    private fun pace() { val p = player ?: return; if (ready && p.isPlaying && p.playbackParams.speed != speed) p.playbackParams = p.playbackParams.setSpeed(speed) }
    fun jump(seconds: Double) {
        val p = player ?: return
        if (!ready) { begin = seconds; return }
        seeking = true
        p.seekTo((seconds * 1000).toLong().coerceAtLeast(0), MediaPlayer.SEEK_CLOSEST)
    }
    /** Where to begin, until the video is ready. */
    private var begin = 0.0
    private fun quiet() { sound?.release(); sound = null; waiting = false }
    private fun hear(word: AudioWord) {
        val p = player ?: return
        when (word) {
            AudioWord.pause -> if (ready && p.isPlaying) { waiting = true; p.pause() }
            AudioWord.stop -> { waiting = false; if (ready && p.isPlaying) p.pause() }
            AudioWord.goOn -> if (waiting) { waiting = false; p.start() }
            AudioWord.quieter -> { quieter = true; volume() }
            AudioWord.louder -> { quieter = false; volume() }
            AudioWord.end -> {}
        }
        float()
    }

    init {
        setBackgroundColor(Color.BLACK)
        screen.surfaceTextureListener = this
        addView(screen, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT, Gravity.CENTER))
        buttons.setAnchorView(this)
        buttons.setMediaPlayer(this)
        setOnClickListener { if (shows && ready) { if (buttons.isShowing) buttons.hide() else buttons.show(3000) } }
        // A press brings the player's buttons, so it has a name for TalkBack, as AVKit gives it on an iPhone.
        contentDescription = "Video"
        post(clock)
    }
    override fun update(name: String, source: String, playing: Boolean, controls: Boolean, loops: Boolean, muted: Boolean, volume: Double, speed: Double, from: Double, fill: Boolean, background: Boolean) {
        val next = source; val play = playing
        if (name != this.name) { this.name = name; videos.shown.entries.removeAll { it.value.get() == null }; videos.shown[name] = WeakReference(this) }
        this.volume = volume.toFloat().coerceIn(0f, 1f)
        val pace = speed.toFloat().coerceIn(0.5f, 2f)
        if (pace != this.speed) { this.speed = pace; pace() }
        shows = controls; this.loops = loops; mute = muted; fills = fill; behind = background
        if (!shows) buttons.hide()
        if (next != this.source) {
            this.source = next
            this.playing = false
            quiet()
            player?.release()
            ready = false
            seeking = false
            told = -1
            begin = from
            player = MediaPlayer().also { p ->
                p.setOnPreparedListener { ready = true; fit(); volume(); say(VideoEvent.Ready(max(0, p.duration) / 1000.0)); if (begin > 0) jump(begin) else if (!this.playing) p.seekTo(1); if (this.playing) play(); float() }
                p.setOnSeekCompleteListener { seeking = false }
                p.setOnVideoSizeChangedListener { _, _, _ -> fit() }
                // The player does not say why. From a web address it is most often the connection.
                val words = if (next.startsWith("http")) "The video did not open. Check the connection and try again." else "The video did not open."
                p.setOnErrorListener { _, _, _ -> ready = false; say(VideoEvent.Failed(Failure("failed", words))); true }
                p.setOnCompletionListener { p.seekTo(0); if (this.loops) p.start() else { quiet(); this.playing = false; say(VideoEvent.Ended) } }
                screen.surfaceTexture?.let { p.setSurface(Surface(it)) }
                try { if (next.startsWith("http")) p.setDataSource(context, Uri.parse(next)) else p.setDataSource(plugin.files.at(next).path); p.prepareAsync() } catch (_: Exception) { say(VideoEvent.Failed(Failure("missing", "There is no video $next."))) }
            }
        }
        fit(); volume()
        // Only a change of the app's mind: the person may have used the buttons since.
        if (play != this.playing) { this.playing = play; if (!play) waiting = false; if (ready) if (play) play() else player?.pause() }
        float()
    }
    private fun volume() {
        val v = if (mute) 0f else if (quieter) volume / 4 else volume
        player?.setVolume(v, v)
        if (mute) quiet() else if (sound == null && ready && player?.isPlaying == true) play()
    }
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
        else if (visibility == VISIBLE && paused) { paused = false; play() }
    }
    private var paused = false
    override fun gone() { floats = 0f; removeCallbacks(clock); buttons.hide(); quiet(); player?.release(); player = null }

    override fun onSurfaceTextureAvailable(t: SurfaceTexture, w: Int, h: Int) { player?.setSurface(Surface(t)); fit() }
    override fun onSurfaceTextureSizeChanged(t: SurfaceTexture, w: Int, h: Int) = fit()
    override fun onSurfaceTextureDestroyed(t: SurfaceTexture): Boolean { player?.setSurface(null); return true }
    override fun onSurfaceTextureUpdated(t: SurfaceTexture) {}

    override fun start() { play(); float() }
    override fun pause() { waiting = false; player?.pause(); float() }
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
