package blood

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.WindowManager
import java.io.FileNotFoundException
import java.util.concurrent.Executors

/**
 * A native module. Extend it, name it after its package (`health` -> `HealthModule`) and list what it does in `setup`.
 * Everything runs on the main thread, apart from what is inside `work`.
 *
 *     class ClipboardModule : Module() {
 *         override fun setup() { on("copy") { call -> copy(call.args.text()) } }
 *     }
 */
abstract class Module {
    internal lateinit var native: Native
    lateinit var name: String internal set
    internal val functions = HashMap<String, (Call) -> Unit>()
    val activity: Activity get() = native.view.activity
    val files get() = native.files
    /** Pixels to the point. */
    val scale get() = native.view.scale

    open fun setup() {}
    /** Makes the Android view `module.kind` that `native.view` asks for. */
    open fun view(kind: String): NativeView? = null
    /** Makes the moving picture that `View.picture` shows for `live:module`. */
    open fun live(): LivePicture? = null
    /** The app came to the front, or left it. */
    open fun active(on: Boolean) {}
    /** Android started the app again for something the module made, such as a notification. */
    open fun intent(intent: Intent) {}

    /** Answers `module.name`. Answer with `call.reply` or `call.fail`, from any thread, or throw. */
    fun on(name: String, body: (Call) -> Unit) { functions[name] = body }
    /** Runs something slow beside the app. What it throws is the answer. */
    fun work(call: Call, body: () -> Unit) { native.workers.execute { try { body() } catch (e: Throwable) { call.fail(e) } } }
    /** Tells the app about something it did not ask for. */
    fun emit(event: String, fill: Writes.() -> Unit = {}) = native.deliver(0, name, event, null, fill)
    /** Asks for permissions that are missing, then says whether the app has them all. */
    fun ask(vararg names: String, then: (Boolean) -> Unit) = native.ask(arrayOf(*names), then)
    fun has(permission: String) = activity.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
    /** Opens another app's screen. Null in `then` means the person left it. */
    fun visit(intent: Intent, then: (Intent?) -> Unit) = native.visit(intent, then)
}

/** Why something could not be done. The codes are the ones `native.Error` promises: denied, missing, cancelled, unavailable, failed. */
class Failure(val code: String, words: String) : Exception(words)

/** One call from Blood. */
class Call internal constructor(private val native: Native, val id: Long, private val module: String, args: ByteArray) {
    val args = Reads(args)
    /** Runs when the app calls `native.stop`, or closes. Setting it keeps the call open for more replies. Set it on the main thread. */
    var onStop: (() -> Unit)? = null
        set(f) { field = f; if (f != null) native.running[id] = this else native.running -= id }
    fun reply(event: String, fill: Writes.() -> Unit = {}) = native.deliver(id, module, event, null, fill)
    fun fail(code: String, words: String) = native.deliver(id, module, "failed", Failure(code, words)) {}
    fun fail(e: Throwable) = when (e) {
        is Failure -> native.deliver(id, module, "failed", e) {}
        is SecurityException -> fail("denied", e.message ?: "The app may not do that.")
        is FileNotFoundException -> fail("missing", e.message ?: "There is no such file.")
        is java.net.UnknownHostException, is java.net.ConnectException, is java.net.SocketTimeoutException, is java.net.NoRouteToHostException -> fail("unavailable", e.message ?: "There is no connection.")
        else -> { Log.w("Blood", e); fail("failed", e.message ?: e.toString()) }
    }
}

/** Finds modules, runs calls and brings the answers back. */
class Native internal constructor(internal val view: BloodView) {
    internal val workers = Executors.newCachedThreadPool()
    private val main = Handler(Looper.getMainLooper())
    internal val running = HashMap<Long, Call>()
    private val modules = HashMap<String, Module>()
    private val missing = HashSet<String>()
    /** Answers that wait for the app to be on screen again. */
    private val waiting = ArrayDeque<Pair<Long, ByteArray>>()
    val files = Files(view.activity)
    internal val views = Views(this)
    internal val pictures = Pictures(this)
    internal var opened: String? = null
    private var closed = false

    /** By name: vein puts the classes of the app's modules in it. */
    fun module(name: String): Module? {
        modules[name]?.let { return it }
        if (name in missing) return null
        val kind = try { Class.forName("blood.${name.replaceFirstChar { it.uppercase() }}Module") } catch (_: ClassNotFoundException) { missing += name; return null }
        val made = kind.getDeclaredConstructor().newInstance() as Module
        made.native = this
        made.name = name
        modules[name] = made
        made.setup()
        return made
    }

    internal fun start() {
        for (call in running.values.toList()) call.onStop?.invoke()
        running.clear()
        waiting.clear()
        pictures.stop()
        views.place(Reads(ByteArray(0)))
        for (name in arrayOf("phone", "notify", "home")) module(name)
        deliver(0, "phone", "started", null) {}
        opened?.let { opened = null; open(it) }
        view.activity.intent?.let(::intent)
    }
    internal fun close() {
        closed = true
        for (call in running.values.toList()) call.onStop?.invoke()
        running.clear()
        pictures.stop()
        workers.shutdown()
    }
    internal fun open(link: String) = deliver(0, "phone", "opened", null) { text(link) }
    internal fun active(on: Boolean) { for (m in modules.values.toList()) m.active(on) }
    internal fun intent(intent: Intent) { for (m in modules.values.toList()) m.intent(intent) }

    /** Blood asks for something. It is still in the middle of a frame, so the call runs right after. */
    internal fun asked(id: Long, name: String, args: ByteArray) { main.post { if (!closed) run(id, name, args) } }
    private fun run(id: Long, name: String, args: ByteArray) {
        if (name == "picture.load") return pictures.load(Reads(args))
        if (name == "view.place") return views.place(Reads(args))
        val call = Call(this, id, name.substringBefore('.'), args)
        if (name == "native.stop") { running.remove(call.args.long())?.onStop?.invoke(); return }
        try {
            val module = module(name.substringBefore('.')) ?: throw Failure("missing", "This app has no module \"${name.substringBefore('.')}\" for Android. It needs a \"kotlin\" file in its module.json.")
            val f = module.functions[name.substringAfter('.')] ?: throw Failure("missing", "$name does not exist on Android.")
            f(call)
        } catch (e: Exception) { call.fail(e) }
    }

    internal fun deliver(id: Long, module: String, event: String, failure: Failure?, fill: Writes.() -> Unit) {
        val w = Writes().text(module).text(event).flag(failure == null)
        if (failure != null) w.text(failure.code).text(failure.message ?: "") else w.fill()
        val add = Runnable { waiting.addLast(id to w.bytes); flush() }
        if (Looper.myLooper() == Looper.getMainLooper()) add.run() else main.post(add)
    }
    private var flushing = false
    internal fun flush() {
        // An answer given inside a call waits for its turn, so events arrive in order.
        if (flushing) return
        flushing = true
        while (true) {
            val next = waiting.firstOrNull() ?: break
            if (!view.send(Answer, Later, next.first.toInt(), (next.first shr 32).toInt(), next.second)) break
            waiting.removeFirst()
        }
        flushing = false
    }

    private val asking = HashMap<Int, Pair<Array<String>, (Boolean) -> Unit>>()
    private val visits = HashMap<Int, (Intent?) -> Unit>()
    private var number = 1
    internal fun ask(names: Array<String>, then: (Boolean) -> Unit) {
        val left = names.filter { view.activity.checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED }
        if (left.isEmpty()) return then(true)
        val n = number++
        asking[n] = names to then
        view.activity.requestPermissions(left.toTypedArray(), n)
    }
    internal fun permitted(code: Int) { val (names, then) = asking.remove(code) ?: return; then(names.all { view.activity.checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }) }
    internal fun visit(intent: Intent, then: (Intent?) -> Unit) {
        val n = number++
        visits[n] = then
        @Suppress("DEPRECATION")
        try { view.activity.startActivityForResult(intent, n) } catch (e: android.content.ActivityNotFoundException) { visits -= n; throw Failure("unavailable", "No app on this device can do that.") }
    }
    internal fun returned(code: Int, result: Int, data: Intent?) { visits.remove(code)?.invoke(if (result == Activity.RESULT_OK) data ?: Intent() else null) }

    fun awake(on: Boolean) { val f = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON; if (on) view.activity.window.addFlags(f) else view.activity.window.clearFlags(f) }
}
