package blood

import android.content.pm.PackageManager
import android.health.connect.HealthConnectException
import android.health.connect.RecordIdFilter
import android.health.connect.datatypes.Metadata
import android.health.connect.datatypes.NutritionRecord
import android.health.connect.datatypes.Record
import android.os.OutcomeReceiver
import java.time.Instant

/** Keeping what the app has in step with Health Connect. Each record carries the entry's id as its client record id,
 *  and in its version the mark `health.sync` made of the entry, which says what it holds. */
@android.annotation.SuppressLint("NewApi")
internal object HealthSync {
    /** Before the client record ids of what `sync` writes, which tells them from other ones. */
    private const val OURS = "vein:"
    /** How many records go to Health Connect at once. */
    private const val AT_ONCE = 500
    private val lock = Any()

    fun may(m: HealthPlugin, kind: HealthKind): Boolean {
        val sort = Health34.sortFor(kind) ?: return false
        return sort.make != null && m.context.checkSelfPermission("${HEALTH}WRITE_${sort.permission}") == PackageManager.PERMISSION_GRANTED
    }

    // One behind the other: two at once would both find an entry missing and both write it.
    fun sync(m: HealthPlugin, from: Double, until: Double, named: List<HealthKind>, scope: List<HealthKind>, items: List<HealthItem>): HealthEvent {
        return synchronized(lock) { match(m, from, until, named, scope, items) }
    }

    private fun match(m: HealthPlugin, from: Double, until: Double, named: List<HealthKind>, scope: List<HealthKind>, items: List<HealthItem>): HealthEvent {
        val allowed = scope.filter { may(m, it) }.toSet()
        val refused = named.filter { it !in allowed }
        if (allowed.isEmpty()) return HealthEvent.Synced(0, 0, refused)
        // What food holds is one record, under one permission.
        val meal = allowed.filter { Health34.sortFor(it)?.into != null }.toSet()
        // An entry of its own for each value that is not of a meal.
        val key = { item: HealthItem -> if (item.food) item.id else "${item.id}\u001f${item.values[0].kind}" }

        val held = ArrayList<HealthHeld<HealthKind>>()
        val records = ArrayList<Record>()
        val start = instant(from)
        for ((type, kinds) in allowed.groupBy { Health34.sortFor(it)!!.record }) {
            for (record in Health34.read(m, type, start, most = Int.MAX_VALUE, to = instant(until), own = true)) {
                val id = record.metadata.clientRecordId.orEmpty()
                held.add(HealthHeld(if (id.startsWith(OURS)) id.removePrefix(OURS) else "", (record.metadata.clientRecordVersion and 0x3FFFFF).toInt(), kinds.toSet()))
                records.add(record)
            }
        }
        val wanted = items.map { item ->
            val kinds = item.values.map { it.kind }.toSet()
            HealthWanted(key(item), item.mark.toInt(), if (item.food && kinds.any { it in meal }) meal else kinds)
        }
        val plan = healthPlan(held, wanted, allowed)
        remove(m, plan.remove.map { records[it] })

        // A record with the client record id of one that stands outside the stretch takes its place only with a higher
        // version, so the time goes before the mark.
        val version = (System.currentTimeMillis() / 1000) shl 22
        val new = plan.write.map { index ->
            val item = items[index]
            val at = instant(item.at)
            val meta = Metadata.Builder().setClientRecordId(OURS + key(item)).setClientRecordVersion(version or item.mark).build()
            if (item.food) NutritionRecord.Builder(meta, at, Health34.after(at)).apply {
                for (value in item.values) if (value.kind in allowed) Health34.sortFor(value.kind)?.into?.invoke(this, value.value)
                if (item.name.isNotEmpty()) setMealName(item.name)
            }.build()
            else Health34.sortFor(item.values[0].kind)!!.make!!(item.values[0].value, at, meta)
        }
        for (some in new.chunked(AT_ONCE)) {
            Health34.answer<android.health.connect.InsertRecordsResponse> { on, then -> Health34.manager(m).insertRecords(some, on, then) }
        }
        return HealthEvent.Synced(new.size.toLong(), plan.remove.size.toLong(), refused)
    }

    private fun instant(seconds: Double): Instant = Instant.ofEpochMilli(Math.round(seconds * 1000))

    private fun remove(m: HealthPlugin, records: List<Record>) {
        if (records.isEmpty()) return
        HealthNews.ours(m.context, records.map { it.metadata.id })
        for (some in records.chunked(AT_ONCE)) {
            val ids = some.map { RecordIdFilter.fromId(it.javaClass, it.metadata.id) }
            Health34.answer<Boolean> { on, then ->
                Health34.manager(m).deleteRecords(ids, on, object : OutcomeReceiver<Void, HealthConnectException> {
                    override fun onResult(result: Void?) { then.onResult(true) }
                    override fun onError(error: HealthConnectException) { then.onError(error) }
                })
            }
        }
    }
}
