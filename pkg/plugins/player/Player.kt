package blood

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.BitmapFactory
import android.media.AudioAttributes
import android.media.MediaMetadata
import android.media.MediaPlayer
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.net.Uri
import android.os.IBinder
import android.os.PowerManager

/** One track at a time, as the lock screen shows one. */
class PlayerPlugin : Plugin(), PlayerCalls {
    companion object { internal var current: PlayerPlugin? = null }

    private class Playing(val answers: Answers<PlayerEvent>, val player: MediaPlayer, val session: MediaSession, val job: Int, val skips: Boolean) {
        var ready = false
        /** What the person wants, which holds until the player is ready. */
        var playing = true
        lateinit var sound: AudioHold
        /** Paused by what the phone or the app's own microphone did, to go on when that is over. */
        var stopped = false
        var speed = 1f
        var volume = 1f
        var quiet = false
        /** A spoken notification makes it quieter for as long as it lasts. */
        fun loudness() { val v = if (quiet) volume / 4 else volume; player.setVolume(v, v) }
        var title = ""
        var artist = ""
    }
    private var track: Playing? = null
    internal var service: PlayerService? = null
    private val tick = object : Runnable { override fun run() { report(); native.later.postDelayed(this, 500) } }

    override fun setup() { current = this }

    override suspend fun play(track: PlayerTrack, answers: Answers<PlayerEvent>) = start(track, answers)
    override suspend fun pause(id: Long) { if (mine(id)) set(false) }
    override suspend fun resume(id: Long) { if (mine(id)) resume() }
    override suspend fun seek(id: Long, seconds: Double) { if (mine(id)) jump((seconds * 1000).toLong()) }
    override suspend fun setSpeed(id: Long, speed: Double) {
        if (mine(id)) track?.let { it.speed = speed.toFloat().coerceIn(0.5f, 2f); set(it.playing || it.stopped) }
    }
    override suspend fun setVolume(id: Long, volume: Double) { if (mine(id)) track?.let { it.volume = volume.toFloat().coerceIn(0f, 1f); it.loudness() } }
    override suspend fun setLoops(id: Long, loops: Boolean) { if (mine(id)) track?.player?.isLooping = loops }

    private fun mine(id: Long) = id == track?.answers?.id

    private fun start(what: PlayerTrack, answers: Answers<PlayerEvent>) {
        val source = what.source
        val from = (what.from * 1000).toInt()
        val remote = source.startsWith("https://") || source.startsWith("http://")
        val file = if (remote) null else files.at(source)
        if (file != null && !file.exists()) throw Failure("missing", "There is no file $source.")
        over()
        val player = MediaPlayer()
        val sound = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build()
        player.setAudioAttributes(sound)
        player.setWakeMode(context.applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
        val session = MediaSession(context, "player")
        val t = Playing(answers, player, session, hold(), what.skips)
        t.speed = what.speed.toFloat().coerceIn(0.5f, 2f); t.title = what.title; t.artist = what.artist
        t.volume = what.volume.toFloat().coerceIn(0f, 1f); t.loudness()
        player.isLooping = what.loops
        track = t
        val about = MediaMetadata.Builder().putString(MediaMetadata.METADATA_KEY_TITLE, what.title).putString(MediaMetadata.METADATA_KEY_ARTIST, what.artist).putString(MediaMetadata.METADATA_KEY_ALBUM, what.album)
        if (what.artwork.isNotEmpty()) BitmapFactory.decodeFile(files.at(what.artwork).path)?.let { about.putBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART, it) }
        session.setMetadata(about.build())
        session.setCallback(object : MediaSession.Callback() {
            override fun onPlay() = resume()
            override fun onPause() = set(false)
            override fun onSeekTo(pos: Long) = jump(pos)
            override fun onStop() = over()
            override fun onSkipToNext() { track?.answers?.send(PlayerEvent.Next) }
            override fun onSkipToPrevious() { track?.answers?.send(PlayerEvent.Previous) }
        })
        session.isActive = true
        player.setOnPreparedListener {
            if (track !== t) return@setOnPreparedListener
            t.ready = true
            session.setMetadata(about.putLong(MediaMetadata.METADATA_KEY_DURATION, player.duration.toLong()).build())
            if (from > 0) player.seekTo(from)
            // One that waits for a call or a recording to be over goes on waiting.
            set(t.playing || t.stopped)
        }
        player.setOnSeekCompleteListener { report() }
        player.setOnCompletionListener { if (track === t) finished() }
        player.setOnErrorListener { _, _, _ -> if (track === t) { over(); answers.fail(Failure("failed", "$source cannot be played.")) }; true }
        try {
            if (file != null) player.setDataSource(file.path) else player.setDataSource(context, Uri.parse(source))
            player.prepareAsync()
        } catch (_: Exception) { over(); throw Failure("failed", "$source cannot be played.") }
        t.sound = answers.hold(AudioNeed.media) { hear(it) }
        // The person asks to hear it: it claims the sound, and the phone says whether a call is still on.
        if (t.sound.paused) t.sound.again()
        // Born while the app records: it waits.
        if (t.sound.paused) { t.playing = false; t.stopped = true }
        context.startForegroundService(Intent(context, PlayerService::class.java))
        native.later.postDelayed(tick, 500)
        // Last, so that a stop which came already finds all of it.
        answers.onStop { over() }
    }

    /** The person or the app says go on: the sound is taken again first, if a call or another app had it. */
    private fun resume() { track?.sound?.again(); set(true) }
    private fun hear(word: AudioWord) {
        val t = track ?: return
        when (word) {
            AudioWord.pause -> if (t.playing) { set(false); t.stopped = true }
            AudioWord.stop -> set(false)
            AudioWord.goOn -> if (t.stopped) set(true)
            AudioWord.quieter -> { t.quiet = true; t.loudness() }
            AudioWord.louder -> { t.quiet = false; t.loudness() }
            AudioWord.end -> {}
        }
    }

    private fun set(on: Boolean) {
        val t = track ?: return
        // Asked to play while the microphone is open or a call is on: it begins when that is over.
        val wait = on && t.sound.paused
        t.stopped = wait
        val on = on && !wait
        t.playing = on
        if (t.ready) {
            // Setting a speed starts a paused player too, but then Android does not hear that anything plays, and the
            // headphone and media keys go elsewhere: `start` first.
            if (on) { t.player.start(); t.player.playbackParams = t.player.playbackParams.setSpeed(t.speed) } else if (t.player.isPlaying) t.player.pause()
        }
        report()
        show()
    }

    private fun jump(to: Long) { val t = track ?: return; if (t.ready) t.player.seekTo(to.coerceAtLeast(0), MediaPlayer.SEEK_CLOSEST) }

    private fun report() {
        val t = track ?: return
        val at = if (t.ready) t.player.currentPosition.toLong() else 0L
        val length = if (t.ready) t.player.duration.coerceAtLeast(0).toLong() else 0L
        var actions = PlaybackState.ACTION_PLAY or PlaybackState.ACTION_PAUSE or PlaybackState.ACTION_PLAY_PAUSE or PlaybackState.ACTION_SEEK_TO or PlaybackState.ACTION_STOP
        if (t.skips) actions = actions or PlaybackState.ACTION_SKIP_TO_NEXT or PlaybackState.ACTION_SKIP_TO_PREVIOUS
        t.session.setPlaybackState(PlaybackState.Builder().setActions(actions)
            .setState(if (t.playing) PlaybackState.STATE_PLAYING else PlaybackState.STATE_PAUSED, at, if (t.playing) t.speed else 0f).build())
        t.answers.send(PlayerEvent.At(at / 1000.0, length / 1000.0, t.playing))
    }

    /** The notification that Android asks of whatever plays while the app is away. */
    internal fun show() {
        val s = service ?: return
        val t = track
        val notes = s.getSystemService(NotificationManager::class.java)
        notes.createNotificationChannel(NotificationChannel("player", "Playing", NotificationManager.IMPORTANCE_LOW))
        val builder = Notification.Builder(s, "player").setSmallIcon(android.R.drawable.ic_media_play).setOnlyAlertOnce(true).setVisibility(Notification.VISIBILITY_PUBLIC)
        if (t != null) {
            fun button(icon: Int, label: String, does: String) = builder.addAction(Notification.Action.Builder(android.graphics.drawable.Icon.createWithResource(s, icon), label,
                PendingIntent.getService(s, does.hashCode(), Intent(s, PlayerService::class.java).setAction(does), PendingIntent.FLAG_IMMUTABLE)).build())
            if (t.skips) button(android.R.drawable.ic_media_previous, "Previous", "previous")
            if (t.playing) button(android.R.drawable.ic_media_pause, "Pause", "pause") else button(android.R.drawable.ic_media_play, "Play", "go")
            if (t.skips) button(android.R.drawable.ic_media_next, "Next", "next")
            context.packageManager.getLaunchIntentForPackage(context.packageName)?.let { builder.setContentIntent(PendingIntent.getActivity(s, 0, it, PendingIntent.FLAG_IMMUTABLE)) }
            builder.setContentTitle(t.title).setContentText(t.artist).setStyle(Notification.MediaStyle().setMediaSession(t.session.sessionToken))
        }
        s.startForeground(7411, builder.build(), ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
    }

    internal fun press(what: String) {
        when (what) {
            "pause" -> set(false)
            "go" -> resume()
            "next" -> track?.answers?.send(PlayerEvent.Next)
            "previous" -> track?.answers?.send(PlayerEvent.Previous)
        }
    }
    internal val idle get() = track == null

    private fun finished() {
        val t = track ?: return
        // The app may `play` the next one as it hears this, so this one is put away first, and the service stays.
        close()
        t.answers.send(PlayerEvent.Ended)
        finish(t.job)
        if (track == null) leave()
    }

    internal fun over() {
        val t = track ?: return
        close()
        leave()
        finish(t.job)
    }

    private fun close() {
        val t = track ?: return
        track = null
        t.answers.end()
        native.later.removeCallbacks(tick)
        t.player.release()
        t.session.isActive = false
        t.session.release()
    }

    private fun leave() {
        val s = service ?: return
        s.stopForeground(Service.STOP_FOREGROUND_REMOVE)
        s.stopSelf()
        service = null
    }
}

/** Keeps the app alive while it plays. */
class PlayerService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val player = PlayerPlugin.current
        if (player == null) { stopSelf(); return START_NOT_STICKY }
        player.service = this
        // A service started for the foreground has to say so, even when there is nothing left to play.
        player.show()
        if (player.idle) { stopForeground(STOP_FOREGROUND_REMOVE); stopSelf(); player.service = null }
        else intent?.action?.let { player.press(it) }
        return START_NOT_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) { PlayerPlugin.current?.over() }
}
