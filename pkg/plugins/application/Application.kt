package blood

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.icu.util.LocaleData
import android.icu.util.ULocale
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Log
import java.util.Locale
import java.util.TimeZone

class ApplicationPlugin : Plugin(), ApplicationCalls {
    private var front = false
    private var ticking: (() -> Unit)? = null
    override fun active(on: Boolean) { if (on != front) { front = on; if (on) ticking?.invoke(); emit(if (on) ApplicationEvent.Active else ApplicationEvent.Inactive) } }

    override suspend fun about(): ApplicationEvent {
        val app = context.packageManager.getPackageInfo(context.packageName, 0)
        return ApplicationEvent.About(ApplicationAbout(
            context.applicationInfo.loadLabel(context.packageManager).toString(), context.packageName, app.versionName ?: "",
            "${app.longVersionCode}", app.firstInstallTime / 1000, source(), native.config.optBoolean("dev"), ""))
    }

    override suspend fun locale(): ApplicationEvent {
        val here = Locale.getDefault(); val list = android.os.LocaleList.getDefault()
        val signs = java.text.DecimalFormatSymbols.getInstance(here)
        val calendar = android.icu.util.Calendar.getInstance().type
        return ApplicationEvent.Locale(ApplicationLocale(
            (0 until list.size()).map { list[it].toLanguageTag() }, here.country,
            // A locale without a country has no currency, which Java says by throwing.
            runCatching { java.util.Currency.getInstance(here).currencyCode }.getOrDefault(""),
            signs.decimalSeparator.toString(), signs.groupingSeparator.toString(),
            android.text.format.DateFormat.is24HourFormat(context),
            android.text.TextUtils.getLayoutDirectionFromLocale(here) == android.view.View.LAYOUT_DIRECTION_RTL,
            if (calendar == "gregorian") "gregory" else if (calendar.startsWith("islamic")) "islamic" else calendar))
    }

    override suspend fun now(): ApplicationEvent = ApplicationEvent.Now(System.currentTimeMillis() / 1000)

    override suspend fun clock(answers: Answers<ApplicationEvent>) {
        fun send() {
            val now = java.time.Instant.now(); val rules = java.time.ZoneId.systemDefault().rules
            var at = now.minusSeconds(5L * 366 * 86400); val end = now.plusSeconds(2L * 366 * 86400)
            val shifts = mutableListOf(at to rules.getOffset(at).totalSeconds)
            while (true) { val next = rules.nextTransition(at) ?: break; if (next.instant > end) break; at = next.instant; shifts += at to next.offsetAfter.totalSeconds }
            val order = android.text.format.DateFormat.getBestDateTimePattern(Locale.getDefault(), "dMMMM")
            answers.send(ApplicationEvent.Time(ApplicationClock(
                now.epochSecond, shifts.map { ApplicationShift(it.first.epochSecond, it.second.toLong()) }, TimeZone.getDefault().id,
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

    override suspend fun open(link: String) {
        try { activity.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(link))) } catch (_: android.content.ActivityNotFoundException) { throw Failure("unavailable", "Nothing on this device opens $link.") }
    }
    override suspend fun bare(link: String) {
        if (native.config.optBoolean("dev")) Log.w("Blood", "application.open(\"$link\") opens nothing: an address starts with its scheme. For a web page, write \"https://$link\".")
    }
    override suspend fun canOpen(link: String): ApplicationEvent =
        ApplicationEvent.CanOpen(link, Intent(Intent.ACTION_VIEW, Uri.parse(link)).resolveActivity(context.packageManager) != null)
    override suspend fun settings() { activity.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", activity.packageName, null))) }
    override suspend fun hideKeyboard() {
        // The view takes the focus from a text view, which would keep the keyboard up.
        native.view.requestFocus()
        activity.getSystemService(android.view.inputmethod.InputMethodManager::class.java).hideSoftInputFromWindow(native.view.windowToken, 0)
    }
    override suspend fun dragHidesKeyboard(on: Boolean) { native.view.dragHidesKeyboard = on }
    private var kept = false
    override suspend fun awake(on: Boolean) { kept = on; native.awake(on) }
    /** Not made for Android yet. */
    override suspend fun frameMeter(on: Boolean) {}
    override fun end() { if (kept) native.awake(false) }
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
