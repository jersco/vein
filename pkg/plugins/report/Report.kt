package blood

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log

/** The app's one queue: see `ReportQueue`. */
private object Reports {
    lateinit var queue: ReportQueue
    private val main = Handler(Looper.getMainLooper())

    fun open(app: Context) {
        queue = ReportQueue(app.filesDir, object : ReportQueue.Around {
            override fun wall() = System.currentTimeMillis()
            override fun steady() = SystemClock.elapsedRealtime()
            override fun later(ms: Long, run: Runnable) { main.postDelayed(run, ms) }
            override fun cancel(run: Runnable) { main.removeCallbacks(run) }
            override fun about() = (app.packageManager.getPackageInfo(app.packageName, 0).versionName ?: "") to "Android ${Build.VERSION.RELEASE}"
            override fun warn(words: String, why: Exception) { Log.e("Blood", words, why) }
        })
    }
}

/**
 * Android makes a provider before anything else in the app's process, also one started in the background, so from the
 * first line of Blood on there is someone to tell of a stop. It holds no data for anybody.
 */
class ReportStart : ContentProvider() {
    override fun onCreate(): Boolean {
        Reports.open(context!!.applicationContext)
        Stops.listen { words -> Reports.queue.stopped(words) }
        return true
    }
    override fun query(uri: Uri, projection: Array<out String>?, selection: String?, args: Array<out String>?, order: String?) = null
    override fun getType(uri: Uri): String? = null
    override fun insert(uri: Uri, values: ContentValues?): Uri? = null
    override fun delete(uri: Uri, selection: String?, args: Array<out String>?) = 0
    override fun update(uri: Uri, values: ContentValues?, selection: String?, args: Array<out String>?) = 0
}

/** See `report.blood`. */
class ReportPlugin : Plugin(), ReportCalls {
    override fun setup() = Reports.queue.listen { batch ->
        emit(ReportEvent.Batch(batch.map { e ->
            val kind = when (e.kind) { ReportQueue.EVENT -> ReportKind.Event; ReportQueue.ERROR -> ReportKind.Error; else -> ReportKind.Crash }
            ReportEntry(e.name, kind, e.fields.map { ReportField(it.first, it.second) }, e.number, e.at, e.count, e.version, e.system)
        }))
    }
    override fun active(on: Boolean) { Reports.queue.front(on) }
    override suspend fun add(kind: ReportKind, name: String, fields: List<ReportField>) =
        Reports.queue.note(when (kind) { ReportKind.Event -> ReportQueue.EVENT; ReportKind.Error -> ReportQueue.ERROR; ReportKind.Crash -> ReportQueue.CRASH }, name, fields.map { it.name to it.value })
    override suspend fun sent(numbers: List<Long>) = Reports.queue.sent(numbers.toSet())
    override suspend fun flush() = Reports.queue.flush()
    override suspend fun allow(yes: Boolean) = Reports.queue.allow(yes)
    override suspend fun allowed() = ReportEvent.Allowed(Reports.queue.allowed)
}
