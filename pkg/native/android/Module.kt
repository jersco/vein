package blood

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.WindowManager
import org.json.JSONObject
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
    /** The screen. There is none while something wakes the app: use `context` where that is enough. */
    val activity: Activity get() = native.view.activity
    val context: Context get() = native.context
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
    fun has(permission: String) = context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
    /** Opens another app's screen. Null in `then` means the person left it. */
    fun visit(intent: Intent, then: (Intent?) -> Unit) = native.visit(intent, then)
    /** The same for a screen that another library hands over ready to start, as Google's do. */
    fun visit(screen: android.content.IntentSender, then: (Intent?) -> Unit) = native.visit(screen, then)
    /**
     * Tells the app about something that came while it may not be on screen. `fill` gets the job's number, which the
     * event carries so that the app can say `native.done`. `done` runs then, or after `within` milliseconds with false.
     */
    fun wake(event: String, within: Long = 25_000, done: (Boolean) -> Unit = {}, fill: Writes.(Int) -> Unit) = native.wake(name, event, within, done, fill)
    /** Answers go on reaching the app while it is not on screen, until `finish` with the number this gives. */
    fun hold(): Int = native.hold()
    fun finish(job: Int) = native.finish(job, true)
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

/** Finds modules, runs calls and brings the answers back. It lives as long as the app does, with a screen or without. */
class Native internal constructor(internal val context: Context) {
    /** The screen the app is on, if it is on one. */
    internal var screen: BloodView? = null
    internal val view: BloodView get() = screen ?: throw Failure("unavailable", "The app is not on screen.")
    internal val later = Handler(Looper.getMainLooper())
    internal val config by lazy { JSONObject(context.assets.open("app.json").use { String(it.readBytes()) }) }
    internal val workers = Executors.newCachedThreadPool()
    private val main = later
    internal val running = HashMap<Long, Call>()
    private val modules = HashMap<String, Module>()
    private val missing = HashSet<String>()
    private class Answered(val id: Long, val packet: ByteArray, val job: Int)
    /** Answers that wait for the app to be on screen again. */
    private val waiting = ArrayDeque<Answered>()
    /** What the app has not finished: what each one runs when it has. */
    private val jobs = HashMap<Int, (Boolean) -> Unit>()
    private var job = 0
    val files = Files(context)
    internal val views by lazy { Views(this) }
    internal val pictures by lazy { Pictures(this) }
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

    /** A screen has the app. `fresh` is false when it takes over the one that was running unseen. */
    internal fun start(fresh: Boolean = true) {
        closed = false
        if (fresh) {
            for (call in running.values.toList()) call.onStop?.invoke()
            running.clear()
            waiting.clear()
        }
        pictures.stop()
        views.place(Reads(ByteArray(0)))
        for (name in arrayOf("phone", "notify", "home", "push")) module(name)
        deliver(0, "phone", "started", null) {}
        opened?.let { opened = null; open(it) }
        view.activity.intent?.let(::intent)
    }
    internal fun close() {
        closed = true
        for (call in running.values.toList()) call.onStop?.invoke()
        running.clear()
        for (n in jobs.keys.toList()) finish(n, false)
        pictures.stop()
        workers.shutdown()
    }
    internal fun open(link: String) = deliver(0, "phone", "opened", null) { text(link) }
    internal fun active(on: Boolean) { for (m in modules.values.toList()) m.active(on) }
    internal fun intent(intent: Intent) { for (m in modules.values.toList()) m.intent(intent) }

    /** Blood asks for something. It is still in the middle of a frame, so the call runs right after. */
    internal fun asked(id: Long, name: String, args: ByteArray) { main.post { if (!closed) run(id, name, args) } }
    private fun run(id: Long, name: String, args: ByteArray) {
        if (name == "picture.load") { if (screen != null) pictures.load(Reads(args)); return }
        if (name == "view.place") { if (screen != null) views.place(Reads(args)); return }
        val call = Call(this, id, name.substringBefore('.'), args)
        if (name == "native.stop") { running.remove(call.args.long())?.onStop?.invoke(); return }
        if (name == "native.done") { val job = call.args.int(); finish(job, call.args.flag()); return }
        try {
            val module = module(name.substringBefore('.')) ?: throw Failure("missing", "This app has no module \"${name.substringBefore('.')}\" for Android. It needs a \"kotlin\" file in its module.json.")
            val f = module.functions[name.substringAfter('.')] ?: throw Failure("missing", "$name does not exist on Android.")
            f(call)
        } catch (e: Exception) { call.fail(e) }
    }

    internal fun deliver(id: Long, module: String, event: String, failure: Failure?, fill: Writes.() -> Unit) = deliver(id, module, event, failure, 0, fill)
    private fun deliver(id: Long, module: String, event: String, failure: Failure?, job: Int, fill: Writes.() -> Unit) {
        val w = Writes().text(module).text(event).flag(failure == null)
        if (failure != null) w.text(failure.code).text(failure.message ?: "") else w.fill()
        val add = Runnable { waiting.addLast(Answered(id, w.bytes, job)); flush() }
        if (Looper.myLooper() == Looper.getMainLooper()) add.run() else main.post(add)
    }
    internal fun wake(module: String, event: String, within: Long, done: (Boolean) -> Unit, fill: Writes.(Int) -> Unit) {
        main.post {
            val n = ++job
            jobs[n] = done
            if (screen == null && !Headless.open(context)) { finish(n, false); return@post }
            main.postDelayed({ finish(n, false) }, within)
            deliver(0, module, event, null, n) { fill(n) }
        }
    }
    internal fun hold(): Int { jobs[++job] = {}; return job }
    internal fun finish(job: Int, ok: Boolean) { jobs.remove(job)?.invoke(ok) }
    private var flushing = false
    internal fun flush() {
        // An answer given inside a call waits for its turn, so events arrive in order.
        if (flushing) return
        flushing = true
        while (true) {
            val next = waiting.firstOrNull() ?: break
            var finished = 0
            // An app on screen goes on running: nothing has to wait for it.
            if (screen?.send(Answer, Later, next.id.toInt(), (next.id shr 32).toInt(), next.packet) == true) finished = next.job
            else {
                // Not on screen. While the app has something to finish, it hears its answers all the same.
                if (jobs.isEmpty()) break
                val woke = screen?.wake(next.id, next.packet) ?: Headless.wake(context, next.id, next.packet)
                if (woke == 0) break
                if (woke == 1) finished = next.job
            }
            waiting.removeFirstOrNull()
            if (finished != 0) finish(finished, true)
        }
        flushing = false
    }

    private val asking = HashMap<Int, Pair<Array<String>, (Boolean) -> Unit>>()
    private val visits = HashMap<Int, (Intent?) -> Unit>()
    private var number = 1
    internal fun ask(names: Array<String>, then: (Boolean) -> Unit) {
        val left = names.filter { context.checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED }
        if (left.isEmpty()) return then(true)
        val n = number++
        asking[n] = names to then
        view.activity.requestPermissions(left.toTypedArray(), n)
    }
    internal fun permitted(code: Int) { val (names, then) = asking.remove(code) ?: return; then(names.all { context.checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }) }
    internal fun visit(intent: Intent, then: (Intent?) -> Unit) {
        val n = number++
        visits[n] = then
        @Suppress("DEPRECATION")
        try { view.activity.startActivityForResult(intent, n) } catch (e: android.content.ActivityNotFoundException) { visits -= n; throw Failure("unavailable", "No app on this device can do that.") }
    }
    internal fun visit(screen: android.content.IntentSender, then: (Intent?) -> Unit) {
        val n = number++
        visits[n] = then
        @Suppress("DEPRECATION")
        try { view.activity.startIntentSenderForResult(screen, n, null, 0, 0, 0) } catch (e: android.content.IntentSender.SendIntentException) { visits -= n; throw Failure("unavailable", "That screen could not be opened.") }
    }
    internal fun returned(code: Int, result: Int, data: Intent?) { visits.remove(code)?.invoke(if (result == Activity.RESULT_OK) data ?: Intent() else null) }

    fun awake(on: Boolean) { val f = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON; if (on) view.activity.window.addFlags(f) else view.activity.window.clearFlags(f) }
}
