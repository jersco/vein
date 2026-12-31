import CoreLocation
import MapKit
import UIKit

final class LocationPlugin: Plugin, LocationCalls, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var waiting: [(CheckedContinuation<LocationEvent, Error>, CLLocationAccuracy)] = []
    private var watching: [UUID: (Answers<LocationEvent>, CLLocationAccuracy)] = [:], compasses: [UUID: Answers<LocationEvent>] = [:]

    /** Watches the screen being turned, while there is a compass. */
    private var turning: NSKeyValueObservation?

    override func setup() { manager.delegate = self }

    func here() async throws -> LocationEvent { .here(await Self.here()) }
    func access() async throws -> LocationEvent { .access(Self.access(manager)) }

    // `trip` answers these two as well.
    static func here() async -> NativeHere {
        // Apple warns off asking this on the main thread.
        await Task.detached { CLLocationManager.locationServicesEnabled() }.value ? .yes : .turnedOff
    }
    static func access(_ manager: CLLocationManager) -> NativeAccess {
        switch manager.authorizationStatus {
        case .notDetermined: .canAsk
        case .authorizedWhenInUse, .authorizedAlways: manager.accuracyAuthorization == .fullAccuracy ? .allowed : .partly
        case .restricted: .forbidden
        default: .settingsOnly
        }
    }
    func ask() async throws -> LocationEvent {
        // It throws where the answer is no, which `access` says better.
        try? await allow()
        return try await access()
    }

    func once(accuracy: LocationAccuracy) async throws -> LocationEvent {
        try await allow()
        return try await withCheckedThrowingContinuation {
            waiting.append(($0, Self.meters(accuracy)))
            aim()
            manager.requestLocation()
        }
    }
    func last() async throws -> LocationEvent {
        try await allow()
        guard let p = manager.location else { throw Failure(.missing, "This phone remembers no place yet.") }
        return Self.at(p)
    }
    // One manager serves every call, so it is set to the most exact that any of them asks for: the smallest number.
    private func aim() {
        if let most = (waiting.map(\.1) + watching.values.map(\.1)).min() { manager.desiredAccuracy = most }
    }
    private static func meters(_ accuracy: LocationAccuracy) -> CLLocationAccuracy {
        switch accuracy {
        case .lowest: kCLLocationAccuracyThreeKilometers
        case .low: kCLLocationAccuracyKilometer
        case .balanced: kCLLocationAccuracyHundredMeters
        case .high: kCLLocationAccuracyNearestTenMeters
        case .highest: kCLLocationAccuracyBest
        case .bestForNavigation: kCLLocationAccuracyBestForNavigation
        }
    }
    func watch(meters: Double, accuracy: LocationAccuracy, answers: Answers<LocationEvent>) async throws {
        let id = UUID()
        var open = true
        answers.onStop { [unowned self] in
            open = false
            watching[id] = nil
            if watching.isEmpty { manager.stopUpdatingLocation() }
            aim()
        }
        try await allow()
        // A stop during the permission question counts.
        guard open else { return }
        manager.distanceFilter = meters > 0 ? meters : kCLDistanceFilterNone
        watching[id] = (answers, Self.meters(accuracy))
        aim()
        manager.startUpdatingLocation()
    }
    func compass(answers: Answers<LocationEvent>) throws {
        guard CLLocationManager.headingAvailable() else { throw Failure(.unavailable, "This device has no compass.") }
        let id = UUID()
        compasses[id] = answers
        answers.onStop { [unowned self] in
            compasses[id] = nil
            if compasses.isEmpty {
                manager.stopUpdatingHeading()
                turning = nil
            }
        }
        if turning == nil { followScreen() }
        manager.startUpdatingHeading()
    }
    // The heading is that of the top of the screen, as on Android and the web, not that of the top of the phone.
    private func followScreen() {
        guard let scene = blood_native_surface()?.window?.windowScene else { return }
        turning = scene.observe(\.effectiveGeometry, options: [.initial]) { [weak self] scene, _ in
            MainActor.assumeIsolated { self?.turned(scene.effectiveGeometry.interfaceOrientation) }
        }
    }
    private func turned(_ screen: UIInterfaceOrientation) {
        // A screen that is turned to the right is on a phone that is turned to the left.
        let top: CLDeviceOrientation = switch screen {
        case .landscapeRight: .landscapeLeft
        case .landscapeLeft: .landscapeRight
        case .portraitUpsideDown: .portraitUpsideDown
        default: .portrait
        }
        if top == manager.headingOrientation { return }
        manager.headingOrientation = top
        // A phone that lies still says nothing new by itself.
        if !compasses.isEmpty {
            manager.stopUpdatingHeading()
            manager.startUpdatingHeading()
        }
    }

    func addressOf(lat: Double, lon: Double) async throws -> LocationEvent {
        let found = try await looked { try await CLGeocoder().reverseGeocodeLocation(CLLocation(latitude: lat, longitude: lon)) }
        guard let first = found.first else { throw Failure(.missing, "The map knows no address there.") }
        return .named(Self.address(first))
    }
    func find(words: String) async throws -> LocationEvent {
        // The search of Apple's Maps. `CLGeocoder` knows addresses only, and takes the Tower of London for a town in Iowa.
        let ask = MKLocalSearch.Request()
        ask.naturalLanguageQuery = words
        ask.resultTypes = [.address, .pointOfInterest]
        let found = try await looked { try await MKLocalSearch(request: ask).start().mapItems.map(\.placemark) }
        return .found(found.compactMap { p in p.location.map { LocationSpot(lat: $0.coordinate.latitude, lon: $0.coordinate.longitude, address: Self.address(p)) } })
    }
    private func looked(_ ask: () async throws -> [CLPlacemark]) async throws -> [CLPlacemark] {
        do { return try await ask() }
        catch let e as CLError where e.code == .geocodeFoundNoResult { return [] }
        catch let e as MKError where e.code == .placemarkNotFound { return [] }
        catch { throw Failure(.unavailable, "Addresses cannot be looked up right now.") }
    }
    private static func address(_ p: CLPlacemark) -> LocationAddress {
        LocationAddress(name: p.name ?? "", street: [p.subThoroughfare, p.thoroughfare].compactMap { $0 }.joined(separator: " "), city: p.locality ?? "",
                        area: p.administrativeArea ?? "", postcode: p.postalCode ?? "", country: p.country ?? "", countryCode: p.isoCountryCode ?? "")
    }

    /// Asks for the location, and waits for the answer while the app can be asked from.
    /// Woken in the background there is no screen to ask from, and no answer will come, so it fails at once, as on
    /// Android. A question on screen holds the app inactive, and a person may take a minute over it: that waits.
    static func asked(_ manager: CLLocationManager) async throws {
        guard manager.authorizationStatus == .notDetermined else { return }
        guard UIApplication.shared.applicationState != .background else { throw Failure(.unavailable, "The app is not on screen.") }
        manager.requestWhenInUseAuthorization()
        while manager.authorizationStatus == .notDetermined {
            if UIApplication.shared.applicationState == .background { throw Failure(.unavailable, "The app is not on screen.") }
            try await Task.sleep(for: .milliseconds(100))
        }
    }

    private func allow() async throws {
        try await Self.asked(manager)
        guard [.authorizedWhenInUse, .authorizedAlways].contains(manager.authorizationStatus) else { throw Failure(.denied, "The app may not use your location.") }
    }

    private static func at(_ p: CLLocation) -> LocationEvent {
        .at(LocationPlace(lat: p.coordinate.latitude, lon: p.coordinate.longitude, accuracy: p.horizontalAccuracy, altitude: p.altitude, speed: p.speed, course: p.course, time: p.timestamp.timeIntervalSince1970))
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations places: [CLLocation]) {
        MainActor.assumeIsolated {
            guard let p = places.last else { return }
            let here = Self.at(p)
            for (one, _) in waiting { one.resume(returning: here) }
            for (answers, _) in watching.values { answers.send(here) }
            waiting = []
            aim()
        }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateHeading heading: CLHeading) {
        MainActor.assumeIsolated { for answers in compasses.values { answers.send(.heading(heading.trueHeading >= 0 ? heading.trueHeading : heading.magneticHeading)) } }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        MainActor.assumeIsolated {
            // "Unknown for now": it keeps trying.
            if (error as? CLError)?.code == .locationUnknown, waiting.isEmpty { return }
            for (one, _) in waiting { one.resume(throwing: error) }
            for (answers, _) in watching.values { answers.fail(error) }
            waiting = []
            aim()
        }
    }
}
