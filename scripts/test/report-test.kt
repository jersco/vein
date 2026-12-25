// `ReportQueue.kt` on its own, with a clock of ours. Run by scripts/test/report-test.sh.
import blood.ReportQueue
import java.io.File
import kotlin.system.exitProcess

private class Around : ReportQueue.Around {
    var wall = 1_000_000L
    var steady = 5_000L
    private val timers = mutableListOf<Pair<Long, Runnable>>()
    override fun wall() = wall
    override fun steady() = steady
    override fun later(ms: Long, run: Runnable) { timers.add(steady + ms to run) }
    override fun cancel(run: Runnable) { timers.removeAll { it.second === run } }
    override fun about() = "1.0" to "test"
    override fun warn(words: String, why: Exception) { println("warn: $words $why") }
    fun pass(ms: Long) {
        val end = steady + ms
        while (true) {
            val due = timers.filter { it.first <= end }.minByOrNull { it.first } ?: break
            timers.remove(due)
            wall += due.first - steady
            steady = due.first
            due.second.run()
        }
        wall += end - steady
        steady = end
    }
}

private var failed = false
private fun says(what: String, ok: Boolean) { println((if (ok) "ok   " else "NOT  ") + what); if (!ok) failed = true }

fun main() {
    val folder = File.createTempFile("report", "").let { it.delete(); it.mkdirs(); it }
    val around = Around()
    val heard = mutableListOf<Pair<Long, List<ReportQueue.Entry>>>()
    fun open() = ReportQueue(folder, around).apply { listen { heard.add(around.steady to it) }; front(true) }
    var queue = open()
    fun kept(): List<ReportQueue.Entry> {
        val seen = mutableListOf<List<ReportQueue.Entry>>()
        ReportQueue(folder, around).apply { listen { seen.add(it) } }
        around.pass(0)
        return seen.firstOrNull().orEmpty()
    }
    fun all() = heard.lastOrNull()?.second.orEmpty()
    val event = ReportQueue.EVENT; val error = ReportQueue.ERROR; val crash = ReportQueue.CRASH

    queue.stopped("trap: bounds_check in a:b.c at app.blood:1")
    says("a stop is written at once", kept().map { it.kind } == listOf(crash))
    queue = open(); around.pass(0)
    queue.sent(all().map { it.number }.toSet())

    queue.note(error, "old error", emptyList())
    for (i in 0 until 1100) queue.note(event, "many", listOf("i" to "$i"))
    around.pass(1100)
    // What the file holds, drained batch by batch.
    heard.clear()
    queue = open()
    around.pass(1)
    val got = mutableListOf<ReportQueue.Entry>()
    while (heard.isNotEmpty()) {
        val batch = heard.removeAt(0).second
        got += batch
        queue.sent(batch.map { it.number }.toSet())
        if (heard.isEmpty()) around.pass(10_000)
    }
    says("at most 1,000, and the error stays while old events go", got.size == 1000 && got.any { it.name == "old error" } && got.none { it.fields == listOf("i" to "0") })

    // As a process that died between writing and renaming leaves it.
    File(folder, "blood-report.new").writeText("what was on its way")
    queue.allow(false); queue.note(event, "no", emptyList()); queue.stopped("trap: 4"); around.pass(60_000)
    says("a no leaves nothing half written behind", !File(folder, "blood-report.new").exists())
    says("a no keeps nothing, crashes neither", kept().isEmpty() && File(folder, "blood-report.no").exists() && !File(folder, "blood-report").exists())
    File(folder, "blood-report").writeText("{}")
    queue = open(); around.pass(1100)
    says("a no outlasts a broken queue", kept().isEmpty())
    says("a no is there to ask after a new start", !queue.allowed)
    queue.allow(true)
    says("and a yes", queue.allowed)

    for (broken in listOf("{}", "[]", "nonsense", "RPT1￿￿￿￿")) {
        File(folder, "blood-report").writeText(broken)
        heard.clear()
        queue = open(); queue.note(event, "after", emptyList()); around.pass(11_000)
        says("a broken file is empty and never stops a start", all().map { it.name } == listOf("after"))
        queue.sent(all().map { it.number }.toSet())
    }

    heard.clear()
    for (i in 0 until 1000) { queue.note(error, "flood", emptyList()); around.pass(5) }
    around.pass(11_000)
    says("a flood is one entry that counts", all().size == 1 && all()[0].count == 1000L)
    queue.sent(all().map { it.number }.toSet())

    queue.note(event, "jump", emptyList()); around.wall -= 3_600_000; around.pass(2000); queue.note(event, "jump", emptyList())
    around.pass(11_000)
    queue.sent(all().map { it.number }.toSet()); around.pass(11_000)
    says("a clock set back does not merge what is seconds apart", heard.takeLast(2).flatMap { it.second }.count { it.name == "jump" && it.count == 1L } == 2)
    queue.sent(all().map { it.number }.toSet())

    heard.clear()
    queue.note(event, "later", emptyList()); around.pass(10_000_000)
    val gaps = heard.zipWithNext { a, b -> (b.first - a.first) / 1000 }
    says("unanswered it comes again, pauses double up to an hour", gaps.take(8) == listOf(30L, 60, 120, 240, 480, 960, 1920, 3600))
    queue.front(false); heard.clear(); around.pass(36_000_000)
    says("off the screen it does not pile up", heard.isEmpty())
    queue.front(true)
    says("back on the screen it comes once", heard.size == 1)

    // A full queue: what one entry more costs, and what sending it all costs.
    val log = File(folder, "blood-report")
    fun inode() = java.nio.file.Files.getAttribute(log.toPath(), "unix:ino")
    queue.sent(all().map { it.number }.toSet()); queue.allow(false); queue.allow(true); queue.front(true); heard.clear()
    for (i in 0 until 1000) queue.note(event, "full", listOf("i" to "$i", "pad" to "x".repeat(400)))
    around.pass(1)
    val full = log.length(); var file = inode()
    queue.note(event, "one more", emptyList()); around.pass(1)
    says("one entry more is written after the others, not all of them again (${log.length() - full} bytes)", inode() == file && log.length() - full in 50..300)
    var anew = 0
    var sent = 0
    while (heard.isNotEmpty()) {
        val batch = heard.removeAt(0).second
        sent += batch.size
        queue.sent(batch.map { it.number }.toSet())
        if (inode() != file) { anew += 1; file = inode() }
        if (heard.isEmpty()) around.pass(10_000)
    }
    // The oldest was already handed over when one more pushed it out, so its number comes through too.
    says("sending $sent of them writes the file anew $anew times", sent in 1000..1001 && anew in 1..6 && log.length() < 70_000)

    // A process that died while it wrote leaves half a record at the end.
    queue.note(event, "whole", emptyList()); queue.stopped("trap: 4")
    log.appendBytes(byteArrayOf(0, 0, 1, 0, 1, 2, 3))
    queue = open(); queue.note(event, "after the half", emptyList()); around.pass(1)
    says("half a record loses nothing, neither before nor after it", kept().map { it.name } == listOf("", "whole", "after the half"))

    // As the queue was kept before it was a log.
    queue.allow(false); queue.allow(true)
    val old = java.io.ByteArrayOutputStream()
    java.io.DataOutputStream(old).apply {
        writeInt(0x52505431); writeInt(1)
        fun text(s: String) { writeInt(s.length); writeBytes(s) }
        writeLong(7); writeByte(event); text("from before"); writeInt(0); writeLong(1); writeLong(1); text("1.0"); text("test")
    }
    log.writeBytes(old.toByteArray())
    queue = open(); queue.note(event, "and now", emptyList()); around.pass(1)
    says("what an earlier version of the app left is kept", kept().map { it.name } == listOf("from before", "and now"))

    heard.clear(); around.pass(1)
    queue.sent(kept().map { it.number }.toSet())
    heard.clear()
    queue.note(event, "now", emptyList()); queue.flush()
    says("flush hands over at once", all().map { it.name } == listOf("now"))
    queue.flush()
    says("and again what was not said sent", heard.size == 2)

    folder.deleteRecursively()
    if (failed) exitProcess(1)
}
