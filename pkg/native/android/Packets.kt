package blood

import android.graphics.Color
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** Reads what `native.Args` packed. A value that is not there reads as 0, false or "". */
class Reads(bytes: ByteArray) {
    private val b = ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN)
    fun long(): Long = if (b.remaining() < 8) { b.position(b.limit()); 0 } else b.long
    fun int(): Int = long().coerceIn(Int.MIN_VALUE.toLong(), Int.MAX_VALUE.toLong()).toInt()
    fun num(): Double = Double.fromBits(long())
    fun flag(): Boolean = b.hasRemaining() && b.get() != 0.toByte()
    fun byte(): Int = if (b.hasRemaining()) b.get().toInt() and 255 else 0
    fun data(): ByteArray {
        val n = long()
        if (n < 0 || n > b.remaining()) { b.position(b.limit()); return ByteArray(0) }
        return ByteArray(n.toInt()).also { b.get(it) }
    }
    fun text(): String = String(data())
    /** Milliseconds since 1970. */
    fun date(): Long = (num() * 1000).toLong()
    fun <T> list(item: () -> T): List<T> = List(int().coerceIn(0, b.limit())) { item() }
    /** A color packed as `0xRRGGBB` and an opacity. */
    fun color(): Int { val c = int(); return Color.argb((num() * 255 + 0.5).toInt().coerceIn(0, 255), c shr 16 and 255, c shr 8 and 255, c and 255) }
}

/** Packs values for `native.Reply`. */
class Writes {
    private val out = ByteArrayOutputStream()
    val bytes: ByteArray get() = out.toByteArray()
    fun long(x: Long) = apply { for (i in 0 until 8) out.write((x ushr i * 8).toInt()) }
    fun int(x: Int) = long(x.toLong())
    fun num(x: Double) = long(x.toRawBits())
    fun num(x: Float) = num(x.toDouble())
    fun flag(on: Boolean) = apply { out.write(if (on) 1 else 0) }
    fun data(d: ByteArray) = long(d.size.toLong()).raw(d)
    /** Bytes another writer packed. */
    fun raw(d: ByteArray) = apply { out.write(d, 0, d.size) }
    fun text(s: String) = data(s.toByteArray())
    /** From milliseconds since 1970. */
    fun date(ms: Long) = num(ms / 1000.0)
    fun <T> list(items: Collection<T>, write: Writes.(T) -> Unit) = apply { int(items.size); for (x in items) write(x) }
}
