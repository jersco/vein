import AdSupport
import AppTrackingTransparency
import UIKit

final class TrackingPlugin: Plugin, TrackingCalls {
    func here() async throws -> TrackingEvent { .here(true) }
    func state() async throws -> TrackingEvent { answer() }
    func ask() async throws -> TrackingEvent {
        // iOS shows the question only to the app in front, and says nothing otherwise.
        while UIApplication.shared.applicationState != .active { try await Task.sleep(for: .milliseconds(200)) }
        _ = await ATTrackingManager.requestTrackingAuthorization()
        return answer()
    }

    private func answer() -> TrackingEvent {
        let status = ATTrackingManager.trackingAuthorizationStatus
        return .state(allowed: status == .authorized, asked: status != .notDetermined, id: status == .authorized ? ASIdentifierManager.shared().advertisingIdentifier.uuidString : "")
    }
}
