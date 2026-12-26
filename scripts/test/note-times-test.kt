// The dates Android gives a repeating note: scripts/test/note-times-test.sh, which hands the cases as arguments.
import blood.nextNote
import blood.nextStep
import java.text.SimpleDateFormat
import java.util.GregorianCalendar
import java.util.Locale
import java.util.TimeZone
import kotlin.system.exitProcess

fun main(cases: Array<String>) {
    val zone = TimeZone.getTimeZone("America/New_York")
    val words = SimpleDateFormat("MM-dd HH:mm", Locale.US).apply { timeZone = zone }
    var failed = false
    fun check(name: String, good: Boolean, got: String) { println("${if (good) "ok " else "NOT"} $name${if (good) "" else " -> $got"}"); failed = failed || !good }
    for (line in cases) {
        val part = line.split("|").map { it.trim() }
        val (hour, minute, weekday, day) = part[1].split(" ").map { it.toInt() }
        val (month, date) = part[2].split("-").map { it.toInt() }
        var at = GregorianCalendar(zone).apply { clear(); set(2027, month - 1, date, 12, 0) }.timeInMillis
        val got = part[3].split(",").joinToString(", ") { at = nextNote(at, hour, minute, weekday, day, zone); words.format(at) }
        check(part[0], got == part[3], got)
    }
    check("a missed repeat is not made up", nextStep(1_000_500, 1_000_000, 100) == 1_000_600L && nextStep(999, 1_000, 100) == 1_000L && nextStep(1_000, 1_000, 100) == 1_100L, "")
    exitProcess(if (failed) 1 else 0)
}
