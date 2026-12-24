import CoreLocation
import UIKit

/// Region monitoring for the fences and background updates for the path. The system starts the app again for both.
final class GeofenceModule: Module, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private static let followed = "blood.geofence.follow"

    override func setup() {
        manager.delegate = self
        // Following goes on where it was, also in an app the system has just started for it.
        if let meters = UserDefaults.standard.object(forKey: Self.followed) as? Double { start(meters) }
        on("here") { $0.reply("here") { $0.flag(CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self)) } }
        on("ask", waiting: { [unowned self] call in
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
            let status = manager.authorizationStatus
            call.reply("allowed") { $0.flag(status == .authorizedAlways || status == .authorizedWhenInUse); $0.flag(status == .authorizedAlways) }
        })
        on("add") { [unowned self] call in
            let a = call.args, id = a.text(), middle = CLLocationCoordinate2D(latitude: a.num(), longitude: a.num()), radius = a.num()
            guard CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self) else { throw Failure(.unavailable, "This device cannot watch fences.") }
            guard manager.authorizationStatus == .authorizedAlways else { throw Failure(.denied, "Fences need the location at all times. Ask with geofence.ask.") }
            guard CLLocationCoordinate2DIsValid(middle), radius > 0 else { throw Failure(.failed, "That is not a place on the earth.") }
            if manager.monitoredRegions.count >= 20 && !manager.monitoredRegions.contains(where: { $0.identifier == id }) { throw Failure(.failed, "An iPhone watches 20 fences at most.") }
            manager.startMonitoring(for: CLCircularRegion(center: middle, radius: min(radius, manager.maximumRegionMonitoringDistance), identifier: id))
        }
        on("remove") { [unowned self] call in
            let id = call.args.text()
            for region in manager.monitoredRegions where region.identifier == id { manager.stopMonitoring(for: region) }
        }
        on("list") { [unowned self] call in
            let all = manager.monitoredRegions.compactMap { $0 as? CLCircularRegion }.sorted { $0.identifier < $1.identifier }
            call.reply("fences") { $0.list(all) { w, f in w.text(f.identifier); w.num(f.center.latitude); w.num(f.center.longitude); w.num(f.radius) } }
        }
        on("follow") { [unowned self] call in
            let meters = call.args.num()
            guard [.authorizedWhenInUse, .authorizedAlways].contains(manager.authorizationStatus) else { throw Failure(.denied, "The app may not use your location.") }
            UserDefaults.standard.set(meters, forKey: Self.followed)
            start(meters)
        }
        on("unfollow") { [unowned self] _ in
            UserDefaults.standard.removeObject(forKey: Self.followed)
            manager.stopUpdatingLocation()
            manager.stopMonitoringSignificantLocationChanges()
            manager.allowsBackgroundLocationUpdates = false
        }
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
        wake("crossed", { w, job in w.text(id); w.flag(inside); w.int(job) })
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
            wake("moved", { w, job in
                for x in [p.coordinate.latitude, p.coordinate.longitude, p.horizontalAccuracy, p.altitude, p.speed, p.course] { w.num(x) }
                w.date(p.timestamp)
                w.int(job)
            })
        }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: Error) {
        MainActor.assumeIsolated { emit("trouble") { $0.text("failed"); $0.text("\(region?.identifier ?? "A fence"): \(error.localizedDescription)") } }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}
