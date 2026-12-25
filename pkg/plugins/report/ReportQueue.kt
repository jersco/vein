package blood

import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.File
import java.io.IOException
import kotlin.random.Random

/**
 * The queue behind `report`, in plain Kotlin so that it runs on its own. `report.blood` says what it promises;
 * `Report.swift` and `report.js` keep the same rules. All of it runs on one thread.
 *
 * One batch is out at a time. It stays in the file until the app says it was sent; unanswered, it goes out again after
 * a pause that doubles, from half a minute to an hour.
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
    private var dirty = false
    /** When each entry last happened, for counting a flood up in place, on the steady clock. */
    private val seen = HashMap<Long, Long>()
    private var front = false
    /** A batch that nobody answered while the app was off the screen. */
    private var overdue = false

    private val ring = Runnable { rang() }
    private val write = Runnable { write() }
    private val file = File(folder, "blood-report")
    private val no = File(folder, "blood-report.no")
    private val allowed get() = !no.exists()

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
        entries = try { decode(bytes) } catch (e: Exception) { mutableListOf() }
        loaded = true
        return true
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
                return writeSoon()
            }
        }
        val (version, system) = host.about()
        val entry = Entry(Random.nextLong(1, 1L shl 52), kind, name, fields, host.wall(), 1, version, system)
        entries.add(entry)
        seen[entry.number] = steady
        trim()
    }

    /** At most 500 entries and 256,000 characters: the oldest events go first, then errors, crashes last. */
    private fun trim() {
        var total = entries.sumOf { it.size }
        while (entries.size > 500 || total > 256_000) {
            var i = entries.indexOfFirst { it.kind == EVENT }
            if (i < 0) i = entries.indexOfFirst { it.kind == ERROR }
            val gone = entries.removeAt(maxOf(i, 0))
            total -= gone.size
            out.remove(gone.number)
            seen.remove(gone.number)
        }
        writeSoon()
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
        entries.removeAll { it.number in numbers }
        out.removeAll(numbers)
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
            if (dirty) write()
            if (out.isEmpty()) give()
        }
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

    private fun write() {
        stopWriting()
        if (!loaded || !allowed) return
        try {
            val new = File(folder, "blood-report.new")
            new.writeBytes(encode(entries))
            // In one step, so a crash leaves the old one.
            if (!new.renameTo(file)) throw IOException("Cannot replace ${file.path}")
        } catch (e: IOException) {
            host.warn("The reports could not be written", e)
        }
    }
    /** A flood of entries costs one write a second. */
    private fun writeSoon() {
        if (dirty) return
        dirty = true
        host.later(1000, write)
    }
    private fun stopWriting() {
        dirty = false
        host.cancel(write)
    }

    companion object {
        const val EVENT = 0
        const val ERROR = 1
        const val CRASH = 2
        private const val MARK = 0x52505431

        private fun encode(entries: List<Entry>): ByteArray {
            val bytes = ByteArrayOutputStream()
            val w = DataOutputStream(bytes)
            fun text(s: String) { val b = s.toByteArray(); w.writeInt(b.size); w.write(b) }
            w.writeInt(MARK)
            w.writeInt(entries.size)
            for (e in entries) {
                w.writeLong(e.number); w.writeByte(e.kind); text(e.name)
                w.writeInt(e.fields.size)
                for ((name, value) in e.fields) { text(name); text(value) }
                w.writeLong(e.at); w.writeLong(e.count); text(e.version); text(e.system)
            }
            return bytes.toByteArray()
        }

        private fun decode(bytes: ByteArray): MutableList<Entry> {
            val r = DataInputStream(bytes.inputStream())
            // No length can be more than what is there: a broken file asks for no memory of its own.
            fun length(): Int = r.readInt().also { if (it < 0 || it > bytes.size) throw IOException("not a queue") }
            fun text(): String = String(ByteArray(length()).also { r.readFully(it) })
            if (r.readInt() != MARK) throw IOException("not a queue")
            return MutableList(length()) {
                val number = r.readLong(); val kind = r.readByte().toInt(); val name = text()
                val fields = List(length()) { text() to text() }
                Entry(number, kind, name, fields, r.readLong(), r.readLong(), text(), text())
            }
        }
    }
}
