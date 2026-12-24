package blood

/** The app's side of its widgets on Android. `pkg/widget/android` draws them. Android has no Live Activities. */
class HomePlugin : Plugin(), HomeCalls {
    override fun setup() = news()
    override fun active(on: Boolean) { if (on) news() }
    /** What a widget's button changed while the app was not looking. */
    private fun news() { for (kind in WidgetStore.takeNews(context)) emit(HomeEvent.Data(kind, WidgetStore.data(context, kind))) }

    override suspend fun publish(kind: String, data: String) {
        if (WidgetStore.data(context, kind) == data) return
        WidgetStore.set(context, kind, data, byWidget = false)
        WidgetStore.redraw(context)
    }
    override suspend fun load(kind: String): HomeEvent = HomeEvent.Data(kind, WidgetStore.data(context, kind))
    override suspend fun sharePicture(name: String, path: String) {
        val to = WidgetStore.picture(context, name)
        aside {
            to.parentFile?.mkdirs()
            files.open(path).use { from -> to.outputStream().use(from::copyTo) }
        }
        WidgetStore.redraw(context)
    }
    override suspend fun show(name: String, lock: ByteArray, compactLeading: ByteArray, compactTrailing: ByteArray, minimal: ByteArray,
                              leading: ByteArray, trailing: ByteArray, center: ByteArray, bottom: ByteArray, pushed: Boolean): HomeEvent = throw none()
    override suspend fun startTokens() { throw none() }
    override suspend fun end(name: String, seconds: Double) {}
    private fun none() = Failure("unavailable", "Android has no Live Activities.")
}
