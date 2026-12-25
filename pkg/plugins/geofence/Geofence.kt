package blood

import android.Manifest
import android.app.PendingIntent
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import com.google.android.gms.location.Geofence
import com.google.android.gms.location.GeofenceStatusCodes
import com.google.android.gms.location.GeofencingEvent
import com.google.android.gms.location.GeofencingRequest
import com.google.android.gms.location.LocationServices
import org.json.JSONObject

/** Google's geofencing for the fences, or the system's proximity alerts without it. */
class GeofencePlugin : Plugin(), GeofenceCalls {
    // As the app starts, so that what was lost while it was closed is watched again, and what stands in the way is said.
    override fun setup() = Fences.restore(context, lost = false) { emit(GeofenceEvent.Failed(it)) }
    override suspend fun here(): GeofenceEvent = GeofenceEvent.Here(NativeHere.Yes)
    override suspend fun access(): GeofenceEvent = GeofenceEvent.Access(when {
        has(Manifest.permission.ACCESS_FINE_LOCATION) && Fences.may(context, always = true) -> NativeAccess.Allowed
        Fences.may(context, always = false) -> NativeAccess.Partly
        canAsk(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION) -> NativeAccess.CanAsk
        else -> NativeAccess.SettingsOnly
    })
    override suspend fun ask(): GeofenceEvent {
        allow(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)
        // Android wants the second asked for by itself, and shows its settings page for it.
        if (Build.VERSION.SDK_INT >= 29 && Fences.may(context, always = false) && !Fences.may(context, always = true)) allow(Manifest.permission.ACCESS_BACKGROUND_LOCATION)
        return access()
    }
    override suspend fun add(fence: GeofenceFence) {
        if (!has(Manifest.permission.ACCESS_FINE_LOCATION) || !Fences.may(context, always = true)) throw Failure("denied", "Fences need the exact location at all times. Ask with geofence.ask.")
        if (fence.lat !in -90.0..90.0 || fence.lon !in -180.0..180.0 || fence.radius <= 0) throw Failure("failed", "That is not a place on the earth.")
        Fences.add(context, fence.id, fence.lat, fence.lon, fence.radius) { why -> emit(GeofenceEvent.Failed(Failure("unavailable", why))) }
    }
    override suspend fun remove(id: String) = Fences.remove(context, id)
    override suspend fun list(): GeofenceEvent = GeofenceEvent.Fences(Fences.all(context).map { (id, f) -> GeofenceFence(id, f.getDouble("latitude"), f.getDouble("longitude"), f.getDouble("radius")) })
    // The system goes on watching by itself, so the fences are ended here.
    override fun end() {
        for ((id, _) in Fences.all(context)) Fences.remove(context, id)
    }
}

internal object Fences {
    fun kept(c: Context) = c.getSharedPreferences("blood.geofence.fences", Context.MODE_PRIVATE)
    private fun places(c: Context) = c.getSystemService(LocationManager::class.java)
    private fun granted(c: Context, name: String) = c.checkSelfPermission(name) == PackageManager.PERMISSION_GRANTED
    fun may(c: Context, always: Boolean) = (granted(c, Manifest.permission.ACCESS_FINE_LOCATION) || granted(c, Manifest.permission.ACCESS_COARSE_LOCATION)) &&
        (!always || Build.VERSION.SDK_INT < 29 || granted(c, Manifest.permission.ACCESS_BACKGROUND_LOCATION))
    fun all(c: Context): List<Pair<String, JSONObject>> = kept(c).all.entries.map { it.key to JSONObject(it.value as String) }.sortedBy { it.first }

    /** Play services' geofencing tells within a few minutes. The system's own looks about every half hour. */
    private fun google(c: Context) = GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(c) == ConnectionResult.SUCCESS
    /** One for all of Google's, which says in itself which were crossed. */
    private fun told(c: Context) = PendingIntent.getBroadcast(c, 1, Intent(c, GeofenceAlerts::class.java).setAction(GeofenceAlerts.GOOGLE),
        PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0))
    /** What the system sends when one is crossed. The same for the same name, so it can be taken back. */
    private fun alert(c: Context, id: String) = PendingIntent.getBroadcast(c, 0, Intent(c, GeofenceAlerts::class.java).setData(Uri.fromParts("blood-fence", id, null)),
        PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0))
    private fun watch(c: Context, id: String, f: JSONObject, failed: (String) -> Unit) {
        val latitude = f.getDouble("latitude"); val longitude = f.getDouble("longitude"); val radius = f.getDouble("radius").toFloat()
        if (!google(c)) return places(c).addProximityAlert(latitude, longitude, radius, -1, alert(c, id))
        val fence = Geofence.Builder().setRequestId(id).setCircularRegion(latitude, longitude, radius).setExpirationDuration(Geofence.NEVER_EXPIRE)
            .setTransitionTypes(Geofence.GEOFENCE_TRANSITION_ENTER or Geofence.GEOFENCE_TRANSITION_EXIT).build()
        // Crossing is what is told of, as on iPhone: not being there already.
        LocationServices.getGeofencingClient(c).addGeofences(GeofencingRequest.Builder().setInitialTrigger(0).addGeofence(fence).build(), told(c))
            .addOnFailureListener { e -> failed("$id: ${e.message}. Is location turned on, with Google's location accuracy?") }
    }
    fun add(c: Context, id: String, latitude: Double, longitude: Double, radius: Double, failed: (String) -> Unit) {
        remove(c, id)
        val f = JSONObject().put("latitude", latitude).put("longitude", longitude).put("radius", radius)
        kept(c).edit().putString(id, f.toString()).commit()
        await(c)
        watch(c, id, f) { why -> forget(c, id); failed(why) }
    }
    fun remove(c: Context, id: String) {
        if (!kept(c).contains(id)) return
        places(c).removeProximityAlert(alert(c, id))
        if (google(c)) LocationServices.getGeofencingClient(c).removeGeofences(listOf(id))
        forget(c, id)
    }
    private fun forget(c: Context, id: String) {
        kept(c).edit().remove(id).commit()
        if (kept(c).all.isEmpty()) jobs(c).cancel(JOB)
    }
    private fun state(c: Context) = c.getSharedPreferences("blood.geofence.state", Context.MODE_PRIVATE)
    /** Remembers that the fences may be gone, until they have been registered again. */
    fun lose(c: Context, lost: Boolean = true) = state(c).edit().putBoolean("lost", lost).apply()
    /** Has the fences watched again where they are gone: a restart of the phone forgets them, a forced stop of the app
     * takes them, and so does Google's service when location is switched off. `failed` is told what stands in the way. */
    fun restore(c: Context, lost: Boolean, failed: (Failure) -> Unit) {
        if (all(c).isEmpty()) return
        // The job that waits for the location setting does not outlive a restart or a forced stop either. A start that
        // lost nothing registers nothing, so that Google keeps what it knows of each fence.
        val gone = lost || jobs(c).getPendingJob(JOB) == null || state(c).getBoolean("lost", false)
        await(c)
        if (!may(c, always = true)) { lose(c); return failed(Failure("denied", "The fences are not watched: the app may not use the location at all times.")) }
        if (!places(c).isLocationEnabled) { lose(c); return failed(Failure("unavailable", "Location is switched off. The fences are watched again when it is on.")) }
        if (!gone) return
        lose(c, false)
        for ((id, f) in all(c)) try { watch(c, id, f) { lose(c); failed(Failure("unavailable", it)) } } catch (_: SecurityException) { lose(c) }
    }

    private const val JOB = 0x564E10
    private fun jobs(c: Context) = c.getSystemService(JobScheduler::class.java)
    /** Has the system run `GeofenceJobs` when location is switched off or on, also with the app closed. Such a job does
     * not outlive a restart of the phone: `restore` asks for it again after one. */
    fun await(c: Context) {
        @Suppress("DEPRECATION") val mode = Settings.Secure.getUriFor(Settings.Secure.LOCATION_MODE)
        jobs(c).schedule(JobInfo.Builder(JOB, ComponentName(c, GeofenceJobs::class.java))
            .addTriggerContentUri(JobInfo.TriggerContentUri(mode, 0)).setTriggerContentMaxDelay(5_000).build())
    }
    fun off(c: Context) = !places(c).isLocationEnabled

    /** Says what went wrong to an app that is running. One that is closed finds it again as it opens. */
    fun say(why: Failure) {
        Headless.current()?.plugin("geofence")?.emit(GeofenceEvent.Failed(why))
    }
}

class GeofenceJobs : JobService() {
    override fun onStartJob(job: JobParameters): Boolean {
        Fences.restore(applicationContext, lost = true, Fences::say)
        return false
    }
    override fun onStopJob(job: JobParameters) = false
}

class GeofenceAlerts : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) return Fences.restore(c, lost = true, Fences::say)
        val crossed: List<String>; val inside: Boolean
        if (intent.action == GOOGLE) {
            val event = GeofencingEvent.fromIntent(intent) ?: return
            if (event.hasError()) {
                // Location switched off is said by `GeofenceJobs`, which also has them watched again.
                val gone = event.errorCode == GeofenceStatusCodes.GEOFENCE_NOT_AVAILABLE
                if (gone) Fences.lose(c)
                if (!gone || !Fences.off(c)) Fences.say(Failure("unavailable", if (gone) "The fences are not watched. Is Google's location accuracy on?" else GeofenceStatusCodes.getStatusCodeString(event.errorCode)))
                return
            }
            crossed = event.triggeringGeofences.orEmpty().map { it.requestId }
            inside = event.geofenceTransition == Geofence.GEOFENCE_TRANSITION_ENTER
        } else {
            crossed = listOfNotNull(intent.data?.takeIf { it.scheme == "blood-fence" }?.schemeSpecificPart)
            inside = intent.getBooleanExtra(LocationManager.KEY_PROXIMITY_ENTERING, false)
        }
        if (crossed.isEmpty()) return
        val plugin = Headless.native(c).plugin("geofence") ?: return
        val pending = goAsync()
        var left = crossed.size
        for (id in crossed) plugin.wake(8_000, { if (--left == 0) pending.finish() }) { job -> GeofenceEvent.Crossed(id, inside, job.toLong()) }
    }

    companion object { const val GOOGLE = "blood.geofence" }
}
