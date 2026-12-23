package blood

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.icu.util.LocaleData
import android.icu.util.ULocale
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import java.util.Locale
import java.util.TimeZone

class PhoneModule : Module() {
    private var front = false
    private var ticking: (() -> Unit)? = null
    override fun active(on: Boolean) { if (on != front) { front = on; if (on) ticking?.invoke(); emit(if (on) "active" else "inactive") } }

    override fun setup() {
        on("about") { call ->
            val app = activity.packageManager.getPackageInfo(activity.packageName, 0); val here = Locale.getDefault()
            call.reply("about") {
                text(if (Build.MODEL.startsWith(Build.MANUFACTURER, true)) Build.MODEL else "${Build.MANUFACTURER.replaceFirstChar { it.uppercase() }} ${Build.MODEL}")
                text("Android ${Build.VERSION.RELEASE}")
                text(app.versionName ?: "")
                text("${app.longVersionCode}")
                text(here.language)
                text(here.country)
                text(TimeZone.getDefault().id)
            }
        }
        on("now") { call -> call.reply("now") { long(System.currentTimeMillis() / 1000) } }
        on("clock") { call ->
            fun send() {
                val now = java.time.Instant.now(); val rules = java.time.ZoneId.systemDefault().rules
                var at = now.minusSeconds(5L * 366 * 86400); val end = now.plusSeconds(2L * 366 * 86400)
                val shifts = mutableListOf(at to rules.getOffset(at).totalSeconds)
                while (true) { val next = rules.nextTransition(at) ?: break; if (next.instant > end) break; at = next.instant; shifts += at to next.offsetAfter.totalSeconds }
                call.reply("time") { long(now.epochSecond); list(shifts) { long(it.first.epochSecond); int(it.second) }; text(TimeZone.getDefault().id); int(java.util.Calendar.getInstance().firstDayOfWeek - 1); flag(LocaleData.getMeasurementSystem(ULocale.getDefault()) == LocaleData.MeasurementSystem.SI); val order = android.text.format.DateFormat.getBestDateTimePattern(Locale.getDefault(), "dMMMM"); flag(order.indexOf('d') < order.indexOf('M')) }
            }
            // Android itself says when a minute, the time or the zone changes.
            val watch = object : BroadcastReceiver() { override fun onReceive(c: Context, i: Intent) { TimeZone.setDefault(null); send() } }
            activity.registerReceiver(watch, IntentFilter(Intent.ACTION_TIME_TICK).apply { addAction(Intent.ACTION_TIME_CHANGED); addAction(Intent.ACTION_TIMEZONE_CHANGED) })
            ticking = ::send
            call.onStop = { ticking = null; activity.unregisterReceiver(watch) }
            send()
        }
        on("battery") { call ->
            val power = activity.getSystemService(PowerManager::class.java)
            var last = activity.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
            fun send() {
                val b = last ?: return; val most = b.getIntExtra(BatteryManager.EXTRA_SCALE, 100); val status = b.getIntExtra(BatteryManager.EXTRA_STATUS, 0)
                call.reply("battery") { num(b.getIntExtra(BatteryManager.EXTRA_LEVEL, -1).toDouble() / most); flag(status == BatteryManager.BATTERY_STATUS_CHARGING || status == BatteryManager.BATTERY_STATUS_FULL); flag(power.isPowerSaveMode) }
            }
            val watch = object : BroadcastReceiver() { override fun onReceive(c: Context, i: Intent) { if (i.action == Intent.ACTION_BATTERY_CHANGED) last = i; if (!isInitialStickyBroadcast) send() } }
            activity.registerReceiver(watch, IntentFilter(Intent.ACTION_BATTERY_CHANGED).apply { addAction(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED) })
            call.onStop = { activity.unregisterReceiver(watch) }
            send()
        }
        on("network") { call ->
            val net = activity.getSystemService(ConnectivityManager::class.java)
            fun send(c: NetworkCapabilities?) {
                val kind = when { c == null -> "none"; c.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "wifi"; c.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "cellular"; c.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "wired"; else -> "other" }
                call.reply("network") { flag(c != null); text(kind); flag(c?.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED) == false) }
            }
            var said = ""
            val watch = object : ConnectivityManager.NetworkCallback() {
                override fun onCapabilitiesChanged(n: Network, c: NetworkCapabilities) { val key = "${c.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED)} ${(0..4).map(c::hasTransport)}"; if (key != said) { said = key; send(c) } }
                override fun onLost(n: Network) { said = ""; send(null) }
            }
            net.registerDefaultNetworkCallback(watch)
            call.onStop = { net.unregisterNetworkCallback(watch) }
            if (net.activeNetwork == null) send(null)
        }
        on("open") { call ->
            val link = call.args.text()
            try { activity.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(link))) } catch (_: android.content.ActivityNotFoundException) { throw Failure("unavailable", "Nothing on this phone opens $link.") }
        }
        on("settings") { activity.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", activity.packageName, null))) }
        on("hideKeyboard") {
            // The view takes the focus from a text view, which would keep the keyboard up.
            native.view.requestFocus()
            activity.getSystemService(android.view.inputmethod.InputMethodManager::class.java).hideSoftInputFromWindow(native.view.windowToken, 0)
        }
        on("dragHidesKeyboard") { native.view.dragHidesKeyboard = it.args.flag() }
        on("awake") { native.awake(it.args.flag()) }
        // Android's own question for a review comes with a library from Google. The app's page in the store is the plain way.
        on("review") { try { activity.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=${activity.packageName}"))) } catch (_: android.content.ActivityNotFoundException) {} }
    }
}
