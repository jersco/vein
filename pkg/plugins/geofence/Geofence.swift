import CoreLocation
import UIKit

/// Region monitoring for the fences and background updates for the path. The system starts the app again for both.
final class GeofencePlugin: Plugin, GeofenceCalls, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private static let followed = "blood.geofence.follow"

    override func setup() {
        manager.delegate = self
        // Following goes on where it was, also in an app the system has just started for it.
        if let meters = UserDefaults.standard.object(forKey: Self.followed) as? Double { start(meters) }
    }

    func here() async throws -> GeofenceEvent { .here(CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self) ? .yes : .noneHere) }
    func access() async throws -> GeofenceEvent {
        let may: NativeAccess = switch manager.authorizationStatus {
        case .notDetermined: .canAsk
        case .authorizedAlways: .allowed
        case .authorizedWhenInUse: .partly
        case .restricted: .forbidden
        default: .settingsOnly
        }
        return .access(may)
    }
    func ask() async throws -> GeofenceEvent {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
            while manager.authorizationStatus == .notDetermined { try await Task.sleep(for: .milliseconds(100)) }
        }
        if manager.authorizationStatus == .authorizedWhenInUse {
            manager.requestAlwaysAuthorization()
            // iOS asks at once, or keeps it for later. The app is not active while it asks.
            try await Task.sleep(for: .milliseconds(700))
            while UIApplication.shared.applicationState == .inactive { try await Task.sleep(for: .milliseconds(100)) }
        }
        return try await access()
    }
    func add(fence f: GeofenceFence) async throws {
        let middle = CLLocationCoordinate2D(latitude: f.lat, longitude: f.lon)
        guard CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self) else { throw Failure(.unavailable, "This device cannot watch fences.") }
        guard manager.authorizationStatus == .authorizedAlways else { throw Failure(.denied, "Fences need the location at all times. Ask with geofence.ask.") }
        guard CLLocationCoordinate2DIsValid(middle), f.radius > 0 else { throw Failure(.failed, "That is not a place on the earth.") }
        if manager.monitoredRegions.count >= 20 && !manager.monitoredRegions.contains(where: { $0.identifier == f.id }) { throw Failure(.failed, "An iPhone watches 20 fences at most.") }
        manager.startMonitoring(for: CLCircularRegion(center: middle, radius: min(f.radius, manager.maximumRegionMonitoringDistance), identifier: f.id))
    }
    func remove(id: String) async throws {
        for region in manager.monitoredRegions where region.identifier == id { manager.stopMonitoring(for: region) }
    }
    func list() async throws -> GeofenceEvent {
        let all = manager.monitoredRegions.compactMap { $0 as? CLCircularRegion }.sorted { $0.identifier < $1.identifier }
        return .fences(all.map { GeofenceFence(id: $0.identifier, lat: $0.center.latitude, lon: $0.center.longitude, radius: $0.radius) })
    }
    func watch(how: GeofenceWatch) async throws {
        guard [.authorizedWhenInUse, .authorizedAlways].contains(manager.authorizationStatus) else { throw Failure(.denied, "The app may not use your location.") }
        UserDefaults.standard.set(how.meters, forKey: Self.followed)
        start(how.meters)
    }
    func unwatch() async throws {
        UserDefaults.standard.removeObject(forKey: Self.followed)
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
        // What starts an app the system has ended.
        manager.startMonitoringSignificantLocationChanges()
    }

    private func crossed(_ id: String, _ inside: Bool) {
        wake { GeofenceEvent.crossed(id: id, inside: inside, job: $0) }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        MainActor.assumeIsolated { crossed(region.identifier, true) }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        MainActor.assumeIsolated { crossed(region.identifier, false) }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations places: [CLLocation]) {
        MainActor.assumeIsolated {
            guard UserDefaults.standard.object(forKey: Self.followed) != nil, let p = places.last else { return }
            let place = LocationPlace(lat: p.coordinate.latitude, lon: p.coordinate.longitude, accuracy: p.horizontalAccuracy, altitude: p.altitude,
                                      speed: p.speed, course: p.course, time: p.timestamp.timeIntervalSince1970)
            wake { GeofenceEvent.moved(place: place, job: $0) }
        }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: Error) {
        MainActor.assumeIsolated { emit(GeofenceEvent.failed(Failure(.failed, "\(region?.identifier ?? "A fence"): \(error.localizedDescription)"))) }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}
