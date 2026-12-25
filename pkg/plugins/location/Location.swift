import CoreLocation
import UIKit

final class LocationPlugin: Plugin, LocationCalls, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var waiting: [CheckedContinuation<LocationEvent, Error>] = []
    private var watching: [UUID: Answers<LocationEvent>] = [:], compasses: [UUID: Answers<LocationEvent>] = [:]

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
        let found = try await looked { try await CLGeocoder().geocodeAddressString(words) }
        return .found(found.compactMap { p in p.location.map { LocationSpot(lat: $0.coordinate.latitude, lon: $0.coordinate.longitude, address: Self.address(p)) } })
    }
    private func looked(_ ask: () async throws -> [CLPlacemark]) async throws -> [CLPlacemark] {
        do { return try await ask() }
        catch let e as CLError where e.code == .geocodeFoundNoResult { return [] }
        catch { throw Failure(.unavailable, "Addresses cannot be looked up right now.") }
    }
    private static func address(_ p: CLPlacemark) -> LocationAddress {
        LocationAddress(name: p.name ?? "", street: [p.subThoroughfare, p.thoroughfare].compactMap { $0 }.joined(separator: " "), city: p.locality ?? "",
                        area: p.administrativeArea ?? "", postcode: p.postalCode ?? "", country: p.country ?? "", countryCode: p.isoCountryCode ?? "")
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
            let here = LocationEvent.at(LocationPlace(lat: p.coordinate.latitude, lon: p.coordinate.longitude, accuracy: p.horizontalAccuracy, altitude: p.altitude, speed: p.speed, course: p.course, time: p.timestamp.timeIntervalSince1970))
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
