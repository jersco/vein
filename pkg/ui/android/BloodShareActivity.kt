package blood

import android.os.Bundle

/** The app's share screen, written in its `share/`: a card over the app that shares, in a process of its own. Its code
 * is in the app's library under names of its own, and what it saves is its own too. */
class BloodShareActivity : BloodActivity() {
    override val card: Boolean get() = true
    override fun onCreate(saved: Bundle?) {
        Saved.name = "share-state"
        super.onCreate(saved)
    }
}
