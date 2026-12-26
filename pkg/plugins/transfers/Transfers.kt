package blood

import android.app.DownloadManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PersistableBundle
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread

/** Downloads are the system's, uploads a job of ours. */
class TransfersPlugin : Plugin(), TransfersCalls {
    private val main = Handler(Looper.getMainLooper())
    private var front = false
    private var watching = false

    override suspend fun download(transfer: TransfersTransfer) = start(transfer, up = false)
    override suspend fun upload(transfer: TransfersTransfer) = start(transfer, up = true)
    override suspend fun cancel(name: String) = Transfers.cancel(context, name)
    override suspend fun list(): TransfersEvent {
        Transfers.dropStopped(context)
        return TransfersEvent.Names(Transfers.names(context))
    }
    override fun active(on: Boolean) { front = on; if (on) watch() }
    fun sent(name: String, part: Double) { if (front) emit(TransfersEvent.Progress(name, part)) }

    private fun start(t: TransfersTransfer, up: Boolean) {
        val name = t.name; val url = t.url; val path = t.file
        val headers = t.headers.map { it.name to it.value }
        val scheme = Uri.parse(url).scheme
        if (scheme != "http" && scheme != "https") throw Failure("failed", "\"$url\" is not a web address.")
        Transfers.cancel(context, name)
        if (up) {
            if (!path.startsWith("asset:") && !files.at(path).isFile) throw Failure("missing", "There is no file $path.")
            Transfers.upload(context, name, url, path, t.method.ifEmpty { "POST" }, headers, t.wifiOnly)
        } else {
            files.at(path) // refuses a path outside the app
            Transfers.download(context, name, url, path, headers, t.wifiOnly)
            watch()
        }
    }

    /** Android says nothing about how far a download is: it has to be asked, while someone looks. */
    private fun watch() {
        if (watching || !front) return
        watching = true
        val tick = object : Runnable {
            val said = HashMap<String, Double>()
            override fun run() {
                // Only what moved: one that stands still is not news twice a second.
                for ((name, part) in Transfers.progress(context)) if (said.put(name, part) != part) emit(TransfersEvent.Progress(name, part))
                for (id in Transfers.gaveUp(context)) Transfers.finished(context, id) {}
                // Until the server has answered there is nothing to say yet, and without a network not for a long while.
                if (front && Transfers.downloading(context)) main.postDelayed(this, 500) else watching = false
            }
        }
        main.postDelayed(tick, 500)
    }
}

/** An upload is a job: Android runs it when there is a network, also after a restart. */
class TransferJobs : JobService() {
    /** What tells each running upload to stop, by job. */
    private val running = HashMap<Int, AtomicBoolean>()
    private val main = Handler(Looper.getMainLooper())

    override fun onStartJob(p: JobParameters): Boolean {
        // What the person asked for says so in a notification, at once and then as it goes.
        val shown: (Double) -> Unit = { part -> if (Build.VERSION.SDK_INT >= 34 && p.isUserInitiatedJob) show(p, part) }
        shown(0.0)
        val stopped = AtomicBoolean()
        running[p.jobId] = stopped
        thread { Transfers.send(applicationContext, p.extras, stopped, shown) { again -> main.post { running.remove(p.jobId, stopped); jobFinished(p, again) } } }
        return true
    }
    private fun show(p: JobParameters, part: Double) {
        if (Build.VERSION.SDK_INT < 34) return
        getSystemService(NotificationManager::class.java).createNotificationChannel(NotificationChannel("blood.uploads", "Uploads", NotificationManager.IMPORTANCE_LOW))
        val note = Notification.Builder(this, "blood.uploads").setSmallIcon(android.R.drawable.stat_sys_upload)
            .setContentTitle(p.extras.getString("file")!!.substringAfterLast('/').removePrefix("tmp:")).setProgress(100, (part * 100).toInt(), false).setOnlyAlertOnce(true).setOngoing(true).build()
        setNotification(p, p.jobId, note, JOB_END_NOTIFICATION_POLICY_REMOVE)
    }
    /** Android wants the time back, or the upload was cancelled. What sends now stops; true runs the job again later. */
    override fun onStopJob(p: JobParameters): Boolean {
        running.remove(p.jobId)?.set(true)
        return true
    }
}

/** What is under way, by the app's name for it. On disk, as the app may be gone when an answer comes. */
internal object Transfers {
    /** From this size an upload is one the person asked for, which Android 14 lets run past a job's few minutes. */
    private const val LARGE = 20L * 1024 * 1024
    private fun kept(c: Context) = c.getSharedPreferences("blood.transfers", Context.MODE_PRIVATE)
    private fun downloads(c: Context) = c.getSystemService(DownloadManager::class.java)
    private fun jobs(c: Context) = c.getSystemService(JobScheduler::class.java)
    private fun entry(c: Context, name: String) = kept(c).getString(name, null)?.let(::JSONObject)
    fun names(c: Context): List<String> = kept(c).all.keys.sorted()

    fun cancel(c: Context, name: String) {
        val e = entry(c, name) ?: return
        kept(c).edit().remove(name).commit()
        if (e.has("download")) downloads(c).remove(e.getLong("download")) else jobs(c).cancel(e.getInt("job"))
    }

    fun download(c: Context, name: String, url: String, path: String, headers: List<Pair<String, String>>, wifi: Boolean) {
        // The system writes only to the app's part of shared storage. It is moved from there when it is whole.
        val request = DownloadManager.Request(Uri.parse(url))
            .setDestinationInExternalFilesDir(c, "blood-downloads", "${System.nanoTime()}")
            .setTitle(path.substringAfterLast('/').removePrefix("tmp:"))
            .setAllowedOverMetered(!wifi)
        for ((key, value) in headers) request.addRequestHeader(key, value)
        val id = downloads(c).enqueue(request)
        kept(c).edit().putString(name, JSONObject().put("download", id).put("file", path).toString()).commit()
    }

    fun downloading(c: Context) = names(c).any { entry(c, it)?.has("download") == true }

    fun progress(c: Context): List<Pair<String, Double>> = names(c).mapNotNull { name ->
        val id = entry(c, name)?.optLong("download", -1) ?: return@mapNotNull null
        if (id < 0) return@mapNotNull null
        downloads(c).query(DownloadManager.Query().setFilterById(id))?.use { q ->
            if (!q.moveToFirst()) return@use null
            val done = q.getLong(q.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR))
            val all = q.getLong(q.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES))
            if (all > 0) name to minOf(1.0, done.toDouble() / all) else null
        }
    }

    /** Downloads that ended for want of room, or of a place to write. Android tells nobody about these. */
    fun gaveUp(c: Context): List<Long> = names(c).mapNotNull { name ->
        val id = entry(c, name)?.optLong("download", -1) ?: return@mapNotNull null
        if (id < 0) return@mapNotNull null
        downloads(c).query(DownloadManager.Query().setFilterById(id))?.use { q ->
            if (!q.moveToFirst() || q.getInt(q.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS)) != DownloadManager.STATUS_FAILED) return@use null
            val why = q.getInt(q.getColumnIndexOrThrow(DownloadManager.COLUMN_REASON))
            id.takeIf { why == DownloadManager.ERROR_INSUFFICIENT_SPACE || why == DownloadManager.ERROR_DEVICE_NOT_FOUND }
        }
    }

    /** The system has finished with one of its downloads. Off the main thread: the file may be large. */
    fun finished(c: Context, id: Long, done: () -> Unit) {
        val name = names(c).firstOrNull { entry(c, it)?.optLong("download", -1) == id } ?: return done()
        val path = entry(c, name)!!.getString("file")
        var code = "unavailable"; var words = "The download stopped."
        var status = 0
        downloads(c).query(DownloadManager.Query().setFilterById(id))?.use { q ->
            if (!q.moveToFirst()) return@use
            if (q.getInt(q.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS)) == DownloadManager.STATUS_SUCCESSFUL) {
                try {
                    val from = File(Uri.parse(q.getString(q.getColumnIndexOrThrow(DownloadManager.COLUMN_LOCAL_URI))).path!!)
                    val to = Files(c).at(path); to.parentFile?.mkdirs()
                    // A copy is made beside the old file, which stays when there is no room for both.
                    if (!from.renameTo(to)) { Files(c).write(path) { into -> from.inputStream().use { it.copyTo(into) } }; from.delete() }
                    status = 200
                } catch (e: Exception) { code = "failed"; words = if (full(e)) NO_ROOM else "$path could not be written: ${e.message}" }
            } else {
                val why = q.getInt(q.getColumnIndexOrThrow(DownloadManager.COLUMN_REASON))
                if (why in 100..599) { code = "failed"; words = "The server answered $why." }
                else if (why == DownloadManager.ERROR_INSUFFICIENT_SPACE) { code = "failed"; words = NO_ROOM }
            }
        }
        downloads(c).remove(id)
        kept(c).edit().remove(name).commit()
        if (status != 0) tell(c, done) { job -> TransfersEvent.Transferred(name, status.toLong(), ByteArray(0), job) }
        else tell(c, done) { job -> TransfersEvent.TransferFailed(name, Failure(code, words), job) }
    }

    fun upload(c: Context, name: String, url: String, path: String, method: String, headers: List<Pair<String, String>>, wifi: Boolean) {
        // One job for each name, away from the ids of the other jobs.
        val id = 0x570000 + (name.hashCode() and 0xffff)
        val extras = PersistableBundle().apply {
            putString("name", name); putString("url", url); putString("file", path); putString("method", method)
            putString("headers", JSONArray(headers.map { JSONArray().put(it.first).put(it.second) }).toString())
        }
        val job = JobInfo.Builder(id, ComponentName(c, TransferJobs::class.java)).setExtras(extras).setPersisted(true)
            .setRequiredNetworkType(if (wifi) JobInfo.NETWORK_TYPE_UNMETERED else JobInfo.NETWORK_TYPE_ANY)
        kept(c).edit().putString(name, JSONObject().put("job", id).put("file", path).put("tries", 0).put("asked", System.nanoTime()).toString()).commit()
        val length = if (path.startsWith("asset:")) 0L else Files(c).at(path).length()
        if (Build.VERSION.SDK_INT >= 34 && length >= LARGE) {
            // Android takes one only from an app that is on screen, or nearly: otherwise it is a job like any other.
            job.setUserInitiated(true).setEstimatedNetworkBytes(JobInfo.NETWORK_BYTES_UNKNOWN.toLong(), length)
            if (jobs(c).schedule(job.build()) == JobScheduler.RESULT_SUCCESS) return
            job.setUserInitiated(false)
        }
        if (jobs(c).schedule(job.build()) == JobScheduler.RESULT_SUCCESS) return
        kept(c).edit().remove(name).commit()
        throw Failure("unavailable", "Android did not take the upload.")
    }

    /** An upload the person stopped, among the running apps or by stopping the app by force, is gone without a word. */
    fun dropStopped(c: Context) {
        for (name in names(c)) {
            val id = entry(c, name)?.takeIf { it.has("job") }?.getInt("job") ?: continue
            if (jobs(c).getPendingJob(id) != null) continue
            kept(c).edit().remove(name).commit()
            tell(c, {}) { job -> TransfersEvent.TransferFailed(name, Failure("cancelled", "The upload was stopped."), job) }
        }
    }

    /** Runs on a thread of its own. `shown` hears how far it is, `done(true)` asks to be run again later. */
    fun send(c: Context, extras: PersistableBundle, stopped: AtomicBoolean, shown: (Double) -> Unit, done: (Boolean) -> Unit) {
        val name = extras.getString("name")!!
        val e = entry(c, name) ?: return done(false) // cancelled
        var answer: Pair<Int, ByteArray>? = null
        var words = ""
        var open: HttpURLConnection? = null
        try {
            val link = URL(extras.getString("url")).openConnection() as HttpURLConnection
            open = link
            link.requestMethod = extras.getString("method")
            val headers = JSONArray(extras.getString("headers"))
            for (i in 0 until headers.length()) headers.getJSONArray(i).let { link.setRequestProperty(it.getString(0), it.getString(1)) }
            link.connectTimeout = 30_000; link.readTimeout = 60_000
            link.doOutput = true
            val path = extras.getString("file")!!
            val length = if (path.startsWith("asset:")) 0L else Files(c).at(path).length()
            if (!path.startsWith("asset:")) link.setFixedLengthStreamingMode(length) else link.setChunkedStreamingMode(0)
            Files(c).open(path).use { from -> link.outputStream.use { to -> copy(c, name, from, to, length, stopped, shown) } }
            val status = link.responseCode
            answer = status to ((if (status < 400) link.inputStream else link.errorStream)?.use { it.readBytes() } ?: ByteArray(0))
        } catch (error: Exception) {
            words = lost(error) ?: error.message ?: error.toString()
            // Broken off, an upload leaves its connection open, with the server waiting on it.
            open?.disconnect()
        }
        // Cancelled, or asked for again under this name, while it ran.
        if (entry(c, name)?.toString() != e.toString()) return done(false)
        val tries = e.getInt("tries") + 1
        if (answer == null && tries < 5 && words.isNotEmpty()) {
            kept(c).edit().putString(name, e.put("tries", tries).toString()).commit()
            return done(true)
        }
        kept(c).edit().remove(name).commit()
        val got = answer
        // Told before the job ends, so the process is still there for it.
        if (got != null) tell(c, { done(false) }) { job -> TransfersEvent.Transferred(name, got.first.toLong(), got.second, job) }
        else tell(c, { done(false) }) { job -> TransfersEvent.TransferFailed(name, Failure("unavailable", words), job) }
    }

    /** Copies, telling how far it is twice a second to the notification and to an app that is running. */
    private fun copy(c: Context, name: String, from: InputStream, to: OutputStream, length: Long, stopped: AtomicBoolean, shown: (Double) -> Unit) {
        val part = ByteArray(65_536); var sent = 0L; var told = 0L
        while (true) {
            val n = from.read(part)
            if (n < 0) return
            if (stopped.get()) throw IOException("Android stopped the upload before it was through.")
            to.write(part, 0, n); sent += n
            val now = System.nanoTime()
            if (length > 0 && now - told >= 500_000_000) {
                told = now
                val at = minOf(1.0, sent.toDouble() / length)
                shown(at)
                Handler(Looper.getMainLooper()).post { (Headless.current()?.plugin("transfers") as? TransfersPlugin)?.sent(name, at) }
            }
        }
    }

    private fun tell(c: Context, done: () -> Unit, event: (Long) -> TransfersEvent) {
        Handler(Looper.getMainLooper()).post {
            val transfers = Headless.native(c).plugin("transfers") ?: return@post done()
            transfers.wake(8_000, { done() }) { job -> event(job.toLong()) }
        }
    }
}

/** The system's word that a download is over. It may start the app for it. */
class Downloads : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        val id = intent.getLongExtra(DownloadManager.EXTRA_DOWNLOAD_ID, -1)
        if (id < 0) return
        val pending = goAsync()
        thread { Transfers.finished(c.applicationContext, id) { pending.finish() } }
    }
}
