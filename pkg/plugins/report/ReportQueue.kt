package blood

import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import kotlin.random.Random

/**
 * The queue behind `report`, in plain Kotlin so that it runs on its own. `report.blood` says what it promises;
 * `Report.swift` and `report.js` keep the same rules. All of it runs on one thread.
 *
 * One batch is out at a time. It stays in the file until the app says it was sent; unanswered, it goes out again after
 * a pause that doubles, from half a minute to an hour.
 *
 * The file is a log: an entry is written after the ones before it, and so is the news that some are gone. It is written
 * anew only once more than half of it is out of date, so a full queue costs no more per entry than an empty one.
 *
 * The person's no is a file of its own, so that a queue that is broken or cannot be read never loses it.
 */
internal class ReportQueue(private val folder: File, private val host: Around) {
    /** What the queue needs from around it. */
    interface Around {
        /** Milliseconds since 1970. */
        fun wall(): Long
        /** Milliseconds on a clock that nobody sets. */
        fun steady(): Long
        fun later(ms: Long, run: Runnable)
        fun cancel(run: Runnable)
        /** The app's version and the system. */
        fun about(): Pair<String, String>
        fun warn(words: String, why: Exception)
    }

    class Entry(val number: Long, val kind: Int, val name: String, val fields: List<Pair<String, String>>, val at: Long, var count: Long, val version: String, val system: String) {
        /** About what it takes in the file, in characters. */
        val size = 100 + letters(name) + letters(version) + letters(system) + fields.sumOf { 8 + letters(it.first) + letters(it.second) }
        /** The bytes of its latest record in the log. */
        var stored = 0
        private fun letters(s: String) = s.codePointCount(0, s.length)
    }

    /** Hands the app a batch. Null while the app has no plugin to hear it. */
    var hear: ((List<Entry>) -> Unit)? = null
    /** What waits, once the file could be read. */
    private var entries = mutableListOf<Entry>()
    private var loaded = false
    /** The numbers of the batch that is out. */
    private val out = HashSet<Long>()
    private var pause = 30_000L
    private var waiting = false
    /** The log's records that are still to be written. */
    private var pending = ByteArrayOutputStream()
    private var appending = false
    /** The entries whose count went up and is still to be written. */
    private val counted = HashSet<Long>()
    /** The log's length, the bytes of it that still count, and the characters the entries take. */
    private var long = 0L
    private var live = 0L
    private var total = 0L
    /** The file has to be written anew: it is in the old form, or ends in half a record. */
    private var stale = false
    /** When each entry last happened, for counting a flood up in place, on the steady clock. */
    private val seen = HashMap<Long, Long>()
    private var front = false
    /** A batch that nobody answered while the app was off the screen. */
    private var overdue = false

    private val ring = Runnable { rang() }
    private val write = Runnable { write() }
    private val append = Runnable { append() }
    private val file = File(folder, "blood-report")
    private val no = File(folder, "blood-report.no")
    val allowed get() = !no.exists()

    /** False while the file cannot be read. Unreadable is not empty: then nothing is kept and nothing written. A file
     * that is read and makes no sense is empty. */
    private fun load(): Boolean {
        if (loaded) return true
        val bytes = try {
            file.readBytes()
        } catch (e: IOException) {
            if (file.exists()) return false
            ByteArray(0)
        }
        read(bytes)
        total = entries.sumOf { it.size.toLong() }
        live = entries.sumOf { it.stored.toLong() }
        long = bytes.size.toLong()
        loaded = true
        return true
    }

    /** What the log says waits. What makes no sense ends it: a process that died while writing left half a record. */
    private fun read(bytes: ByteArray) {
        val kept = LinkedHashMap<Long, Entry>()
        val r = DataInputStream(bytes.inputStream())
        var whole = false
        try {
            when (r.readInt()) {
                MARK -> {
                    while (r.available() > 0) {
                        val length = r.readInt()
                        if (length < 1 || length > r.available()) throw IOException("half a record")
                        val record = DataInputStream(ByteArray(length).also { r.readFully(it) }.inputStream())
                        if (record.readByte() == PUT) entry(record).let { it.stored = 4 + length; kept[it.number] = it }
                        else repeat(record.readInt()) { kept.remove(record.readLong()) }
                    }
                    whole = true
                }
                // How the queue was kept before it was a log.
                OLD -> repeat(r.readInt()) { entry(r).let { kept[it.number] = it } }
            }
        } catch (e: Exception) {}
        entries = kept.values.toMutableList()
        stale = !whole && bytes.isNotEmpty()
    }

    /** A screen's plugin listens from now on. */
    fun listen(to: (List<Entry>) -> Unit) {
        hear = to
        out.clear()
        pause = 30_000L
        // What an earlier run left goes out at once, after what the host says at its start. Looked at now: the call that
        // made the plugin has not added yet.
        if (load() && entries.isNotEmpty()) host.later(0, ring)
    }

    fun note(kind: Int, name: String, fields: List<Pair<String, String>>) {
        if (!allowed || !load()) return
        val steady = host.steady()
        if (kind != CRASH) {
            val same = entries.lastOrNull { it.kind == kind && it.name == name && it.fields == fields && it.number !in out }
            val last = same?.let { seen[it.number] }
            if (same != null && last != null && steady - last < 1000) {
                same.count += 1
                seen[same.number] = steady
                counted.add(same.number)
                return writeSoon()
            }
        }
        val (version, system) = host.about()
        val entry = Entry(Random.nextLong(1, 1L shl 52), kind, name, fields, host.wall(), 1, version, system)
        entries.add(entry)
        seen[entry.number] = steady
        total += entry.size
        put(entry)
        trim()
    }

    /** At most 1,000 entries and 1,000,000 characters: the oldest events go first, then errors, crashes last. */
    private fun trim() {
        val gone = mutableListOf<Long>()
        while (entries.size > 1000 || total > 1_000_000) {
            var i = entries.indexOfFirst { it.kind == EVENT }
            if (i < 0) i = entries.indexOfFirst { it.kind == ERROR }
            val old = entries.removeAt(maxOf(i, 0))
            total -= old.size
            live -= old.stored
            out.remove(old.number)
            seen.remove(old.number)
            gone.add(old.number)
        }
        drop(gone)
        if (out.isNotEmpty()) return
        if (entries.size >= 20) give() else if (!waiting) ringAfter(10_000L)
    }

    /** Hands the app one batch, crashes first, unless one is already out. */
    private fun give() {
        stopRing()
        val to = hear ?: return
        if (!allowed || !load() || out.isNotEmpty() || entries.isEmpty()) return
        val batch = entries.sortedBy { if (it.kind == CRASH) 0 else 1 }.take(20)
        for (e in batch) out.add(e.number)
        to(batch)
        ringAfter(pause)
    }

    /** The ten seconds are up, or nobody answered the batch that is out. */
    private fun rang() {
        waiting = false
        if (out.isNotEmpty()) {
            // Off the screen there may be nobody to take it, and each try would lie waiting for the next screen.
            if (!front) { overdue = true; return }
            out.clear()
            pause = minOf(pause * 2, 3_600_000L)
        }
        give()
    }

    fun sent(numbers: Set<Long>) {
        if (!load()) return
        val gone = entries.filter { it.number in numbers }
        entries.removeAll { it.number in numbers }
        total -= gone.sumOf { it.size.toLong() }
        live -= gone.sumOf { it.stored.toLong() }
        out.removeAll(numbers)
        drop(gone.map { it.number })
        write()
        if (out.isNotEmpty()) return
        pause = 30_000L
        stopRing()
        if (entries.size >= 20) give() else if (entries.isNotEmpty()) ringAfter(10_000L)
    }

    fun allow(yes: Boolean) {
        if (yes == allowed) return
        // Forgotten either way, so that nothing from the time of a no is ever handed over.
        stopWriting()
        pending = ByteArrayOutputStream()
        counted.clear()
        total = 0
        live = 0
        long = 0
        stale = false
        file.delete()
        // What a process that died while writing left beside it.
        File(folder, "blood-report.new").delete()
        val kept = try { if (yes) no.delete() else no.createNewFile() } catch (e: IOException) { host.warn("The answer could not be kept", e); false }
        if (!kept) host.warn("The answer could not be kept", IOException(no.path))
        entries.clear()
        loaded = true
        out.clear()
        seen.clear()
        stopRing()
    }

    /** The app came to the front, or left it. */
    fun front(on: Boolean) {
        front = on
        if (on) {
            if (overdue) { overdue = false; rang() }
        } else {
            write()
            if (out.isEmpty()) give()
        }
    }

    /** Hands over now what waits, also a batch that was handed over and not said to be sent. */
    fun flush() {
        out.clear()
        pause = 30_000L
        give()
    }

    /** The process lives on after Blood stops, but nobody hears the batch that is out, so it is written at once. */
    fun stopped(words: String) {
        // The screen that listened is over: the next plugin to be made hears of this.
        hear = null
        out.clear()
        pause = 30_000L
        stopRing()
        note(CRASH, "", listOf("words" to words))
        write()
    }

    private fun ringAfter(ms: Long) {
        stopRing()
        waiting = true
        host.later(ms, ring)
    }
    private fun stopRing() {
        waiting = false
        overdue = false
        host.cancel(ring)
    }

    /** One record of the log: its length, then what `body` writes. */
    private fun record(body: (DataOutputStream) -> Unit) {
        val bytes = ByteArrayOutputStream()
        body(DataOutputStream(bytes))
        DataOutputStream(pending).apply { writeInt(bytes.size()); bytes.writeTo(this) }
        // Once what is running now is done, so that many at once are one write.
        if (appending) return
        appending = true
        host.later(0, append)
    }
    private fun put(e: Entry) {
        val before = pending.size()
        record { it.writeByte(PUT.toInt()); write(it, e) }
        live += pending.size() - before - e.stored
        e.stored = pending.size() - before
    }
    private fun drop(numbers: List<Long>) {
        if (numbers.isEmpty()) return
        counted.removeAll(numbers.toSet())
        record { w -> w.writeByte(DROP); w.writeInt(numbers.size); for (n in numbers) w.writeLong(n) }
    }

    /** Writes the records that wait at the end of the log, or the whole log anew when most of it is out of date. */
    private fun append() {
        host.cancel(append)
        appending = false
        if (!loaded || !allowed) return
        if (stale || long + pending.size() > 2 * live + 65_536) return rewrite()
        if (pending.size() == 0) return
        try {
            if (long == 0L) return rewrite()
            FileOutputStream(file, true).use { pending.writeTo(it) }
            long += pending.size()
            pending = ByteArrayOutputStream()
        } catch (e: IOException) {
            host.warn("The reports could not be written", e)
            stale = true
        }
    }

    private fun rewrite() {
        try {
            val bytes = ByteArrayOutputStream()
            val w = DataOutputStream(bytes)
            w.writeInt(MARK)
            for (e in entries) {
                val one = ByteArrayOutputStream()
                DataOutputStream(one).apply { writeByte(PUT.toInt()); write(this, e) }
                w.writeInt(one.size())
                one.writeTo(w)
                e.stored = 4 + one.size()
            }
            val new = File(folder, "blood-report.new")
            new.writeBytes(bytes.toByteArray())
            // In one step, so a crash leaves the old one.
            if (!new.renameTo(file)) throw IOException("Cannot replace ${file.path}")
            long = bytes.size().toLong()
            live = long - 4
            stale = false
            pending = ByteArrayOutputStream()
            counted.clear()
        } catch (e: IOException) {
            host.warn("The reports could not be written", e)
            stale = true
        }
    }

    /** Everything that waits to be written, counts too, at once. */
    private fun write() {
        stopWriting()
        if (!loaded || !allowed) return
        for (e in entries) if (e.number in counted) put(e)
        counted.clear()
        append()
    }
    /** A flood of the same entry costs one write a second. */
    private var soon = false
    private fun writeSoon() {
        if (soon) return
        soon = true
        host.later(1000, write)
    }
    private fun stopWriting() {
        soon = false
        host.cancel(write)
        host.cancel(append)
        appending = false
    }

    companion object {
        const val EVENT = 0
        const val ERROR = 1
        const val CRASH = 2
        private const val OLD = 0x52505431
        private const val MARK = 0x52505432
        private const val PUT: Byte = 1
        private const val DROP = 2

        private fun write(w: DataOutputStream, e: Entry) {
            fun text(s: String) { val b = s.toByteArray(); w.writeInt(b.size); w.write(b) }
            w.writeLong(e.number); w.writeByte(e.kind); text(e.name)
            w.writeInt(e.fields.size)
            for ((name, value) in e.fields) { text(name); text(value) }
            w.writeLong(e.at); w.writeLong(e.count); text(e.version); text(e.system)
        }

        private fun entry(r: DataInputStream): Entry {
            // No length can be more than what is there: a broken file asks for no memory of its own.
            fun length(): Int = r.readInt().also { if (it < 0 || it > r.available()) throw IOException("not a queue") }
            fun text(): String = String(ByteArray(length()).also { r.readFully(it) })
            val number = r.readLong(); val kind = r.readByte().toInt(); val name = text()
            val fields = List(length()) { text() to text() }
            return Entry(number, kind, name, fields, r.readLong(), r.readLong(), text(), text())
        }
    }
}
