import HealthKit

final class HealthPlugin: Plugin, HealthCalls {
    let store = HKHealthStore()
    /// What `sync` and `wakeOn` have running, one behind the other (HealthSync.swift, HealthNews.swift).
    var syncing: Task<HealthEvent, Error>?
    var looking: Task<Void, Never>?
    var observing: HKObserverQuery?
    /// The newest place read in each followed kind's changes, kept once the app has handled them.
    var seen: [HealthKind: HKQueryAnchor] = [:]

    /// What Health calls each of `health.Kind`, with the unit its `unit` names. A kind without a line here does not compile.
    private nonisolated static func about(_ kind: HealthKind) -> (HKQuantityTypeIdentifier, HKUnit) {
        switch kind {
        case .steps: (.stepCount, .count())
        case .distance: (.distanceWalkingRunning, .meter())
        case .flights: (.flightsClimbed, .count())
        case .activeEnergy: (.activeEnergyBurned, .kilocalorie())
        case .restingEnergy: (.basalEnergyBurned, .kilocalorie())
        case .exerciseMinutes: (.appleExerciseTime, .minute())
        case .heartRate: (.heartRate, .count().unitDivided(by: .minute()))
        case .restingHeartRate: (.restingHeartRate, .count().unitDivided(by: .minute()))
        case .heartRateVariability: (.heartRateVariabilitySDNN, .secondUnit(with: .milli))
        case .bloodOxygen: (.oxygenSaturation, .percent())
        case .breathingRate: (.respiratoryRate, .count().unitDivided(by: .minute()))
        case .weight: (.bodyMass, .gramUnit(with: .kilo))
        case .height: (.height, .meter())
        case .bodyFat: (.bodyFatPercentage, .percent())
        case .bodyTemperature: (.bodyTemperature, .degreeCelsius())
        case .bloodGlucose: (.bloodGlucose, .gramUnit(with: .milli).unitDivided(by: .literUnit(with: .deci)))
        case .water: (.dietaryWater, .literUnit(with: .milli))
        case .caffeine: (.dietaryCaffeine, .gramUnit(with: .milli))
        case .calories: (.dietaryEnergyConsumed, .kilocalorie())
        case .protein: (.dietaryProtein, .gram())
        case .carbs: (.dietaryCarbohydrates, .gram())
        case .fat: (.dietaryFatTotal, .gram())
        case .fiber: (.dietaryFiber, .gram())
        case .sugar: (.dietarySugar, .gram())
        case .saturatedFat: (.dietaryFatSaturated, .gram())
        case .monounsaturatedFat: (.dietaryFatMonounsaturated, .gram())
        case .polyunsaturatedFat: (.dietaryFatPolyunsaturated, .gram())
        case .cholesterol: (.dietaryCholesterol, .gramUnit(with: .milli))
        case .sodium: (.dietarySodium, .gramUnit(with: .milli))
        case .potassium: (.dietaryPotassium, .gramUnit(with: .milli))
        case .calcium: (.dietaryCalcium, .gramUnit(with: .milli))
        case .iron: (.dietaryIron, .gramUnit(with: .milli))
        case .magnesium: (.dietaryMagnesium, .gramUnit(with: .milli))
        case .phosphorus: (.dietaryPhosphorus, .gramUnit(with: .milli))
        case .zinc: (.dietaryZinc, .gramUnit(with: .milli))
        case .copper: (.dietaryCopper, .gramUnit(with: .milli))
        case .manganese: (.dietaryManganese, .gramUnit(with: .milli))
        case .selenium: (.dietarySelenium, .gramUnit(with: .micro))
        case .vitaminA: (.dietaryVitaminA, .gramUnit(with: .micro))
        case .vitaminC: (.dietaryVitaminC, .gramUnit(with: .milli))
        case .vitaminD: (.dietaryVitaminD, .gramUnit(with: .micro))
        case .vitaminE: (.dietaryVitaminE, .gramUnit(with: .milli))
        case .vitaminK: (.dietaryVitaminK, .gramUnit(with: .micro))
        case .thiamin: (.dietaryThiamin, .gramUnit(with: .milli))
        case .riboflavin: (.dietaryRiboflavin, .gramUnit(with: .milli))
        case .niacin: (.dietaryNiacin, .gramUnit(with: .milli))
        case .pantothenicAcid: (.dietaryPantothenicAcid, .gramUnit(with: .milli))
        case .vitaminB6: (.dietaryVitaminB6, .gramUnit(with: .milli))
        case .folate: (.dietaryFolate, .gramUnit(with: .micro))
        case .vitaminB12: (.dietaryVitaminB12, .gramUnit(with: .micro))
        case .cyclingDistance: (.distanceCycling, .meter())
        case .swimmingDistance: (.distanceSwimming, .meter())
        }
    }
    struct Kind {
        let name: HealthKind
        var type: HKQuantityType { HKQuantityType(HealthPlugin.about(name).0) }
        var unit: HKUnit { HealthPlugin.about(name).1 }
        var adds: Bool { type.aggregationStyle == .cumulative }
        init(_ name: HealthKind) { self.name = name }
        /// Percentages are 0 to 100 in Blood and 0 to 1 in HealthKit.
        var scale: Double { unit == .percent() ? 100 : 1 }
        func amount(_ s: HKStatistics?) -> Double { ((adds ? s?.sumQuantity() : s?.averageQuantity())?.doubleValue(for: unit) ?? 0) * scale }
    }

    // What woke a closed app has to be asked for again before it has finished starting.
    override func setup() { observe() }
    // Vein Go: the system would go on waking it for a project that is closed.
    override func end() { stopWaking() }

    /// Whether the app was signed to use Health. A build on a developer's phone carries the profile it was signed with, and
    /// `vein` leaves Health out when no profile has it. An app from the store carries none, and was checked by Apple.
    private static let allowed: Bool = {
        guard let file = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"), let data = try? Data(contentsOf: file) else { return true }
        return data.range(of: Data("com.apple.developer.healthkit".utf8)) != nil
    }()

    /// Runs what needs Health, and says what HealthKit's refusals mean.
    func health<T>(_ body: () async throws -> T) async throws -> T {
        guard HKHealthStore.isHealthDataAvailable() else { throw Failure(.unavailable, "This device has no Health.") }
        do { return try await body() } catch let error as HKError {
            switch error.code {
            case .errorAuthorizationDenied, .errorAuthorizationNotDetermined: throw Failure(.denied, "Health has not been asked for this yet, or the answer was no.")
            case .errorHealthDataUnavailable, .errorDatabaseInaccessible: throw Failure(.unavailable, error.localizedDescription)
            default: throw error
            }
        }
    }

    func here() async throws -> HealthEvent {
        .here(!HKHealthStore.isHealthDataAvailable() ? .noneHere : HealthPlugin.allowed ? .yes : .notSetUp)
    }

    func ask(read: [HealthKind], write: [HealthKind], sleep: Bool, workouts: Bool) async throws -> HealthEvent {
        try await health {
            var types = Set<HKObjectType>(read.map { Kind($0).type })
            // Apple's exercise minutes are Apple's to write: asking to write them ends the app.
            let written = Set<HKSampleType>(write.filter { $0 != .exerciseMinutes }.map { Kind($0).type })
            if sleep { types.insert(HKCategoryType(.sleepAnalysis)) }
            if workouts { types.insert(HKObjectType.workoutType()) }
            // Without the permission in its signature the question never comes up.
            guard HealthPlugin.allowed else { throw Failure(.unavailable, "This build of the app cannot use Health.") }
            try await store.requestAuthorization(toShare: written, read: types)
            return .asked
        }
    }

    func shared(kinds: [HealthKind], sleep: Bool, workouts: Bool) async throws -> HealthEvent {
        try await health {
            let asleep = HKCategoryType(.sleepAnalysis), trained = HKObjectType.workoutType()
            var types = Set<HKObjectType>(kinds.map { Kind($0).type })
            if sleep { types.insert(asleep) }
            if workouts { types.insert(trained) }
            // Before iOS 27 a person shared all of a kind or none of it.
            var found: [HKObjectType: Date] = [:]
            #if compiler(>=6.4)
            if #available(iOS 27.0, *), !types.isEmpty { found = try await store.earliestAuthorizedSampleDate(for: types) }
            #endif
            let since = { (type: HKObjectType) in found[type]?.timeIntervalSince1970 }
            return .shared(kinds: kinds.map { HealthReach(kind: $0, since: since(Kind($0).type)) },
                           sleep: sleep ? since(asleep) : nil, workouts: workouts ? since(trained) : nil)
        }
    }

    func today(kind: HealthKind) async throws -> HealthEvent {
        try await health {
            let found = try await days(Kind(kind), from: Calendar.current.startOfDay(for: .now))
            return .today(kind: kind, value: found.first?.1 ?? 0)
        }
    }

    func daily(kind: HealthKind, days count: Int, others: Bool) async throws -> HealthEvent {
        try await health {
            let back = max(1, count) - 1
            let start = Calendar.current.date(byAdding: .day, value: -back, to: Calendar.current.startOfDay(for: .now))!
            let found = try await days(Kind(kind), from: start, others: others)
            return .daily(kind: kind, days: found.map { HealthValue(at: $0.0.timeIntervalSince1970, value: $0.1) })
        }
    }

    func entries(kind name: HealthKind, days count: Int, others: Bool) async throws -> HealthEvent {
        try await health {
            let kind = Kind(name), start = Calendar.current.date(byAdding: .day, value: -max(1, count), to: .now)
            let found = try await HKSampleQueryDescriptor(predicates: [.quantitySample(type: kind.type, predicate: HealthPlugin.since(start, others: others))], sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)]).result(for: store)
            return .entries(kind: name, all: found.map { HealthEntry(id: $0.uuid.uuidString, at: $0.startDate.timeIntervalSince1970, value: $0.quantity.doubleValue(for: kind.unit) * kind.scale) })
        }
    }

    func latest(kind name: HealthKind) async throws -> HealthEvent {
        try await health {
            let kind = Kind(name)
            let last = try await HKSampleQueryDescriptor(predicates: [.quantitySample(type: kind.type)], sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)], limit: 1).result(for: store).first
            return .latest(kind: name, value: last.map { HealthValue(at: $0.endDate.timeIntervalSince1970, value: $0.quantity.doubleValue(for: kind.unit) * kind.scale) })
        }
    }

    func sleep(days count: Int) async throws -> HealthEvent {
        try await health {
            let start = Calendar.current.date(byAdding: .day, value: -max(1, count), to: .now)
            let recent = HKQuery.predicateForSamples(withStart: start, end: nil)
            let found = try await HKSampleQueryDescriptor(predicates: [.categorySample(type: HKCategoryType(.sleepAnalysis), predicate: recent)], sortDescriptors: [SortDescriptor(\.startDate)]).result(for: store)
            let stages: [HKCategoryValueSleepAnalysis: String] = [.inBed: "bed", .awake: "awake", .asleepCore: "core", .asleepDeep: "deep", .asleepREM: "rem"]
            return .slept(found.map { s in
                HealthSleep(from: s.startDate.timeIntervalSince1970, to: s.endDate.timeIntervalSince1970,
                            stage: HKCategoryValueSleepAnalysis(rawValue: s.value).flatMap { stages[$0] } ?? "asleep")
            })
        }
    }

    func workouts(days count: Int) async throws -> HealthEvent {
        try await health {
            let start = Calendar.current.date(byAdding: .day, value: -max(1, count), to: .now)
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
            let sports: [HKWorkoutActivityType: String] = [.running: "running", .walking: "walking", .hiking: "hiking", .cycling: "cycling", .swimming: "swimming", .rowing: "rowing", .elliptical: "elliptical", .stairClimbing: "stairs", .stairs: "stairs", .stepTraining: "stairs", .traditionalStrengthTraining: "strength", .functionalStrengthTraining: "functional strength", .highIntensityIntervalTraining: "intervals", .crossTraining: "cross training", .mixedCardio: "cardio", .yoga: "yoga", .pilates: "pilates", .coreTraining: "core", .flexibility: "stretching", .cooldown: "cooldown", .jumpRope: "jump rope", .boxing: "boxing", .kickboxing: "boxing", .climbing: "climbing", .soccer: "soccer", .basketball: "basketball", .tennis: "tennis", .golf: "golf", .downhillSkiing: "skiing", .crossCountrySkiing: "skiing", .snowboarding: "snowboarding"]
            let far: [HKQuantityTypeIdentifier] = [.distanceWalkingRunning, .distanceCycling, .distanceSwimming, .distanceDownhillSnowSports]
            return .trained(zip(found, hearts).map { x, heart in
                HealthWorkout(id: x.uuid.uuidString, sport: sports[x.workoutActivityType] ?? "other", from: x.startDate.timeIntervalSince1970, to: x.endDate.timeIntervalSince1970,
                              kcal: x.statistics(for: HKQuantityType(.activeEnergyBurned))?.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? 0,
                              meters: far.compactMap { x.statistics(for: HKQuantityType($0))?.sumQuantity()?.doubleValue(for: .meter()) }.first ?? 0,
                              app: x.sourceRevision.source.name, seconds: x.duration, heart: heart.0, heartMost: heart.1)
            })
        }
    }

    func save(kind name: HealthKind, value: Double, at: Double?) async throws -> HealthEvent {
        try await health {
            let kind = Kind(name), when = at.map { Date(timeIntervalSince1970: $0) } ?? .now
            try await store.save(HKQuantitySample(type: kind.type, quantity: HKQuantity(unit: kind.unit, doubleValue: value / kind.scale), start: when, end: when))
            return .saved(name)
        }
    }

    func watch(kind name: HealthKind, answers: Answers<HealthEvent>) async throws {
        try await health {
            // The first answer only says that it is watching.
            var first = true
            let query = HKObserverQuery(sampleType: Kind(name).type, predicate: nil) { _, done, error in
                Task { @MainActor in
                    if let error { answers.fail(error) } else if !first { answers.send(.changed(name)) }
                    first = false
                    done()
                }
            }
            store.execute(query)
            answers.onStop { [store] in store.stop(query) }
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
            predicate: .quantitySample(type: kind.type, predicate: HealthPlugin.since(start, others: others)),
            options: kind.adds ? .cumulativeSum : .discreteAverage, anchorDate: start, intervalComponents: DateComponents(day: 1)).result(for: store)
        var all: [(Date, Double)] = [], day = start
        while day <= .now {
            all.append((day, kind.amount(found.statistics(for: day))))
            day = Calendar.current.date(byAdding: .day, value: 1, to: day)!
        }
        return all
    }
}
