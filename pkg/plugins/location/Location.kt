package blood

import android.Manifest
import android.annotation.TargetApi
import android.content.pm.PackageManager
import android.hardware.GeomagneticField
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
    /** Satellites are asked first only from `High` on: below it, the network's rough place is enough and costs little. */
    private fun source(accuracy: LocationAccuracy): String {
        val on = places.getProviders(true)
        val ours = listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER)
        return (if (Build.VERSION.SDK_INT >= 31) listOf(LocationManager.FUSED_PROVIDER) else emptyList()).plus(if (satellites(accuracy)) ours else ours.reversed())
            .firstOrNull { it in on && (it != LocationManager.GPS_PROVIDER || has(Manifest.permission.ACCESS_FINE_LOCATION)) } ?: throw Failure("unavailable", "Location is turned off on this phone.")
    }
    private fun satellites(accuracy: LocationAccuracy) = accuracy >= LocationAccuracy.High
    /** Left to itself, Android does not turn the satellites on. */
    @TargetApi(31) private fun request(accuracy: LocationAccuracy, every: Long, meters: Float) = LocationRequest.Builder(every).setQuality(when {
        accuracy <= LocationAccuracy.Low -> LocationRequest.QUALITY_LOW_POWER
        !satellites(accuracy) || !has(Manifest.permission.ACCESS_FINE_LOCATION) -> LocationRequest.QUALITY_BALANCED_POWER_ACCURACY
        else -> LocationRequest.QUALITY_HIGH_ACCURACY
    }).setMinUpdateDistanceMeters(meters)
    /** How far off a fix from a moment ago may be to answer for a new one. */
    private fun near(accuracy: LocationAccuracy) = when (accuracy) {
        LocationAccuracy.Lowest -> 3000f
        LocationAccuracy.Low -> 1000f
        LocationAccuracy.Balanced -> 100f
        LocationAccuracy.High -> 20f
        else -> 10f
    }
    private fun remembered() = places.getProviders(true).mapNotNull { try { places.getLastKnownLocation(it) } catch (e: SecurityException) { null } }.maxByOrNull { it.elapsedRealtimeNanos }
    private fun at(p: Location) = LocationEvent.At(LocationPlace(p.latitude, p.longitude, p.accuracy.toDouble(), p.altitude,
        if (p.hasSpeed()) p.speed.toDouble() else -1.0, if (p.hasBearing()) p.bearing.toDouble() else -1.0, p.time / 1000.0))
    @Suppress("OVERRIDE_DEPRECATION")
    private class Watch(val got: (Location) -> Unit) : LocationListener {
        override fun onLocationChanged(p: Location) = got(p)
        override fun onProviderEnabled(name: String) {}
        override fun onProviderDisabled(name: String) {}
        override fun onStatusChanged(name: String?, status: Int, more: Bundle?) {}
    }

    // Android 13 answers later; the call before it holds a thread until there is an answer.
    @TargetApi(33) @Suppress("DEPRECATION")
    override suspend fun addressOf(lat: Double, lon: Double): LocationEvent {
        val first = looked({ it.getFromLocation(lat, lon, 1) }) { coder, heard -> coder.getFromLocation(lat, lon, 1, heard) }.firstOrNull()
            ?: throw Failure("missing", "The map knows no address there.")
        return LocationEvent.Named(address(first))
    }
    @TargetApi(33) @Suppress("DEPRECATION")
    override suspend fun find(words: String): LocationEvent {
        val found = looked({ it.getFromLocationName(words, 5) }) { coder, heard -> coder.getFromLocationName(words, 5, heard) }
        return LocationEvent.Found(found.map { LocationSpot(it.latitude, it.longitude, address(it)) })
    }
    private suspend fun looked(now: (Geocoder) -> List<android.location.Address>?, later: (Geocoder, Geocoder.GeocodeListener) -> Unit): List<android.location.Address> {
        if (!Geocoder.isPresent()) throw Failure("unavailable", "This phone cannot look up addresses.")
        val coder = Geocoder(context)
        val none = Failure("unavailable", "Addresses cannot be looked up right now.")
        if (Build.VERSION.SDK_INT < 33) return aside { try { now(coder).orEmpty() } catch (e: java.io.IOException) { throw none } }
        return suspendCoroutine { answer ->
            later(coder, object : Geocoder.GeocodeListener {
                override fun onGeocode(found: MutableList<android.location.Address>) = answer.resume(found)
                override fun onError(why: String?) = answer.resumeWithException(none)
            })
        }
    }
    private fun address(a: android.location.Address) = LocationAddress(a.featureName ?: "", listOfNotNull(a.subThoroughfare, a.thoroughfare).joinToString(" "),
        a.locality ?: "", a.adminArea ?: "", a.postalCode ?: "", a.countryName ?: "", a.countryCode ?: "")

    override suspend fun here() = LocationEvent.Here(locationHere())
    override suspend fun access(): LocationEvent = LocationEvent.Access(locationAccess())
    override suspend fun ask(): LocationEvent {
        allow(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)
        return access()
    }
    override suspend fun last(): LocationEvent {
        allowed()
        return at(remembered() ?: throw Failure("missing", "This phone remembers no place yet."))
    }
    override suspend fun once(accuracy: LocationAccuracy): LocationEvent {
        allowed()
        val from = source(accuracy)
        // Where it was a moment ago is an answer without waiting for the satellites.
        val known = remembered()
        if (known != null && android.os.SystemClock.elapsedRealtimeNanos() - known.elapsedRealtimeNanos < 30_000_000_000 && known.accuracy <= near(accuracy)) return at(known)
        return suspendCoroutine { answer ->
            val got = java.util.function.Consumer<Location?> { p ->
                val found = p ?: known
                if (found != null) answer.resume(at(found)) else answer.resumeWithException(Failure("unavailable", "This phone does not know where it is."))
            }
            if (Build.VERSION.SDK_INT >= 30) {
                if (Build.VERSION.SDK_INT >= 31) places.getCurrentLocation(from, request(accuracy, 0, 0f).setDurationMillis(15_000).build(), null, context.mainExecutor, got)
                else places.getCurrentLocation(from, null, context.mainExecutor, got)
            } else {
                // Android 10 has no call that gives up by itself, and satellites are not heard indoors: the network and
                // the satellites are both asked, the first answer counts, and after 15 seconds there is none to wait for.
                val on = places.getProviders(true)
                val both = listOf(LocationManager.NETWORK_PROVIDER, LocationManager.GPS_PROVIDER).filter { it in on && (it != LocationManager.GPS_PROVIDER || has(Manifest.permission.ACCESS_FINE_LOCATION)) }
                val asked = if (!satellites(accuracy) && LocationManager.NETWORK_PROVIDER in both) listOf(LocationManager.NETWORK_PROVIDER) else both
                var open = true
                val main = android.os.Handler(android.os.Looper.getMainLooper())
                var watch: Watch? = null
                var late: Runnable? = null
                fun done(p: Location?) {
                    if (!open) return
                    open = false
                    places.removeUpdates(watch!!)
                    main.removeCallbacks(late!!)
                    got.accept(p)
                }
                watch = Watch(::done)
                late = Runnable { done(null) }
                for (one in asked) places.requestLocationUpdates(one, 0, 0f, watch)
                main.postDelayed(late, 15_000)
            }
        }
    }
    override suspend fun watch(meters: Double, accuracy: LocationAccuracy, answers: Answers<LocationEvent>) {
        // A stop during the permission question counts.
        var open = true; val watch = Watch { answers.send(at(it)) }
        answers.onStop { open = false; places.removeUpdates(watch) }
        allowed()
        if (!open) return
        val step = maxOf(0f, meters.toFloat())
        // How often the phone may look, by how exact it is to be, as Expo does.
        val every = listOf(10_000L, 5_000L, 3_000L, 2_000L, 1_000L, 500L)[accuracy.ordinal]
        if (Build.VERSION.SDK_INT >= 31) places.requestLocationUpdates(source(accuracy), request(accuracy, every, step).build(), context.mainExecutor, watch)
        else places.requestLocationUpdates(source(accuracy), every, step, watch)
    }
    override suspend fun compass(answers: Answers<LocationEvent>) {
        val turn = sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR) ?: throw Failure("unavailable", "This device has no compass.")
        // How far true north is from the magnetic one, here. Until the place is known, or without leave to know it, the
        // heading is from magnetic north.
        var off = 0f
        var waiting: Watch? = null
        val watch = object : SensorEventListener {
            private val m = FloatArray(9); private val held = FloatArray(9); private val o = FloatArray(3)
            override fun onSensorChanged(e: SensorEvent) {
                SensorManager.getRotationMatrixFromVector(m, e.values)
                // The top of the screen, as the app is turned now.
                @Suppress("DEPRECATION") val turned = activity.windowManager.defaultDisplay.rotation
                val (x, y) = UPWARD[turned]
                SensorManager.remapCoordinateSystem(m, x, y, held)
                val angle = Math.toDegrees(SensorManager.getOrientation(held, o)[0].toDouble())
                answers.send(LocationEvent.Heading((angle + off + 360) % 360))
            }
            override fun onAccuracyChanged(s: Sensor, a: Int) {}
        }
        sensors.registerListener(watch, turn, SensorManager.SENSOR_DELAY_UI)
        answers.onStop { sensors.unregisterListener(watch); waiting?.let { places.removeUpdates(it) } }
        if (!has(Manifest.permission.ACCESS_FINE_LOCATION) && !has(Manifest.permission.ACCESS_COARSE_LOCATION)) return
        fun north(p: Location) { off = GeomagneticField(p.latitude.toFloat(), p.longitude.toFloat(), p.altitude.toFloat(), System.currentTimeMillis()).declination }
        // It changes little over many kilometers, so any place the phone remembers does.
        val known = remembered()
        if (known != null) north(known)
        else try {
            val first = Watch { places.removeUpdates(waiting!!); north(it) }
            waiting = first
            places.requestLocationUpdates(source(LocationAccuracy.Balanced), 0, 0f, first)
        } catch (e: Failure) {
            // Location is switched off: magnetic north.
        }
    }

    private companion object {
        /** The axes of the screen as it is turned, for each of `Display.rotation`. */
        val UPWARD = listOf(SensorManager.AXIS_X to SensorManager.AXIS_Y, SensorManager.AXIS_Y to SensorManager.AXIS_MINUS_X,
            SensorManager.AXIS_MINUS_X to SensorManager.AXIS_MINUS_Y, SensorManager.AXIS_MINUS_Y to SensorManager.AXIS_X)
    }
}
