package blood

import android.Manifest
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import kotlin.math.asin
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin

/**
 * The phone's sensors. An app that counts steps names ACTIVITY_RECOGNITION under `android.permissions` in app.json:
 * Google Play asks why, so the plugin names it for nobody.
 */
class SensorsPlugin : Plugin(), SensorsCalls {
    private val sensors by lazy { activity.getSystemService(SensorManager::class.java) }
    private fun listen(sensor: Sensor, micros: Int, got: (FloatArray) -> Unit): () -> Unit {
        val watch = object : SensorEventListener { override fun onSensorChanged(e: SensorEvent) = got(e.values); override fun onAccuracyChanged(s: Sensor, a: Int) {} }
        sensors.registerListener(watch, sensor, micros)
        return { sensors.unregisterListener(watch) }
    }
    private fun named() = context.packageManager.getPackageInfo(context.packageName, PackageManager.GET_PERMISSIONS)
        .requestedPermissions?.contains(Manifest.permission.ACTIVITY_RECOGNITION) == true
    private fun every(timesPerSecond: Double) = (1e6 / timesPerSecond.coerceIn(1.0, 100.0)).toInt()
    private fun g(v: Float) = (-v / SensorManager.GRAVITY_EARTH).toDouble()

    override suspend fun watch(timesPerSecond: Double, answers: Answers<SensorsEvent>) {
        val down = sensors.getDefaultSensor(Sensor.TYPE_GRAVITY); val push = sensors.getDefaultSensor(Sensor.TYPE_LINEAR_ACCELERATION)
        if (down == null || push == null) throw Failure("unavailable", "This device has no motion sensors.")
        var a = FloatArray(3)
        // Android hands out readings for as long as there are more, so a slow phone would never get to anything else. Only the newest counts.
        val main = Handler(Looper.getMainLooper()); var newest: FloatArray? = null
        val tell = Runnable { val v = newest ?: return@Runnable; newest = null; answers.send(SensorsEvent.Tilt(g(v[0]), g(v[1]), g(v[2]), g(a[0]), g(a[1]), g(a[2]))) }
        val every = every(timesPerSecond)
        val one = listen(push, every) { a = it.clone() }
        // Android counts away from the ground, in meters per second squared. Apps get Apple's: towards it, in g.
        val two = listen(down, every) { if (newest == null) main.post(tell); newest = it.clone() }
        answers.onStop { one(); two(); main.removeCallbacks(tell) }
    }

    override suspend fun attitude(timesPerSecond: Double, answers: Answers<SensorsEvent>) {
        // Without the compass, so that a magnet nearby turns nothing.
        val turn = sensors.getDefaultSensor(Sensor.TYPE_GAME_ROTATION_VECTOR) ?: throw Failure("unavailable", "This device has no motion sensors.")
        val main = Handler(Looper.getMainLooper()); var newest: FloatArray? = null; var began: Double? = null
        val m = FloatArray(9)
        val tell = Runnable {
            val v = newest ?: return@Runnable; newest = null
            SensorManager.getRotationMatrixFromVector(m, v)
            // The turn about up, then about the phone's width, then about its length, as on an iPhone.
            val yaw = atan2(-m[1].toDouble(), m[4].toDouble())
            val from = began ?: yaw.also { began = it }
            answers.send(SensorsEvent.Attitude(asin(m[7].toDouble().coerceIn(-1.0, 1.0)), atan2(-m[6].toDouble(), m[8].toDouble()), atan2(sin(yaw - from), cos(yaw - from))))
        }
        val stop = listen(turn, every(timesPerSecond)) { if (newest == null) main.post(tell); newest = it.clone() }
        answers.onStop { stop(); main.removeCallbacks(tell) }
    }

    override suspend fun here(): SensorsEvent {
        fun has(type: Int) = if (sensors.getDefaultSensor(type) != null) NativeHere.Yes else NativeHere.NoneHere
        return SensorsEvent.Here(SensorsHere(has(Sensor.TYPE_ACCELEROMETER), has(Sensor.TYPE_GYROSCOPE), has(Sensor.TYPE_MAGNETIC_FIELD), has(Sensor.TYPE_PRESSURE), has(Sensor.TYPE_LIGHT), has(Sensor.TYPE_STEP_COUNTER).let { if (it == NativeHere.Yes && !named()) NativeHere.NotSetUp else it }, NativeHere.NoneHere, has(Sensor.TYPE_GAME_ROTATION_VECTOR)))
    }

    override suspend fun sense(sensor: SensorsSensor, timesPerSecond: Double, answers: Answers<SensorsEvent>) {
        val (type, none) = when (sensor) {
            SensorsSensor.Accelerometer -> Sensor.TYPE_ACCELEROMETER to "This device has no accelerometer."
            SensorsSensor.Gyroscope -> Sensor.TYPE_GYROSCOPE to "This device has no gyroscope."
            SensorsSensor.Magnetometer -> Sensor.TYPE_MAGNETIC_FIELD to "This device has no magnetometer."
            SensorsSensor.Barometer -> Sensor.TYPE_PRESSURE to "This device has no barometer."
            SensorsSensor.Light -> Sensor.TYPE_LIGHT to "This device cannot tell how bright it is."
        }
        val got = sensors.getDefaultSensor(type) ?: throw Failure("unavailable", none)
        // As with tilt, only the newest reading counts, so a slow phone is not buried.
        val main = Handler(Looper.getMainLooper()); var newest: FloatArray? = null; var first = -1f
        val tell = Runnable {
            val v = newest ?: return@Runnable; newest = null
            answers.send(when (sensor) {
                SensorsSensor.Accelerometer -> SensorsEvent.Reading(sensor, g(v[0]), g(v[1]), g(v[2]))
                SensorsSensor.Gyroscope, SensorsSensor.Magnetometer -> SensorsEvent.Reading(sensor, v[0].toDouble(), v[1].toDouble(), v[2].toDouble())
                SensorsSensor.Barometer -> { if (first < 0) first = v[0]; SensorsEvent.Pressure(v[0].toDouble(), SensorManager.getAltitude(first, v[0]).toDouble()) }
                SensorsSensor.Light -> SensorsEvent.Light(v[0].toDouble())
            })
        }
        val stop = listen(got, every(timesPerSecond)) { if (newest == null) main.post(tell); newest = it.clone() }
        answers.onStop { stop(); main.removeCallbacks(tell) }
    }

    private fun counts() = sensors.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) != null
    override suspend fun access(): SensorsEvent = SensorsEvent.Access(when {
        // A phone that counts no steps has nothing to ask for either.
        // An app that names no step permission has nothing to ask for. No `Access` word means "not set up", and an app
        // that tilts asks this for Safari's sake: any other answer would leave its sensors unwatched here.
        Build.VERSION.SDK_INT < 29 || !named() || !counts() || has(Manifest.permission.ACTIVITY_RECOGNITION) -> NativeAccess.Allowed
        canAsk(Manifest.permission.ACTIVITY_RECOGNITION) -> NativeAccess.CanAsk
        else -> NativeAccess.SettingsOnly
    })
    override suspend fun ask(): SensorsEvent {
        if (Build.VERSION.SDK_INT >= 29 && counts()) allow(Manifest.permission.ACTIVITY_RECOGNITION)
        return access()
    }
    override suspend fun history(from: Long, to: Long): SensorsEvent = throw Failure("unavailable", "Android keeps no history of steps for apps.")

    override suspend fun steps(answers: Answers<SensorsEvent>) {
        val counter = sensors.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) ?: throw Failure("unavailable", "This device does not count steps.")
        if (!named()) throw Failure("unavailable", "Put \"ACTIVITY_RECOGNITION\" under android.permissions in app.json.")
        var stop: (() -> Unit)? = null; var open = true
        answers.onStop { open = false; stop?.invoke() }
        fun start() { var first = -1f; stop = listen(counter, SensorManager.SENSOR_DELAY_UI) { if (first < 0) first = it[0]; val n = (it[0] - first).toLong(); answers.send(SensorsEvent.Steps(n, n * 0.75)) } }
        if (Build.VERSION.SDK_INT < 29) start() else ask(Manifest.permission.ACTIVITY_RECOGNITION) { yes -> if (!yes) { answers.fail(Failure("denied", "The app may not count your steps.")); answers.end() } else if (open) start() }
    }
}
