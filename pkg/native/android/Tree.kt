package blood.widget

/** The tree `widget.View` packs, as `pkg/widget/ios/Draw.swift` reads it. Widgets draw it, and `widgets` reads a Live Activity from it. */
internal class Ink(val light: Int, val dark: Int)
internal class Font(val size: Float, val weight: Int, val design: Int, val ink: Ink, val lines: Int)
internal class Stack(val gap: Float, val align: Int, val fill: Boolean, val pad: Float, val bg: Ink?, val radius: Float)
internal sealed class Node {
    class Group(val kind: Int, val stack: Stack, val inside: List<Node>) : Node()
    class Text(val words: String, val font: Font) : Node()
    class Clock(val moment: Double, val font: Font) : Node()
    class Symbol(val name: String, val size: Float, val ink: Ink) : Node()
    class Picture(val name: String, val radius: Float) : Node()
    class Ring(val value: Float, val width: Float, val ink: Ink, val inside: List<Node>) : Node()
    class Bar(val value: Float, val height: Float, val ink: Ink) : Node()
    class Chart(val values: DoubleArray, val ink: Ink) : Node()
    class Button(val action: String, val inside: List<Node>) : Node()
    class Link(val url: String, val inside: List<Node>) : Node()
    /** All a control shows. `on` is null for a button. */
    class Control(val action: String, val symbol: String, val words: String, val on: Boolean?) : Node()
    object Spacer : Node()
    object Line : Node()
    companion object { const val COLUMN = 1; const val ROW = 2; const val LAYERS = 3 }
}

internal class Tree(private val bytes: ByteArray) {
    var background: Pair<Ink, Ink>? = null
        private set
    var opens: String? = null
        private set
    var refresh: Double? = null
        private set
    private var at = 0
    val nodes: List<Node> = read()

    private fun byte(): Int = if (at < bytes.size) bytes[at++].toInt() and 255 else 0
    private fun word(size: Int): Long { var x = 0L; for (i in 0 until size) x = x or (byte().toLong() shl (i * 8)); return x }
    private fun num() = Double.fromBits(word(8))
    private fun small() = num().toFloat()
    private fun count() = word(8).coerceIn(0L, (bytes.size - at).toLong()).toInt()
    private fun words(): String { val n = count(); return String(bytes, at, n).also { at += n } }
    private fun ink(): Ink? {
        val tag = byte(); val a = word(4).toInt(); val b = word(4).toInt()
        return when (tag) {
            0 -> Ink(0xFF1C1C1E.toInt(), 0xFFFFFFFF.toInt())
            1 -> Ink(0x993C3C43.toInt(), 0x99EBEBF5.toInt())
            2 -> Ink(0xFF0A84FF.toInt(), 0xFF409CFF.toInt())
            3 -> null
            else -> Ink(a or (255 shl 24), b or (255 shl 24))
        }
    }
    private fun solid() = ink() ?: Ink(0, 0)
    private fun stack() = Stack(small(), byte(), byte() != 0, small(), ink(), small())
    private fun font() = Font(small(), byte(), byte(), solid(), word(8).toInt())

    private fun read(): List<Node> {
        val all = ArrayList<Node>()
        while (at < bytes.size) {
            when (val op = byte()) {
                0 -> return all
                Node.COLUMN, Node.ROW, Node.LAYERS -> all.add(Node.Group(op, stack(), read()))
                4 -> all.add(Node.Text(words(), font()))
                5 -> all.add(Node.Symbol(words(), small(), solid()))
                6 -> all.add(Node.Ring(small(), small(), solid(), read()))
                7 -> all.add(Node.Bar(small(), small(), solid()))
                8 -> all.add(Node.Clock(num(), font()))
                9 -> all.add(Node.Chart(DoubleArray(count()) { num() }, solid()))
                10 -> all.add(Node.Button(words(), read()))
                11 -> all.add(Node.Link(words(), read()))
                12 -> all.add(Node.Spacer)
                13 -> all.add(Node.Line)
                14 -> background = Pair(solid(), solid())
                15 -> opens = words()
                16 -> refresh = num()
                17 -> all.add(Node.Picture(words(), small()))
                18 -> all.add(Node.Control(words(), words(), words(), byte().let { if (it == 0) null else it == 2 }))
                // A bar between two moments is as full as it is when it is drawn: Android moves it at the next drawing.
                19 -> {
                    val from = num(); val to = num()
                    val now = System.currentTimeMillis() / 1000.0
                    val full = if (to > from) ((now - from) / (to - from)).coerceIn(0.0, 1.0) else if (now >= to) 1.0 else 0.0
                    all.add(Node.Bar(full.toFloat(), small(), solid()))
                }
                else -> return all // Packed by a newer version.
            }
        }
        return all
    }
}
