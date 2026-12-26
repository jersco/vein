package blood

import android.app.NotificationManager
import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.util.Log
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import com.google.firebase.FirebaseApp
import com.google.firebase.FirebaseOptions
import com.google.firebase.messaging.FirebaseMessaging
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import org.json.JSONObject
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

class PushPlugin : Plugin(), PushCalls {
    override suspend fun here(): PushEvent = PushEvent.Here(when {
        Push.why(context) == null -> NativeHere.Yes
        Push.started -> NativeHere.NoneHere
        else -> NativeHere.NotSetUp
    })
    override suspend fun register(): PushEvent {
        Push.why(context)?.let { throw Failure("unavailable", it) }
        return suspendCoroutine { c ->
            FirebaseMessaging.getInstance().token.addOnCompleteListener { t ->
                if (t.isSuccessful) c.resume(PushEvent.Token("fcm", t.result))
                else c.resumeWithException(Failure("unavailable", why(t.exception)))
            }
        }
    }
    /** Google's own words for no connection are a name of a constant behind two Java classes. */
    private fun why(e: Throwable?): String {
        val said = generateSequence(e) { it.cause }.lastOrNull()?.message ?: return "Google did not answer."
        return if (said == "SERVICE_NOT_AVAILABLE") "Google cannot be reached. Check the connection and try again." else said
    }
    override suspend fun unregister() { if (Push.why(context) == null) FirebaseMessaging.getInstance().deleteToken() }
    /** A tap on a notification that Android showed by itself, which it does for one with a `notification` part. */
    override fun intent(intent: Intent) {
        val id = intent.getStringExtra("google.message_id") ?: return
        // Once: Android keeps the intent when it starts the app again.
        intent.removeExtra("google.message_id")
        val sent = intent.extras?.keySet().orEmpty().filter { !it.startsWith("google.") && !it.startsWith("gcm.") && it != "from" && it != "collapse_key" }
        val data = Push.data(sent.mapNotNull { key -> intent.getStringExtra(key)?.let { key to it } }.toMap())
        emit(NotifyEvent.Tapped(id, "", data))
    }
}

internal object Push {
    var started = false
        private set
    /** Keys of a message that say how to show it. The rest is for the app. */
    private val shown = setOf("title", "body", "id", "channel", "category", "badge")

    /** Firebase, told which project it is by app.json, not by a google-services file. */
    fun start(c: Context) {
        val to = try { JSONObject(c.assets.open("app.json").use { String(it.readBytes()) }).optJSONObject("push")?.optJSONObject("android") } catch (_: Exception) { null } ?: return
        try {
            FirebaseApp.initializeApp(c, FirebaseOptions.Builder().setApplicationId(to.getString("app_id")).setApiKey(to.getString("api_key"))
                .setProjectId(to.getString("project_id")).setGcmSenderId(to.getString("sender_id")).build())
            started = true
        } catch (e: Exception) { Log.w("Blood", "Push: app.json's push.android is not right.", e) }
    }
    /** Why there is no push here, or null when there is. */
    fun why(c: Context): String? = when {
        !started -> "app.json has no push.android with a Firebase project's app_id, api_key, project_id and sender_id."
        GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(c) != ConnectionResult.SUCCESS -> "This phone has no Google Play services."
        else -> null
    }
    /** What the server put under "data", or else what it sent beside the words to show, as JSON. */
    fun data(sent: Map<String, String>): String {
        sent["data"]?.let { return it }
        val rest = sent.filterKeys { it !in shown }
        return if (rest.isEmpty()) "" else JSONObject(rest.toSortedMap() as Map<*, *>).toString()
    }

    /** On the main thread. `done` runs when the app has finished with it. */
    fun received(c: Context, m: RemoteMessage, done: () -> Unit) {
        val front = Headless.current()?.screen?.suspended == false
        val sent = m.data
        val title = sent["title"] ?: m.notification?.title
        val body = sent["body"] ?: m.notification?.body
        val words = data(sent)
        val visible = title != null || body != null
        if (visible) {
            // Android shows one with a `notification` part by itself, but not while the app is in front.
            val id = sent["id"] ?: m.notification?.tag ?: m.messageId ?: "push"
            if (c.getSystemService(NotificationManager::class.java).areNotificationsEnabled()) Notes.show(c, JSONObject().put("id", id).put("title", title ?: "").put("body", body ?: "")
                .put("data", words).put("channel", sent["channel"] ?: m.notification?.channelId ?: "").put("category", sent["category"] ?: "").put("badge", sent["badge"]?.toIntOrNull() ?: -1))
            if (front) Headless.current()?.plugin("notify")?.emit(NotifyEvent.Arrived(id, title ?: "", body ?: "", words))
        }
        // Words alone are for the person: they do not wake the app.
        if (visible && words.isEmpty()) return done()
        val push = Headless.native(c).plugin("push") ?: return done()
        if (front) { push.emit(PushEvent.Message(words, true, 0)); done() }
        // Google gives about twenty seconds.
        else push.wake(18_000, { done() }) { job -> PushEvent.Message(words, false, job.toLong()) }
    }
}

/** Android makes it as the app's process starts, before a message can arrive. */
class PushStart : ContentProvider() {
    override fun onCreate(): Boolean { Push.start(context!!); return true }
    override fun query(uri: Uri, columns: Array<out String>?, where: String?, args: Array<out String>?, order: String?): Cursor? = null
    override fun getType(uri: Uri): String? = null
    override fun insert(uri: Uri, values: ContentValues?): Uri? = null
    override fun delete(uri: Uri, where: String?, args: Array<out String>?) = 0
    override fun update(uri: Uri, values: ContentValues?, where: String?, args: Array<out String>?) = 0
}

class PushService : FirebaseMessagingService() {
    private val main = Handler(Looper.getMainLooper())
    override fun onNewToken(token: String) { main.post { Headless.current()?.plugin("push")?.emit(PushEvent.Token("fcm", token)) } }
    /** On a thread of Google's, which keeps the phone awake until this returns. */
    override fun onMessageReceived(message: RemoteMessage) {
        val done = CountDownLatch(1)
        main.post { Push.received(applicationContext, message) { done.countDown() } }
        done.await(19, TimeUnit.SECONDS)
    }
}
