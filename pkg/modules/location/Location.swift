import CoreLocation

final class LocationModule: Module, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var once: [Call] = [], watching: [UInt64: Call] = [:], compass: [UInt64: Call] = [:]

    override func setup() {
        manager.delegate = self
        on("once", waiting: { [unowned self] call in
            try await allow()
            once.append(call)
            manager.requestLocation()
        })
        on("watch", waiting: { [unowned self] call in
            // Open right away, so that a stop during the permission question counts.
            var open = true
            call.onStop = { [unowned self] in
                open = false
                watching[call.id] = nil
                if watching.isEmpty { manager.stopUpdatingLocation() }
            }
            let meters = call.args.num()
            try await allow()
            guard open else { return }
            manager.distanceFilter = meters > 0 ? meters : kCLDistanceFilterNone
            watching[call.id] = call
            manager.startUpdatingLocation()
        })
        on("compass") { [unowned self] call in
            guard CLLocationManager.headingAvailable() else { throw Failure(.unavailable, "This device has no compass.") }
            compass[call.id] = call
            call.onStop = { [unowned self] in
                compass[call.id] = nil
                if compass.isEmpty { manager.stopUpdatingHeading() }
            }
            manager.startUpdatingHeading()
        }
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
            for call in once + watching.values {
                call.reply("at") {
                    for x in [p.coordinate.latitude, p.coordinate.longitude, p.horizontalAccuracy, p.altitude, p.speed, p.course] { $0.num(x) }
                    $0.date(p.timestamp)
                }
            }
            once = []
        }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading heading: CLHeading) {
        MainActor.assumeIsolated { for call in compass.values { call.reply("heading") { $0.num(heading.trueHeading >= 0 ? heading.trueHeading : heading.magneticHeading) } } }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        MainActor.assumeIsolated {
            // "Unknown for now": it keeps trying.
            if (error as? CLError)?.code == .locationUnknown, once.isEmpty { return }
            for call in once + watching.values { call.fail(error) }
            once = []
        }
    }
}
