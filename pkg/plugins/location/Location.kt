package blood

import android.Manifest
import android.annotation.TargetApi
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.location.Geocoder
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.location.LocationRequest
import android.os.Build
import android.os.Bundle
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

// `trip` answers these two as well.
internal fun Plugin.locationHere(): NativeHere = when {
    !context.packageManager.hasSystemFeature(PackageManager.FEATURE_LOCATION) -> NativeHere.NoneHere
    !context.getSystemService(LocationManager::class.java).isLocationEnabled -> NativeHere.TurnedOff
    else -> NativeHere.Yes
}
internal fun Plugin.locationAccess(): NativeAccess = when {
    has(Manifest.permission.ACCESS_FINE_LOCATION) -> NativeAccess.Allowed
    has(Manifest.permission.ACCESS_COARSE_LOCATION) -> NativeAccess.Partly
    canAsk(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION) -> NativeAccess.CanAsk
    else -> NativeAccess.SettingsOnly
}

class LocationPlugin : Plugin(), LocationCalls {
    private val places by lazy { context.getSystemService(LocationManager::class.java) }
    private val sensors by lazy { context.getSystemService(SensorManager::class.java) }

    private suspend fun allowed() {
        allow(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)
        // The person can choose to tell only roughly.
        if (!has(Manifest.permission.ACCESS_FINE_LOCATION) && !has(Manifest.permission.ACCESS_COARSE_LOCATION)) throw Failure("denied", "The app may not use your location.")
    }
    private fun source(): String {
        val on = places.getProviders(true)
        return (if (Build.VERSION.SDK_INT >= 31) listOf(LocationManager.FUSED_PROVIDER) else emptyList()).plus(listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER))
            .firstOrNull { it in on && (it != LocationManager.GPS_PROVIDER || has(Manifest.permission.ACCESS_FINE_LOCATION)) } ?: throw Failure("unavailable", "Location is turned off on this phone.")
    }
    /** As exact as the person allows. Left to itself, Android does not turn the satellites on for this. */
    @TargetApi(31) private fun exact(every: Long, meters: Float) = LocationRequest.Builder(every).setQuality(if (has(Manifest.permission.ACCESS_FINE_LOCATION)) LocationRequest.QUALITY_HIGH_ACCURACY else LocationRequest.QUALITY_BALANCED_POWER_ACCURACY)
        .setMinUpdateDistanceMeters(meters)
    private fun at(p: Location) = LocationEvent.At(LocationPlace(p.latitude, p.longitude, p.accuracy.toDouble(), p.altitude,
        if (p.hasSpeed()) p.speed.toDouble() else -1.0, if (p.hasBearing()) p.bearing.toDouble() else -1.0, p.time / 1000.0))
    @Suppress("OVERRIDE_DEPRECATION")
    private class Watch(val got: (Location) -> Unit) : LocationListener {
        override fun onLocationChanged(p: Location) = got(p)
        override fun onProviderEnabled(name: String) {}
        override fun onProviderDisabled(name: String) {}
        override fun onStatusChanged(name: String?, status: Int, more: Bundle?) {}
    }

    override suspend fun addressOf(lat: Double, lon: Double): LocationEvent = aside {
        val first = looked { it.getFromLocation(lat, lon, 1) }.firstOrNull() ?: throw Failure("missing", "The map knows no address there.")
        LocationEvent.Named(address(first))
    }
    override suspend fun find(words: String): LocationEvent = aside {
        LocationEvent.Found(looked { it.getFromLocationName(words, 5) }.map { LocationSpot(it.latitude, it.longitude, address(it)) })
    }
    // The newer calls that answer later are only on Android 13. These are already off the main thread.
    @Suppress("DEPRECATION")
    private fun looked(ask: (Geocoder) -> List<android.location.Address>?): List<android.location.Address> {
        if (!Geocoder.isPresent()) throw Failure("unavailable", "This phone cannot look up addresses.")
        return try { ask(Geocoder(context)).orEmpty() } catch (e: java.io.IOException) { throw Failure("unavailable", "Addresses cannot be looked up right now.") }
    }
    private fun address(a: android.location.Address) = LocationAddress(a.featureName ?: "", listOfNotNull(a.subThoroughfare, a.thoroughfare).joinToString(" "),
        a.locality ?: "", a.adminArea ?: "", a.postalCode ?: "", a.countryName ?: "", a.countryCode ?: "")

    override suspend fun here() = LocationEvent.Here(locationHere())
    override suspend fun access(): LocationEvent = LocationEvent.Access(locationAccess())
    override suspend fun ask(): LocationEvent {
        allow(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)
        return access()
    }
    override suspend fun once(): LocationEvent {
        allowed()
        val from = source()
        // Where it was a moment ago is an answer without waiting for the satellites.
        val known = places.getProviders(true).mapNotNull { try { places.getLastKnownLocation(it) } catch (e: SecurityException) { null } }.maxByOrNull { it.elapsedRealtimeNanos }
        if (known != null && android.os.SystemClock.elapsedRealtimeNanos() - known.elapsedRealtimeNanos < 30_000_000_000) return at(known)
        return suspendCoroutine { answer ->
            if (Build.VERSION.SDK_INT >= 30) {
                val got = java.util.function.Consumer<Location?> { p ->
                    val found = p ?: known
                    if (found != null) answer.resume(at(found)) else answer.resumeWithException(Failure("unavailable", "This phone does not know where it is."))
                }
                if (Build.VERSION.SDK_INT >= 31) places.getCurrentLocation(from, exact(0, 0f).setDurationMillis(15_000).build(), null, context.mainExecutor, got)
                else places.getCurrentLocation(from, null, context.mainExecutor, got)
            } else {
                var watch: Watch? = null
                watch = Watch { places.removeUpdates(watch!!); answer.resume(at(it)) }
                places.requestLocationUpdates(from, 0, 0f, watch)
            }
        }
    }
    override suspend fun watch(meters: Double, answers: Answers<LocationEvent>) {
        // A stop during the permission question counts.
        var open = true; val watch = Watch { answers.send(at(it)) }
        answers.onStop { open = false; places.removeUpdates(watch) }
        allowed()
        if (!open) return
        val step = maxOf(0f, meters.toFloat())
        if (Build.VERSION.SDK_INT >= 31) places.requestLocationUpdates(source(), exact(1000, step).build(), context.mainExecutor, watch)
        else places.requestLocationUpdates(source(), 1000, step, watch)
    }
    override suspend fun compass(answers: Answers<LocationEvent>) {
        val turn = sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR) ?: throw Failure("unavailable", "This device has no compass.")
        val watch = object : SensorEventListener {
            private val m = FloatArray(9); private val o = FloatArray(3)
            override fun onSensorChanged(e: SensorEvent) {
                SensorManager.getRotationMatrixFromVector(m, e.values)
                val angle = Math.toDegrees(SensorManager.getOrientation(m, o)[0].toDouble())
                answers.send(LocationEvent.Heading((angle + 360) % 360))
            }
            override fun onAccuracyChanged(s: Sensor, a: Int) {}
        }
        sensors.registerListener(watch, turn, SensorManager.SENSOR_DELAY_UI)
        answers.onStop { sensors.unregisterListener(watch) }
    }
}
