// How the owner writes numbers and dates, for `ui.Locale.read` (pkg/ui/ext/locale.blood): a few fixed values as the
// system's own formatters write them, then the names in the app's language.
package blood

import android.content.Context
import android.icu.text.NumberFormat
import android.icu.text.SimpleDateFormat
import android.icu.util.GregorianCalendar
import android.icu.util.ULocale
import android.text.format.DateFormat
import java.text.DateFormatSymbols
import java.util.Locale

internal const val LocaleLines = 266 // ui.EV_LOCALE

// The first language the person asks for that the app has words in (`vein` lists them), else English.
private fun spoken(context: Context): String {
    val list = context.resources.getIdentifier("blood_languages", "array", context.packageName)
    if (list == 0) return "en"
    val has = context.resources.getStringArray(list)
    val wanted = context.resources.configuration.locales
    for (i in 0 until wanted.size()) {
        var tag = wanted[i].toLanguageTag()
        while (tag.isNotEmpty()) {
            if (tag in has) return tag
            tag = tag.substringBeforeLast('-', "")
        }
        has.firstOrNull { it.substringBefore('-') == wanted[i].language }?.let { return it }
    }
    return "en"
}

internal fun localeLines(context: Context): String {
    // Blood reads figures from 0 to 9, and counts years the Gregorian way.
    val owner = Locale.Builder().setLocale(context.resources.configuration.locales[0]).setUnicodeLocaleKeyword("nu", "latn").build()
    fun written(format: NumberFormat, x: Double, places: Int): String {
        format.minimumFractionDigits = places
        format.maximumFractionDigits = places
        return format.format(x)
    }
    fun dated(template: String, hour: Int): String {
        val format = SimpleDateFormat(DateFormat.getBestDateTimePattern(owner, template), ULocale.forLocale(owner))
        format.calendar = GregorianCalendar()
        return format.format(GregorianCalendar(2026, 0, 5, hour, 5).time)
    }
    val time = if (DateFormat.is24HourFormat(context)) "Hm" else "hm"
    val number = NumberFormat.getNumberInstance(owner)
    val lines = mutableListOf(
        (android.icu.util.Calendar.getInstance(owner).firstDayOfWeek - 1).toString(),
        written(number, -1234567.8, 1),
        written(number, 1234.0, 0),
        written(NumberFormat.getPercentInstance(owner), 0.25, 0),
        dated("yMd", 13), dated(time, 13), dated(time, 9))
    val chosen = spoken(context)
    val words = DateFormatSymbols(Locale.forLanguageTag(chosen))
    lines.addAll(words.months.take(12))
    lines.addAll(words.shortMonths.take(12))
    // Java counts weekdays from 1.
    lines.addAll(words.weekdays.drop(1))
    lines.addAll(words.shortWeekdays.drop(1))
    lines.add("=$chosen")
    return lines.joinToString("\n")
}
