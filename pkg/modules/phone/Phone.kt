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

class PhonePlugin : Plugin(), PhoneCalls {
    private var front = false
    private var ticking: (() -> Unit)? = null
    override fun active(on: Boolean) { if (on != front) { front = on; if (on) ticking?.invoke(); emit(if (on) PhoneEvent.Active else PhoneEvent.Inactive) } }

    override suspend fun about(): PhoneEvent {
        val app = context.packageManager.getPackageInfo(context.packageName, 0); val here = Locale.getDefault()
        return PhoneEvent.About(PhoneInfo(
            if (Build.MODEL.startsWith(Build.MANUFACTURER, true)) Build.MODEL else "${Build.MANUFACTURER.replaceFirstChar { it.uppercase() }} ${Build.MODEL}",
            "Android ${Build.VERSION.RELEASE}", app.versionName ?: "", "${app.longVersionCode}", here.language, here.country, TimeZone.getDefault().id))
    }

    override suspend fun locale(): PhoneEvent {
        val here = Locale.getDefault(); val list = android.os.LocaleList.getDefault()
        val signs = java.text.DecimalFormatSymbols.getInstance(here)
        val calendar = android.icu.util.Calendar.getInstance().type
        return PhoneEvent.Locale(PhoneLocale(
            (0 until list.size()).map { list[it].toLanguageTag() }, here.country,
            // A locale without a country has no currency, which Java says by throwing.
            runCatching { java.util.Currency.getInstance(here).currencyCode }.getOrDefault(""),
            signs.decimalSeparator.toString(), signs.groupingSeparator.toString(),
            android.text.format.DateFormat.is24HourFormat(context),
            android.text.TextUtils.getLayoutDirectionFromLocale(here) == android.view.View.LAYOUT_DIRECTION_RTL,
            if (calendar == "gregorian") "gregory" else if (calendar.startsWith("islamic")) "islamic" else calendar))
    }

    override suspend fun device(): PhoneEvent {
        val app = context.packageManager.getPackageInfo(context.packageName, 0)
        val memory = android.app.ActivityManager.MemoryInfo().also { context.getSystemService(android.app.ActivityManager::class.java).getMemoryInfo(it) }
        return PhoneEvent.Device(PhoneDevice(
            Build.MANUFACTURER.replaceFirstChar { it.uppercase() }, Build.MODEL, context.resources.configuration.smallestScreenWidthDp >= 600,
            Build.HARDWARE == "ranchu" || Build.HARDWARE == "goldfish", memory.totalMem, Runtime.getRuntime().availableProcessors().toLong(),
            context.applicationInfo.loadLabel(context.packageManager).toString(), context.packageName, app.firstInstallTime / 1000, source()))
    }

    override suspend fun cellular(): PhoneEvent {
        val phone = context.getSystemService(android.telephony.TelephonyManager::class.java)
        // Before Android 13 the kind of network is only told to apps that may read the whole phone's state.
        val type = try { phone?.dataNetworkType ?: 0 } catch (_: SecurityException) { 0 }
        val generation = when (type) {
            0 -> ""; 20 -> "5G"; 13, 19 -> "4G"; 1, 2, 4, 7, 11, 16 -> "2G"; else -> "3G"
        }
        return PhoneEvent.Cellular(PhoneCellular(generation, phone?.networkOperatorName ?: ""))
    }

    override suspend fun address(): PhoneEvent {
        val net = context.getSystemService(ConnectivityManager::class.java)
        val all = net.getLinkProperties(net.activeNetwork)?.linkAddresses ?: emptyList()
        return PhoneEvent.Address(all.map { it.address }.firstOrNull { it is java.net.Inet4Address }?.hostAddress ?: "")
    }

    override suspend fun now(): PhoneEvent = PhoneEvent.Now(System.currentTimeMillis() / 1000)

    override suspend fun clock(answers: Answers<PhoneEvent>) {
        fun send() {
            val now = java.time.Instant.now(); val rules = java.time.ZoneId.systemDefault().rules
            var at = now.minusSeconds(5L * 366 * 86400); val end = now.plusSeconds(2L * 366 * 86400)
            val shifts = mutableListOf(at to rules.getOffset(at).totalSeconds)
            while (true) { val next = rules.nextTransition(at) ?: break; if (next.instant > end) break; at = next.instant; shifts += at to next.offsetAfter.totalSeconds }
            val order = android.text.format.DateFormat.getBestDateTimePattern(Locale.getDefault(), "dMMMM")
            answers.send(PhoneEvent.Time(PhoneClock(
                now.epochSecond, shifts.map { PhoneShift(it.first.epochSecond, it.second.toLong()) }, TimeZone.getDefault().id,
                java.util.Calendar.getInstance().firstDayOfWeek - 1L, LocaleData.getMeasurementSystem(ULocale.getDefault()) == LocaleData.MeasurementSystem.SI,
                order.indexOf('d') < order.indexOf('M'))))
        }
        // Android itself says when a minute, the time or the zone changes.
        val watch = object : BroadcastReceiver() { override fun onReceive(c: Context, i: Intent) { TimeZone.setDefault(null); send() } }
        context.registerReceiver(watch, IntentFilter(Intent.ACTION_TIME_TICK).apply { addAction(Intent.ACTION_TIME_CHANGED); addAction(Intent.ACTION_TIMEZONE_CHANGED) })
        ticking = ::send
        answers.onStop { ticking = null; context.unregisterReceiver(watch) }
        send()
    }

    override suspend fun battery(answers: Answers<PhoneEvent>) {
        val power = context.getSystemService(PowerManager::class.java)
        var last = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        fun send() {
            val b = last ?: return; val most = b.getIntExtra(BatteryManager.EXTRA_SCALE, 100); val status = b.getIntExtra(BatteryManager.EXTRA_STATUS, 0)
            answers.send(PhoneEvent.Battery(b.getIntExtra(BatteryManager.EXTRA_LEVEL, -1).toDouble() / most, status == BatteryManager.BATTERY_STATUS_CHARGING || status == BatteryManager.BATTERY_STATUS_FULL, power.isPowerSaveMode))
        }
        val watch = object : BroadcastReceiver() { override fun onReceive(c: Context, i: Intent) { if (i.action == Intent.ACTION_BATTERY_CHANGED) last = i; if (!isInitialStickyBroadcast) send() } }
        context.registerReceiver(watch, IntentFilter(Intent.ACTION_BATTERY_CHANGED).apply { addAction(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED) })
        answers.onStop { context.unregisterReceiver(watch) }
        send()
    }

    override suspend fun network(answers: Answers<PhoneEvent>) {
        val net = context.getSystemService(ConnectivityManager::class.java)
        fun send(c: NetworkCapabilities?) {
            val kind = when { c == null -> "none"; c.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "wifi"; c.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "cellular"; c.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "wired"; else -> "other" }
            answers.send(PhoneEvent.Network(c != null, kind, c?.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED) == false))
        }
        var said = ""
        val watch = object : ConnectivityManager.NetworkCallback() {
            override fun onCapabilitiesChanged(n: Network, c: NetworkCapabilities) { val key = "${c.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED)} ${(0..4).map(c::hasTransport)}"; if (key != said) { said = key; send(c) } }
            override fun onLost(n: Network) { said = ""; send(null) }
        }
        net.registerDefaultNetworkCallback(watch)
        answers.onStop { net.unregisterNetworkCallback(watch) }
        if (net.activeNetwork == null) send(null)
    }

    override suspend fun open(link: String) {
        try { activity.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(link))) } catch (_: android.content.ActivityNotFoundException) { throw Failure("unavailable", "Nothing on this phone opens $link.") }
    }
    override suspend fun canOpen(link: String): PhoneEvent =
        PhoneEvent.CanOpen(link, Intent(Intent.ACTION_VIEW, Uri.parse(link)).resolveActivity(context.packageManager) != null)
    override suspend fun settings() { activity.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", activity.packageName, null))) }
    override suspend fun hideKeyboard() {
        // The view takes the focus from a text view, which would keep the keyboard up.
        native.view.requestFocus()
        activity.getSystemService(android.view.inputmethod.InputMethodManager::class.java).hideSoftInputFromWindow(native.view.windowToken, 0)
    }
    override suspend fun dragHidesKeyboard(on: Boolean) { native.view.dragHidesKeyboard = on }
    override suspend fun awake(on: Boolean) { native.awake(on) }
    // Android's own question for a review comes with a library from Google. The app's page in the store is the plain way.
    override suspend fun review() { try { activity.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=${activity.packageName}"))) } catch (_: android.content.ActivityNotFoundException) {} }

    /** The store that installed this copy: the app's installer as Android remembers it. */
    @Suppress("DEPRECATION")
    private fun source(): String {
        val by = try {
            if (Build.VERSION.SDK_INT >= 30) context.packageManager.getInstallSourceInfo(context.packageName).installingPackageName
            else context.packageManager.getInstallerPackageName(context.packageName)
        } catch (_: Exception) { null }
        return if (by == "com.android.vending") "store" else by.orEmpty()
    }
}
