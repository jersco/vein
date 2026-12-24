package blood

import android.Manifest
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Handler
import android.os.Looper

class MotionModule : Module() {
    private val sensors by lazy { activity.getSystemService(SensorManager::class.java) }
    private fun listen(sensor: Sensor, micros: Int, got: (FloatArray) -> Unit): () -> Unit {
        val watch = object : SensorEventListener { override fun onSensorChanged(e: SensorEvent) = got(e.values); override fun onAccuracyChanged(s: Sensor, a: Int) {} }
        sensors.registerListener(watch, sensor, micros)
        return { sensors.unregisterListener(watch) }
    }
    override fun setup() {
        on("watch") { call ->
            val down = sensors.getDefaultSensor(Sensor.TYPE_GRAVITY); val push = sensors.getDefaultSensor(Sensor.TYPE_LINEAR_ACCELERATION)
            if (down == null || push == null) throw Failure("unavailable", "This device has no motion sensors.")
            var a = FloatArray(3)
            // Android hands out readings for as long as there are more, so a slow phone would never get to anything else. Only the newest counts.
            val main = Handler(Looper.getMainLooper()); var newest: FloatArray? = null
            val tell = Runnable { val g = newest ?: return@Runnable; newest = null; val now = a; call.reply("tilt") { for (x in g) num(-x / SensorManager.GRAVITY_EARTH); for (x in now) num(-x / SensorManager.GRAVITY_EARTH) } }
            val every = (1e6 / call.args.num().coerceIn(1.0, 100.0)).toInt()
            val one = listen(push, every) { a = it.clone() }
            // Android counts away from the ground, in meters per second squared. Apps get Apple's: towards it, in g.
            val two = listen(down, every) { g -> if (newest == null) main.post(tell); newest = g.clone() }
            call.onStop = { one(); two(); main.removeCallbacks(tell) }
        }
        on("here") { call ->
            call.reply("here") {
                for (type in listOf(Sensor.TYPE_ACCELEROMETER, Sensor.TYPE_GYROSCOPE, Sensor.TYPE_MAGNETIC_FIELD, Sensor.TYPE_PRESSURE, Sensor.TYPE_LIGHT, Sensor.TYPE_STEP_COUNTER)) flag(sensors.getDefaultSensor(type) != null)
                flag(false)
            }
        }
        on("sense") { call ->
            val sensor = call.args.int(); val every = (1e6 / call.args.num().coerceIn(1.0, 100.0)).toInt()
            val (type, none) = when (sensor) {
                0 -> Sensor.TYPE_ACCELEROMETER to "This device has no accelerometer."
                1 -> Sensor.TYPE_GYROSCOPE to "This device has no gyroscope."
                2 -> Sensor.TYPE_MAGNETIC_FIELD to "This device has no magnetometer."
                3 -> Sensor.TYPE_PRESSURE to "This device has no barometer."
                else -> Sensor.TYPE_LIGHT to "This device cannot tell how bright it is."
            }
            val got = sensors.getDefaultSensor(type) ?: throw Failure("unavailable", none)
            // As with tilt, only the newest reading counts, so a slow phone is not buried.
            val main = Handler(Looper.getMainLooper()); var newest: FloatArray? = null; var first = -1f
            val tell = Runnable {
                val v = newest ?: return@Runnable; newest = null
                when (sensor) {
                    0 -> call.reply("reading") { int(sensor); for (i in 0..2) num(-v[i] / SensorManager.GRAVITY_EARTH.toDouble()) }
                    1, 2 -> call.reply("reading") { int(sensor); for (i in 0..2) num(v[i].toDouble()) }
                    3 -> { if (first < 0) first = v[0]; call.reply("pressure") { num(v[0].toDouble()); num((SensorManager.getAltitude(first, v[0])).toDouble()) } }
                    else -> call.reply("light") { num(v[0].toDouble()) }
                }
            }
            val stop = listen(got, every) { if (newest == null) main.post(tell); newest = it.clone() }
            call.onStop = { stop(); main.removeCallbacks(tell) }
        }
        on("history") { throw Failure("unavailable", "Android keeps no history of steps for apps.") }
        on("steps") { call ->
            val counter = sensors.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) ?: throw Failure("unavailable", "This device does not count steps.")
            var stop: (() -> Unit)? = null; var open = true
            call.onStop = { open = false; stop?.invoke() }
            fun start() { var first = -1f; stop = listen(counter, SensorManager.SENSOR_DELAY_UI) { if (first < 0) first = it[0]; val n = (it[0] - first).toInt(); call.reply("steps") { int(n); num(n * 0.75) } } }
            if (Build.VERSION.SDK_INT < 29) start() else ask(Manifest.permission.ACTIVITY_RECOGNITION) { yes -> if (!yes) call.fail("denied", "The app may not count your steps.") else if (open) start() }
        }
    }
}
