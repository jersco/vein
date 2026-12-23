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

    override func setup() {
        func on(_ name: String, _ body: @escaping (Call) async throws -> Void) {
            self.on(name, waiting: { call in
                guard HKHealthStore.isHealthDataAvailable() else { throw Failure(.unavailable, "This device has no Health.") }
                do { try await body(call) } catch let error as HKError {
                    switch error.code {
                    case .errorAuthorizationDenied, .errorAuthorizationNotDetermined: throw Failure(.denied, "Health has not allowed this. Call health.ask first.")
                    case .errorHealthDataUnavailable, .errorDatabaseInaccessible: throw Failure(.unavailable, error.localizedDescription)
                    default: throw error
                    }
                }
            })
        }
        self.on("here") { $0.reply("here") { $0.flag(HKHealthStore.isHealthDataAvailable()) } }
        on("ask") { [unowned self] call in
            var read = Set<HKObjectType>(call.args.list { Kind(call.args.int()).type })
            let write = Set<HKSampleType>(call.args.list { Kind(call.args.int()).type })
            if call.args.flag() { read.insert(HKCategoryType(.sleepAnalysis)) }
            if call.args.flag() { read.insert(HKObjectType.workoutType()) }
            try await store.requestAuthorization(toShare: write, read: read)
            call.reply("asked")
        }
        on("today") { [unowned self] call in
            let kind = Kind(call.args.int()), start = Calendar.current.startOfDay(for: .now)
            let found = try await days(kind, from: start)
            call.reply("today") { $0.int(kind.number); $0.num(found.first?.1 ?? 0) }
        }
        on("daily") { [unowned self] call in
            let kind = Kind(call.args.int()), back = max(1, call.args.int()) - 1
            let start = Calendar.current.date(byAdding: .day, value: -back, to: Calendar.current.startOfDay(for: .now))!
            let found = try await days(kind, from: start)
            call.reply("daily") { $0.int(kind.number); $0.list(found) { $0.date($1.0); $0.num($1.1) } }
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
            call.reply("trained") {
                $0.list(found) { w, x in
                    let sports: [HKWorkoutActivityType: String] = [.running: "running", .walking: "walking", .hiking: "hiking", .cycling: "cycling", .swimming: "swimming", .rowing: "rowing", .elliptical: "elliptical", .stairClimbing: "stairs", .traditionalStrengthTraining: "strength", .functionalStrengthTraining: "strength", .highIntensityIntervalTraining: "intervals", .yoga: "yoga", .pilates: "pilates", .coreTraining: "core"]
                    let far: [HKQuantityTypeIdentifier] = [.distanceWalkingRunning, .distanceCycling, .distanceSwimming]
                    w.text(x.uuid.uuidString); w.text(sports[x.workoutActivityType] ?? "other"); w.date(x.startDate); w.date(x.endDate)
                    w.num(x.statistics(for: HKQuantityType(.activeEnergyBurned))?.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? 0)
                    w.num(far.compactMap { x.statistics(for: HKQuantityType($0))?.sumQuantity()?.doubleValue(for: .meter()) }.first ?? 0)
                    w.text(x.sourceRevision.source.name)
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

    private func days(_ kind: Kind, from start: Date) async throws -> [(Date, Double)] {
        let found = try await HKStatisticsCollectionQueryDescriptor(
            predicate: .quantitySample(type: kind.type, predicate: HKQuery.predicateForSamples(withStart: start, end: nil)),
            options: kind.adds ? .cumulativeSum : .discreteAverage, anchorDate: start, intervalComponents: DateComponents(day: 1)).result(for: store)
        var all: [(Date, Double)] = [], day = start
        while day <= .now {
            all.append((day, kind.amount(found.statistics(for: day))))
            day = Calendar.current.date(byAdding: .day, value: 1, to: day)!
        }
        return all
    }
}
