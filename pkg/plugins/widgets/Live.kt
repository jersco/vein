package blood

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
import blood.widget.Node
import blood.widget.Tree

/**
 * A Live Activity on Android: a notification that stays. Android 16 lifts it to the top, with a chip in the status bar,
 * if it is one of its own kinds, so it cannot be drawn from the trees: they are read for what they say.
 */
internal object Live {
    private const val CHANNEL = "blood.live"
    private const val ID = 0x1EAF
    private const val PROMOTED = "android.permission.POST_PROMOTED_NOTIFICATIONS"
    private fun tag(name: String) = "blood.live:$name"
    private fun manager(c: Context) = c.getSystemService(NotificationManager::class.java)

    /** What one place says: its words, its first clock, how far along its first bar or ring is, and its first symbol. */
    private class Seen(vararg places: ByteArray) {
        val words = ArrayList<String>()
        var clock: Double? = null
        var progress: Float? = null
        var symbol: String? = null
        var tint: Int? = null
        var opens: String? = null

        init { for (place in places) { val tree = Tree(place); look(tree.nodes); opens = opens ?: tree.opens } }

        private fun look(all: List<Node>) {
            for (n in all) when (n) {
                is Node.Text -> if (n.words.isNotBlank()) words.add(n.words)
                is Node.Clock -> clock = clock ?: n.moment
                is Node.Bar -> { progress = progress ?: n.value; tint = tint ?: n.ink.light }
                is Node.Ring -> { progress = progress ?: n.value; tint = tint ?: n.ink.light; look(n.inside) }
                is Node.Symbol -> if (symbol == null) { symbol = n.name; tint = tint ?: n.ink.light }
                is Node.Group -> look(n.inside)
                is Node.Button -> look(n.inside)
                is Node.Link -> look(n.inside)
                else -> {}
            }
        }
    }

    /** Whether app.json has `"live_activities": true`: the build names the permission only then. */
    fun declared(c: Context) = c.packageManager.getPackageInfo(c.packageName, PackageManager.GET_PERMISSIONS).requestedPermissions?.contains(PROMOTED) == true

    fun allowed(c: Context) = manager(c).areNotificationsEnabled()

    /** The eight trees as `widgets.show_activity` packs them, each with its length before it. */
    private fun places(drawing: ByteArray): List<ByteArray> {
        val all = ArrayList<ByteArray>(8)
        var at = 0
        repeat(8) {
            var size = 0
            if (at + 4 <= drawing.size) for (i in 0 until 4) size = size or ((drawing[at + i].toInt() and 255) shl (i * 8))
            at += 4
            all.add(if (at + size <= drawing.size) drawing.copyOfRange(at, at + size) else ByteArray(0))
            at += size
        }
        return all
    }

    /** Whether the person still has it: an activity they swiped away does not come back. */
    fun shown(c: Context, name: String) = manager(c).activeNotifications.any { it.tag == tag(name) && it.id == ID }

    fun show(c: Context, name: String, drawing: ByteArray) {
        val (lock, compactLeading, compactTrailing, minimal) = places(drawing)
        val (leading, trailing, center, bottom) = places(drawing).drop(4)
        val card = Seen(lock)
        val wide = Seen(center, leading, trailing, bottom)
        val chip = Seen(compactTrailing)
        val mark = Seen(compactLeading, minimal)
        val words = card.words.ifEmpty { wide.words }
        val moment = card.clock ?: wide.clock ?: chip.clock
        val progress = card.progress ?: wide.progress

        manager(c).createNotificationChannel(NotificationChannel(CHANNEL, "Live updates", NotificationManager.IMPORTANCE_LOW))
        val made = Notification.Builder(c, CHANNEL)
            .setContentTitle(words.firstOrNull() ?: c.applicationInfo.loadLabel(c.packageManager))
            .setContentText(words.drop(1).joinToString(" · "))
            .setOngoing(true).setOnlyAlertOnce(true).setCategory(Notification.CATEGORY_PROGRESS)
            .setContentIntent(opening(c, card.opens ?: ""))
        val icon = mark.symbol ?: card.symbol
        val drawn = icon?.let { Symbols(c).icon(it, 96) }
        if (drawn != null) made.setSmallIcon(drawn) else made.setSmallIcon(android.R.drawable.ic_popup_reminder)
        (card.tint ?: mark.tint)?.let { made.setColor(it) }
        if (moment != null) {
            made.setShowWhen(true).setWhen((moment * 1000).toLong()).setUsesChronometer(true)
            if (moment * 1000 > System.currentTimeMillis()) made.setChronometerCountDown(true)
        } else made.setShowWhen(false)
        val part = progress?.let { (it.coerceIn(0f, 1f) * 100).toInt() }
        // Only Android 16 has these. The build moves them out of the way of older ones.
        if (Build.VERSION.SDK_INT >= 36) {
            if (part != null) made.setStyle(Notification.ProgressStyle().addProgressSegment(Notification.ProgressStyle.Segment(100)).setProgress(part))
            chip.words.firstOrNull()?.let { made.setShortCriticalText(it) }
        } else if (part != null) made.setProgress(100, part, false)
        // Asked for by its name in the extras, which an older Android passes over.
        made.extras.putBoolean("android.requestPromotedOngoing", true)
        manager(c).notify(tag(name), ID, made.build())
    }

    /** As `finish_activity` says: gone now, gone after `seconds`, or left until the person swipes it away. */
    fun end(c: Context, name: String, seconds: Double) {
        LiveLater.plan(c, name, 0.0, ByteArray(0))
        if (seconds == 0.0) return manager(c).cancel(tag(name), ID)
        val shown = manager(c).activeNotifications.firstOrNull { it.tag == tag(name) && it.id == ID } ?: return
        val made = Notification.Builder.recoverBuilder(c, shown.notification).setOngoing(false).setUsesChronometer(false).setShowWhen(false)
        made.extras.putBoolean("android.requestPromotedOngoing", false)
        if (seconds > 0) made.setTimeoutAfter((seconds * 1000).toLong())
        manager(c).notify(tag(name), ID, made.build())
    }

    private fun opening(c: Context, url: String): PendingIntent {
        val intent = if (url == "") Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER) else Intent(Intent.ACTION_VIEW, Uri.parse(url))
        intent.setClassName(c, "blood.BloodActivity").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return PendingIntent.getActivity(c, url.hashCode(), intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }
}

/**
 * A Live Activity's later drawing, shown at its moment by an alarm, so with the app closed too. The alarm is not exact,
 * which needs no permission: Android may be some minutes late. A restart takes the notification and the alarm with it.
 */
class LiveLater : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        val name = i.data?.schemeSpecificPart ?: return
        if (Live.shown(c, name)) Live.show(c, name, i.getByteArrayExtra("blood.drawing") ?: return)
    }

    companion object {
        /** Plans `drawing` for the moment `at`, in place of what was planned for `name`. Empty plans nothing. */
        fun plan(c: Context, name: String, at: Double, drawing: ByteArray) {
            val intent = Intent(c, LiveLater::class.java).setData(Uri.fromParts("live", name, null)).putExtra("blood.drawing", drawing)
            val alarm = PendingIntent.getBroadcast(c, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            val alarms = c.getSystemService(AlarmManager::class.java)
            if (drawing.isEmpty()) alarms.cancel(alarm) else alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, (at * 1000).toLong(), alarm)
        }
    }
}
