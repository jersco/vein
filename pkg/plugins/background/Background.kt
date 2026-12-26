package blood

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.os.Build
import android.os.PersistableBundle

/** The scheduled run and the time to finish something are jobs. */
class BackgroundPlugin : Plugin(), BackgroundCalls {
    private val holds = HashMap<Long, Pair<Int, Answers<BackgroundEvent>>>()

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

    private fun release(id: Long) {
        val held = holds.remove(id) ?: return
        finish(held.first)
        if (holds.isEmpty()) Jobs.release(context)
    }
    /** Android is taking the time back. */
    internal fun expire() {
        for ((id, held) in holds.entries.map { it.key to it.value }) { held.second.send(BackgroundEvent.Expiring); release(id) }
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
    override fun onStartJob(p: JobParameters): Boolean {
        when (p.extras.getString("kind")) {
            "due" -> {
                val background = Headless.native(this).plugin("background") as? BackgroundPlugin ?: return false
                background.wake(9 * 60_000L, { jobFinished(p, false) }) { job -> BackgroundEvent.Due(job.toLong()) }
            }
            "hold" -> Jobs.held = this to p
            else -> return false
        }
        return true
    }
    /** Android wants the time back. */
    override fun onStopJob(p: JobParameters): Boolean {
        if (p.extras.getString("kind") == "hold") {
            Jobs.held = null
            (Headless.current()?.plugin("background") as? BackgroundPlugin)?.expire()
        }
        return false
    }
}
