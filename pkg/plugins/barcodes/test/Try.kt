// Reads every picture in expected.tsv with the decoder Android's camera uses: `sh pkg/plugins/barcodes/test/run.sh`.
import blood.CodeReader
import java.io.File
import javax.imageio.ImageIO
import kotlin.system.exitProcess

fun main(args: Array<String>) {
    val dir = File(args[0])
    var wrong = 0
    var all = 0
    var spent = 0L
    var looks = 0
    for (line in File(dir, "expected.tsv").readLines()) {
        if (line.isEmpty()) continue
        val (name, reads) = line.split("\t")
        val picture = ImageIO.read(File(dir, name))
        val w = picture.width
        val h = picture.height
        // A camera's rows are often longer than the picture is wide.
        val stride = w + 16
        val grey = ByteArray(stride * h)
        for (y in 0 until h) for (x in 0 until w) grey[y * stride + x] = picture.raster.getSample(x, y, 0).toByte()
        val reader = CodeReader()
        val start = System.nanoTime()
        // The same picture again and again, as a phone held still sees it, for every way the reader looks at one.
        var got: String? = null
        var taken = 0
        while (got == null && taken < 3 * CodeReader.LEANS.size) { got = reader(grey, w, h, stride); taken++ }
        spent += System.nanoTime() - start
        looks += taken
        // And no look, of all of them, may say something that is not there.
        val every = CodeReader()
        val others = List(3 * CodeReader.LEANS.size) { every(grey, w, h, stride) }.filter { it != null && it != reads }.toSet()
        if (others.isNotEmpty()) { wrong++; println("FALSE $name: $others") }
        // Straight, sideways and dim ones are read at once.
        if (got != null && !name.contains("-tilted") && !name.contains("-slant") && taken > 2) { wrong++; println("SLOW $name: $taken looks") }
        else if (got != null && taken > 2) println("$name: $taken looks")
        all++
        if ((got ?: "-") != reads) { wrong++; println("WRONG $name: ${got ?: "-"}, not $reads") }
    }
    println("$all pictures, $wrong wrong, ${spent / 1_000_000 / looks} ms a look on this computer")
    exitProcess(if (wrong == 0 && all > 0) 0 else 1)
}
