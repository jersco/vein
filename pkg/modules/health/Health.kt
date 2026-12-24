package blood

import android.content.Context
import android.content.pm.PackageManager
import android.health.connect.AggregateRecordsRequest
import android.health.connect.HealthConnectException
import android.health.connect.HealthConnectManager
import android.health.connect.LocalTimeRangeFilter
import android.health.connect.ReadRecordsRequestUsingFilters
import android.health.connect.TimeInstantRangeFilter
import android.health.connect.datatypes.*
import android.health.connect.datatypes.units.*
import android.os.Build
import android.os.OutcomeReceiver
import java.time.Instant
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.Period
import java.time.ZoneId
import java.util.concurrent.CompletableFuture
import java.util.concurrent.ExecutionException
import java.util.concurrent.Executor
import java.util.concurrent.TimeUnit

/**
 * Health Connect, which is part of Android from 14 on. An app names each permission it uses under `android.permissions`
 * in app.json: Google Play asks why for every one, so the module names none itself. An app that names none has no Health.
 */
class HealthModule : Module() {
    override fun setup() {
        on("here") { call -> call.reply("here") { flag(Build.VERSION.SDK_INT >= 34 && context.getSystemService(Context.HEALTHCONNECT_SERVICE) != null && named().isNotEmpty()) } }
        for (name in listOf("ask", "today", "daily", "entries", "latest", "sleep", "workouts", "save", "watch")) on(name) { call ->
            if (Build.VERSION.SDK_INT < 34) throw Failure("unavailable", "Health needs Android 14 or later.")
            if (named().isEmpty()) throw Failure("unavailable", "This app names no Health permission under android.permissions in app.json.")
            Health34.run(this, name, call)
        }
    }
    /** The Health permissions that app.json names. */
    internal fun named(): Set<String> = context.packageManager.getPackageInfo(context.packageName, PackageManager.GET_PERMISSIONS)
        .requestedPermissions?.filter { it.startsWith(HEALTH) }?.toSet() ?: emptySet()
    override fun active(on: Boolean) { if (Build.VERSION.SDK_INT >= 34) Health34.active(this, on) }
}

private const val HEALTH = "android.permission.health."

@android.annotation.SuppressLint("NewApi")
private object Health34 {
    /** One of `health.Kind`: what Android calls it, and how to read and write one in Blood's unit. */
    private class Sort(
        val permission: String,
        val record: Class<out Record>,
        /** For what adds up over a day. The others are averaged. */
        val total: AggregationType<*>?,
        val values: (Record) -> List<Pair<Instant, Double>>,
        val make: ((Double, Instant) -> Record)?,
    )

    private inline fun <reified R : Record> sort(permission: String, total: AggregationType<*>?, noinline values: (R) -> List<Pair<Instant, Double>>, noinline make: ((Double, Instant) -> Record)?) =
        Sort(permission, R::class.java, total, { values(it as R) }, make)

    private fun meta() = Metadata.Builder().build()
    private fun before(at: Instant) = at.minusSeconds(1)

    /** Grams to Blood's unit: 1 for g, 1000 for mg, 1000000 for mcg. */
    private fun food(total: AggregationType<Mass>, per: Double, read: (NutritionRecord) -> Mass?, write: NutritionRecord.Builder.(Mass) -> Unit) =
        sort<NutritionRecord>("NUTRITION", total,
            // What a meal says nothing about comes back as a number too small to be any amount, not as missing.
            { r -> read(r)?.takeIf { it.inGrams > UNSET }?.let { listOf(r.startTime to it.inGrams * per) } ?: emptyList() },
            { v, at -> NutritionRecord.Builder(meta(), before(at), at).apply { write(Mass.fromGrams(v / per)) }.build() })

    private const val UNSET = 1e-12
    private const val MG = 1000.0
    private const val MCG = 1_000_000.0
    private const val MGDL = 18.016

    /** In the order of `health.Kind`. Android keeps one distance, so cycling and swimming have none of their own. */
    private val sorts: List<Sort?> by lazy { listOf(
        sort<StepsRecord>("STEPS", StepsRecord.STEPS_COUNT_TOTAL, { listOf(it.startTime to it.count.toDouble()) }, { v, at -> StepsRecord.Builder(meta(), before(at), at, v.toLong()).build() }),
        sort<DistanceRecord>("DISTANCE", DistanceRecord.DISTANCE_TOTAL, { listOf(it.startTime to it.distance.inMeters) }, { v, at -> DistanceRecord.Builder(meta(), before(at), at, Length.fromMeters(v)).build() }),
        sort<FloorsClimbedRecord>("FLOORS_CLIMBED", FloorsClimbedRecord.FLOORS_CLIMBED_TOTAL, { listOf(it.startTime to it.floors) }, { v, at -> FloorsClimbedRecord.Builder(meta(), before(at), at, v).build() }),
        sort<ActiveCaloriesBurnedRecord>("ACTIVE_CALORIES_BURNED", ActiveCaloriesBurnedRecord.ACTIVE_CALORIES_TOTAL, { listOf(it.startTime to it.energy.inCalories / 1000) }, { v, at -> ActiveCaloriesBurnedRecord.Builder(meta(), before(at), at, Energy.fromCalories(v * 1000)).build() }),
        // Android keeps the rate the body burns at, and works out the energy itself, so there is no energy to write.
        sort<BasalMetabolicRateRecord>("BASAL_METABOLIC_RATE", BasalMetabolicRateRecord.BASAL_CALORIES_TOTAL, { listOf(it.time to it.basalMetabolicRate.inWatts * 86_400 / 4184) }, null),
        sort<ExerciseSessionRecord>("EXERCISE", ExerciseSessionRecord.EXERCISE_DURATION_TOTAL, { listOf(it.startTime to (it.endTime.epochSecond - it.startTime.epochSecond) / 60.0) }, null),
        sort<HeartRateRecord>("HEART_RATE", null, { r -> r.samples.map { it.time to it.beatsPerMinute.toDouble() } }, { v, at -> HeartRateRecord.Builder(meta(), before(at), at, listOf(HeartRateRecord.HeartRateSample(v.toLong(), before(at)))).build() }),
        sort<RestingHeartRateRecord>("RESTING_HEART_RATE", null, { listOf(it.time to it.beatsPerMinute.toDouble()) }, { v, at -> RestingHeartRateRecord.Builder(meta(), at, v.toLong()).build() }),
        sort<HeartRateVariabilityRmssdRecord>("HEART_RATE_VARIABILITY", null, { listOf(it.time to it.heartRateVariabilityMillis) }, { v, at -> HeartRateVariabilityRmssdRecord.Builder(meta(), at, v).build() }),
        sort<OxygenSaturationRecord>("OXYGEN_SATURATION", null, { listOf(it.time to it.percentage.value) }, { v, at -> OxygenSaturationRecord.Builder(meta(), at, Percentage.fromValue(v)).build() }),
        sort<RespiratoryRateRecord>("RESPIRATORY_RATE", null, { listOf(it.time to it.rate) }, { v, at -> RespiratoryRateRecord.Builder(meta(), at, v).build() }),
        sort<WeightRecord>("WEIGHT", null, { listOf(it.time to it.weight.inGrams / 1000) }, { v, at -> WeightRecord.Builder(meta(), at, Mass.fromGrams(v * 1000)).build() }),
        sort<HeightRecord>("HEIGHT", null, { listOf(it.time to it.height.inMeters) }, { v, at -> HeightRecord.Builder(meta(), at, Length.fromMeters(v)).build() }),
        sort<BodyFatRecord>("BODY_FAT", null, { listOf(it.time to it.percentage.value) }, { v, at -> BodyFatRecord.Builder(meta(), at, Percentage.fromValue(v)).build() }),
        sort<BodyTemperatureRecord>("BODY_TEMPERATURE", null, { listOf(it.time to it.temperature.inCelsius) }, { v, at -> BodyTemperatureRecord.Builder(meta(), at, BodyTemperatureMeasurementLocation.MEASUREMENT_LOCATION_UNKNOWN, Temperature.fromCelsius(v)).build() }),
        sort<BloodGlucoseRecord>("BLOOD_GLUCOSE", null, { listOf(it.time to it.level.inMillimolesPerLiter * MGDL) }, { v, at ->
            BloodGlucoseRecord.Builder(meta(), at, BloodGlucoseRecord.SpecimenSource.SPECIMEN_SOURCE_UNKNOWN, BloodGlucose.fromMillimolesPerLiter(v / MGDL), BloodGlucoseRecord.RelationToMealType.RELATION_TO_MEAL_UNKNOWN, MealType.MEAL_TYPE_UNKNOWN).build() }),
        sort<HydrationRecord>("HYDRATION", HydrationRecord.VOLUME_TOTAL, { listOf(it.startTime to it.volume.inLiters * 1000) }, { v, at -> HydrationRecord.Builder(meta(), before(at), at, Volume.fromLiters(v / 1000)).build() }),
        food(NutritionRecord.CAFFEINE_TOTAL, MG, { it.caffeine }, { setCaffeine(it) }),
        sort<NutritionRecord>("NUTRITION", NutritionRecord.ENERGY_TOTAL,
            { r -> r.energy?.takeIf { it.inCalories > UNSET }?.let { listOf(r.startTime to it.inCalories / 1000) } ?: emptyList() },
            { v, at -> NutritionRecord.Builder(meta(), before(at), at).setEnergy(Energy.fromCalories(v * 1000)).build() }),
        food(NutritionRecord.PROTEIN_TOTAL, 1.0, { it.protein }, { setProtein(it) }),
        food(NutritionRecord.TOTAL_CARBOHYDRATE_TOTAL, 1.0, { it.totalCarbohydrate }, { setTotalCarbohydrate(it) }),
        food(NutritionRecord.TOTAL_FAT_TOTAL, 1.0, { it.totalFat }, { setTotalFat(it) }),
        food(NutritionRecord.DIETARY_FIBER_TOTAL, 1.0, { it.dietaryFiber }, { setDietaryFiber(it) }),
        food(NutritionRecord.SUGAR_TOTAL, 1.0, { it.sugar }, { setSugar(it) }),
        food(NutritionRecord.SATURATED_FAT_TOTAL, 1.0, { it.saturatedFat }, { setSaturatedFat(it) }),
        food(NutritionRecord.MONOUNSATURATED_FAT_TOTAL, 1.0, { it.monounsaturatedFat }, { setMonounsaturatedFat(it) }),
        food(NutritionRecord.POLYUNSATURATED_FAT_TOTAL, 1.0, { it.polyunsaturatedFat }, { setPolyunsaturatedFat(it) }),
        food(NutritionRecord.CHOLESTEROL_TOTAL, MG, { it.cholesterol }, { setCholesterol(it) }),
        food(NutritionRecord.SODIUM_TOTAL, MG, { it.sodium }, { setSodium(it) }),
        food(NutritionRecord.POTASSIUM_TOTAL, MG, { it.potassium }, { setPotassium(it) }),
        food(NutritionRecord.CALCIUM_TOTAL, MG, { it.calcium }, { setCalcium(it) }),
        food(NutritionRecord.IRON_TOTAL, MG, { it.iron }, { setIron(it) }),
        food(NutritionRecord.MAGNESIUM_TOTAL, MG, { it.magnesium }, { setMagnesium(it) }),
        food(NutritionRecord.PHOSPHORUS_TOTAL, MG, { it.phosphorus }, { setPhosphorus(it) }),
        food(NutritionRecord.ZINC_TOTAL, MG, { it.zinc }, { setZinc(it) }),
        food(NutritionRecord.COPPER_TOTAL, MG, { it.copper }, { setCopper(it) }),
        food(NutritionRecord.MANGANESE_TOTAL, MG, { it.manganese }, { setManganese(it) }),
        food(NutritionRecord.SELENIUM_TOTAL, MCG, { it.selenium }, { setSelenium(it) }),
        food(NutritionRecord.VITAMIN_A_TOTAL, MCG, { it.vitaminA }, { setVitaminA(it) }),
        food(NutritionRecord.VITAMIN_C_TOTAL, MG, { it.vitaminC }, { setVitaminC(it) }),
        food(NutritionRecord.VITAMIN_D_TOTAL, MCG, { it.vitaminD }, { setVitaminD(it) }),
        food(NutritionRecord.VITAMIN_E_TOTAL, MG, { it.vitaminE }, { setVitaminE(it) }),
        food(NutritionRecord.VITAMIN_K_TOTAL, MCG, { it.vitaminK }, { setVitaminK(it) }),
        food(NutritionRecord.THIAMIN_TOTAL, MG, { it.thiamin }, { setThiamin(it) }),
        food(NutritionRecord.RIBOFLAVIN_TOTAL, MG, { it.riboflavin }, { setRiboflavin(it) }),
        food(NutritionRecord.NIACIN_TOTAL, MG, { it.niacin }, { setNiacin(it) }),
        food(NutritionRecord.PANTOTHENIC_ACID_TOTAL, MG, { it.pantothenicAcid }, { setPantothenicAcid(it) }),
        food(NutritionRecord.VITAMIN_B6_TOTAL, MG, { it.vitaminB6 }, { setVitaminB6(it) }),
        food(NutritionRecord.FOLATE_TOTAL, MCG, { it.folate }, { setFolate(it) }),
        food(NutritionRecord.VITAMIN_B12_TOTAL, MCG, { it.vitaminB12 }, { setVitaminB12(it) }),
        null, null,
    ) }

    /** What an aggregate gives, in Blood's unit. */
    private fun amount(number: Int, x: Any?): Double = when (x) {
        null -> 0.0
        // Minutes of exercise come in milliseconds.
        is Long -> if (number == 5) x / 60_000.0 else x.toDouble()
        is Double -> x
        is Length -> x.inMeters
        is Energy -> x.inCalories / 1000
        is Volume -> x.inLiters * 1000
        is Mass -> x.inGrams * (if (number == 17 || number in 27..36 || number == 39 || number == 41 || number in 43..47) MG else if (number == 37 || number == 38 || number == 40 || number == 42 || number >= 48) MCG else 1.0)
        else -> 0.0
    }

    private class Watch(val call: Call, val number: Int, var seen: String? = null)
    private val watching = ArrayList<Watch>()
    private var shown = true
    private var ticking: Runnable? = null

    private fun manager(m: Module) = m.context.getSystemService(HealthConnectManager::class.java) ?: throw Failure("unavailable", "This device has no Health.")

    /** Waits for one of Health Connect's answers, on a thread of its own. */
    private fun <T : Any> answer(ask: (Executor, OutcomeReceiver<T, HealthConnectException>) -> Unit): T {
        val got = CompletableFuture<T>()
        ask(Executor { it.run() }, object : OutcomeReceiver<T, HealthConnectException> {
            override fun onResult(result: T) { got.complete(result) }
            override fun onError(error: HealthConnectException) { got.completeExceptionally(error) }
        })
        return try { got.get(20, TimeUnit.SECONDS) }
        catch (e: ExecutionException) {
            val why = e.cause as? HealthConnectException
            if (why?.errorCode == HealthConnectException.ERROR_SECURITY) throw Failure("denied", "Health has not been asked for this yet, or the answer was no.")
            throw Failure("failed", why?.message ?: "Health did not answer.")
        } catch (e: java.util.concurrent.TimeoutException) { throw Failure("unavailable", "Health did not answer.") }
    }

    private fun zone() = ZoneId.systemDefault()
    private fun since(from: Instant) = TimeInstantRangeFilter.Builder().setStartTime(from).setEndTime(Instant.now().plusSeconds(1)).build()
    private fun back(days: Int) = Instant.now().minusSeconds(days * 86_400L)

    private fun <R : Record> read(m: Module, type: Class<R>, from: Instant, newest: Boolean = true, most: Int = 20_000): List<R> {
        val all = ArrayList<R>()
        var page = -1L
        while (all.size < most) {
            val ask = ReadRecordsRequestUsingFilters.Builder(type).setTimeRangeFilter(since(from)).setPageSize(minOf(1000, most - all.size))
            // A page token carries the order with it.
            if (page == -1L) ask.setAscending(!newest) else ask.setPageToken(page)
            val got = answer<android.health.connect.ReadRecordsResponse<R>> { on, then -> manager(m).readRecords(ask.build(), on, then) }
            all.addAll(got.records)
            page = got.nextPageToken
            if (page == -1L) break
        }
        return all
    }

    private fun sortOf(number: Int): Sort = sorts.getOrNull(number.coerceIn(0, sorts.size - 1)) ?: throw Failure("unavailable", "Android keeps no such kind.")
    private fun mine(m: Module, r: Record) = r.metadata.dataOrigin.packageName == m.context.packageName

    /** One value for each day from `first` to today. */
    private fun days(m: Module, number: Int, first: LocalDate, others: Boolean): List<Pair<Instant, Double>> {
        val kind = sortOf(number)
        val dates = generateSequence(first) { it.plusDays(1) }.takeWhile { !it.isAfter(LocalDate.now()) }.toList()
        val start = first.atStartOfDay(zone()).toInstant()
        val found = HashMap<LocalDate, Double>()
        val total = kind.total
        if (total != null) {
            val ask = @Suppress("UNCHECKED_CAST") AggregateRecordsRequest.Builder<Any>(
                LocalTimeRangeFilter.Builder().setStartTime(first.atStartOfDay()).setEndTime(LocalDateTime.now()).build()
            ).addAggregationType(total as AggregationType<Any>)
            var any = true
            // Adding up without this app's own entries: Health Connect is told whose to count.
            if (others) {
                val from = read(m, kind.record, start).filter { !mine(m, it) }.map { it.metadata.dataOrigin }.distinct()
                for (origin in from) ask.addDataOriginsFilter(origin)
                any = from.isNotEmpty()
            }
            if (any) {
                val got = answer<List<android.health.connect.AggregateRecordsGroupedByPeriodResponse<Any>>> { on, then -> manager(m).aggregateGroupByPeriod(ask.build(), Period.ofDays(1), on, then) }
                for (day in got) found[day.startTime.toLocalDate()] = amount(number, day.get(total))
            }
        } else {
            read(m, kind.record, start).filter { !others || !mine(m, it) }.flatMap(kind.values)
                .groupBy { it.first.atZone(zone()).toLocalDate() }.forEach { (day, all) -> found[day] = all.sumOf { it.second } / all.size }
        }
        return dates.map { it.atStartOfDay(zone()).toInstant() to (found[it] ?: 0.0) }
    }

    private fun <T : Any> over(m: Module, type: AggregationType<T>, from: Instant, to: Instant): T? = try {
        val ask = AggregateRecordsRequest.Builder<T>(TimeInstantRangeFilter.Builder().setStartTime(from).setEndTime(to).build()).addAggregationType(type).build()
        answer<android.health.connect.AggregateRecordsResponse<T>> { on, then -> manager(m).aggregate(ask, on, then) }.get(type)
    } catch (_: Failure) { null }

    fun run(m: Module, name: String, call: Call) {
        val args = call.args
        when (name) {
            "ask" -> ask(m as HealthModule, call)
            "watch" -> watch(m, call, args.int())
            "today" -> { val n = args.int(); m.work(call) {
                val value = days(m, n, LocalDate.now(), false).first().second
                call.reply("today") { int(n); num(value) }
            } }
            "daily" -> { val n = args.int(); val count = args.int().coerceIn(1, 3660); val others = args.flag(); m.work(call) {
                val found = days(m, n, LocalDate.now().minusDays(count - 1L), others)
                call.reply("daily") { int(n); list(found) { date(it.first.toEpochMilli()); num(it.second) } }
            } }
            "entries" -> { val n = args.int(); val count = args.int().coerceIn(1, 3660); val others = args.flag(); m.work(call) {
                val kind = sortOf(n)
                val found = read(m, kind.record, back(count)).filter { !others || !mine(m, it) }.flatMap { r ->
                    val all = kind.values(r)
                    all.mapIndexed { i, x -> Triple(if (all.size == 1) r.metadata.id else "${r.metadata.id}#$i", x.first, x.second) }
                }.sortedByDescending { it.second }
                call.reply("entries") { int(n); list(found) { text(it.first); date(it.second.toEpochMilli()); num(it.third) } }
            } }
            "latest" -> { val n = args.int(); m.work(call) {
                val kind = sortOf(n)
                val last = read(m, kind.record, Instant.EPOCH, most = 20).flatMap(kind.values).maxByOrNull { it.first }
                call.reply("latest") { int(n); flag(last != null); if (last != null) { date(last.first.toEpochMilli()); num(last.second) } }
            } }
            "sleep" -> { val count = args.int().coerceIn(1, 3660); m.work(call) {
                val names = mapOf(SleepSessionRecord.StageType.STAGE_TYPE_AWAKE to "awake", SleepSessionRecord.StageType.STAGE_TYPE_AWAKE_IN_BED to "bed",
                    SleepSessionRecord.StageType.STAGE_TYPE_AWAKE_OUT_OF_BED to "awake", SleepSessionRecord.StageType.STAGE_TYPE_SLEEPING_LIGHT to "core",
                    SleepSessionRecord.StageType.STAGE_TYPE_SLEEPING_DEEP to "deep", SleepSessionRecord.StageType.STAGE_TYPE_SLEEPING_REM to "rem")
                val found = read(m, SleepSessionRecord::class.java, back(count), newest = false).flatMap { s ->
                    if (s.stages.isEmpty()) listOf(Triple(s.startTime, s.endTime, "asleep")) else s.stages.map { Triple(it.startTime, it.endTime, names[it.type] ?: "asleep") }
                }
                call.reply("slept") { list(found) { date(it.first.toEpochMilli()); date(it.second.toEpochMilli()); text(it.third) } }
            } }
            "workouts" -> { val count = args.int().coerceIn(1, 3660); m.work(call) {
                val found = read(m, ExerciseSessionRecord::class.java, back(count), most = 200)
                call.reply("trained") { list(found) { x ->
                    val pauses = x.segments.filter { it.segmentType == ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_PAUSE }.sumOf { it.endTime.toEpochMilli() - it.startTime.toEpochMilli() }
                    text(x.metadata.id); text(sport(x.exerciseType)); date(x.startTime.toEpochMilli()); date(x.endTime.toEpochMilli())
                    num((over(m, ActiveCaloriesBurnedRecord.ACTIVE_CALORIES_TOTAL, x.startTime, x.endTime)?.inCalories ?: 0.0) / 1000)
                    num(over(m, DistanceRecord.DISTANCE_TOTAL, x.startTime, x.endTime)?.inMeters ?: 0.0)
                    text(app(m, x.metadata.dataOrigin.packageName))
                    num((x.endTime.toEpochMilli() - x.startTime.toEpochMilli() - pauses) / 1000.0)
                    num(over(m, HeartRateRecord.BPM_AVG, x.startTime, x.endTime)?.toDouble() ?: 0.0)
                    num(over(m, HeartRateRecord.BPM_MAX, x.startTime, x.endTime)?.toDouble() ?: 0.0)
                } }
            } }
            "save" -> { val n = args.int(); val value = args.num(); m.work(call) {
                val kind = sortOf(n)
                val make = kind.make ?: throw Failure("unavailable", "Android works this one out itself: it cannot be written.")
                val wanted = "${HEALTH}WRITE_${kind.permission}"
                if (wanted !in (m as HealthModule).named()) throw Failure("denied", "Put \"$wanted\" under android.permissions in app.json.")
                answer<android.health.connect.InsertRecordsResponse> { on, then -> manager(m).insertRecords(listOf(make(value, Instant.now())), on, then) }
                call.reply("saved") { int(n) }
            } }
        }
    }

    /** Asks to read what the app names, and to write only where app.json names writing too. */
    private fun ask(m: HealthModule, call: Call) {
        val args = call.args
        val read = args.list { args.int() }
        val write = args.list { args.int() }
        val sleep = args.flag()
        val workouts = args.flag()
        val named = m.named()
        val reads = read.mapNotNull { sorts.getOrNull(it)?.let { kind -> "${HEALTH}READ_${kind.permission}" } } +
            listOfNotNull("${HEALTH}READ_SLEEP".takeIf { sleep }, "${HEALTH}READ_EXERCISE".takeIf { workouts })
        reads.firstOrNull { it !in named }?.let { throw Failure("failed", "Put \"$it\" under android.permissions in app.json.") }
        val writes = write.mapNotNull { sorts.getOrNull(it)?.let { kind -> "${HEALTH}WRITE_${kind.permission}" } }.filter { it in named }
        // As on an iPhone, the answer does not say what was allowed.
        m.ask(*(reads + writes).distinct().toTypedArray()) { call.reply("asked") }
    }

    /** Health Connect sends no word of changes, so what is newest is looked at again while the app is on screen. */
    private fun watch(m: Module, call: Call, number: Int) {
        sortOf(number)
        val w = Watch(call, number)
        watching.add(w)
        call.onStop = { watching.remove(w) }
        look(m, w)
        tick(m)
    }

    private fun look(m: Module, w: Watch) = m.work(w.call) {
        val kind = sortOf(w.number)
        val now = read(m, kind.record, back(2), most = 1).firstOrNull()?.let { "${it.metadata.id} ${it.metadata.lastModifiedTime}" } ?: ""
        if (w.seen != null && w.seen != now) w.call.reply("changed") { int(w.number) }
        w.seen = now
    }

    private fun tick(m: Module) {
        if (ticking != null) return
        val main = android.os.Handler(android.os.Looper.getMainLooper())
        ticking = object : Runnable {
            override fun run() {
                if (watching.isEmpty()) { ticking = null; return }
                if (shown) for (w in watching.toList()) look(m, w)
                main.postDelayed(this, 30_000)
            }
        }.also { main.postDelayed(it, 30_000) }
    }

    fun active(m: Module, on: Boolean) {
        shown = on
        if (on) for (w in watching.toList()) look(m, w)
    }

    private fun app(m: Module, id: String) = try {
        m.context.packageManager.getApplicationLabel(m.context.packageManager.getApplicationInfo(id, 0)).toString()
    } catch (_: PackageManager.NameNotFoundException) { id }

    /** The names the iPhone side uses. */
    private fun sport(type: Int): String {
        val names = mapOf("running" to listOf("RUNNING", "RUNNING_TREADMILL"), "walking" to listOf("WALKING"), "hiking" to listOf("HIKING"),
            "cycling" to listOf("BIKING", "BIKING_STATIONARY"), "swimming" to listOf("SWIMMING_POOL", "SWIMMING_OPEN_WATER"), "rowing" to listOf("ROWING", "ROWING_MACHINE"),
            "elliptical" to listOf("ELLIPTICAL"), "stairs" to listOf("STAIR_CLIMBING", "STAIR_CLIMBING_MACHINE"), "strength" to listOf("STRENGTH_TRAINING", "WEIGHTLIFTING"),
            "intervals" to listOf("HIGH_INTENSITY_INTERVAL_TRAINING"), "yoga" to listOf("YOGA"), "pilates" to listOf("PILATES"), "stretching" to listOf("STRETCHING"),
            "boxing" to listOf("BOXING"), "climbing" to listOf("ROCK_CLIMBING"), "soccer" to listOf("SOCCER"), "basketball" to listOf("BASKETBALL"), "tennis" to listOf("TENNIS"),
            "golf" to listOf("GOLF"), "skiing" to listOf("SKIING"), "snowboarding" to listOf("SNOWBOARDING"), "cross training" to listOf("BOOT_CAMP"), "core" to listOf("CALISTHENICS"))
        for ((word, all) in names) for (one in all) if (ExerciseSessionType::class.java.getField("EXERCISE_SESSION_TYPE_$one").getInt(null) == type) return word
        return "other"
    }
}
