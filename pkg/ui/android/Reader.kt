package blood

import android.annotation.SuppressLint
import android.graphics.Rect
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityManager
import android.view.accessibility.AccessibilityNodeInfo
import android.view.accessibility.AccessibilityNodeProvider

/** What TalkBack finds on the screen: Blood's own list of what is there, as Android's nodes. */
@SuppressLint("ViewConstructor")
internal class Reader(private val host: BloodView) : View(host.activity) {
    private val manager = host.activity.getSystemService(AccessibilityManager::class.java)
    // Android's numbers are too small for Blood's.
    private val ids = HashMap<Long, Int>()
    private val byId = HashMap<Int, Long>()
    private var focused = -1
    private var hovered = -1

    init { importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_YES }

    private fun id(n: Node) = ids.getOrPut(n.id) { val new = ids.size + 1; byId[new] = n.id; new }
    private fun node(id: Int) = byId[id]?.let { key -> host.nodes.find { it.id == key } }
    private val tell = Runnable { if (manager.isEnabled) sendAccessibilityEvent(AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED) }
    fun changed() { if (manager.isEnabled) { host.later.removeCallbacks(tell); host.later.postDelayed(tell, 80) } }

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
        val p = At(e.x / host.scale, e.y / host.scale); val at = if (e.actionMasked == MotionEvent.ACTION_HOVER_EXIT) -1 else host.nodes.lastOrNull { it.has(p) }?.let(::id) ?: -1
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
                for (n in host.nodes) all.addChild(this@Reader, id(n))
                return all
            }
            val n = node(id) ?: return null
            val out = AccessibilityNodeInfo.obtain(this@Reader, id)
            out.packageName = context.packageName
            out.setParent(this@Reader)
            val adjusts = n.flags and 64 != 0
            out.className = if (adjusts) "android.widget.SeekBar" else when (n.role) { 7 -> "android.widget.Button"; 8 -> "android.widget.EditText"; 9 -> "android.widget.Switch"; 3 -> "android.widget.ListView"; else -> "android.widget.TextView" }
            if (n.role == 8) { out.text = n.value.ifEmpty { n.label }; out.hintText = n.label; out.isEditable = true } else {
                out.contentDescription = if (n.value.isEmpty()) n.label else "${n.label}, ${n.value}"
                out.text = n.label
            }
            out.isHeading = n.role == 5
            if (n.role == 9) { out.isCheckable = true; out.isChecked = n.flags and 1 != 0 }
            out.isSelected = n.flags and 16 != 0 && n.flags and 4 != 0
            out.isEnabled = n.flags and 8 == 0
            val s = host.scale; val r = Rect((n.x * s).toInt(), (n.y * s).toInt(), ((n.x + n.w) * s).toInt(), ((n.y + n.h) * s).toInt()); val where = IntArray(2)
            out.setBoundsInParent(r)
            getLocationOnScreen(where)
            r.offset(where[0], where[1])
            out.setBoundsInScreen(r)
            out.isVisibleToUser = n.w > 0 && n.h > 0 && n.y < host.full && n.y + n.h > 0
            if (adjusts && out.isEnabled) { out.addAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_SCROLL_FORWARD); out.addAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_SCROLL_BACKWARD) }
            else if (n.role in 7..9 && out.isEnabled) { out.isClickable = true; out.addAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_CLICK) }
            out.isFocusable = true
            out.isAccessibilityFocused = focused == id
            out.addAction(if (focused == id) AccessibilityNodeInfo.AccessibilityAction.ACTION_CLEAR_ACCESSIBILITY_FOCUS else AccessibilityNodeInfo.AccessibilityAction.ACTION_ACCESSIBILITY_FOCUS)
            if (n.role == 3) { out.isScrollable = true; out.addAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_SCROLL_FORWARD); out.addAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_SCROLL_BACKWARD) }
            return out
        }
        override fun performAction(id: Int, action: Int, arguments: Bundle?): Boolean {
            if (id == HOST_VIEW_ID) return performAccessibilityAction(action, arguments)
            val n = node(id) ?: return false
            when (action) {
                AccessibilityNodeInfo.ACTION_CLICK -> { host.act(n, if (n.role == 8) 2 else 1); say(id, AccessibilityEvent.TYPE_VIEW_CLICKED) }
                AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS -> { focused = id; say(id, AccessibilityEvent.TYPE_VIEW_ACCESSIBILITY_FOCUSED) }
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
