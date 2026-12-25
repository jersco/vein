import blood.Failure
import blood.Reads
import blood.Writes

/** Android's Failure, packed and read back, with the kit's own code and without one. */
fun main() {
    for (theirs in listOf("card_declined", "")) {
        val w = Writes()
        Failure("failed", "The card was declined.", theirs).write(w)
        val r = Reads(w.bytes)
        val words = listOf(r.text(), r.text(), r.text())
        check(words == listOf("failed", "The card was declined.", theirs)) { "$words" }
        val again = Failure(Reads(w.bytes))
        check(again.code == "failed" && again.theirCode == theirs)
    }
    println("✓ Android: a failure carries the kit's code")
}
