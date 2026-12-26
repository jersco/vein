package blood

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.UUID

/** What another app shares with this one: taken here, in the app or in its share screen. */
class ReceivePlugin : Plugin(), ReceiveCalls {
    /** In the app's share screen, which runs in a process of its own. */
    private val sharing get() = native.screen?.activity is BloodShareActivity
    /** What the share screen keeps for the app, until the app takes it: a folder for each screen. */
    private val inbox get() = File(context.filesDir, "shared")
    private val share = UUID.randomUUID().toString()

    override fun active(on: Boolean) { if (on && !sharing) look() }

    override suspend fun keep(shared: ReceiveShared) {
        if (!screen("receive.keep", "text ${shared.text}, link ${shared.link}, ${shared.files.size} files, data ${shared.data}")) return
        aside {
            val part = File(inbox, "$share.part").apply { deleteRecursively() }
            val to = File(inbox, share).apply { deleteRecursively() }
            // Keeping nothing takes back what was kept.
            if (shared.text == "" && shared.link == "" && shared.data == "" && shared.files.isEmpty()) return@aside
            part.mkdirs()
            val names = shared.files.mapIndexed { n, path -> "$n-${File(path).name}".also { name -> files.open(path).use { from -> File(part, name).outputStream().use(from::copyTo) } } }
            File(part, ITEM).writeText(JSONObject().put("text", shared.text).put("link", shared.link).put("data", shared.data).put("files", JSONArray(names)).toString())
            if (!part.renameTo(to)) throw Failure("failed", "What was shared could not be kept for the app.")
        }
    }

    override suspend fun finish() { if (screen("receive.finish", "")) activity.finish() }

    /** Whether this is the share screen. `vein dev --share` runs it in the app's place, which only says what it would do. */
    private fun screen(call: String, what: String): Boolean {
        if (sharing) return true
        if (!config.optBoolean("dev") || native.screen?.activity?.intent?.action != Intent.ACTION_SEND) throw Failure("unavailable", "Only the share screen keeps and finishes: see docs/device.md.")
        Log.i("Blood", "vein dev: $call $what")
        return false
    }

    /** What the share screen kept, oldest first. */
    private fun look() {
        beside {
            for (folder in inbox.listFiles()?.filter { it.isDirectory && !it.name.endsWith(".part") }?.sortedBy { it.lastModified() }.orEmpty()) {
                try {
                    val item = JSONObject(File(folder, ITEM).readText())
                    val names = item.getJSONArray("files")
                    val copies = (0 until names.length()).map { n ->
                        val name = File(names.getString(n)).name
                        val path = "tmp:received/${folder.name.take(8)}-$name"
                        files.write(path) { to -> File(folder, name).inputStream().use { it.copyTo(to) } }
                        path
                    }
                    emit(ReceiveEvent.Got(ReceiveShared(item.getString("text"), item.getString("link"), copies, item.getString("data"))))
                } catch (e: Exception) { Log.w("Blood", "What was kept could not be taken.", e) }
                folder.deleteRecursively()
            }
        }
    }

    override fun intent(intent: Intent) {
        if (intent.action != Intent.ACTION_SEND && intent.action != Intent.ACTION_SEND_MULTIPLE) return
        // Once: Android keeps the intent when it starts the app again, from the list of recent apps too.
        if (intent.getBooleanExtra(TAKEN, false) || intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        intent.putExtra(TAKEN, true)
        val words = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString().orEmpty().trim()
        val link = if (words.startsWith("http://") || words.startsWith("https://")) words.takeIf { ' ' !in it && '\n' !in it }.orEmpty() else ""
        val given = if (intent.action == Intent.ACTION_SEND) listOfNotNull(one(intent)) else many(intent)
        // Only what an app hands over as content. A path, or an address in this app's own store, would let another app
        // have this one read its own files.
        // The host, as an authority may carry a user's number in front of it: "0@the.app.shared".
        val uris = given.filter { it.scheme == "content" && it.host?.startsWith(context.packageName) != true }
        // Copying a video takes a while.
        Thread {
            val copies = uris.mapNotNull { try { files.take(it, "received") } catch (e: Exception) { Log.w("Blood", e); null } }
            if (copies.size < uris.size) emit(ReceiveEvent.Failed(Failure("failed", "Some of what was shared could not be read.")))
            val text = if (link == "") words else ""
            if (text != "" || link != "" || copies.isNotEmpty()) emit(ReceiveEvent.Got(ReceiveShared(text, link, copies, "")))
        }.start()
    }
    @Suppress("DEPRECATION")
    private fun one(intent: Intent): Uri? = if (Build.VERSION.SDK_INT >= 33) intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java) else intent.getParcelableExtra(Intent.EXTRA_STREAM)
    @Suppress("DEPRECATION")
    private fun many(intent: Intent): List<Uri> = (if (Build.VERSION.SDK_INT >= 33) intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java) else intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM)) ?: emptyList()

    private companion object { const val TAKEN = "blood.taken"; const val ITEM = "item.json" }
}
