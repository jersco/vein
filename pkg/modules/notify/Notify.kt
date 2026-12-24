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
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

class NotifyModule : Module() {
    private val manager by lazy { context.getSystemService(NotificationManager::class.java) }

    override fun setup() {
        Notes.shown = { id -> if (native.screen?.suspended == false) emit("arrived") { text(id) } }
        on("ask") { call ->
            if (Build.VERSION.SDK_INT >= 33) ask(Manifest.permission.POST_NOTIFICATIONS) { yes -> call.reply("allowed") { flag(yes) } }
            else call.reply("allowed") { flag(manager.areNotificationsEnabled()) }
        }
        on("after") { call -> val note = read(call); add(call, note.put("at", System.currentTimeMillis() + (maxOf(0.1, call.args.num()) * 1000).toLong())) }
        on("at") { call -> val note = read(call); add(call, note.put("at", call.args.date())) }
        on("daily") { call -> val note = read(call); add(call, note.put("hour", call.args.int()).put("minute", call.args.int())) }
        on("cancel") { call -> val id = call.args.text(); Notes.drop(context, id); manager.cancel(id, 0) }
        on("cancel_all") { for (id in Notes.waiting(context)) Notes.drop(context, id); manager.cancelAll() }
        on("waiting") { call -> call.reply("waiting") { list(Notes.waiting(context)) { text(it) } } }
        // Android counts the notifications that are there by itself.
        on("badge") { if (it.args.int() == 0) manager.cancelAll() }
        on("category") { call -> val id = call.args.text(); Notes.category(context, id, buttons(call)) }
        on("channel") { call ->
            val a = call.args; val id = a.text(); val name = a.text()
            val importance = when (a.int()) { 0 -> NotificationManager.IMPORTANCE_LOW; 1 -> NotificationManager.IMPORTANCE_DEFAULT; else -> NotificationManager.IMPORTANCE_HIGH }
            // Android keeps the first settings of a channel: after that only the person changes them.
            manager.createNotificationChannel(NotificationChannel(id, name, importance).apply { if (!a.flag()) setSound(null, null); enableVibration(a.flag()) })
        }
    }
    private fun read(call: Call): JSONObject {
        val a = call.args
        return JSONObject().put("id", a.text()).put("title", a.text()).put("body", a.text()).put("data", a.text()).put("sound", a.flag()).put("badge", a.int())
            .put("buttons", buttons(call)).put("channel", a.text())
    }
    private fun buttons(call: Call) = JSONArray().also { all -> val a = call.args; a.list { all.put(JSONObject().put("id", a.text()).put("title", a.text()).put("red", a.flag())) } }
    private fun add(call: Call, note: JSONObject) {
        if (!manager.areNotificationsEnabled()) throw Failure("denied", "Notifications are not allowed. Call notify.ask first.")
        Notes.plan(context, note)
        call.reply("scheduled") { text(note.getString("id")) }
    }
    override fun intent(intent: Intent) {
        val id = intent.getStringExtra("blood.note") ?: return; val button = intent.getStringExtra("blood.button") ?: ""; val data = intent.getStringExtra("blood.data") ?: ""
        // Once: Android keeps the intent when it starts the app again.
        intent.removeExtra("blood.note")
        manager.cancel(id, 0)
        emit("tapped") { text(id); text(button); text(data) }
    }
}

/** Planned notifications. They are written down too, since Android forgets alarms when the phone restarts. */
internal object Notes {
    /** Hears of one that comes while the app is open. */
    var shown: (String) -> Unit = {}
    private fun kept(c: Context) = c.getSharedPreferences("blood.notes", Context.MODE_PRIVATE)
    fun waiting(c: Context) = kept(c).all.keys.sorted()
    /** Buttons a notification from a server names by `category`. */
    private fun categories(c: Context) = c.getSharedPreferences("blood.categories", Context.MODE_PRIVATE)
    fun category(c: Context, id: String, buttons: JSONArray) { categories(c).edit().putString(id, buttons.toString()).apply() }
    private fun alarm(c: Context, id: String) = PendingIntent.getBroadcast(c, id.hashCode(), Intent(c, NoteAlarm::class.java).setData(android.net.Uri.fromParts("note", id, null)), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)

    fun plan(c: Context, note: JSONObject) {
        val id = note.getString("id")
        kept(c).edit().putString(id, note.toString()).apply()
        val at = if (note.has("at")) note.getLong("at") else Calendar.getInstance().run {
            set(Calendar.HOUR_OF_DAY, note.getInt("hour")); set(Calendar.MINUTE, note.getInt("minute")); set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
            if (timeInMillis <= System.currentTimeMillis()) add(Calendar.DATE, 1)
            timeInMillis
        }
        val alarms = c.getSystemService(AlarmManager::class.java)
        // To the second where the person allows it. Otherwise Android may take some minutes.
        if (Build.VERSION.SDK_INT < 31 || alarms.canScheduleExactAlarms()) alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, alarm(c, id)) else alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, alarm(c, id))
    }
    fun drop(c: Context, id: String) { kept(c).edit().remove(id).apply(); c.getSystemService(AlarmManager::class.java).cancel(alarm(c, id)) }
    fun again(c: Context) { for (note in kept(c).all.values) plan(c, JSONObject(note as String)) }
    fun ring(c: Context, id: String) {
        val note = JSONObject(kept(c).getString(id, null) ?: return)
        if (note.has("hour")) plan(c, note) else kept(c).edit().remove(id).apply()
        show(c, note)
        shown(id)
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
/** The time of a planned notification has come, or the phone restarted. */
class NoteAlarm : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) { if (i.data?.scheme == "note") Notes.ring(c, i.data!!.schemeSpecificPart) else Notes.again(c) }
}
