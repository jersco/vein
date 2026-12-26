import CoreLocation
import UIKit

/// Location updates that go on while the app is away, and the significant changes that start it again for them.
final class TripPlugin: Plugin, TripCalls, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private static let watched = "blood.trip"

    override func setup() {
        manager.delegate = self
        // The trip goes on where it was, also in an app the system has just started for it.
        if let meters = UserDefaults.standard.object(forKey: Self.watched) as? Double { start(meters) }
    }

    // The system goes on by itself, and a later start of the app would take the trip up again.
    override func end() { stop() }

    func here() async throws -> TripEvent { .here(await LocationPlugin.here()) }
    func access() async throws -> TripEvent { .access(LocationPlugin.access(manager)) }
    func ask() async throws -> TripEvent {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
            while manager.authorizationStatus == .notDetermined { try await Task.sleep(for: .milliseconds(100)) }
        }
        return try await access()
    }
    func watch(how: TripWatch) async throws {
        guard [.authorizedWhenInUse, .authorizedAlways].contains(manager.authorizationStatus) else { throw Failure(.denied, "The app may not use your location.") }
        UserDefaults.standard.set(how.meters, forKey: Self.watched)
        start(how.meters)
    }
    func unwatch() async throws { stop() }

    private func stop() {
        UserDefaults.standard.removeObject(forKey: Self.watched)
        manager.stopUpdatingLocation()
        manager.stopMonitoringSignificantLocationChanges()
        manager.allowsBackgroundLocationUpdates = false
    }

    private func start(_ meters: Double) {
        manager.allowsBackgroundLocationUpdates = true
        manager.pausesLocationUpdatesAutomatically = false
        manager.showsBackgroundLocationIndicator = true
        manager.distanceFilter = meters > 0 ? meters : kCLDistanceFilterNone
        manager.startUpdatingLocation()
        // What starts an app the system has ended, where the person allowed the location at all times.
        manager.startMonitoringSignificantLocationChanges()
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations places: [CLLocation]) {
        MainActor.assumeIsolated {
            guard UserDefaults.standard.object(forKey: Self.watched) != nil, let p = places.last else { return }
            let place = LocationPlace(lat: p.coordinate.latitude, lon: p.coordinate.longitude, accuracy: p.horizontalAccuracy, altitude: p.altitude,
                                      speed: p.speed, course: p.course, time: p.timestamp.timeIntervalSince1970)
            wake { TripEvent.moved(place: place, job: $0) }
        }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}
