package blood

/** The app's side of its widgets on Android, which `pkg/widget/android` draws, and of its Live Activities: see `Live`. */
class WidgetsPlugin : Plugin(), WidgetsCalls {
    override fun setup() = news()
    override fun active(on: Boolean) { if (on) news() }
    /** What a widget's button changed while the app was not looking. */
    private fun news() { for (kind in WidgetStore.takeNews(context)) emit(WidgetsEvent.Data(kind, WidgetStore.data(context, kind))) }

    override suspend fun publish(kind: String, data: String) {
        if (WidgetStore.data(context, kind) == data) return
        WidgetStore.set(context, kind, data, byWidget = false)
        WidgetStore.redraw(context)
    }
    override suspend fun load(kind: String): WidgetsEvent = WidgetsEvent.Data(kind, WidgetStore.data(context, kind))
    override suspend fun sharePicture(name: String, path: String) {
        val to = WidgetStore.picture(context, name)
        aside {
            to.parentFile?.mkdirs()
            files.open(path).use { from -> to.outputStream().use(from::copyTo) }
        }
        WidgetStore.redraw(context)
    }
    override suspend fun show(name: String, lock: ByteArray, compactLeading: ByteArray, compactTrailing: ByteArray, minimal: ByteArray,
                              leading: ByteArray, trailing: ByteArray, center: ByteArray, bottom: ByteArray, pushed: Boolean): WidgetsEvent {
        if (!Live.declared(context)) throw Failure("unavailable", "Put \"live_activities\": true in app.json.")
        // Android 13 asks before an app may show a notification of any kind.
        if (!Live.allowed(context) && android.os.Build.VERSION.SDK_INT >= 33) allow(android.Manifest.permission.POST_NOTIFICATIONS)
        if (!Live.allowed(context)) throw Failure("denied", "Live Activities are turned off for this app.")
        Live.show(context, name, lock, compactLeading, compactTrailing, minimal, listOf(center, leading, trailing, bottom))
        return WidgetsEvent.Started(name)
    }
    override suspend fun startTokens() { throw Failure("unavailable", "Android changes a Live Activity only from the app, not by push.") }
    override suspend fun finishActivity(name: String, seconds: Double) = Live.end(context, name, seconds)
}
