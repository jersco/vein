package blood

import android.Manifest
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.health.connect.changelog.ChangeLogTokenRequest
import android.health.connect.changelog.ChangeLogTokenResponse
import android.health.connect.changelog.ChangeLogsRequest
import android.health.connect.changelog.ChangeLogsResponse
import android.os.Build
import kotlin.concurrent.thread

/**
 * `health.wake_on`: Health Connect tells no one of a change, so a job asks it every quarter of an hour, with the app
 * closed or not, and the app looks as it comes to the screen. A kind's token is kept only once the app has handled the
 * news, so what it did not finish with is told again.
 */
@android.annotation.SuppressLint("NewApi")
internal object HealthNews {
    const val BACKGROUND = "${HEALTH}READ_HEALTH_DATA_IN_BACKGROUND"
    private const val JOB = 0x564E20
    /** The records `sync` took out, which are no news. */
    private const val GONE = "gone"
    private val lock = Any()
    /** Tokens the app has been told of and not yet handled. */
    private val told = HashMap<HealthKind, String>()

    /** A token for each followed kind, and "" for one not yet allowed to be read. */
    private fun kept(c: Context) = c.getSharedPreferences("blood.health.news", Context.MODE_PRIVATE)
    private fun following(c: Context): List<HealthKind> = HealthKind.values().filter { kept(c).contains(it.name) }

    fun wakeOn(m: HealthPlugin, kinds: List<HealthKind>) = synchronized(lock) {
        val c = m.context
        val named = m.named()
        if (kinds.isNotEmpty()) {
            val needed = kinds.mapNotNull { Health34.sortFor(it)?.let { sort -> "${HEALTH}READ_${sort.permission}" } } + BACKGROUND
            needed.firstOrNull { it !in named }?.let { throw Failure("unavailable", "Health will not wake this app: put \"$it\" under android.permissions in app.json.") }
        }
        val notes = kept(c)
        val edit = notes.edit()
        for (kind in following(c)) if (kind !in kinds) { edit.remove(kind.name); told.remove(kind) }
        for (kind in kinds) if (Health34.sortFor(kind) != null && !notes.contains(kind.name)) {
            // Only what comes from here on is news.
            edit.putString(kind.name, try { token(m, kind) } catch (e: Failure) { if (e.code != "denied") throw e; "" })
        }
        edit.commit()
        schedule(c)
    }

    fun stop(c: Context) = synchronized(lock) {
        kept(c).edit().clear().commit()
        told.clear()
        schedule(c)
    }

    /** `sync` takes these out itself. */
    fun ours(c: Context, ids: List<String>) {
        synchronized(lock) {
            if (following(c).isNotEmpty()) kept(c).edit().putStringSet(GONE, kept(c).getStringSet(GONE, null).orEmpty() + ids).commit()
        }
    }

    private fun schedule(c: Context) {
        val jobs = c.getSystemService(JobScheduler::class.java)
        if (following(c).isEmpty()) return jobs.cancel(JOB)
        if (jobs.getPendingJob(JOB) != null) return
        val job = JobInfo.Builder(JOB, ComponentName(c, HealthNewsJob::class.java)).setPeriodic(15 * 60_000L)
        // It outlives a restart of the phone only for an app that may hear of one.
        if (c.checkSelfPermission(Manifest.permission.RECEIVE_BOOT_COMPLETED) == PackageManager.PERMISSION_GRANTED) job.setPersisted(true)
        jobs.schedule(job.build())
    }

    private fun token(m: HealthPlugin, kind: HealthKind): String {
        val ask = ChangeLogTokenRequest.Builder().addRecordType(Health34.sortFor(kind)!!.record).build()
        return Health34.answer<ChangeLogTokenResponse> { on, then -> Health34.manager(m).getChangeLogToken(ask, on, then) }.token
    }

    /** Whether others have written or removed something of a kind since `from`, and the token to go on from. */
    private fun changes(m: HealthPlugin, from: String, gone: Set<String>, seen: MutableSet<String>): Pair<Boolean, String> {
        var token = from
        var news = false
        do {
            val got = Health34.answer<ChangeLogsResponse> { on, then -> Health34.manager(m).getChangeLogs(ChangeLogsRequest.Builder(token).build(), on, then) }
            if (got.upsertedRecords.any { it.metadata.dataOrigin.packageName != m.context.packageName }) news = true
            for (log in got.deletedLogs) if (log.deletedRecordId in gone) seen.add(log.deletedRecordId) else news = true
            token = got.nextChangesToken
        } while (got.hasMorePages())
        return news to token
    }

    /** Reads what changed, tells the app of it, and calls `done` when the app has handled it. */
    fun look(m: HealthPlugin, done: () -> Unit) {
        thread {
            val news = ArrayList<HealthKind>()
            val to = HashMap<HealthKind, String>()
            val seen = HashSet<String>()
            synchronized(lock) {
                val gone = kept(m.context).getStringSet(GONE, null).orEmpty()
                for (kind in following(m.context)) try {
                    val from = told[kind] ?: kept(m.context).getString(kind.name, "").orEmpty()
                    if (from.isEmpty()) { to[kind] = token(m, kind); continue }
                    val (some, next) = try { changes(m, from, gone, seen) } catch (e: Failure) {
                        // A token is good for thirty days: what happened since is not known, so the app is to look.
                        if (e.code != "failed") throw e
                        true to token(m, kind)
                    }
                    if (some) { news.add(kind); told[kind] = next }
                    to[kind] = next
                } catch (_: Failure) {
                    // Not allowed to read, or not while closed: read again with the next look.
                }
                if (news.isEmpty()) keep(m.context, to, seen)
            }
            if (news.isEmpty()) return@thread done()
            android.os.Handler(android.os.Looper.getMainLooper()).post {
                m.wake(done = { handled ->
                    synchronized(lock) {
                        if (handled) keep(m.context, to, seen) else for (kind in news) told.remove(kind)
                    }
                    done()
                }) { job -> HealthEvent.News(news, job.toLong()) }
            }
        }
    }

    private fun keep(c: Context, to: Map<HealthKind, String>, seen: Set<String>) {
        val notes = kept(c)
        val edit = notes.edit()
        for ((kind, token) in to) if (notes.contains(kind.name)) edit.putString(kind.name, token)
        if (seen.isNotEmpty()) edit.putStringSet(GONE, notes.getStringSet(GONE, null).orEmpty() - seen)
        edit.apply()
    }
}

class HealthNewsJob : JobService() {
    override fun onStartJob(job: JobParameters): Boolean {
        if (Build.VERSION.SDK_INT < 34) return false
        val plugin = Headless.native(this).plugin("health") as? HealthPlugin ?: return false
        HealthNews.look(plugin) { jobFinished(job, false) }
        return true
    }
    override fun onStopJob(job: JobParameters) = false
}
