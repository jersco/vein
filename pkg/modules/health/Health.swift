import HealthKit

final class HealthModule: Module {
    private let store = HKHealthStore()

    // In the order of `health.Kind`, with the units its `unit` names.
    private nonisolated static let kinds: [(HKQuantityTypeIdentifier, HKUnit)] = [
        (.stepCount, .count()), (.distanceWalkingRunning, .meter()), (.flightsClimbed, .count()), (.activeEnergyBurned, .kilocalorie()),
        (.basalEnergyBurned, .kilocalorie()), (.appleExerciseTime, .minute()), (.heartRate, .count().unitDivided(by: .minute())),
        (.restingHeartRate, .count().unitDivided(by: .minute())), (.heartRateVariabilitySDNN, .secondUnit(with: .milli)), (.oxygenSaturation, .percent()),
        (.respiratoryRate, .count().unitDivided(by: .minute())), (.bodyMass, .gramUnit(with: .kilo)), (.height, .meter()), (.bodyFatPercentage, .percent()),
        (.bodyTemperature, .degreeCelsius()), (.bloodGlucose, .gramUnit(with: .milli).unitDivided(by: .literUnit(with: .deci))),
        (.dietaryWater, .literUnit(with: .milli)), (.dietaryCaffeine, .gramUnit(with: .milli)), (.dietaryEnergyConsumed, .kilocalorie()),
        (.dietaryProtein, .gram()), (.dietaryCarbohydrates, .gram()), (.dietaryFatTotal, .gram()),
        (.dietaryFiber, .gram()), (.dietarySugar, .gram()), (.dietaryFatSaturated, .gram()),
        (.dietaryFatMonounsaturated, .gram()), (.dietaryFatPolyunsaturated, .gram()), (.dietaryCholesterol, .gramUnit(with: .milli)),
        (.dietarySodium, .gramUnit(with: .milli)), (.dietaryPotassium, .gramUnit(with: .milli)), (.dietaryCalcium, .gramUnit(with: .milli)),
        (.dietaryIron, .gramUnit(with: .milli)), (.dietaryMagnesium, .gramUnit(with: .milli)), (.dietaryPhosphorus, .gramUnit(with: .milli)),
        (.dietaryZinc, .gramUnit(with: .milli)), (.dietaryCopper, .gramUnit(with: .milli)), (.dietaryManganese, .gramUnit(with: .milli)),
        (.dietarySelenium, .gramUnit(with: .micro)), (.dietaryVitaminA, .gramUnit(with: .micro)), (.dietaryVitaminC, .gramUnit(with: .milli)),
        (.dietaryVitaminD, .gramUnit(with: .micro)), (.dietaryVitaminE, .gramUnit(with: .milli)), (.dietaryVitaminK, .gramUnit(with: .micro)),
        (.dietaryThiamin, .gramUnit(with: .milli)), (.dietaryRiboflavin, .gramUnit(with: .milli)), (.dietaryNiacin, .gramUnit(with: .milli)),
        (.dietaryPantothenicAcid, .gramUnit(with: .milli)), (.dietaryVitaminB6, .gramUnit(with: .milli)), (.dietaryFolate, .gramUnit(with: .micro)),
        (.dietaryVitaminB12, .gramUnit(with: .micro)), (.distanceCycling, .meter()), (.distanceSwimming, .meter()),
    ]
    private struct Kind {
        let number: Int
        var type: HKQuantityType { HKQuantityType(HealthModule.kinds[number].0) }
        var unit: HKUnit { HealthModule.kinds[number].1 }
        var adds: Bool { type.aggregationStyle == .cumulative }
        init(_ n: Int) { number = min(max(0, n), HealthModule.kinds.count - 1) }
        /// Percentages are 0 to 100 in Blood and 0 to 1 in HealthKit.
        var scale: Double { unit == .percent() ? 100 : 1 }
        func amount(_ s: HKStatistics?) -> Double { ((adds ? s?.sumQuantity() : s?.averageQuantity())?.doubleValue(for: unit) ?? 0) * scale }
    }

    /// Whether the app was signed to use Health. A build on a developer's phone carries the profile it was signed with, and
    /// `vein` leaves Health out when no profile has it. An app from the store carries none, and was checked by Apple.
    private static let allowed: Bool = {
        guard let file = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"), let data = try? Data(contentsOf: file) else { return true }
        return data.range(of: Data("com.apple.developer.healthkit".utf8)) != nil
    }()

    override func setup() {
        func on(_ name: String, _ body: @escaping (Call) async throws -> Void) {
            self.on(name, waiting: { call in
                guard HKHealthStore.isHealthDataAvailable() else { throw Failure(.unavailable, "This device has no Health.") }
                do { try await body(call) } catch let error as HKError {
                    switch error.code {
                    case .errorAuthorizationDenied, .errorAuthorizationNotDetermined: throw Failure(.denied, "Health has not been asked for this yet, or the answer was no.")
                    case .errorHealthDataUnavailable, .errorDatabaseInaccessible: throw Failure(.unavailable, error.localizedDescription)
                    default: throw error
                    }
                }
            })
        }
        self.on("here") { $0.reply("here") { $0.flag(HKHealthStore.isHealthDataAvailable() && HealthModule.allowed) } }
        on("ask") { [unowned self] call in
            var read = Set<HKObjectType>(call.args.list { Kind(call.args.int()).type })
            let write = Set<HKSampleType>(call.args.list { Kind(call.args.int()).type })
            if call.args.flag() { read.insert(HKCategoryType(.sleepAnalysis)) }
            if call.args.flag() { read.insert(HKObjectType.workoutType()) }
            // Without the permission in its signature the question never comes up.
            guard HealthModule.allowed else { throw Failure(.unavailable, "This build of the app cannot use Health.") }
            try await store.requestAuthorization(toShare: write, read: read)
            call.reply("asked")
        }
        on("today") { [unowned self] call in
            let kind = Kind(call.args.int()), start = Calendar.current.startOfDay(for: .now)
            let found = try await days(kind, from: start)
            call.reply("today") { $0.int(kind.number); $0.num(found.first?.1 ?? 0) }
        }
        on("daily") { [unowned self] call in
            let kind = Kind(call.args.int()), back = max(1, call.args.int()) - 1, others = call.args.flag()
            let start = Calendar.current.date(byAdding: .day, value: -back, to: Calendar.current.startOfDay(for: .now))!
            let found = try await days(kind, from: start, others: others)
            call.reply("daily") { $0.int(kind.number); $0.list(found) { $0.date($1.0); $0.num($1.1) } }
        }
        on("entries") { [unowned self] call in
            let kind = Kind(call.args.int()), back = max(1, call.args.int()), others = call.args.flag()
            let start = Calendar.current.date(byAdding: .day, value: -back, to: .now)
            let found = try await HKSampleQueryDescriptor(predicates: [.quantitySample(type: kind.type, predicate: HealthModule.since(start, others: others))], sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)]).result(for: store)
            call.reply("entries") { $0.int(kind.number); $0.list(found) { $0.text($1.uuid.uuidString); $0.date($1.startDate); $0.num($1.quantity.doubleValue(for: kind.unit) * kind.scale) } }
        }
        on("latest") { [unowned self] call in
            let kind = Kind(call.args.int())
            let last = try await HKSampleQueryDescriptor(predicates: [.quantitySample(type: kind.type)], sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)], limit: 1).result(for: store).first
            call.reply("latest") {
                $0.int(kind.number)
                $0.flag(last != nil)
                if let last { $0.date(last.endDate); $0.num(last.quantity.doubleValue(for: kind.unit) * kind.scale) }
            }
        }
        on("sleep") { [unowned self] call in
            let start = Calendar.current.date(byAdding: .day, value: -max(1, call.args.int()), to: .now)
            let recent = HKQuery.predicateForSamples(withStart: start, end: nil)
            let found = try await HKSampleQueryDescriptor(predicates: [.categorySample(type: HKCategoryType(.sleepAnalysis), predicate: recent)], sortDescriptors: [SortDescriptor(\.startDate)]).result(for: store)
            call.reply("slept") {
                $0.list(found) { w, s in
                    w.date(s.startDate)
                    w.date(s.endDate)
                    let stages: [HKCategoryValueSleepAnalysis: String] = [.inBed: "bed", .awake: "awake", .asleepCore: "core", .asleepDeep: "deep", .asleepREM: "rem"]
                    w.text(HKCategoryValueSleepAnalysis(rawValue: s.value).flatMap { stages[$0] } ?? "asleep")
                }
            }
        }
        on("workouts") { [unowned self] call in
            let start = Calendar.current.date(byAdding: .day, value: -max(1, call.args.int()), to: .now)
            let recent = HKQuery.predicateForSamples(withStart: start, end: nil)
            let found = try await HKSampleQueryDescriptor(predicates: [.workout(recent)], sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)]).result(for: store)
            // An app may have saved the heart rate beside the workout instead of in it.
            var hearts: [(Double, Double)] = []
            let beats = HKQuantityType(.heartRate), rate = HKUnit.count().unitDivided(by: .minute())
            for x in found {
                var heart = x.statistics(for: beats)
                if heart?.averageQuantity() == nil {
                    heart = try? await HKStatisticsQueryDescriptor(predicate: .quantitySample(type: beats, predicate: HKQuery.predicateForSamples(withStart: x.startDate, end: x.endDate)), options: [.discreteAverage, .discreteMax]).result(for: store)
                }
                hearts.append((heart?.averageQuantity()?.doubleValue(for: rate) ?? 0, heart?.maximumQuantity()?.doubleValue(for: rate) ?? 0))
            }
            call.reply("trained") {
                var next = hearts.makeIterator()
                $0.list(found) { w, x in
                    let sports: [HKWorkoutActivityType: String] = [.running: "running", .walking: "walking", .hiking: "hiking", .cycling: "cycling", .swimming: "swimming", .rowing: "rowing", .elliptical: "elliptical", .stairClimbing: "stairs", .stairs: "stairs", .stepTraining: "stairs", .traditionalStrengthTraining: "strength", .functionalStrengthTraining: "functional strength", .highIntensityIntervalTraining: "intervals", .crossTraining: "cross training", .mixedCardio: "cardio", .yoga: "yoga", .pilates: "pilates", .coreTraining: "core", .flexibility: "stretching", .cooldown: "cooldown", .jumpRope: "jump rope", .boxing: "boxing", .kickboxing: "boxing", .climbing: "climbing", .soccer: "soccer", .basketball: "basketball", .tennis: "tennis", .golf: "golf", .downhillSkiing: "skiing", .crossCountrySkiing: "skiing", .snowboarding: "snowboarding"]
                    let far: [HKQuantityTypeIdentifier] = [.distanceWalkingRunning, .distanceCycling, .distanceSwimming, .distanceDownhillSnowSports]
                    w.text(x.uuid.uuidString); w.text(sports[x.workoutActivityType] ?? "other"); w.date(x.startDate); w.date(x.endDate)
                    w.num(x.statistics(for: HKQuantityType(.activeEnergyBurned))?.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? 0)
                    w.num(far.compactMap { x.statistics(for: HKQuantityType($0))?.sumQuantity()?.doubleValue(for: .meter()) }.first ?? 0)
                    w.text(x.sourceRevision.source.name)
                    let heart = next.next() ?? (0, 0)
                    w.num(x.duration); w.num(heart.0); w.num(heart.1)
                }
            }
        }
        on("save") { [unowned self] call in
            let kind = Kind(call.args.int()), now = Date.now
            try await store.save(HKQuantitySample(type: kind.type, quantity: HKQuantity(unit: kind.unit, doubleValue: call.args.num() / kind.scale), start: now, end: now))
            call.reply("saved") { $0.int(kind.number) }
        }
        on("watch") { [unowned self] call in
            let kind = Kind(call.args.int())
            // The first answer only says that it is watching.
            var first = true
            let query = HKObserverQuery(sampleType: kind.type, predicate: nil) { _, done, error in
                Task { @MainActor in
                    if let error { call.fail(error) } else if !first { call.reply("changed") { $0.int(kind.number) } }
                    first = false
                    done()
                }
            }
            call.onStop = { [store] in store.stop(query) }
            store.execute(query)
        }
    }

    /// What was written since `start`, or only what other apps wrote.
    private static func since(_ start: Date?, others: Bool) -> NSPredicate {
        let recent = HKQuery.predicateForSamples(withStart: start, end: nil)
        if !others { return recent }
        return NSCompoundPredicate(andPredicateWithSubpredicates: [recent, NSCompoundPredicate(notPredicateWithSubpredicate: HKQuery.predicateForObjects(from: HKSource.default()))])
    }

    private func days(_ kind: Kind, from start: Date, others: Bool = false) async throws -> [(Date, Double)] {
        let found = try await HKStatisticsCollectionQueryDescriptor(
            predicate: .quantitySample(type: kind.type, predicate: HealthModule.since(start, others: others)),
            options: kind.adds ? .cumulativeSum : .discreteAverage, anchorDate: start, intervalComponents: DateComponents(day: 1)).result(for: store)
        var all: [(Date, Double)] = [], day = start
        while day <= .now {
            all.append((day, kind.amount(found.statistics(for: day))))
            day = Calendar.current.date(byAdding: .day, value: 1, to: day)!
        }
        return all
    }
}
