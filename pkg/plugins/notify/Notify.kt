package blood

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import org.json.JSONArray
import org.json.JSONObject

class NotifyPlugin : Plugin(), NotifyCalls {
    private val manager by lazy { context.getSystemService(NotificationManager::class.java) }

    override fun setup() {
        Notes.shown = { note -> if (native.screen?.suspended == false) emit(arrived(note)) }
        // Taking back the leave for exact alarms drops the ones that wait, with the app.
        Notes.again(context)
    }

    override suspend fun here(): NotifyEvent = NotifyEvent.Here(NativeHere.Yes)
    override suspend fun access(): NotifyEvent = NotifyEvent.Access(when {
        manager.areNotificationsEnabled() -> NativeAccess.Allowed
        // Before Android 13 there is no question: they are on until the person turns them off.
        Build.VERSION.SDK_INT >= 33 && canAsk(Manifest.permission.POST_NOTIFICATIONS) -> NativeAccess.CanAsk
        else -> NativeAccess.SettingsOnly
    })
    override suspend fun ask(): NotifyEvent {
        if (Build.VERSION.SDK_INT >= 33) allow(Manifest.permission.POST_NOTIFICATIONS)
        return access()
    }
    private fun onTime(): NativeAccess = when {
        Notes.exact(context) -> NativeAccess.Allowed
        // The one of the two the person gives. An app that names neither has nothing for them to allow.
        Manifest.permission.SCHEDULE_EXACT_ALARM in (context.packageManager.getPackageInfo(context.packageName, PackageManager.GET_PERMISSIONS).requestedPermissions ?: emptyArray()) -> NativeAccess.SettingsOnly
        else -> NativeAccess.Partly
    }
    override suspend fun exact(): NotifyEvent = NotifyEvent.Exact(onTime())
    override suspend fun askExact(): NotifyEvent {
        if (Build.VERSION.SDK_INT >= 31 && onTime() == NativeAccess.SettingsOnly) visit(Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.fromParts("package", context.packageName, null)))
        return exact()
    }
    override suspend fun after(note: NotifyNote, seconds: Double) = add(written(note).put("at", System.currentTimeMillis() + (maxOf(0.1, seconds) * 1000).toLong()))
    override suspend fun at(note: NotifyNote, time: Double) = add(written(note).put("at", (time * 1000).toLong()))
    override suspend fun daily(note: NotifyNote, hour: Long, minute: Long) = add(written(note).put("hour", hour).put("minute", minute))
    override suspend fun every(note: NotifyNote, seconds: Double): NotifyEvent {
        val step = (maxOf(60.0, seconds) * 1000).toLong()
        return add(written(note).put("every", step).put("at", System.currentTimeMillis() + step))
    }
    override suspend fun weekly(note: NotifyNote, weekday: Long, hour: Long, minute: Long) = add(written(note).put("weekday", weekday).put("hour", hour).put("minute", minute))
    override suspend fun monthly(note: NotifyNote, day: Long, hour: Long, minute: Long) = add(written(note).put("day", day).put("hour", hour).put("minute", minute))
    override suspend fun cancel(id: String) { Notes.drop(context, id); manager.cancel(id, 0) }
    override suspend fun cancelAll() { for (id in Notes.waiting(context)) Notes.drop(context, id); manager.cancelAll() }
    override suspend fun waiting(): NotifyEvent = NotifyEvent.Waiting(Notes.waiting(context))
    // Android counts the notifications that are there by itself.
    override suspend fun badge(count: Long) { if (count == 0L) manager.cancelAll() }
    override suspend fun category(id: String, buttons: List<NotifyButton>) = Notes.category(context, id, written(buttons))
    override suspend fun channel(channel: NotifyChannel) {
        val importance = when (channel.importance) {
            NotifyImportance.Low -> NotificationManager.IMPORTANCE_LOW
            NotifyImportance.Normal -> NotificationManager.IMPORTANCE_DEFAULT
            NotifyImportance.High -> NotificationManager.IMPORTANCE_HIGH
        }
        // Android keeps the first settings of a channel: after that only the person changes them.
        manager.createNotificationChannel(NotificationChannel(channel.id, channel.name, importance).apply { if (!channel.sound) setSound(null, null); enableVibration(channel.vibrate) })
    }
    private fun written(n: NotifyNote): JSONObject = JSONObject().put("id", n.id).put("title", n.title).put("body", n.body).put("data", n.data).put("sound", n.sound).put("badge", n.badge)
        .put("buttons", written(n.buttons)).put("channel", n.channel)
    private fun written(buttons: List<NotifyButton>) = JSONArray().also { all -> for (b in buttons) all.put(JSONObject().put("id", b.id).put("title", b.words).put("red", b.destructive)) }
    private fun add(note: JSONObject): NotifyEvent {
        if (!manager.areNotificationsEnabled()) throw Failure("denied", "Notifications are not allowed for this app.")
        Notes.plan(context, note)
        return NotifyEvent.Scheduled(note.getString("id"))
    }
    override fun intent(intent: Intent) {
        val id = intent.getStringExtra("blood.note") ?: return; val button = intent.getStringExtra("blood.button") ?: ""; val data = intent.getStringExtra("blood.data") ?: ""
        // Once: Android keeps the intent when it starts the app again.
        intent.removeExtra("blood.note")
        manager.cancel(id, 0)
        emit(NotifyEvent.Tapped(id, button, data))
    }
}

private fun arrived(n: JSONObject) = NotifyEvent.Arrived(n.getString("id"), n.optString("title"), n.optString("body"), n.optString("data"))

/** Planned notifications. They are written down too, since Android forgets alarms when the phone restarts. */
internal object Notes {
    /** Hears of one that comes while the app is open. */
    var shown: (JSONObject) -> Unit = {}
    private fun kept(c: Context) = c.getSharedPreferences("blood.notes", Context.MODE_PRIVATE)
    fun waiting(c: Context) = kept(c).all.keys.sorted()
    /** Buttons a notification from a server names by `category`. */
    private fun categories(c: Context) = c.getSharedPreferences("blood.categories", Context.MODE_PRIVATE)
    fun category(c: Context, id: String, buttons: JSONArray) { categories(c).edit().putString(id, buttons.toString()).apply() }
    private fun alarm(c: Context, id: String) = PendingIntent.getBroadcast(c, id.hashCode(), Intent(c, NoteAlarm::class.java).setData(Uri.fromParts("note", id, null)), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)

    fun plan(c: Context, note: JSONObject) {
        val id = note.getString("id")
        kept(c).edit().putString(id, note.toString()).apply()
        val now = System.currentTimeMillis()
        val at = if (note.has("every")) nextStep(now, note.getLong("at"), note.getLong("every"))
            else if (note.has("hour")) nextNote(now, note.getInt("hour"), note.getInt("minute"), note.optInt("weekday"), note.optInt("day"))
            else note.getLong("at")
        val alarms = c.getSystemService(AlarmManager::class.java)
        // To the second where the app may. Otherwise Android may take some minutes.
        if (exact(c)) alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, alarm(c, id)) else alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, alarm(c, id))
    }
    fun exact(c: Context) = Build.VERSION.SDK_INT < 31 || c.getSystemService(AlarmManager::class.java).canScheduleExactAlarms()
    fun drop(c: Context, id: String) { kept(c).edit().remove(id).apply(); c.getSystemService(AlarmManager::class.java).cancel(alarm(c, id)) }
    fun again(c: Context) { for (note in kept(c).all.values) plan(c, JSONObject(note as String)) }
    fun ring(c: Context, id: String) {
        val note = JSONObject(kept(c).getString(id, null) ?: return)
        if (note.has("hour") || note.has("every")) plan(c, note) else kept(c).edit().remove(id).apply()
        show(c, note)
        shown(note)
    }
    fun show(c: Context, note: JSONObject) {
        val id = note.getString("id"); val loud = note.optBoolean("sound", true); val manager = c.getSystemService(NotificationManager::class.java)
        var channel = note.optString("channel")
        // A channel the app never made would drop the notification.
        if (channel.isEmpty() || manager.getNotificationChannel(channel) == null) {
            channel = if (loud) "main" else "quiet"
            manager.createNotificationChannel(NotificationChannel(channel, if (loud) "Notifications" else "Quiet notifications", if (loud) NotificationManager.IMPORTANCE_HIGH else NotificationManager.IMPORTANCE_LOW))
        }
        fun open(button: String) = PendingIntent.getActivity(c, "$id/$button".hashCode(), Intent(c, BloodActivity::class.java).setAction("blood.note.$id.$button").putExtra("blood.note", id).putExtra("blood.button", button).putExtra("blood.data", note.optString("data")), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val icon = c.resources.getIdentifier("note", "drawable", c.packageName)
        val made = Notification.Builder(c, channel).setSmallIcon(if (icon != 0) icon else android.R.drawable.ic_popup_reminder).setContentTitle(note.optString("title")).setContentText(note.optString("body"))
            .setStyle(Notification.BigTextStyle().bigText(note.optString("body"))).setAutoCancel(true).setContentIntent(open(""))
        if (note.optInt("badge", -1) >= 0) made.setNumber(note.getInt("badge"))
        val buttons = note.optJSONArray("buttons")?.takeIf { it.length() > 0 }
            ?: categories(c).getString(note.optString("category"), null)?.let { JSONArray(it) }
        for (i in 0 until (buttons?.length() ?: 0)) { val b = buttons!!.getJSONObject(i); made.addAction(Notification.Action.Builder(null, b.getString("title"), open(b.getString("id"))).build()) }
        manager.notify(id, 0, made.build())
    }
}
/** The time of a planned notification has come, or what was planned has to be planned again: the phone restarted, or
 * the person just allowed exact alarms. */
class NoteAlarm : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) { if (i.data?.scheme == "note") Notes.ring(c, i.data!!.schemeSpecificPart) else Notes.again(c) }
}
