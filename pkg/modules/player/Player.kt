package blood

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.graphics.BitmapFactory
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaMetadata
import android.media.MediaPlayer
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.net.Uri
import android.os.IBinder
import android.os.PowerManager

/** One track at a time, as the lock screen shows one. */
class PlayerModule : Module() {
    companion object { internal var current: PlayerModule? = null }

    private class Track(val call: Call, val player: MediaPlayer, val session: MediaSession, val job: Int, val skips: Boolean) {
        var ready = false
        /** What the person wants, which holds until the player is ready. */
        var playing = true
        var speed = 1f
        var title = ""
        var artist = ""
    }
    private var track: Track? = null
    internal var service: PlayerService? = null
    private var focus: AudioFocusRequest? = null
    private var unplugged: BroadcastReceiver? = null
    private val tick = object : Runnable { override fun run() { report(); native.later.postDelayed(this, 500) } }

    override fun setup() {
        current = this
        on("play") { call -> start(call) }
        on("pause") { call -> if (mine(call)) play(false) }
        on("go") { call -> if (mine(call)) play(true) }
        on("seek") { call -> if (mine(call)) seek((call.args.num() * 1000).toLong()) }
        on("speed") { call -> if (mine(call)) { track?.let { it.speed = call.args.num().toFloat().coerceIn(0.5f, 2f); play(it.playing) } } }
    }

    private fun mine(command: Call) = command.args.long() == track?.call?.id

    private fun start(call: Call) {
        val a = call.args
        val source = a.text(); val title = a.text(); val artist = a.text(); val album = a.text(); val artwork = a.text()
        val from = (a.num() * 1000).toInt(); val speed = a.num().toFloat().coerceIn(0.5f, 2f); val skips = a.flag()
        val remote = source.startsWith("https://") || source.startsWith("http://")
        val file = if (remote) null else files.at(source)
        if (file != null && !file.exists()) throw Failure("missing", "There is no file $source.")
        end()
        val player = MediaPlayer()
        val sound = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build()
        player.setAudioAttributes(sound)
        player.setWakeMode(context.applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
        val session = MediaSession(context, "player")
        val t = Track(call, player, session, hold(), skips)
        t.speed = speed; t.title = title; t.artist = artist
        track = t
        val about = MediaMetadata.Builder().putString(MediaMetadata.METADATA_KEY_TITLE, title).putString(MediaMetadata.METADATA_KEY_ARTIST, artist).putString(MediaMetadata.METADATA_KEY_ALBUM, album)
        if (artwork.isNotEmpty()) BitmapFactory.decodeFile(files.at(artwork).path)?.let { about.putBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART, it) }
        session.setMetadata(about.build())
        session.setCallback(object : MediaSession.Callback() {
            override fun onPlay() = play(true)
            override fun onPause() = play(false)
            override fun onSeekTo(pos: Long) = seek(pos)
            override fun onStop() = end()
            override fun onSkipToNext() { track?.call?.reply("next") }
            override fun onSkipToPrevious() { track?.call?.reply("previous") }
        })
        session.isActive = true
        player.setOnPreparedListener {
            if (track !== t) return@setOnPreparedListener
            t.ready = true
            session.setMetadata(about.putLong(MediaMetadata.METADATA_KEY_DURATION, player.duration.toLong()).build())
            if (from > 0) player.seekTo(from)
            play(t.playing)
        }
        player.setOnSeekCompleteListener { report() }
        player.setOnCompletionListener { if (track === t) finished() }
        player.setOnErrorListener { _, _, _ -> if (track === t) { end(); call.fail("failed", "$source cannot be played.") }; true }
        call.onStop = { end() }
        try {
            if (file != null) player.setDataSource(file.path) else player.setDataSource(context, Uri.parse(source))
            player.prepareAsync()
        } catch (_: Exception) { end(); throw Failure("failed", "$source cannot be played.") }
        val manager = context.getSystemService(AudioManager::class.java)
        focus = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN).setAudioAttributes(sound)
            // A phone call or another player: stop, and leave it to the person to go on.
            .setOnAudioFocusChangeListener({ change -> if (change == AudioManager.AUDIOFOCUS_LOSS || change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT) play(false) }, native.later)
            .build().also { manager.requestAudioFocus(it) }
        // Headphones pulled out: it should not go on aloud.
        unplugged = object : BroadcastReceiver() { override fun onReceive(c: Context, i: Intent) = play(false) }
            .also { context.registerReceiver(it, IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY)) }
        context.startForegroundService(Intent(context, PlayerService::class.java))
        native.later.postDelayed(tick, 500)
    }

    internal fun play(on: Boolean) {
        val t = track ?: return
        t.playing = on
        if (t.ready) {
            // Setting a speed starts a paused player too, but then Android does not hear that anything plays, and the
            // headphone and media keys go elsewhere: `start` first.
            if (on) { t.player.start(); t.player.playbackParams = t.player.playbackParams.setSpeed(t.speed) } else if (t.player.isPlaying) t.player.pause()
        }
        report()
        show()
    }

    private fun seek(to: Long) { val t = track ?: return; if (t.ready) t.player.seekTo(to.coerceAtLeast(0), MediaPlayer.SEEK_CLOSEST) }

    private fun report() {
        val t = track ?: return
        val at = if (t.ready) t.player.currentPosition.toLong() else 0L
        val length = if (t.ready) t.player.duration.coerceAtLeast(0).toLong() else 0L
        var actions = PlaybackState.ACTION_PLAY or PlaybackState.ACTION_PAUSE or PlaybackState.ACTION_PLAY_PAUSE or PlaybackState.ACTION_SEEK_TO or PlaybackState.ACTION_STOP
        if (t.skips) actions = actions or PlaybackState.ACTION_SKIP_TO_NEXT or PlaybackState.ACTION_SKIP_TO_PREVIOUS
        t.session.setPlaybackState(PlaybackState.Builder().setActions(actions)
            .setState(if (t.playing) PlaybackState.STATE_PLAYING else PlaybackState.STATE_PAUSED, at, if (t.playing) t.speed else 0f).build())
        t.call.reply("at") { num(at / 1000.0); num(length / 1000.0); flag(t.playing) }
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
        when (what) { "pause" -> play(false); "go" -> play(true); "next" -> track?.call?.reply("next"); "previous" -> track?.call?.reply("previous") }
    }
    internal val idle get() = track == null

    private fun finished() {
        val t = track ?: return
        // The app may `play` the next one as it hears this, so this one is put away first, and the service stays.
        close()
        t.call.reply("finished")
        finish(t.job)
        if (track == null) leave()
    }

    internal fun end() {
        val t = track ?: return
        close()
        leave()
        finish(t.job)
    }

    private fun close() {
        val t = track ?: return
        track = null
        t.call.onStop = null
        native.later.removeCallbacks(tick)
        t.player.release()
        t.session.isActive = false
        t.session.release()
        focus?.let { context.getSystemService(AudioManager::class.java).abandonAudioFocusRequest(it) }
        focus = null
        unplugged?.let { context.unregisterReceiver(it) }
        unplugged = null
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
        val player = PlayerModule.current
        if (player == null) { stopSelf(); return START_NOT_STICKY }
        player.service = this
        // A service started for the foreground has to say so, even when there is nothing left to play.
        player.show()
        if (player.idle) { stopForeground(STOP_FOREGROUND_REMOVE); stopSelf(); player.service = null }
        else intent?.action?.let { player.press(it) }
        return START_NOT_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) { PlayerModule.current?.end() }
}
