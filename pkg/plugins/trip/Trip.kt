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
import android.os.Build
import android.os.Bundle
import android.os.IBinder
import android.os.Looper
import org.json.JSONObject
import kotlin.coroutines.resume
import kotlin.coroutines.suspendCoroutine

/** A service that reads the location while the app is away, with the notification Android wants for it. */
class TripPlugin : Plugin(), TripCalls {
    override suspend fun here(): TripEvent = TripEvent.Here(locationHere())
    override suspend fun access(): TripEvent = TripEvent.Access(locationAccess())
    override suspend fun ask(): TripEvent {
        allow(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)
        return access()
    }
    // The system goes on by itself, and a restart of the phone would take the trip up again.
    override fun end() {
        Trips.kept(context).edit().clear().commit()
        context.stopService(Intent(context, TripService::class.java))
    }
    override suspend fun watch(how: TripWatch) {
        if (!Trips.may(context)) throw Failure("denied", "The app may not use your location.")
        // For the notification, which Android 13 hides without it. It watches either way.
        if (Build.VERSION.SDK_INT >= 33) suspendCoroutine { c -> ask(Manifest.permission.POST_NOTIFICATIONS) { c.resume(Unit) } }
        Trips.kept(context).edit().putString("watch", JSONObject().put("meters", how.meters).put("title", how.title).put("body", how.body).toString()).commit()
        try { context.startForegroundService(Intent(context, TripService::class.java)) } catch (e: Exception) { throw Failure("unavailable", "Android starts this only while the app is on screen.") }
    }
    override suspend fun unwatch() {
        Trips.kept(context).edit().clear().commit()
        context.stopService(Intent(context, TripService::class.java))
    }
}

internal object Trips {
    fun kept(c: Context) = c.getSharedPreferences("blood.trip", Context.MODE_PRIVATE)
    private fun granted(c: Context, name: String) = c.checkSelfPermission(name) == PackageManager.PERMISSION_GRANTED
    fun may(c: Context) = granted(c, Manifest.permission.ACCESS_FINE_LOCATION) || granted(c, Manifest.permission.ACCESS_COARSE_LOCATION)
}

/** A restart of the phone ends a trip, and so does an update of the app, which may come on its own at night. Android lets
 * only an app with the location at all times begin one again unseen. */
class TripRestart : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED && intent.action != Intent.ACTION_MY_PACKAGE_REPLACED || !Trips.kept(c).contains("watch") || !Trips.may(c)) return
        if (c.checkSelfPermission(Manifest.permission.ACCESS_BACKGROUND_LOCATION) != PackageManager.PERMISSION_GRANTED) return
        try { c.startForegroundService(Intent(c, TripService::class.java)) } catch (_: Exception) {}
    }
}

class TripService : Service() {
    @Suppress("OVERRIDE_DEPRECATION")
    private val heard = object : LocationListener {
        override fun onLocationChanged(p: Location) {
            val place = LocationPlace(p.latitude, p.longitude, p.accuracy.toDouble(), p.altitude, if (p.hasSpeed()) p.speed.toDouble() else -1.0, if (p.hasBearing()) p.bearing.toDouble() else -1.0, p.time / 1000.0)
            Headless.native(applicationContext).plugin("trip")?.wake { job -> TripEvent.Moved(place, job.toLong()) }
        }
        override fun onProviderEnabled(name: String) {}
        override fun onProviderDisabled(name: String) {}
        override fun onStatusChanged(name: String?, status: Int, more: Bundle?) {}
    }

    override fun onBind(intent: Intent?): IBinder? = null
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val watch = Trips.kept(this).getString("watch", null)?.let(::JSONObject)
        if (watch == null || !Trips.may(this)) { stopSelf(); return START_NOT_STICKY }
        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(NotificationChannel("blood.location", "Location", NotificationManager.IMPORTANCE_LOW))
        val open = packageManager.getLaunchIntentForPackage(packageName)?.let { PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE) }
        val note = Notification.Builder(this, "blood.location").setSmallIcon(if (applicationInfo.icon != 0) applicationInfo.icon else android.R.drawable.ic_menu_mylocation)
            .setContentTitle(watch.getString("title")).setContentText(watch.getString("body")).setContentIntent(open).setOngoing(true).build()
        try {
            startForeground(NOTE, note, ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION)
            val places = getSystemService(LocationManager::class.java)
            places.removeUpdates(heard)
            val on = places.getProviders(true)
            val wanted = (if (Build.VERSION.SDK_INT >= 31) listOf(LocationManager.FUSED_PROVIDER) else emptyList()).plus(listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER))
            // With the location switched off nothing is on. Ask all the same: Android answers once it is switched on.
            val from = wanted.firstOrNull { it in on } ?: wanted.firstOrNull { it in places.allProviders }
            val meters = watch.getDouble("meters").toFloat()
            // As exact as the person allows. Left to itself, Android does not turn the satellites on for this.
            if (from != null && Build.VERSION.SDK_INT >= 31) places.requestLocationUpdates(from, LocationRequest.Builder(2_000).setMinUpdateDistanceMeters(meters)
                .setQuality(if (checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED) LocationRequest.QUALITY_HIGH_ACCURACY else LocationRequest.QUALITY_BALANCED_POWER_ACCURACY).build(), mainExecutor, heard)
            else if (from != null) places.requestLocationUpdates(from, 2_000, meters, heard, Looper.getMainLooper())
        } catch (e: Exception) {
            android.util.Log.w("Blood", "Cannot watch the location.", e)
            stopSelf(); return START_NOT_STICKY
        }
        return START_STICKY
    }
    override fun onDestroy() { getSystemService(LocationManager::class.java).removeUpdates(heard) }

    private companion object { const val NOTE = 0x564C01 }
}
