package blood

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.location.LocationRequest
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.IBinder
import android.os.Looper
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import com.google.android.gms.location.Geofence
import com.google.android.gms.location.GeofencingEvent
import com.google.android.gms.location.GeofencingRequest
import com.google.android.gms.location.LocationServices
import org.json.JSONObject
import kotlin.coroutines.resume
import kotlin.coroutines.suspendCoroutine

/** Google's geofencing for the fences, or the system's proximity alerts without it, and a service for the path. */
class GeofencePlugin : Plugin(), GeofenceCalls {
    override suspend fun here(): GeofenceEvent = GeofenceEvent.Here(true)
    override suspend fun ask(): GeofenceEvent = suspendCoroutine { c ->
        fun tell() = c.resume(GeofenceEvent.Allowed(Fences.may(context, always = false), Fences.may(context, always = true)))
        ask(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION) {
            // Android wants the second asked for by itself, and shows its settings page for it.
            if (Build.VERSION.SDK_INT >= 29 && Fences.may(context, always = false) && !Fences.may(context, always = true)) ask(Manifest.permission.ACCESS_BACKGROUND_LOCATION) { tell() }
            else tell()
        }
    }
    override suspend fun add(fence: GeofenceFence) {
        if (!has(Manifest.permission.ACCESS_FINE_LOCATION) || !Fences.may(context, always = true)) throw Failure("denied", "Fences need the exact location at all times. Ask with geofence.ask.")
        if (fence.latitude !in -90.0..90.0 || fence.longitude !in -180.0..180.0 || fence.radius <= 0) throw Failure("failed", "That is not a place on the earth.")
        Fences.add(context, fence.id, fence.latitude, fence.longitude, fence.radius) { why -> emit(GeofenceEvent.Failed(Failure("unavailable", why))) }
    }
    override suspend fun remove(id: String) = Fences.remove(context, id)
    override suspend fun list(): GeofenceEvent = GeofenceEvent.Fences(Fences.all(context).map { (id, f) -> GeofenceFence(id, f.getDouble("latitude"), f.getDouble("longitude"), f.getDouble("radius")) })
    // The system goes on watching and following by itself, so both are ended here.
    override fun end() {
        Fences.kept(context, "follow").edit().clear().commit()
        context.stopService(Intent(context, GeofenceService::class.java))
        for ((id, _) in Fences.all(context)) Fences.remove(context, id)
    }
    override suspend fun follow(how: GeofenceFollow) {
        if (!Fences.may(context, always = false)) throw Failure("denied", "The app may not use your location.")
        // For the notification, which Android 13 hides without it. It follows either way.
        if (Build.VERSION.SDK_INT >= 33) suspendCoroutine { c -> ask(Manifest.permission.POST_NOTIFICATIONS) { c.resume(Unit) } }
        Fences.kept(context, "follow").edit().putString("follow", JSONObject().put("meters", how.meters).put("title", how.title).put("body", how.body).toString()).commit()
        try { context.startForegroundService(Intent(context, GeofenceService::class.java)) } catch (e: Exception) { throw Failure("unavailable", "Android starts this only while the app is on screen.") }
    }
    override suspend fun unfollow() {
        Fences.kept(context, "follow").edit().clear().commit()
        context.stopService(Intent(context, GeofenceService::class.java))
    }
}

internal object Fences {
    fun kept(c: Context, what: String) = c.getSharedPreferences("blood.geofence.$what", Context.MODE_PRIVATE)
    private fun places(c: Context) = c.getSystemService(LocationManager::class.java)
    private fun granted(c: Context, name: String) = c.checkSelfPermission(name) == PackageManager.PERMISSION_GRANTED
    fun may(c: Context, always: Boolean) = (granted(c, Manifest.permission.ACCESS_FINE_LOCATION) || granted(c, Manifest.permission.ACCESS_COARSE_LOCATION)) &&
        (!always || Build.VERSION.SDK_INT < 29 || granted(c, Manifest.permission.ACCESS_BACKGROUND_LOCATION))
    fun all(c: Context): List<Pair<String, JSONObject>> = kept(c, "fences").all.entries.map { it.key to JSONObject(it.value as String) }.sortedBy { it.first }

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
        kept(c, "fences").edit().putString(id, f.toString()).commit()
        watch(c, id, f) { why -> kept(c, "fences").edit().remove(id).commit(); failed(why) }
    }
    fun remove(c: Context, id: String) {
        if (!kept(c, "fences").contains(id)) return
        places(c).removeProximityAlert(alert(c, id))
        if (google(c)) LocationServices.getGeofencingClient(c).removeGeofences(listOf(id))
        kept(c, "fences").edit().remove(id).commit()
    }
    /** A restart of the phone forgets them. */
    fun restore(c: Context) {
        if (may(c, always = true)) for ((id, f) in all(c)) try { watch(c, id, f) {} } catch (_: SecurityException) {}
        if (kept(c, "follow").contains("follow") && may(c, always = true)) try { c.startForegroundService(Intent(c, GeofenceService::class.java)) } catch (_: Exception) {}
    }
}

class GeofenceAlerts : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) return Fences.restore(c)
        val crossed: List<String>; val inside: Boolean
        if (intent.action == GOOGLE) {
            val event = GeofencingEvent.fromIntent(intent) ?: return
            if (event.hasError()) return
            crossed = event.triggeringGeofences.orEmpty().map { it.requestId }
            inside = event.geofenceTransition == Geofence.GEOFENCE_TRANSITION_ENTER
        } else {
            crossed = listOfNotNull(intent.data?.takeIf { it.scheme == "blood-fence" }?.schemeSpecificPart)
            inside = intent.getBooleanExtra(LocationManager.KEY_PROXIMITY_ENTERING, false)
        }
        if (crossed.isEmpty()) return
        val module = Headless.native(c).module("geofence") ?: return
        val pending = goAsync()
        var left = crossed.size
        for (id in crossed) module.wake(8_000, { if (--left == 0) pending.finish() }) { job -> GeofenceEvent.Crossed(id, inside, job.toLong()) }
    }

    companion object { const val GOOGLE = "blood.geofence" }
}

class GeofenceService : Service() {
    @Suppress("OVERRIDE_DEPRECATION")
    private val heard = object : LocationListener {
        override fun onLocationChanged(p: Location) {
            val place = LocationPlace(p.latitude, p.longitude, p.accuracy.toDouble(), p.altitude, if (p.hasSpeed()) p.speed.toDouble() else -1.0, if (p.hasBearing()) p.bearing.toDouble() else -1.0, p.time / 1000.0)
            Headless.native(applicationContext).module("geofence")?.wake { job -> GeofenceEvent.Moved(place, job.toLong()) }
        }
        override fun onProviderEnabled(name: String) {}
        override fun onProviderDisabled(name: String) {}
        override fun onStatusChanged(name: String?, status: Int, more: Bundle?) {}
    }

    override fun onBind(intent: Intent?): IBinder? = null
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val follow = Fences.kept(this, "follow").getString("follow", null)?.let(::JSONObject)
        if (follow == null || !Fences.may(this, always = false)) { stopSelf(); return START_NOT_STICKY }
        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(NotificationChannel("blood.location", "Location", NotificationManager.IMPORTANCE_LOW))
        val open = packageManager.getLaunchIntentForPackage(packageName)?.let { PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE) }
        val note = Notification.Builder(this, "blood.location").setSmallIcon(if (applicationInfo.icon != 0) applicationInfo.icon else android.R.drawable.ic_menu_mylocation)
            .setContentTitle(follow.getString("title")).setContentText(follow.getString("body")).setContentIntent(open).setOngoing(true).build()
        try {
            if (Build.VERSION.SDK_INT >= 29) startForeground(NOTE, note, ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION) else startForeground(NOTE, note)
            val places = getSystemService(LocationManager::class.java)
            places.removeUpdates(heard)
            val on = places.getProviders(true)
            val from = (if (Build.VERSION.SDK_INT >= 31) listOf(LocationManager.FUSED_PROVIDER) else emptyList()).plus(listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER)).firstOrNull { it in on }
            val meters = follow.getDouble("meters").toFloat()
            // As exact as the person allows. Left to itself, Android does not turn the satellites on for this.
            if (from != null && Build.VERSION.SDK_INT >= 31) places.requestLocationUpdates(from, LocationRequest.Builder(2_000).setMinUpdateDistanceMeters(meters)
                .setQuality(if (checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED) LocationRequest.QUALITY_HIGH_ACCURACY else LocationRequest.QUALITY_BALANCED_POWER_ACCURACY).build(), mainExecutor, heard)
            else if (from != null) places.requestLocationUpdates(from, 2_000, meters, heard, Looper.getMainLooper())
        } catch (e: Exception) {
            android.util.Log.w("Blood", "Cannot follow the location.", e)
            stopSelf(); return START_NOT_STICKY
        }
        return START_STICKY
    }
    override fun onDestroy() { getSystemService(LocationManager::class.java).removeUpdates(heard) }

    private companion object { const val NOTE = 0x564C01 }
}
