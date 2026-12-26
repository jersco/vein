package blood

import android.os.Build
import android.widget.Button

/**
 * The Android side of `myplugin`. `vein` writes `MypluginCalls`, `MypluginViews` and `MypluginEvent` from
 * myplugin.blood: there is one function for each call and each view.
 */
class MypluginPlugin : Plugin(), MypluginCalls, MypluginViews {
    override suspend fun greet(name: String): MypluginEvent {
        // Throw `Failure("unavailable", "why")` for what this phone cannot do. `activity` is the screen, and
        // `emit(MypluginEvent.Pressed)` tells the app something that it did not ask for.
        return MypluginEvent.Greeted("Hello $name, from your ${Build.MODEL}")
    }

    override fun button(): MypluginButtonView = GreetingButton(this)
}

private class GreetingButton(plugin: Plugin) : MypluginButtonView(plugin) {
    private val button = Button(context)

    init {
        button.setOnClickListener { say(MypluginEvent.Pressed) }
        addView(button, LayoutParams(-1, -1))
    }

    /** Once after it is made, and again whenever the app's values change. */
    override fun update(label: String) { button.text = label }
}
