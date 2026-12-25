package blood

import android.app.DownloadManager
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
import java.net.HttpURLConnection
import java.net.URL
import kotlin.concurrent.thread

/** The scheduled run and the time to finish something are jobs; downloads are the system's, uploads a job of ours. */
class BackgroundPlugin : Plugin(), BackgroundCalls {
    private val holds = HashMap<Long, Pair<Int, Answers<BackgroundEvent>>>()
    private val main = Handler(Looper.getMainLooper())
    private var front = false
    private var watching = false

    override suspend fun here(): BackgroundEvent = BackgroundEvent.Here(NativeHere.Yes)
    // Every job here may take minutes, so `long` changes nothing.
    override suspend fun schedule(schedule: BackgroundSchedule) = Jobs.schedule(context, maxOf(15.0, schedule.every), schedule.network, schedule.charging)
    override suspend fun unschedule() = Jobs.scheduler(context).cancel(Jobs.DUE)
    override suspend fun hold(answers: Answers<BackgroundEvent>) {
        val id = answers.id
        holds[id] = hold() to answers
        answers.onStop { release(id) }
        Jobs.hold(context)
        answers.send(BackgroundEvent.Held)
    }
    override suspend fun download(transfer: BackgroundTransfer) = start(transfer, up = false)
    override suspend fun upload(transfer: BackgroundTransfer) = start(transfer, up = true)
    override suspend fun cancel(name: String) = Transfers.cancel(context, name)
    override suspend fun transfers(): BackgroundEvent = BackgroundEvent.Transfers(Transfers.names(context))
    override fun active(on: Boolean) { front = on; if (on) watch() }

    private fun release(id: Long) {
        val held = holds.remove(id) ?: return
        finish(held.first)
        if (holds.isEmpty()) Jobs.release(context)
    }
    /** Android is taking the time back. */
    internal fun expire() {
        for ((id, held) in holds.entries.map { it.key to it.value }) { held.second.send(BackgroundEvent.Expiring); release(id) }
    }

    private fun start(t: BackgroundTransfer, up: Boolean) {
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
            override fun run() {
                val at = Transfers.progress(context)
                for ((name, part) in at) emit(BackgroundEvent.Progress(name, part))
                if (front && at.isNotEmpty()) main.postDelayed(this, 500) else watching = false
            }
        }
        main.postDelayed(tick, 500)
    }
}

internal object Jobs {
    const val DUE = 0x564E01
    private const val HOLD = 0x564E02
    /** The hold job while it runs, to be ended. */
    var held: Pair<BackgroundJobs, JobParameters>? = null

    fun scheduler(c: Context): JobScheduler = c.getSystemService(JobScheduler::class.java)
    fun job(c: Context, id: Int, kind: String, extras: PersistableBundle = PersistableBundle()) =
        JobInfo.Builder(id, ComponentName(c, BackgroundJobs::class.java)).setExtras(extras.apply { putString("kind", kind) })

    fun schedule(c: Context, minutes: Double, network: Boolean, charging: Boolean) {
        val every = (minutes * 60_000).toLong()
        val net = if (network) JobInfo.NETWORK_TYPE_ANY else JobInfo.NETWORK_TYPE_NONE
        // Asking again would put the next run off.
        val old = scheduler(c).getPendingJob(DUE)
        if (old != null && old.intervalMillis == every && old.isRequireCharging == charging && old.extras.getBoolean("network") == network) return
        val extras = PersistableBundle().apply { putBoolean("network", network) }
        val job = job(c, DUE, "due", extras).setPeriodic(every).setRequiredNetworkType(net).setRequiresCharging(charging).setPersisted(true)
        if (scheduler(c).schedule(job.build()) != JobScheduler.RESULT_SUCCESS) throw Failure("unavailable", "Android did not take the schedule.")
    }

    /** A job that runs at once: while it does, Android does not freeze the app. */
    fun hold(c: Context) {
        if (scheduler(c).getPendingJob(HOLD) != null) return
        if (Build.VERSION.SDK_INT >= 31 && scheduler(c).schedule(job(c, HOLD, "hold").setExpedited(true).build()) == JobScheduler.RESULT_SUCCESS) return
        // Before Android 12, or when today's quick ones are used up.
        scheduler(c).schedule(job(c, HOLD, "hold").setOverrideDeadline(0).build())
    }
    fun release(c: Context) {
        val running = held; held = null
        if (running != null) running.first.jobFinished(running.second, false) else scheduler(c).cancel(HOLD)
    }
}

class BackgroundJobs : JobService() {
    private val main = Handler(Looper.getMainLooper())

    override fun onStartJob(p: JobParameters): Boolean {
        when (p.extras.getString("kind")) {
            "due" -> {
                val background = Headless.native(this).plugin("background") as? BackgroundPlugin ?: return false
                background.wake(9 * 60_000L, { jobFinished(p, false) }) { job -> BackgroundEvent.Due(job.toLong()) }
            }
            "hold" -> Jobs.held = this to p
            "upload" -> thread { Transfers.send(applicationContext, p.extras) { again -> main.post { jobFinished(p, again) } } }
            else -> return false
        }
        return true
    }
    /** Android wants the time back. True runs the job again later. */
    override fun onStopJob(p: JobParameters): Boolean {
        if (p.extras.getString("kind") == "hold") {
            Jobs.held = null
            (Headless.current()?.plugin("background") as? BackgroundPlugin)?.expire()
        }
        return p.extras.getString("kind") == "upload"
    }
}

/** What is under way, by the app's name for it. On disk, as the app may be gone when an answer comes. */
internal object Transfers {
    private fun kept(c: Context) = c.getSharedPreferences("blood.transfers", Context.MODE_PRIVATE)
    private fun downloads(c: Context) = c.getSystemService(DownloadManager::class.java)
    private fun entry(c: Context, name: String) = kept(c).getString(name, null)?.let(::JSONObject)
    fun names(c: Context): List<String> = kept(c).all.keys.sorted()

    fun cancel(c: Context, name: String) {
        val e = entry(c, name) ?: return
        kept(c).edit().remove(name).commit()
        if (e.has("download")) downloads(c).remove(e.getLong("download")) else Jobs.scheduler(c).cancel(e.getInt("job"))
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
                    if (!from.renameTo(to)) { from.copyTo(to, overwrite = true); from.delete() }
                    status = 200
                } catch (e: Exception) { code = "failed"; words = "$path could not be written: ${e.message}" }
            } else {
                val why = q.getInt(q.getColumnIndexOrThrow(DownloadManager.COLUMN_REASON))
                if (why in 100..599) { code = "failed"; words = "The server answered $why." }
            }
        }
        downloads(c).remove(id)
        kept(c).edit().remove(name).commit()
        if (status != 0) tell(c, done) { job -> BackgroundEvent.Transferred(name, status.toLong(), ByteArray(0), job) }
        else tell(c, done) { job -> BackgroundEvent.TransferFailed(name, Failure(code, words), job) }
    }

    fun upload(c: Context, name: String, url: String, path: String, method: String, headers: List<Pair<String, String>>, wifi: Boolean) {
        // One job for each name, away from the ids of the other jobs.
        val id = 0x570000 + (name.hashCode() and 0xffff)
        val extras = PersistableBundle().apply {
            putString("name", name); putString("url", url); putString("file", path); putString("method", method)
            putString("headers", JSONArray(headers.map { JSONArray().put(it.first).put(it.second) }).toString())
        }
        val job = Jobs.job(c, id, "upload", extras).setPersisted(true)
            .setRequiredNetworkType(if (wifi) JobInfo.NETWORK_TYPE_UNMETERED else JobInfo.NETWORK_TYPE_ANY)
        kept(c).edit().putString(name, JSONObject().put("job", id).put("file", path).put("tries", 0).toString()).commit()
        if (Jobs.scheduler(c).schedule(job.build()) != JobScheduler.RESULT_SUCCESS) throw Failure("unavailable", "Android did not take the upload.")
    }

    /** Runs on a thread of its own. `done(true)` asks to be run again later. */
    fun send(c: Context, extras: PersistableBundle, done: (Boolean) -> Unit) {
        val name = extras.getString("name")!!
        val e = entry(c, name) ?: return done(false) // cancelled
        var answer: Pair<Int, ByteArray>? = null
        var words = ""
        try {
            val link = URL(extras.getString("url")).openConnection() as HttpURLConnection
            link.requestMethod = extras.getString("method")
            val headers = JSONArray(extras.getString("headers"))
            for (i in 0 until headers.length()) headers.getJSONArray(i).let { link.setRequestProperty(it.getString(0), it.getString(1)) }
            link.connectTimeout = 30_000; link.readTimeout = 60_000
            link.doOutput = true
            val path = extras.getString("file")!!
            if (!path.startsWith("asset:")) link.setFixedLengthStreamingMode(Files(c).at(path).length()) else link.setChunkedStreamingMode(0)
            Files(c).open(path).use { from -> link.outputStream.use { from.copyTo(it) } }
            val status = link.responseCode
            answer = status to ((if (status < 400) link.inputStream else link.errorStream)?.use { it.readBytes() } ?: ByteArray(0))
        } catch (error: Exception) {
            words = error.message ?: error.toString()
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
        if (got != null) tell(c, { done(false) }) { job -> BackgroundEvent.Transferred(name, got.first.toLong(), got.second, job) }
        else tell(c, { done(false) }) { job -> BackgroundEvent.TransferFailed(name, Failure("unavailable", words), job) }
    }

    private fun tell(c: Context, done: () -> Unit, event: (Long) -> BackgroundEvent) {
        Handler(Looper.getMainLooper()).post {
            val background = Headless.native(c).plugin("background") ?: return@post done()
            background.wake(8_000, { done() }) { job -> event(job.toLong()) }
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
