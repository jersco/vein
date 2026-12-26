package blood

import android.app.Activity
import android.content.Context
import android.content.BroadcastReceiver
import android.content.IntentFilter
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.WindowManager
import org.json.JSONObject
import java.io.FileNotFoundException
import java.util.concurrent.Executors
import kotlin.coroutines.AbstractCoroutineContextElement
import kotlin.coroutines.Continuation
import kotlin.coroutines.ContinuationInterceptor
import kotlin.coroutines.resume
import kotlin.coroutines.startCoroutine
import kotlin.coroutines.suspendCoroutine

/** Before Android 14 the translator that runs a phone's code on an x86 processor cannot run ML Kit: the app would die. */
val oldTranslator get() = android.os.Build.VERSION.SDK_INT < 34 && android.os.Build.SUPPORTED_ABIS.firstOrNull()?.startsWith("x86") == true

/**
 * A plugin's native code. Extend it, name it after its package (`torch` -> `TorchPlugin`) and implement the
 * `TorchCalls` that `vein` writes from the plugin's `enum Call`: one function for each call. Everything runs on the
 * main thread, apart from what is inside `work` and `aside`.
 *
 *     class TorchPlugin : Plugin(), TorchCalls {
 *         override suspend fun set(on: Boolean, level: Double): TorchEvent {
 *             camera.setTorchMode(id, on)
 *             return TorchEvent.Changed(on)
 *         }
 *     }
 */
abstract class Plugin {
    internal lateinit var native: Native
    lateinit var name: String internal set
    /** The screen. There is none while something wakes the app: use `context` where that is enough. */
    val activity: Activity get() = native.view.activity
    val context: Context get() = native.context
    val files get() = native.files
    /** app.json, with what this plugin's plugin.json lists in "config". */
    val config: JSONObject get() = native.config
    /** Pixels to the point. */
    val scale get() = native.view.scale
    /** What another package of the app gives under this name, as its plugin.json says in "provides": a new one, or null
     * where none does. */
    fun provided(what: String): Any? = Made.provided(what)

    open fun setup() {}
    /** Called once when the app this plugin belongs to goes: in Vein Go, when a project is closed. Let go here of what is
     * held without a running call. An app's own screen coming and going is not that. */
    open fun end() {}
    /** Makes the Android view `plugin.kind` that `native.view` asks for. */
    open fun view(kind: String): NativeView? = null
    private val viewMakers = HashMap<String, () -> Pair<NativeView, (Reads) -> Unit>>()
    /** The same for a view a plugin declares, which `vein` connects: the view, and what reads its arguments. */
    fun views(kind: String, make: () -> Pair<NativeView, (Reads) -> Unit>) { viewMakers[kind] = make }
    internal fun make(kind: String): Pair<NativeView, (Reads) -> Unit>? = viewMakers[kind]?.invoke() ?: view(kind)?.let { view -> view to { r: Reads -> view.update(r) } }
    /** Makes the moving picture that `View.picture` shows for `live:plugin`. */
    open fun live(): LivePicture? = null
    /** A still picture for the source `plugin:plugin:key`, at least this many pixels, as the bytes of a JPEG or a PNG.
     * Null shows nothing. Runs away from the main thread. */
    open fun picture(key: String, width: Int, height: Int): ByteArray? = null
    /** The app came to the front, or left it. */
    open fun active(on: Boolean) {}
    /** Android started the app again for something the plugin made, such as a notification. */
    open fun intent(intent: Intent) {}

    internal var declared: (suspend (Call) -> Unit)? = null
    /** Answers every call the plugin declares. `vein` writes it. */
    fun calls(answer: suspend (Call) -> Unit) { declared = answer }
    /** Tells the app about something it did not ask for. */
    fun emit(event: PluginEvent) = event.eventFailure.let { native.deliver(0, event.eventPlugin, event.eventName, it, event.eventNewest) { event.write(this) } }
    fun emit(event: String, fill: Writes.() -> Unit = {}) = native.deliver(0, name, event, null, fill)
    /** The same for what may come while the app is not on screen. `event` gets the job's number. */
    fun wake(within: Long = 25_000, done: (Boolean) -> Unit = {}, event: (Int) -> PluginEvent) = native.wake(within, done, event)
    /** Runs something slow beside the app, for a call that goes on. What it throws is the answer. */
    fun work(answers: Answers<*>, body: () -> Unit) { native.workers.execute { try { body() } catch (e: Throwable) { answers.fail(e) } } }
    /** Runs something beside the app and does not wait, as closing a connection has to. */
    fun beside(body: () -> Unit) { native.workers.execute(body) }
    /** Runs something slow beside the app and waits for it. */
    suspend fun <T> aside(body: () -> T): T = suspendCoroutine { c -> native.workers.execute { c.resumeWith(runCatching(body)) } }
    /** Asks for the permissions that are missing, and waits. True when the app has them all. */
    suspend fun allow(vararg names: String): Boolean = suspendCoroutine { c -> ask(*names) { c.resume(it) } }
    /** Asks for permissions that are missing, then says whether the app has them all. */
    fun ask(vararg names: String, then: (Boolean) -> Unit) = native.ask(arrayOf(*names), then)
    fun has(permission: String) = context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
    /** Whether Android would still show its question for one of these that the app does not have. When it would not,
     * only the settings can change it: the difference between `CanAsk` and `SettingsOnly` of `native.Access`. */
    fun canAsk(vararg names: String): Boolean = native.canAsk(names)
    /** Opens another app's screen. Null in `then` means the person left it. */
    fun visit(intent: Intent, then: (Intent?) -> Unit) = native.visit(intent, then)
    /** The same, waiting until the person is back. */
    suspend fun visit(intent: Intent): Intent? = suspendCoroutine { c -> visit(intent) { c.resume(it) } }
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

/** One thing a plugin can tell the app. `vein` writes the types from the plugin's `enum Event`. */
interface PluginEvent {
    // Named so that no field of an event can clash with them.
    val eventPlugin: String
    val eventName: String
    val eventFailure: Failure?
    /** Only the newest counts: one still waiting for the app is replaced by the next of the same call. */
    val eventNewest: Boolean get() = false
    fun write(w: Writes)
}

/** The app's plugins, as `vein` lists them. */
interface PluginList {
    /** Those that have `"early"` in their plugin.json: made when the app starts, not at the first call. */
    val early: List<String>
    /** Those of `early` that the app's share screen starts too. */
    val earlyInShare: List<String> get() = emptyList()
    fun make(name: String): Plugin?
    fun bind(p: Plugin)
    fun provided(what: String): Any? = null
    /** What `here` answers for a plugin with no Kotlin: this device has none. */
    fun absent(name: String): PluginEvent? = null
}

/** The answers of a call that goes on, until `native.stop` or `end`. */
class Answers<E : PluginEvent>(private val call: Call) {
    init { call.stays() }
    /** The number the app knows this call by: what `native.send` returned. */
    val id: Long get() = call.id
    /** `send`, `fail` and `end` may be called from any thread. */
    fun send(event: E) = call.reply(event)
    /** An answer the plugin's `enum Event` does not have, for the plugin's own `heard` to make one of. */
    fun send(event: String, fill: Writes.() -> Unit) = call.reply(event, fill)
    fun fail(e: Throwable) = call.fail(e)
    /** Runs once, when the app calls `native.stop` or closes. At once, when it has already. Call it on the main thread. */
    fun onStop(run: () -> Unit) = call.whenStopped(run)
    /** Runs once when the call is over, however it ends: by `end`, stopped by the app, or never begun. For giving up
     * what was taken for it. Call it on the main thread. */
    fun whenOver(run: () -> Unit) = call.whenOver(run)
    /** Holds a need for sound for as long as this call lasts (`BloodAudio`). Call it on the main thread. */
    fun hold(need: AudioNeed, hears: (AudioWord) -> Unit = {}): AudioHold = call.hold(need, hears)
    /** No more answers will come. */
    fun end() = call.end()
}

/** Runs a plugin's function on the main thread: at once while it does not wait, and back there after it has. */
private object OnMain : AbstractCoroutineContextElement(ContinuationInterceptor), ContinuationInterceptor {
    private val main = Handler(Looper.getMainLooper())
    override fun <T> interceptContinuation(continuation: Continuation<T>): Continuation<T> = object : Continuation<T> {
        override val context = continuation.context
        override fun resumeWith(result: Result<T>) {
            if (Looper.myLooper() == Looper.getMainLooper()) continuation.resumeWith(result) else main.post { continuation.resumeWith(result) }
        }
    }
}

/** One call from Blood. */
class Call internal constructor(private val native: Native, val id: Long, private val plugin: String, val function: String, args: ByteArray) {
    val args = Reads(args)
    /** Runs when the app calls `native.stop`, or closes. Setting it keeps the call open for more replies. Set it on the main thread. */
    var onStop: (() -> Unit)? = null
        set(f) { field = f; if (f != null) native.running[id] = this else native.running -= id }
    private var stopped = false
    private var cleanup: (() -> Unit)? = null
    /** Ended by itself, after the answers already sent. What would have stopped it is let go, with all that holds. */
    internal fun end() { if (Looper.myLooper() == Looper.getMainLooper()) over() else Handler(Looper.getMainLooper()).post { over() } }
    private fun over() { cleanup = null; onStop = null; done() }
    private var isOver = false
    private val last = ArrayList<() -> Unit>()
    internal fun whenOver(run: () -> Unit) { if (isOver) run() else last.add(run) }
    internal fun hold(need: AudioNeed, hears: (AudioWord) -> Unit): AudioHold {
        val held = BloodAudio.hold(native.context, need, hears)
        whenOver { held.release() }
        return held
    }
    private fun done() {
        isOver = true
        val all = last.toList()
        last.clear()
        for (run in all) run()
    }
    /** A call that goes on is open from the start, so that a stop which comes before the plugin has begun is not lost. */
    internal fun stays() { onStop = { stopped = true; cleanup?.invoke(); cleanup = null; done() } }
    internal fun whenStopped(run: () -> Unit) { if (stopped) run() else cleanup = run }
    /** Runs code that may wait. What it throws is the answer. */
    // A call that stays open is over when it could not be begun.
    fun run(body: suspend () -> Unit) = body.startCoroutine(Continuation(OnMain) {
        it.exceptionOrNull()?.let { e -> onStop?.also { onStop = null }?.invoke(); fail(e) }
    })
    fun reply(event: PluginEvent) {
        val failure = event.eventFailure
        if (failure != null) fail(failure) else native.deliver(id, plugin, event.eventName, null, event.eventNewest) { event.write(this) }
    }
    fun reply(event: String, fill: Writes.() -> Unit = {}) = native.deliver(id, plugin, event, null, fill)
    fun fail(code: String, words: String) = native.deliver(id, plugin, "failed", Failure(code, words)) {}
    fun fail(e: Throwable) = when {
        e is Failure -> native.deliver(id, plugin, "failed", e) {}
        e is SecurityException -> fail("denied", e.message ?: "The app may not do that.")
        // Before the next one: a new file that finds no room is said to be a file that is not found.
        full(e) -> { Log.w("Blood", e); fail("failed", NO_ROOM) }
        e is FileNotFoundException -> fail("missing", e.message ?: "There is no such file.")
        else -> {
            val words = lost(e)
            Log.w("Blood", e)
            fail(if (words != null) "unavailable" else "failed", words ?: e.message ?: e.toString())
        }
    }
}

/** Finds plugins, runs calls and brings the answers back. It lives as long as the app does, with a screen or without. */
class Native internal constructor(internal val context: Context) {
    /** The screen the app is on, if it is on one. */
    internal var screen: BloodView? = null
    internal val view: BloodView get() = screen ?: throw Failure("unavailable", "The app is not on screen.")
    internal val later = Handler(Looper.getMainLooper())
    internal val config by lazy { JSONObject(context.assets.open("app.json").use { String(it.readBytes()) }) }
    internal val workers = Executors.newCachedThreadPool()
    private val main = later
    internal val running = HashMap<Long, Call>()
    private val plugins = HashMap<String, Plugin>()
    private val missing = HashSet<String>()
    private class Answered(val id: Long, val packet: ByteArray, val job: Int, val newest: String? = null)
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
    private var front = false
    /** Takes `vein do`'s answers, which only the app of a `vein dev` build gives: see `Dev`. */
    internal var drive: ((Long, String, ByteArray) -> Unit)? = null
    /** The one wake the app asked for: a new one takes its place. */
    private val woke = Runnable { if (!closed) deliver(0, "@clock", "woke", null) {} }
    /** A clock set by hand or a new time zone: what counts on screen is written again. */
    private val clockSet = object : BroadcastReceiver() { override fun onReceive(c: Context, i: Intent) { woke.run() } }
    init {
        context.applicationContext.registerReceiver(clockSet, IntentFilter(Intent.ACTION_TIME_CHANGED).apply { addAction(Intent.ACTION_TIMEZONE_CHANGED) })
    }

    /** By name. `Made` is the list that `vein` writes of the app's plugins. */
    fun plugin(name: String): Plugin? {
        plugins[name]?.let { return it }
        if (name in missing) return null
        // Every app has `text`.
        val made = Made.make(name) ?: if (name == "text") TextPlugin() else { missing += name; return null }
        made.native = this
        made.name = name
        plugins[name] = made
        made.setup()
        Made.bind(made)
        // One made while the app is on screen has not heard that it is.
        if (front) made.active(true)
        return made
    }

    /** A screen has the app. `fresh` is false when it takes over the one that was running unseen. */
    internal fun start(fresh: Boolean = true) {
        closed = false
        if (fresh) {
            for (call in running.values.toList()) call.onStop?.invoke()
            running.clear()
            waiting.clear()
            questions.drop()
        }
        pictures.stop()
        views.place(Reads(ByteArray(0)))
        for (name in if (view.activity is BloodShareActivity) Made.earlyInShare else Made.early) plugin(name)
        deliver(0, "@app", "started", null) {}
        opened?.let { opened = null; open(it) }
        view.activity.intent?.let(::intent)
    }
    /** Vein Go closes a project: what runs is stopped, then each plugin lets go. Nothing else calls this. */
    internal fun end() {
        close()
        for (plugin in plugins.values) runCatching { plugin.end() }
        plugins.clear()
    }
    internal fun close() {
        closed = true
        main.removeCallbacks(woke)
        context.applicationContext.unregisterReceiver(clockSet)
        for (call in running.values.toList()) call.onStop?.invoke()
        running.clear()
        for (n in jobs.keys.toList()) finish(n, false)
        questions.drop()
        front = false
        pictures.stop()
        workers.shutdown()
    }
    internal fun open(link: String) = deliver(0, "@app", "opened", null) { text(link) }
    internal fun active(on: Boolean) {
        front = on
        if (on) allowedSince()
        // The wake asked for counts only the time the phone was awake, so it is late by what it slept.
        if (on) woke.run()
        for (m in plugins.values.toList()) m.active(on)
    }
    internal fun intent(intent: Intent) { for (m in plugins.values.toList()) m.intent(intent) }

    /** Blood asks for something. It is still in the middle of a frame, so the call runs right after. */
    internal fun asked(id: Long, name: String, args: ByteArray) { main.post { if (!closed) run(id, name, args) } }
    private fun run(id: Long, name: String, args: ByteArray) {
        if (name == "@drive.field") { if (screen != null) views.drive(Reads(args)); return }
        if (name.startsWith("@drive")) { drive?.invoke(id, name, args); return }
        if (name == "picture.load") { if (screen != null) pictures.load(Reads(args)); return }
        if (name == "view.place") { if (screen != null) views.place(Reads(args)); return }
        if (name == "@clock.wake") { main.removeCallbacks(woke); main.postDelayed(woke, (Reads(args).num() * 1000).toLong()); return }
        val call = Call(this, id, name.substringBefore('.'), name.substringAfter('.'), args)
        if (name == "native.stop") { running.remove(call.args.long())?.onStop?.invoke(); return }
        if (name == "native.done") { val job = call.args.int(); finish(job, call.args.flag()); return }
        if (name == "native.refuse") {
            val who = call.args.text(); val words = call.args.text()
            // A mistake in the app, said to whoever builds it.
            if (call.args.flag()) android.util.Log.w("Blood", words)
            deliver(id, who, "failed", Failure("failed", words)) {}; return
        }
        try {
            val named = name.substringBefore('.')
            val plugin = plugin(named)
            if (plugin == null) {
                Made.absent(named)?.takeIf { call.function == "here" }?.let { return call.reply(it) }
                throw Failure("missing", "This app has no plugin \"$named\" for Android. It needs a \"kotlin\" file in its plugin.json.")
            }
            val declared = plugin.declared ?: throw Failure("missing", "$name does not exist on Android.")
            call.run { declared(call) }
        } catch (e: Exception) { call.fail(e) }
    }

    internal fun deliver(id: Long, plugin: String, event: String, failure: Failure?, fill: Writes.() -> Unit) = deliver(id, plugin, event, failure, 0, false, fill)
    internal fun deliver(id: Long, plugin: String, event: String, failure: Failure?, newest: Boolean, fill: Writes.() -> Unit) = deliver(id, plugin, event, failure, 0, newest, fill)
    private fun deliver(id: Long, plugin: String, event: String, failure: Failure?, job: Int, newest: Boolean, fill: Writes.() -> Unit) {
        val w = Writes().text(plugin).text(event).flag(failure == null)
        if (failure != null) failure.write(w) else w.fill()
        val only = if (newest && job == 0) "$plugin.$event" else null
        val add = Runnable {
            // While answers are being given, the list is being read: nothing in it is changed.
            val old = if (only == null || flushing) -1 else waiting.indexOfLast { it.id == id && it.newest == only }
            if (old >= 0) waiting[old] = Answered(id, w.bytes, job, only) else waiting.addLast(Answered(id, w.bytes, job, only))
            flush()
        }
        if (Looper.myLooper() == Looper.getMainLooper()) add.run() else main.post(add)
    }
    internal fun wake(plugin: String, event: String, within: Long, done: (Boolean) -> Unit, fill: Writes.(Int) -> Unit) {
        main.post {
            val n = ++job
            jobs[n] = done
            if (screen == null && !Headless.open(context)) { finish(n, false); return@post }
            main.postDelayed({ finish(n, false) }, within)
            deliver(0, plugin, event, null, n, false) { fill(n) }
        }
    }
    internal fun wake(within: Long, done: (Boolean) -> Unit, make: (Int) -> PluginEvent) {
        main.post {
            val n = ++job
            jobs[n] = done
            if (screen == null && !Headless.open(context)) { finish(n, false); return@post }
            main.postDelayed({ finish(n, false) }, within)
            val event = make(n)
            deliver(0, event.eventPlugin, event.eventName, event.eventFailure, n, false) { event.write(this) }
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

    private class Question(val names: Array<String>, val code: Int, val then: (Boolean) -> Unit)
    private val questions = Questions<Question> { q ->
        val left = q.names.filter { !granted(it) }
        // The question before this one may have answered it.
        if (left.isEmpty()) later.post { permitted(q.code, false) } else view.activity.requestPermissions(left.toTypedArray(), q.code)
    }
    private val visits = HashMap<Int, (Intent?) -> Unit>()
    private var number = 1
    internal fun ask(names: Array<String>, then: (Boolean) -> Unit) {
        if (names.all { granted(it) }) return then(true)
        // Fails here, and not later, where there is no screen to ask from.
        view
        questions.ask(Question(names, number++, then))
    }
    internal fun permitted(code: Int, answered: Boolean) {
        if (questions.open?.code != code) return
        questions.answered { q ->
            // An answer with nothing in it is a request that another one was in the way of.
            if (answered) note(q.names)
            q.then(q.names.all { granted(it) })
        }
    }
    private fun granted(name: String) = context.checkSelfPermission(name) == PackageManager.PERMISSION_GRANTED
    private val written by lazy { context.getSharedPreferences("blood.refused", Context.MODE_PRIVATE) }
    private fun note(names: Array<String>) {
        val edit = written.edit()
        for (name in names) edit.putInt(name, refusals(written.getInt(name, 0), granted(name), view.activity.shouldShowRequestPermissionRationale(name)))
        edit.apply()
    }
    /** What was allowed in the settings forgets its refusals: taken away again there, Android asks as if for the first time. */
    private fun allowedSince() {
        val since = written.all.keys.filter { granted(it) }
        if (since.isNotEmpty()) written.edit().apply { since.forEach(::remove) }.apply()
    }
    internal fun canAsk(names: Array<out String>) = names.any { !granted(it) && written.getInt(it, 0) < NO_MORE }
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
