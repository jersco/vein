import CoreLocation

final class LocationPlugin: Plugin, LocationCalls, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var waiting: [CheckedContinuation<LocationEvent, Error>] = []
    private var watching: [UUID: Answers<LocationEvent>] = [:], compasses: [UUID: Answers<LocationEvent>] = [:]

    override func setup() { manager.delegate = self }

    func once() async throws -> LocationEvent {
        try await allow()
        return try await withCheckedThrowingContinuation {
            waiting.append($0)
            manager.requestLocation()
        }
    }
    func watch(meters: Double, answers: Answers<LocationEvent>) async throws {
        let id = UUID()
        var open = true
        answers.onStop { [unowned self] in
            open = false
            watching[id] = nil
            if watching.isEmpty { manager.stopUpdatingLocation() }
        }
        try await allow()
        // A stop during the permission question counts.
        guard open else { return }
        manager.distanceFilter = meters > 0 ? meters : kCLDistanceFilterNone
        watching[id] = answers
        manager.startUpdatingLocation()
    }
    func compass(answers: Answers<LocationEvent>) throws {
        guard CLLocationManager.headingAvailable() else { throw Failure(.unavailable, "This device has no compass.") }
        let id = UUID()
        compasses[id] = answers
        answers.onStop { [unowned self] in
            compasses[id] = nil
            if compasses.isEmpty { manager.stopUpdatingHeading() }
        }
        manager.startUpdatingHeading()
    }

    private func allow() async throws {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
            while manager.authorizationStatus == .notDetermined { try await Task.sleep(for: .milliseconds(100)) }
        }
        guard [.authorizedWhenInUse, .authorizedAlways].contains(manager.authorizationStatus) else { throw Failure(.denied, "The app may not use your location.") }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations places: [CLLocation]) {
        MainActor.assumeIsolated {
            guard let p = places.last else { return }
            let here = LocationEvent.at(LocationPlace(latitude: p.coordinate.latitude, longitude: p.coordinate.longitude, accuracy: p.horizontalAccuracy, altitude: p.altitude, speed: p.speed, course: p.course, time: p.timestamp.timeIntervalSince1970))
            for one in waiting { one.resume(returning: here) }
            for answers in watching.values { answers.send(here) }
            waiting = []
        }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading heading: CLHeading) {
        MainActor.assumeIsolated { for answers in compasses.values { answers.send(.heading(heading.trueHeading >= 0 ? heading.trueHeading : heading.magneticHeading)) } }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        MainActor.assumeIsolated {
            // "Unknown for now": it keeps trying.
            if (error as? CLError)?.code == .locationUnknown, waiting.isEmpty { return }
            for one in waiting { one.resume(throwing: error) }
            for answers in watching.values { answers.fail(error) }
            waiting = []
        }
    }
}
