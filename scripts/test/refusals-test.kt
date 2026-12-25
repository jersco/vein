import blood.NO_MORE
import blood.refusals

/** Each answer is (granted, explain). Says what is written down after them all. */
fun after(vararg answers: Pair<Boolean, Boolean>, from: Int = 0) = answers.fold(from) { n, (granted, explain) -> refusals(n, granted, explain) }

fun main() {
    val no = false to false
    val once = false to true
    val yes = true to false
    // A first no, then the last: Android stops explaining.
    check(after(once) < NO_MORE)
    check(after(once, no) == NO_MORE)
    check(after(once, no, no) == NO_MORE)
    // Refused for good with nothing written down, as after an older version of the app: no question is shown.
    check(after(no) < NO_MORE) { "the first may be a question the person closed" }
    check(after(no, no) == NO_MORE) { "it must not stay CanAsk for ever" }
    // A yes forgets everything, and a question that explains itself again can be asked again.
    check(after(yes, from = NO_MORE) == 0)
    check(after(once, from = NO_MORE) == 1)
    println("✓ refusals")
}
