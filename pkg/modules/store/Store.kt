package blood

import android.app.AlertDialog
import android.content.Context
import java.math.BigDecimal
import java.math.RoundingMode
import java.text.NumberFormat
import java.util.Currency
import org.json.JSONObject

/** Android's shop is not wired up yet. While you develop, the practice products of app.json stand in for it. */
class StoreModule : Module() {
    private val all by lazy { native.view.config.optJSONArray("store")?.let { l -> List(l.length()) { Practice(l.getJSONObject(it)) } } ?: emptyList() }
    private val kept by lazy { activity.getSharedPreferences("vein.practice", Context.MODE_PRIVATE) }
    private val owned get() = (kept.getStringSet("owned", null) ?: emptySet()).filter { id -> all.any { it.id == id } }

    override fun setup() {
        on("products") { call ->
            need()
            val found = call.args.list { call.args.text() }.mapNotNull { id -> all.find { it.id == id } }
            call.reply("products") { list(found) { p ->
                val (count, unit) = if (p.id in owned) 0 to "" else p.trial
                text(p.id); text(p.name); text(p.about); text(p.money(p.price)); text(p.period)
                text(if (p.period == "year") p.money(p.price.divide(BigDecimal(12), 2, RoundingMode.DOWN)) else ""); int(count); text(unit)
            } }
        }
        on("buy") { call ->
            need()
            val id = call.args.text(); val p = all.find { it.id == id } ?: throw Failure("missing", "app.json has no such practice product.")
            AlertDialog.Builder(activity).setTitle("Practice purchase")
                .setMessage("${p.name}, ${p.money(p.price)}${if (p.period == "") "" else " a ${p.period}"}.\nThis is a development build, so no money moves.")
                .setPositiveButton("Buy") { _, _ -> kept.edit().putStringSet("owned", (owned + id).toSet()).apply(); call.reply("bought") { text(id) } }
                .setNeutralButton("Fail") { _, _ -> call.fail("failed", "The practice purchase failed, as you asked.") }
                .setNegativeButton("Cancel") { d, _ -> d.cancel() }
                .setOnCancelListener { call.fail("cancelled", "Cancelled.") }.show()
        }
        for (name in listOf("owned", "restore")) on(name) { call -> need(); call.reply("owned") { list(owned) { text(it) } } }
    }
    private fun need() { if (all.isEmpty()) throw Failure("unavailable", "Buying is not possible on Android yet.") }

    private class Practice(o: JSONObject) {
        val id: String = o.getString("id"); val name: String = o.optString("name", id); val about: String = o.optString("about"); val period: String = o.optString("period")
        val price = BigDecimal(o.get("price").toString())
        private val currency: String = o.optString("currency", "USD")
        /** "3 days". */
        val trial = o.optString("trial").split(' ').let { if (it.size == 2) (it[0].toIntOrNull() ?: 0) to it[1].removeSuffix("s") else 0 to "" }
        fun money(x: BigDecimal): String = NumberFormat.getCurrencyInstance().also { it.currency = Currency.getInstance(currency) }.format(x)
    }
}
