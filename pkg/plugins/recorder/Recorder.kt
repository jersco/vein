package blood

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.media.MediaRecorder
import android.os.Build
import android.os.IBinder

class RecorderPlugin : Plugin(), RecorderCalls {
    /** The recording there is: how to end it, keeping the file or not. */
    private var running: ((Boolean) -> Unit)? = null
    /** Pauses it, or goes on. */
    private var holding: ((Boolean) -> Unit)? = null

    override suspend fun start(path: String, answers: Answers<RecorderEvent>) = ask(Manifest.permission.RECORD_AUDIO) { yes ->
        // The notification that says it is recording shows only with a yes to this. It records either way.
        if (yes && goesOn() && Build.VERSION.SDK_INT >= 33) ask(Manifest.permission.POST_NOTIFICATIONS) { begin(true, path, answers) }
        else begin(yes, path, answers)
    }

    private fun begin(yes: Boolean, path: String, answers: Answers<RecorderEvent>) {
        try {
            if (!yes) throw Failure("denied", "The app may not use the microphone.")
            if (running != null) throw Failure("unavailable", "It is recording already.")
            val at = files.at(path)
            at.parentFile?.mkdirs()
            // Refused before anything is touched: what was recorded under this name stays.
            val left = { at.parentFile!!.usableSpace }
            if (left() < 2L shl 20) throw Failure("failed", NO_ROOM)
            @Suppress("DEPRECATION")
            val r = if (Build.VERSION.SDK_INT >= 31) MediaRecorder(activity) else MediaRecorder()
            r.setAudioSource(MediaRecorder.AudioSource.MIC)
            r.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            r.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            r.setAudioSamplingRate(44100)
            r.setAudioEncodingBitRate(128_000)
            r.setOutputFile(at.path)
            // A call or an alarm ends it, with what there is.
            answers.hold(AudioNeed.microphone) { if (it == AudioWord.end) running?.invoke(true) }
            val away = goesOn()
            // Before the microphone starts, while the app is still in front.
            if (away) RecordService.hold(context)
            try { r.prepare(); r.start() } catch (_: Exception) { if (away) RecordService.drop(); r.release(); throw Failure("failed", "The microphone did not start.") }
            var began = System.nanoTime()
            // When it was paused, or 0.
            var idle = 0L
            val swipes = RecordService.swipes
            val later = native.later
            var over = false
            var ticks = 0
            lateinit var tick: Runnable
            fun end(keep: Boolean) {
                if (over) return
                over = true
                running = null
                holding = null
                later.removeCallbacks(tick)
                // Stopped before the first sound, there is nothing to keep.
                try { r.stop() } catch (_: RuntimeException) {}
                r.release()
                if (away) RecordService.drop()
                answers.end()
                if (keep) answers.send(RecorderEvent.Recorded(path)) else at.delete()
            }
            tick = Runnable {
                if (away && RecordService.swipes != swipes) end(true)
                // With no room Android records on and throws the sound away, without a word. Looked at once a second.
                else if (++ticks % 10 == 0 && left() < 1L shl 20) { end(true); answers.fail(Failure("failed", "The phone has no room left, so the recording ended.")) }
                else {
                    if (idle == 0L) answers.send(RecorderEvent.At((System.nanoTime() - began) / 1e9, r.maxAmplitude / 32767.0))
                    later.postDelayed(tick, 100)
                }
            }
            running = ::end
            holding = { on ->
                if (on && idle == 0L) { r.pause(); idle = System.nanoTime() }
                // The time it was paused is not part of the recording.
                if (!on && idle != 0L) { r.resume(); began += System.nanoTime() - idle; idle = 0L }
            }
            answers.onStop { end(true) }
            later.post(tick)
        } catch (e: Exception) { answers.fail(e); answers.end() }
    }

    override suspend fun finish() = ending(true)
    override suspend fun cancel() = ending(false)
    private fun ending(keep: Boolean) = (running ?: throw Failure("unavailable", "Nothing is being recorded."))(keep)
    override suspend fun pause() = hold(true)
    override suspend fun resume() = hold(false)
    private fun hold(on: Boolean) = (holding ?: throw Failure("unavailable", "Nothing is being recorded."))(on)

    /** Whether app.json says a recording goes on while the app is left: then the build has put the service in. */
    private fun goesOn() = runCatching { context.packageManager.getServiceInfo(ComponentName(context, RecordService::class.java), 0) }.isSuccess

    override suspend fun here(): RecorderEvent = RecorderEvent.Here(if (context.packageManager.hasSystemFeature(PackageManager.FEATURE_MICROPHONE)) NativeHere.Yes else NativeHere.NoneHere)
    override suspend fun access(): RecorderEvent = RecorderEvent.Access(when {
        has(Manifest.permission.RECORD_AUDIO) -> NativeAccess.Allowed
        canAsk(Manifest.permission.RECORD_AUDIO) -> NativeAccess.CanAsk
        else -> NativeAccess.SettingsOnly
    })
    override suspend fun ask(): RecorderEvent { allow(Manifest.permission.RECORD_AUDIO); return access() }
}

/**
 * While a recording goes on with the app left, Android asks for a service that says so in a notification. It is in the
 * app only when app.json has `"background_recording"`.
 */
class RecordService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val words = packageManager.getServiceInfo(ComponentName(this, RecordService::class.java), PackageManager.GET_META_DATA).metaData?.getString("blood.words") ?: "Recording"
        getSystemService(NotificationManager::class.java).createNotificationChannel(NotificationChannel("blood.recording", words, NotificationManager.IMPORTANCE_LOW))
        val open = packageManager.getLaunchIntentForPackage(packageName)?.let { PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE) }
        val note = Notification.Builder(this, "blood.recording").setSmallIcon(android.R.drawable.ic_btn_speak_now).setContentTitle(applicationInfo.loadLabel(packageManager))
            .setContentText(words).setContentIntent(open).setOngoing(true).setUsesChronometer(true)
            // Android holds a service's notification back ten seconds unless told: a recording says so at once.
            .apply { if (Build.VERSION.SDK_INT >= 31) setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE) }.build()
        try {
            if (Build.VERSION.SDK_INT >= 30) startForeground(7001, note, ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE) else startForeground(7001, note)
            running = this
        } catch (_: Exception) {}
        // It was asked for and given up before it started: it has to say it is in front before it may stop.
        if (held == 0 || running == null) stop()
        return START_NOT_STICKY
    }
    /** The app swiped out of the recent apps: whoever records ends, and the file is whole. */
    override fun onTaskRemoved(rootIntent: Intent?) { swipes++ }
    private fun stop() { stopForeground(STOP_FOREGROUND_REMOVE); stopSelf(); if (running === this) running = null }

    companion object {
        private var held = 0
        private var running: RecordService? = null
        /** How often the app has been swiped away: a recording ends when this moves. */
        var swipes = 0
            private set
        /** One more recording that may go on while the app is away. */
        fun hold(context: Context) {
            held++
            // Android refuses when the app is already away: then it records as long as the app is allowed to hear.
            if (running == null) try { context.startForegroundService(Intent(context, RecordService::class.java)) } catch (_: Exception) {}
        }
        fun drop() { held--; if (held == 0) running?.stop() }
    }
}
