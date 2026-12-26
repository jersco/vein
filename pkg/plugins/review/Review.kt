package blood

import com.google.android.play.core.review.ReviewManagerFactory

/** Google Play's own box for a review. Where Play cannot show it, nothing happens: the person did not ask for anything. */
class ReviewPlugin : Plugin(), ReviewCalls {
    override suspend fun request() {
        val play = ReviewManagerFactory.create(context)
        // The answers come on the main thread. Play does not say whether the box was shown.
        play.requestReviewFlow().addOnCompleteListener { asked -> if (asked.isSuccessful) play.launchReviewFlow(activity, asked.result) }
    }
}
