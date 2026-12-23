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
        on("steps") { call ->
            val counter = sensors.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) ?: throw Failure("unavailable", "This device does not count steps.")
            var stop: (() -> Unit)? = null; var open = true
            call.onStop = { open = false; stop?.invoke() }
            fun start() { var first = -1f; stop = listen(counter, SensorManager.SENSOR_DELAY_UI) { if (first < 0) first = it[0]; val n = (it[0] - first).toInt(); call.reply("steps") { int(n); num(n * 0.75) } } }
            if (Build.VERSION.SDK_INT < 29) start() else ask(Manifest.permission.ACTIVITY_RECOGNITION) { yes -> if (!yes) call.fail("denied", "The app may not count your steps.") else if (open) start() }
        }
    }
}
