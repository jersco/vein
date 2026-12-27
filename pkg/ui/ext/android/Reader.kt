package blood

import android.annotation.SuppressLint
import android.app.Activity
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.RectF
import android.os.Build
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityManager
import android.view.accessibility.AccessibilityNodeInfo
import android.view.accessibility.AccessibilityNodeProvider
import android.widget.FrameLayout

/** What TalkBack finds on the screen: Blood's own list of what is there, as Android's nodes. */
@SuppressLint("ViewConstructor")
internal class Reader(private val host: BloodView) : View(host.activity) {
    private val manager = host.activity.getSystemService(AccessibilityManager::class.java)
    // Android's numbers are too small for Blood's.
    private val ids = HashMap<Long, Int>()
    private val byId = HashMap<Int, Long>()
    // A scroll that moved nothing, by area and way: offered again only once something there has moved.
    private val spent = HashMap<Pair<Int, Int>, Int>()
    // The ids under which TalkBack offers a node's actions, from res/values/offers.xml.
    @SuppressLint("DiscouragedApi")
    private val offers = (0..15).map { resources.getIdentifier("blood_offer_$it", "id", context.packageName) }
    private var focused = -1
        set(value) { field = value; mark() }
    private var hovered = -1
    // Android draws the box around what TalkBack is on into the window, and Blood draws above the window. So it is drawn
    // again in a window above that, the way the person set it to look.
    private val box = Box(host.activity)
    private var boxed = false
    fun mark() {
        val n = if (manager.isTouchExplorationEnabled && isAttachedToWindow) node(focused) else null
        if (n == null) { if (boxed) { host.hideOver(box); boxed = false }; return }
        if (!boxed) { host.showOver(box, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT)); boxed = true }
        val where = IntArray(2)
        getLocationOnScreen(where)
        val s = host.scale
        box.at.set(where[0] + n.x * s, where[1] + n.y * s, where[0] + (n.x + n.w) * s, where[1] + (n.y + n.h) * s)
        box.invalidate()
    }
    override fun onDetachedFromWindow() { if (boxed) { host.hideOver(box); boxed = false }; super.onDetachedFromWindow() }

    private class Box(activity: Activity) : View(activity) {
        val at = RectF()
        private val pen = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE }
        private val corner = 8 * resources.displayMetrics.density
        init {
            importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS
            val manager = activity.getSystemService(AccessibilityManager::class.java)
            pen.color = if (Build.VERSION.SDK_INT >= 31) manager.accessibilityFocusColor else 0xFF4CAF50.toInt()
            pen.strokeWidth = if (Build.VERSION.SDK_INT >= 31) manager.accessibilityFocusStrokeWidth.toFloat() else 4 * resources.displayMetrics.density
        }
        override fun onDraw(c: Canvas) {
            val where = IntArray(2)
            getLocationOnScreen(where)
            c.translate(-where[0].toFloat(), -where[1].toFloat())
            c.drawRoundRect(at, corner, corner, pen)
        }
    }

    init { importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_YES }

    private fun id(n: Node) = id(n.id)
    private fun id(key: Long) = ids.getOrPut(key) { val new = ids.size + 1; byId[new] = key; new }
    private fun node(id: Int) = byId[id]?.let { key -> host.nodes.find { it.id == key } }
    // The number of the last move of TalkBack's cursor the app asked for, see pkg/ui/ext/a11y_take.blood.
    private var turn = 0
    private var telling = false
    private val tell = Runnable {
        telling = false
        if (!manager.isEnabled) return@Runnable
        sendAccessibilityEvent(AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED)
        // A sheet or a menu came up or went.
        val to = host.nodes.find { it.turn != 0 }
        if (to != null && to.turn != turn) {
            turn = to.turn
            if (manager.isTouchExplorationEnabled) accessibilityNodeProvider.performAction(id(to), AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS, null)
        }
    }
    /** What is on its way tells this change too. Begun again with every change, it would never come while things move. */
    fun changed() { mark(); if (manager.isEnabled && !telling) { telling = true; host.later.postDelayed(tell, 80) } }

    private fun say(id: Int, kind: Int) {
        if (!manager.isEnabled) return
        @Suppress("DEPRECATION") val e = AccessibilityEvent.obtain(kind)
        e.packageName = context.packageName
        e.className = View::class.java.name
        e.setSource(this, id)
        parent.requestSendAccessibilityEvent(this, e)
    }

    override fun dispatchHoverEvent(e: MotionEvent): Boolean {
        if (!manager.isTouchExplorationEnabled) return false
        val p = At(e.x / host.scale, e.y / host.scale); val at = if (e.actionMasked == MotionEvent.ACTION_HOVER_EXIT) -1 else (host.nodes.lastOrNull { it.has(p) } ?: host.nodes.lastOrNull { it.near(p) })?.let(::id) ?: -1
        if (at != hovered) {
            val old = hovered
            hovered = at
            if (at >= 0) say(at, AccessibilityEvent.TYPE_VIEW_HOVER_ENTER)
            if (old >= 0) say(old, AccessibilityEvent.TYPE_VIEW_HOVER_EXIT)
        }
        return true
    }

    override fun getAccessibilityNodeProvider() = provider
    private val provider = object : AccessibilityNodeProvider() {
        @Suppress("DEPRECATION")
        override fun createAccessibilityNodeInfo(id: Int): AccessibilityNodeInfo? {
            if (id == HOST_VIEW_ID) {
                val all = AccessibilityNodeInfo.obtain(this@Reader)
                onInitializeAccessibilityNodeInfo(all)
                val areas = HashSet<Long>()
                for (n in host.nodes) if (n.within == 0L) all.addChild(this@Reader, id(n)) else if (areas.add(n.within)) all.addChild(this@Reader, id(n.within))
                return all
            }
            val n = node(id) ?: return area(id)
            val out = AccessibilityNodeInfo.obtain(this@Reader, id)
            out.packageName = context.packageName
            if (n.within == 0L) out.setParent(this@Reader) else out.setParent(this@Reader, id(n.within))
            val adjusts = n.flags and 64 != 0
            out.className = if (adjusts) "android.widget.SeekBar" else when (n.role) { 7 -> "android.widget.Button"; 8 -> "android.widget.EditText"; 9 -> "android.widget.Switch"; 12 -> "android.widget.RadioButton"; 13 -> "android.widget.ImageView"; 14 -> "android.widget.CheckBox"; 3 -> "android.widget.ListView"; else -> "android.widget.TextView" }
            if (n.role == 8) { out.text = n.value.ifEmpty { n.label }; out.hintText = n.label; out.isEditable = true; out.isPassword = n.password } else {
                out.contentDescription = if (n.value.isEmpty()) n.label else "${n.label}, ${n.value}"
                out.text = n.label
            }
            out.isHeading = n.role == 5
            if (n.role == 9 || n.role == 12 || n.role == 14) { out.isCheckable = true; out.isChecked = n.flags and 1 != 0 }
            out.isSelected = n.flags and 16 != 0 && n.flags and 4 != 0
            out.isEnabled = n.flags and 8 == 0
            val s = host.scale; val across = n.reach(n.w); val down = n.reach(n.h); val where = IntArray(2)
            val r = Rect(((n.x - across) * s).toInt(), ((n.y - down) * s).toInt(), kotlin.math.ceil((n.x + n.w + across) * s).toInt(), kotlin.math.ceil((n.y + n.h + down) * s).toInt())
            out.setBoundsInParent(r)
            getLocationOnScreen(where)
            r.offset(where[0], where[1])
            out.setBoundsInScreen(r)
            out.isVisibleToUser = n.w > 0 && n.h > 0 && n.y < host.full && n.y + n.h > 0
            if (adjusts && out.isEnabled) { out.addAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_SCROLL_FORWARD); out.addAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_SCROLL_BACKWARD) }
            else if ((n.role in 7..9 || n.role == 12 || n.role == 14) && out.isEnabled) { out.isClickable = true; out.addAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_CLICK) }
            // TalkBack says "collapsed" or "expanded" from which of the two it is offered.
            if (n.opens != 0 && out.isEnabled) out.addAction(if (n.opens == 2) AccessibilityNodeInfo.AccessibilityAction.ACTION_COLLAPSE else AccessibilityNodeInfo.AccessibilityAction.ACTION_EXPAND)
            if (out.isEnabled) for ((i, a) in n.offers.take(offers.size).withIndex()) out.addAction(AccessibilityNodeInfo.AccessibilityAction(offers[i], a.label))
            out.isFocusable = true
            out.isAccessibilityFocused = focused == id
            out.addAction(if (focused == id) AccessibilityNodeInfo.AccessibilityAction.ACTION_CLEAR_ACCESSIBILITY_FOCUS else AccessibilityNodeInfo.AccessibilityAction.ACTION_ACCESSIBILITY_FOCUS)
            if (n.role == 3) { out.isScrollable = true; out.addAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_SCROLL_FORWARD); out.addAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_SCROLL_BACKWARD) }
            return out
        }
        // What scrolls, such as a page. TalkBack asks it for more when it gets to the last thing in it that is on screen.
        @Suppress("DEPRECATION")
        private fun area(id: Int): AccessibilityNodeInfo? {
            val (inside, r) = inside(id) ?: return null
            val out = AccessibilityNodeInfo.obtain(this@Reader, id)
            out.packageName = context.packageName
            out.setParent(this@Reader)
            out.className = "android.widget.ScrollView"
            for (n in inside) out.addChild(this@Reader, id(n))
            val where = IntArray(2)
            out.setBoundsInParent(r)
            getLocationOnScreen(where)
            r.offset(where[0], where[1])
            out.setBoundsInScreen(r)
            out.isVisibleToUser = true
            out.isEnabled = true
            val at = places(inside)
            val forward = spent[id to AccessibilityNodeInfo.ACTION_SCROLL_FORWARD] != at
            val backward = spent[id to AccessibilityNodeInfo.ACTION_SCROLL_BACKWARD] != at
            out.isScrollable = forward || backward
            if (forward) out.addAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_SCROLL_FORWARD)
            if (backward) out.addAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_SCROLL_BACKWARD)
            return out
        }
        private fun places(inside: List<Node>) = inside.fold(0) { all, n -> 31 * all + n.id.hashCode() + n.y.toInt() }
        private fun inside(id: Int): Pair<List<Node>, Rect>? {
            val key = byId[id] ?: return null
            val inside = host.nodes.filter { it.within == key }
            if (inside.isEmpty()) return null
            val s = host.scale
            return inside to Rect((inside.minOf { it.x } * s).toInt(), (inside.minOf { it.y } * s).toInt(), (inside.maxOf { it.x + it.w } * s).toInt(), (inside.maxOf { it.y + it.h } * s).toInt())
        }
        override fun performAction(id: Int, action: Int, arguments: Bundle?): Boolean {
            if (id == HOST_VIEW_ID) return performAccessibilityAction(action, arguments)
            val n = node(id) ?: run {
                val (there, r) = inside(id) ?: return false
                if (action != AccessibilityNodeInfo.ACTION_SCROLL_FORWARD && action != AccessibilityNodeInfo.ACTION_SCROLL_BACKWARD) return false
                val at = places(there)
                if (spent[id to action] == at) return false
                val by = r.height() / host.scale * 0.8f
                host.scrollAt(At(r.exactCenterX() / host.scale, r.exactCenterY() / host.scale), if (action == AccessibilityNodeInfo.ACTION_SCROLL_FORWARD) -by else by)
                host.later.postDelayed({
                    if (inside(id)?.let { places(it.first) } == at) { spent[id to action] = at; changed() } else say(id, AccessibilityEvent.TYPE_VIEW_SCROLLED)
                }, 250)
                return true
            }
            n.offers.getOrNull(offers.indexOf(action))?.let { host.act(it, 1); say(id, AccessibilityEvent.TYPE_VIEW_CLICKED); return true }
            when (action) {
                AccessibilityNodeInfo.ACTION_CLICK, AccessibilityNodeInfo.ACTION_EXPAND, AccessibilityNodeInfo.ACTION_COLLAPSE -> { host.act(n, if (n.role == 8) 2 else 1); say(id, AccessibilityEvent.TYPE_VIEW_CLICKED) }
                // 6 is `ui.A11Y_ACT_SEEN`: a further page comes into sight.
                AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS -> { focused = id; host.act(n, 6); say(id, AccessibilityEvent.TYPE_VIEW_ACCESSIBILITY_FOCUSED) }
                AccessibilityNodeInfo.ACTION_CLEAR_ACCESSIBILITY_FOCUS -> { if (focused == id) focused = -1; say(id, AccessibilityEvent.TYPE_VIEW_ACCESSIBILITY_FOCUS_CLEARED) }
                AccessibilityNodeInfo.ACTION_SCROLL_FORWARD, AccessibilityNodeInfo.ACTION_SCROLL_BACKWARD -> if (n.flags and 64 != 0) {
                    host.act(n, if (action == AccessibilityNodeInfo.ACTION_SCROLL_FORWARD) 5 else 4)
                    host.later.postDelayed({ say(id, AccessibilityEvent.TYPE_VIEW_SELECTED) }, 50)
                } else
                    host.scrollAt(At(n.x + n.w / 2, n.y + n.h / 2), if (action == AccessibilityNodeInfo.ACTION_SCROLL_FORWARD) -n.h * 0.8f else n.h * 0.8f)
                else -> return false
            }
            return true
        }
        override fun findFocus(kind: Int) = if (kind == AccessibilityNodeInfo.FOCUS_ACCESSIBILITY && focused >= 0) createAccessibilityNodeInfo(focused) else null
    }
}
