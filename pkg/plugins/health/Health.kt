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
 * in app.json: Google Play asks why for every one, so the plugin names none itself. An app that names none has no Health.
 */
class HealthPlugin : Plugin(), HealthCalls {
    override suspend fun here() = HealthEvent.Here(when {
        Build.VERSION.SDK_INT < 34 || context.getSystemService(Context.HEALTHCONNECT_SERVICE) == null -> NativeHere.NoneHere
        named().isEmpty() -> NativeHere.NotSetUp
        else -> NativeHere.Yes
    })
    /** Stops a call where this phone or this app has no Health. */
    private fun need() {
        if (Build.VERSION.SDK_INT < 34) throw Failure("unavailable", "Health needs Android 14 or later.")
        if (named().isEmpty()) throw Failure("unavailable", "This app names no Health permission under android.permissions in app.json.")
    }
    override suspend fun ask(read: List<HealthKind>, write: List<HealthKind>, sleep: Boolean, workouts: Boolean): HealthEvent { need(); return Health34.ask(this, read, write, sleep, workouts) }
    override suspend fun shared(kinds: List<HealthKind>, sleep: Boolean, workouts: Boolean): HealthEvent { need(); return Health34.shared(this, kinds, sleep, workouts) }
    override suspend fun today(kind: HealthKind): HealthEvent { need(); return aside { Health34.today(this, kind) } }
    override suspend fun daily(kind: HealthKind, days: Long, others: Boolean): HealthEvent { need(); return aside { Health34.daily(this, kind, days, others) } }
    override suspend fun entries(kind: HealthKind, days: Long, others: Boolean): HealthEvent { need(); return aside { Health34.entries(this, kind, days, others) } }
    override suspend fun latest(kind: HealthKind): HealthEvent { need(); return aside { Health34.latest(this, kind) } }
    override suspend fun sleep(days: Long): HealthEvent { need(); return aside { Health34.sleep(this, days) } }
    override suspend fun workouts(days: Long): HealthEvent { need(); return aside { Health34.workouts(this, days) } }
    override suspend fun save(kind: HealthKind, value: Double, at: Double?): HealthEvent { need(); return aside { Health34.save(this, kind, value, at) } }
    override suspend fun sync(from: Double, until: Double, named: List<HealthKind>, scope: List<HealthKind>, items: List<HealthItem>): HealthEvent { need(); return aside { HealthSync.sync(this, from, until, named, scope, items) } }
    override suspend fun writable(kinds: List<HealthKind>): HealthEvent { need(); return HealthEvent.Writable(kinds.filter { HealthSync.may(this, it) }) }
    override suspend fun wakeOn(kinds: List<HealthKind>) { need(); aside { HealthNews.wakeOn(this, kinds) } }
    override suspend fun watch(kind: HealthKind, answers: Answers<HealthEvent>) { need(); Health34.watch(this, kind, answers) }
    /** The Health permissions that app.json names. */
    internal fun named(): Set<String> = context.packageManager.getPackageInfo(context.packageName, PackageManager.GET_PERMISSIONS)
        .requestedPermissions?.filter { it.startsWith(HEALTH) }?.toSet() ?: emptySet()
    override fun active(on: Boolean) {
        if (Build.VERSION.SDK_INT < 34) return
        Health34.active(this, on)
        if (on) HealthNews.look(this) {}
    }
    // Vein Go: the job would go on waking it for a project that is closed.
    override fun end() { if (Build.VERSION.SDK_INT >= 34) HealthNews.stop(context) }
}

internal const val HEALTH = "android.permission.health."

@android.annotation.SuppressLint("NewApi")
internal object Health34 {
    /** One of `health.Kind`: what Android calls it, and how to read and write one in Blood's unit. */
    class Sort(
        val permission: String,
        val record: Class<out Record>,
        /** For what adds up over a day. The others are averaged. */
        val total: AggregationType<*>?,
        val values: (Record) -> List<Pair<Instant, Double>>,
        /** A record of its own that holds one value. */
        val make: ((Double, Instant, Metadata) -> Record)?,
        /** For what food holds: puts the value into a food record. */
        val into: (NutritionRecord.Builder.(Double) -> Unit)? = null,
    )

    private inline fun <reified R : Record> sort(permission: String, total: AggregationType<*>?, noinline values: (R) -> List<Pair<Instant, Double>>, noinline make: ((Double, Instant, Metadata) -> Record)?) =
        Sort(permission, R::class.java, total, { values(it as R) }, make)

    /** What takes a while has to have some length. */
    fun after(at: Instant): Instant = at.plusMillis(1)

    private fun nutrition(total: AggregationType<*>, values: (NutritionRecord) -> List<Pair<Instant, Double>>, into: NutritionRecord.Builder.(Double) -> Unit) =
        Sort("NUTRITION", NutritionRecord::class.java, total, { values(it as NutritionRecord) },
            { v, at, m -> NutritionRecord.Builder(m, at, after(at)).apply { into(v) }.build() }, into)

    /** Grams to Blood's unit: 1 for g, 1000 for mg, 1000000 for mcg. */
    private fun food(total: AggregationType<Mass>, per: Double, read: (NutritionRecord) -> Mass?, write: NutritionRecord.Builder.(Mass) -> Unit) =
        // What a meal says nothing about comes back as a number too small to be any amount, not as missing.
        nutrition(total, { r -> read(r)?.takeIf { it.inGrams > UNSET }?.let { listOf(r.startTime to it.inGrams * per) } ?: emptyList() }) { v -> write(Mass.fromGrams(v / per)) }

    private const val UNSET = 1e-12
    private const val MG = 1000.0
    private const val MCG = 1_000_000.0
    private const val MGDL = 18.016

    /** What Android calls each of `health.Kind`. A kind without a line here does not compile. Android keeps one distance,
     *  so cycling and swimming have none of their own. */
    private val sorts = HashMap<HealthKind, Sort?>()
    fun sortFor(kind: HealthKind): Sort? = sorts.getOrPut(kind) { about(kind) }
    private fun about(kind: HealthKind): Sort? = when (kind) {
        HealthKind.Steps -> sort<StepsRecord>("STEPS", StepsRecord.STEPS_COUNT_TOTAL, { listOf(it.startTime to it.count.toDouble()) }, { v, at, m -> StepsRecord.Builder(m, at, after(at), v.toLong()).build() })
        HealthKind.Distance -> sort<DistanceRecord>("DISTANCE", DistanceRecord.DISTANCE_TOTAL, { listOf(it.startTime to it.distance.inMeters) }, { v, at, m -> DistanceRecord.Builder(m, at, after(at), Length.fromMeters(v)).build() })
        HealthKind.Flights -> sort<FloorsClimbedRecord>("FLOORS_CLIMBED", FloorsClimbedRecord.FLOORS_CLIMBED_TOTAL, { listOf(it.startTime to it.floors) }, { v, at, m -> FloorsClimbedRecord.Builder(m, at, after(at), v).build() })
        HealthKind.ActiveEnergy -> sort<ActiveCaloriesBurnedRecord>("ACTIVE_CALORIES_BURNED", ActiveCaloriesBurnedRecord.ACTIVE_CALORIES_TOTAL, { listOf(it.startTime to it.energy.inCalories / 1000) }, { v, at, m -> ActiveCaloriesBurnedRecord.Builder(m, at, after(at), Energy.fromCalories(v * 1000)).build() })
        // Android keeps the rate the body burns at, and works out the energy itself, so there is no energy to write.
        HealthKind.RestingEnergy -> sort<BasalMetabolicRateRecord>("BASAL_METABOLIC_RATE", BasalMetabolicRateRecord.BASAL_CALORIES_TOTAL, { listOf(it.time to it.basalMetabolicRate.inWatts * 86_400 / 4184) }, null)
        HealthKind.ExerciseMinutes -> sort<ExerciseSessionRecord>("EXERCISE", ExerciseSessionRecord.EXERCISE_DURATION_TOTAL, { listOf(it.startTime to (it.endTime.epochSecond - it.startTime.epochSecond) / 60.0) }, null)
        HealthKind.HeartRate -> sort<HeartRateRecord>("HEART_RATE", null, { r -> r.samples.map { it.time to it.beatsPerMinute.toDouble() } }, { v, at, m -> HeartRateRecord.Builder(m, at, after(at), listOf(HeartRateRecord.HeartRateSample(v.toLong(), at))).build() })
        HealthKind.RestingHeartRate -> sort<RestingHeartRateRecord>("RESTING_HEART_RATE", null, { listOf(it.time to it.beatsPerMinute.toDouble()) }, { v, at, m -> RestingHeartRateRecord.Builder(m, at, v.toLong()).build() })
        HealthKind.HeartRateVariability -> sort<HeartRateVariabilityRmssdRecord>("HEART_RATE_VARIABILITY", null, { listOf(it.time to it.heartRateVariabilityMillis) }, { v, at, m -> HeartRateVariabilityRmssdRecord.Builder(m, at, v).build() })
        HealthKind.BloodOxygen -> sort<OxygenSaturationRecord>("OXYGEN_SATURATION", null, { listOf(it.time to it.percentage.value) }, { v, at, m -> OxygenSaturationRecord.Builder(m, at, Percentage.fromValue(v)).build() })
        HealthKind.BreathingRate -> sort<RespiratoryRateRecord>("RESPIRATORY_RATE", null, { listOf(it.time to it.rate) }, { v, at, m -> RespiratoryRateRecord.Builder(m, at, v).build() })
        HealthKind.Weight -> sort<WeightRecord>("WEIGHT", null, { listOf(it.time to it.weight.inGrams / 1000) }, { v, at, m -> WeightRecord.Builder(m, at, Mass.fromGrams(v * 1000)).build() })
        HealthKind.Height -> sort<HeightRecord>("HEIGHT", null, { listOf(it.time to it.height.inMeters) }, { v, at, m -> HeightRecord.Builder(m, at, Length.fromMeters(v)).build() })
        HealthKind.BodyFat -> sort<BodyFatRecord>("BODY_FAT", null, { listOf(it.time to it.percentage.value) }, { v, at, m -> BodyFatRecord.Builder(m, at, Percentage.fromValue(v)).build() })
        HealthKind.BodyTemperature -> sort<BodyTemperatureRecord>("BODY_TEMPERATURE", null, { listOf(it.time to it.temperature.inCelsius) }, { v, at, m -> BodyTemperatureRecord.Builder(m, at, BodyTemperatureMeasurementLocation.MEASUREMENT_LOCATION_UNKNOWN, Temperature.fromCelsius(v)).build() })
        HealthKind.BloodGlucose -> sort<BloodGlucoseRecord>("BLOOD_GLUCOSE", null, { listOf(it.time to it.level.inMillimolesPerLiter * MGDL) }, { v, at, m ->
            BloodGlucoseRecord.Builder(m, at, BloodGlucoseRecord.SpecimenSource.SPECIMEN_SOURCE_UNKNOWN, BloodGlucose.fromMillimolesPerLiter(v / MGDL), BloodGlucoseRecord.RelationToMealType.RELATION_TO_MEAL_UNKNOWN, MealType.MEAL_TYPE_UNKNOWN).build() })
        HealthKind.Water -> sort<HydrationRecord>("HYDRATION", HydrationRecord.VOLUME_TOTAL, { listOf(it.startTime to it.volume.inLiters * 1000) }, { v, at, m -> HydrationRecord.Builder(m, at, after(at), Volume.fromLiters(v / 1000)).build() })
        HealthKind.Caffeine -> food(NutritionRecord.CAFFEINE_TOTAL, MG, { it.caffeine }, { setCaffeine(it) })
        HealthKind.Calories -> nutrition(NutritionRecord.ENERGY_TOTAL,
            { r -> r.energy?.takeIf { it.inCalories > UNSET }?.let { listOf(r.startTime to it.inCalories / 1000) } ?: emptyList() },
            { setEnergy(Energy.fromCalories(it * 1000)) })
        HealthKind.Protein -> food(NutritionRecord.PROTEIN_TOTAL, 1.0, { it.protein }, { setProtein(it) })
        HealthKind.Carbs -> food(NutritionRecord.TOTAL_CARBOHYDRATE_TOTAL, 1.0, { it.totalCarbohydrate }, { setTotalCarbohydrate(it) })
        HealthKind.Fat -> food(NutritionRecord.TOTAL_FAT_TOTAL, 1.0, { it.totalFat }, { setTotalFat(it) })
        HealthKind.Fiber -> food(NutritionRecord.DIETARY_FIBER_TOTAL, 1.0, { it.dietaryFiber }, { setDietaryFiber(it) })
        HealthKind.Sugar -> food(NutritionRecord.SUGAR_TOTAL, 1.0, { it.sugar }, { setSugar(it) })
        HealthKind.SaturatedFat -> food(NutritionRecord.SATURATED_FAT_TOTAL, 1.0, { it.saturatedFat }, { setSaturatedFat(it) })
        HealthKind.MonounsaturatedFat -> food(NutritionRecord.MONOUNSATURATED_FAT_TOTAL, 1.0, { it.monounsaturatedFat }, { setMonounsaturatedFat(it) })
        HealthKind.PolyunsaturatedFat -> food(NutritionRecord.POLYUNSATURATED_FAT_TOTAL, 1.0, { it.polyunsaturatedFat }, { setPolyunsaturatedFat(it) })
        HealthKind.Cholesterol -> food(NutritionRecord.CHOLESTEROL_TOTAL, MG, { it.cholesterol }, { setCholesterol(it) })
        HealthKind.Sodium -> food(NutritionRecord.SODIUM_TOTAL, MG, { it.sodium }, { setSodium(it) })
        HealthKind.Potassium -> food(NutritionRecord.POTASSIUM_TOTAL, MG, { it.potassium }, { setPotassium(it) })
        HealthKind.Calcium -> food(NutritionRecord.CALCIUM_TOTAL, MG, { it.calcium }, { setCalcium(it) })
        HealthKind.Iron -> food(NutritionRecord.IRON_TOTAL, MG, { it.iron }, { setIron(it) })
        HealthKind.Magnesium -> food(NutritionRecord.MAGNESIUM_TOTAL, MG, { it.magnesium }, { setMagnesium(it) })
        HealthKind.Phosphorus -> food(NutritionRecord.PHOSPHORUS_TOTAL, MG, { it.phosphorus }, { setPhosphorus(it) })
        HealthKind.Zinc -> food(NutritionRecord.ZINC_TOTAL, MG, { it.zinc }, { setZinc(it) })
        HealthKind.Copper -> food(NutritionRecord.COPPER_TOTAL, MG, { it.copper }, { setCopper(it) })
        HealthKind.Manganese -> food(NutritionRecord.MANGANESE_TOTAL, MG, { it.manganese }, { setManganese(it) })
        HealthKind.Selenium -> food(NutritionRecord.SELENIUM_TOTAL, MCG, { it.selenium }, { setSelenium(it) })
        HealthKind.VitaminA -> food(NutritionRecord.VITAMIN_A_TOTAL, MCG, { it.vitaminA }, { setVitaminA(it) })
        HealthKind.VitaminC -> food(NutritionRecord.VITAMIN_C_TOTAL, MG, { it.vitaminC }, { setVitaminC(it) })
        HealthKind.VitaminD -> food(NutritionRecord.VITAMIN_D_TOTAL, MCG, { it.vitaminD }, { setVitaminD(it) })
        HealthKind.VitaminE -> food(NutritionRecord.VITAMIN_E_TOTAL, MG, { it.vitaminE }, { setVitaminE(it) })
        HealthKind.VitaminK -> food(NutritionRecord.VITAMIN_K_TOTAL, MCG, { it.vitaminK }, { setVitaminK(it) })
        HealthKind.Thiamin -> food(NutritionRecord.THIAMIN_TOTAL, MG, { it.thiamin }, { setThiamin(it) })
        HealthKind.Riboflavin -> food(NutritionRecord.RIBOFLAVIN_TOTAL, MG, { it.riboflavin }, { setRiboflavin(it) })
        HealthKind.Niacin -> food(NutritionRecord.NIACIN_TOTAL, MG, { it.niacin }, { setNiacin(it) })
        HealthKind.PantothenicAcid -> food(NutritionRecord.PANTOTHENIC_ACID_TOTAL, MG, { it.pantothenicAcid }, { setPantothenicAcid(it) })
        HealthKind.VitaminB6 -> food(NutritionRecord.VITAMIN_B6_TOTAL, MG, { it.vitaminB6 }, { setVitaminB6(it) })
        HealthKind.Folate -> food(NutritionRecord.FOLATE_TOTAL, MCG, { it.folate }, { setFolate(it) })
        HealthKind.VitaminB12 -> food(NutritionRecord.VITAMIN_B12_TOTAL, MCG, { it.vitaminB12 }, { setVitaminB12(it) })
        HealthKind.CyclingDistance -> null
        HealthKind.SwimmingDistance -> null
    }

    /** What an aggregate gives, in Blood's unit. */
    private fun amount(kind: HealthKind, x: Any?): Double = when (x) {
        null -> 0.0
        // Minutes of exercise come in milliseconds.
        is Long -> if (kind == HealthKind.ExerciseMinutes) x / 60_000.0 else x.toDouble()
        is Double -> x
        is Length -> x.inMeters
        is Energy -> x.inCalories / 1000
        is Volume -> x.inLiters * 1000
        is Mass -> x.inGrams * when (kind) {
            HealthKind.Selenium, HealthKind.VitaminA, HealthKind.VitaminD, HealthKind.VitaminK, HealthKind.Folate, HealthKind.VitaminB12 -> MCG
            HealthKind.Protein, HealthKind.Carbs, HealthKind.Fat, HealthKind.Fiber, HealthKind.Sugar, HealthKind.SaturatedFat, HealthKind.MonounsaturatedFat, HealthKind.PolyunsaturatedFat -> 1.0
            else -> MG
        }
        else -> 0.0
    }

    private class Watch(val answers: Answers<HealthEvent>, val kind: HealthKind, var seen: String? = null)
    private val watching = ArrayList<Watch>()
    private var shown = true
    private var ticking: Runnable? = null

    fun manager(m: Plugin) = m.context.getSystemService(HealthConnectManager::class.java) ?: throw Failure("unavailable", "This device has no Health.")

    /** Waits for one of Health Connect's answers, on a thread of its own. */
    fun <T : Any> answer(ask: (Executor, OutcomeReceiver<T, HealthConnectException>) -> Unit): T {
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

    fun <R : Record> read(m: Plugin, type: Class<R>, from: Instant, newest: Boolean = true, most: Int = 20_000, to: Instant? = null, own: Boolean = false): List<R> {
        val all = ArrayList<R>()
        val range = if (to == null) since(from) else TimeInstantRangeFilter.Builder().setStartTime(from).setEndTime(to).build()
        var page = -1L
        while (all.size < most) {
            val ask = ReadRecordsRequestUsingFilters.Builder(type).setTimeRangeFilter(range).setPageSize(minOf(1000, most - all.size))
            if (own) ask.addDataOrigins(DataOrigin.Builder().setPackageName(m.context.packageName).build())
            // A page token carries the order with it.
            if (page == -1L) ask.setAscending(!newest) else ask.setPageToken(page)
            val got = answer<android.health.connect.ReadRecordsResponse<R>> { on, then -> manager(m).readRecords(ask.build(), on, then) }
            all.addAll(got.records)
            page = got.nextPageToken
            if (page == -1L) break
        }
        return all
    }

    private fun sortOf(kind: HealthKind): Sort = sortFor(kind) ?: throw Failure("unavailable", "Android keeps no such kind.")
    private fun mine(m: Plugin, r: Record) = r.metadata.dataOrigin.packageName == m.context.packageName

    /** One value for each day from `first` to today. */
    private fun days(m: Plugin, of: HealthKind, first: LocalDate, others: Boolean): List<Pair<Instant, Double>> {
        val kind = sortOf(of)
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
                for (day in got) found[day.startTime.toLocalDate()] = amount(of, day.get(total))
            }
        } else {
            read(m, kind.record, start).filter { !others || !mine(m, it) }.flatMap(kind.values)
                .groupBy { it.first.atZone(zone()).toLocalDate() }.forEach { (day, all) -> found[day] = all.sumOf { it.second } / all.size }
        }
        return dates.map { it.atStartOfDay(zone()).toInstant() to (found[it] ?: 0.0) }
    }

    private fun <T : Any> over(m: Plugin, type: AggregationType<T>, from: Instant, to: Instant): T? = try {
        val ask = AggregateRecordsRequest.Builder<T>(TimeInstantRangeFilter.Builder().setStartTime(from).setEndTime(to).build()).addAggregationType(type).build()
        answer<android.health.connect.AggregateRecordsResponse<T>> { on, then -> manager(m).aggregate(ask, on, then) }.get(type)
    } catch (_: Failure) { null }

    private fun span(days: Long) = days.coerceIn(1, 3660).toInt()
    private fun seconds(at: Instant) = at.toEpochMilli() / 1000.0

    fun today(m: Plugin, of: HealthKind) = HealthEvent.Today(of, days(m, of, LocalDate.now(), false).first().second)

    fun daily(m: Plugin, of: HealthKind, count: Long, others: Boolean): HealthEvent {
        val found = days(m, of, LocalDate.now().minusDays(span(count) - 1L), others)
        return HealthEvent.Daily(of, found.map { HealthValue(seconds(it.first), it.second) })
    }

    fun entries(m: Plugin, of: HealthKind, count: Long, others: Boolean): HealthEvent {
        val kind = sortOf(of)
        val found = read(m, kind.record, back(span(count))).filter { !others || !mine(m, it) }.flatMap { r ->
            val all = kind.values(r)
            all.mapIndexed { i, x -> Triple(if (all.size == 1) r.metadata.id else "${r.metadata.id}#$i", x.first, x.second) }
        }.sortedByDescending { it.second }
        return HealthEvent.Entries(of, found.map { HealthEntry(it.first, seconds(it.second), it.third) })
    }

    fun latest(m: Plugin, of: HealthKind): HealthEvent {
        val kind = sortOf(of)
        val last = read(m, kind.record, Instant.EPOCH, most = 20).flatMap(kind.values).maxByOrNull { it.first }
        return HealthEvent.Latest(of, last?.let { HealthValue(seconds(it.first), it.second) })
    }

    fun sleep(m: Plugin, count: Long): HealthEvent {
        val names = mapOf(SleepSessionRecord.StageType.STAGE_TYPE_AWAKE to "awake", SleepSessionRecord.StageType.STAGE_TYPE_AWAKE_IN_BED to "bed",
            SleepSessionRecord.StageType.STAGE_TYPE_AWAKE_OUT_OF_BED to "awake", SleepSessionRecord.StageType.STAGE_TYPE_SLEEPING_LIGHT to "core",
            SleepSessionRecord.StageType.STAGE_TYPE_SLEEPING_DEEP to "deep", SleepSessionRecord.StageType.STAGE_TYPE_SLEEPING_REM to "rem")
        val found = read(m, SleepSessionRecord::class.java, back(span(count)), newest = false).flatMap { s ->
            if (s.stages.isEmpty()) listOf(Triple(s.startTime, s.endTime, "asleep")) else s.stages.map { Triple(it.startTime, it.endTime, names[it.type] ?: "asleep") }
        }
        return HealthEvent.Slept(found.map { HealthSleep(seconds(it.first), seconds(it.second), it.third) })
    }

    fun workouts(m: Plugin, count: Long): HealthEvent {
        val found = read(m, ExerciseSessionRecord::class.java, back(span(count)), most = 200)
        return HealthEvent.Trained(found.map { x ->
            val pauses = x.segments.filter { it.segmentType == ExerciseSegmentType.EXERCISE_SEGMENT_TYPE_PAUSE }.sumOf { it.endTime.toEpochMilli() - it.startTime.toEpochMilli() }
            HealthWorkout(
                id = x.metadata.id, sport = sport(x.exerciseType), from = seconds(x.startTime), to = seconds(x.endTime),
                kcal = (over(m, ActiveCaloriesBurnedRecord.ACTIVE_CALORIES_TOTAL, x.startTime, x.endTime)?.inCalories ?: 0.0) / 1000,
                meters = over(m, DistanceRecord.DISTANCE_TOTAL, x.startTime, x.endTime)?.inMeters ?: 0.0,
                app = app(m, x.metadata.dataOrigin.packageName),
                seconds = (x.endTime.toEpochMilli() - x.startTime.toEpochMilli() - pauses) / 1000.0,
                heart = over(m, HeartRateRecord.BPM_AVG, x.startTime, x.endTime)?.toDouble() ?: 0.0,
                heartMost = over(m, HeartRateRecord.BPM_MAX, x.startTime, x.endTime)?.toDouble() ?: 0.0,
            )
        })
    }

    fun save(m: HealthPlugin, of: HealthKind, value: Double, at: Double?): HealthEvent {
        val kind = sortOf(of)
        val make = kind.make ?: throw Failure("unavailable", "Android works this one out itself: it cannot be written.")
        val wanted = "${HEALTH}WRITE_${kind.permission}"
        if (wanted !in m.named()) throw Failure("denied", "Put \"$wanted\" under android.permissions in app.json.")
        val when_ = at?.let { Instant.ofEpochMilli((it * 1000).toLong()) } ?: Instant.now()
        answer<android.health.connect.InsertRecordsResponse> { on, then -> manager(m).insertRecords(listOf(make(value, when_, Metadata.Builder().build())), on, then) }
        // Health Connect sends no word of it, and who watches should not wait for the next look.
        android.os.Handler(android.os.Looper.getMainLooper()).post { for (w in watching.toList()) if (w.kind == of) look(m, w) }
        return HealthEvent.Saved(of)
    }

    private const val HISTORY = "${HEALTH}READ_HEALTH_DATA_HISTORY"

    private fun may(m: Plugin, permission: String) = m.context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

    /**
     * When the app was first allowed to read. Health Connect does not say, so it is noted when first seen. Removing the
     * app takes both this note and the permissions with it.
     */
    private fun firstAllowed(m: HealthPlugin): Long {
        val notes = m.context.getSharedPreferences("blood.health", Context.MODE_PRIVATE)
        val noted = notes.getLong("allowed", 0)
        if (noted != 0L) return noted
        val now = System.currentTimeMillis()
        if (m.named().any { it != HISTORY && it.startsWith("${HEALTH}READ_") && may(m, it) }) notes.edit().putLong("allowed", now).apply()
        return now
    }

    /** Without the history permission, Health Connect gives nothing from more than 30 days before the app was first allowed. */
    fun shared(m: HealthPlugin, kinds: List<HealthKind>, sleep: Boolean, workouts: Boolean): HealthEvent {
        val since = if (may(m, HISTORY)) null else (firstAllowed(m) - 30 * 86_400_000L) / 1000.0
        return HealthEvent.Shared(kinds.map { HealthReach(it, since) }, since.takeIf { sleep }, since.takeIf { workouts })
    }

    /** Asks to read what the app names, and to write only where app.json names writing too. */
    suspend fun ask(m: HealthPlugin, read: List<HealthKind>, write: List<HealthKind>, sleep: Boolean, workouts: Boolean): HealthEvent {
        val named = m.named()
        val reads = read.mapNotNull { sortFor(it)?.let { kind -> "${HEALTH}READ_${kind.permission}" } } +
            listOfNotNull("${HEALTH}READ_SLEEP".takeIf { sleep }, "${HEALTH}READ_EXERCISE".takeIf { workouts })
        reads.firstOrNull { it !in named }?.let { throw Failure("failed", "Put \"$it\" under android.permissions in app.json.") }
        val writes = write.mapNotNull { sortFor(it)?.let { kind -> "${HEALTH}WRITE_${kind.permission}" } }.filter { it in named }
        // Older than a month, and while the app is not on screen: only where app.json names them.
        val history = listOf(HISTORY, HealthNews.BACKGROUND).filter { it in named && reads.isNotEmpty() }
        // As on an iPhone, the answer does not say what was allowed.
        m.allow(*(reads + writes + history).distinct().toTypedArray())
        firstAllowed(m)
        return HealthEvent.Asked
    }

    /** Health Connect sends no word of changes, so what is newest is looked at again while the app is on screen. */
    fun watch(m: Plugin, of: HealthKind, answers: Answers<HealthEvent>) {
        sortOf(of)
        val w = Watch(answers, of)
        watching.add(w)
        answers.onStop { watching.remove(w) }
        look(m, w)
        tick(m)
    }

    private fun look(m: Plugin, w: Watch) = m.work(w.answers) {
        val kind = sortOf(w.kind)
        val now = read(m, kind.record, back(2), most = 1).firstOrNull()?.let { "${it.metadata.id} ${it.metadata.lastModifiedTime}" } ?: ""
        if (w.seen != null && w.seen != now) w.answers.send(HealthEvent.Changed(w.kind))
        w.seen = now
    }

    private fun tick(m: Plugin) {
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

    fun active(m: Plugin, on: Boolean) {
        shown = on
        if (on) for (w in watching.toList()) look(m, w)
    }

    private fun app(m: Plugin, id: String) = try {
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
