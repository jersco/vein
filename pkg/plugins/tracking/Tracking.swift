import AdSupport
import AppTrackingTransparency
import UIKit

final class TrackingPlugin: Plugin, TrackingCalls {
    func here() async throws -> TrackingEvent { .here(.yes) }
    func access() async throws -> TrackingEvent { answer() }
    func advertisingId() async throws -> TrackingEvent {
        .id(ATTrackingManager.trackingAuthorizationStatus == .authorized ? ASIdentifierManager.shared().advertisingIdentifier.uuidString : "")
    }
    func ask() async throws -> TrackingEvent {
        // iOS shows the question only to the app in front, and says nothing otherwise.
        while UIApplication.shared.applicationState != .active { try await Task.sleep(for: .milliseconds(200)) }
        _ = await ATTrackingManager.requestTrackingAuthorization()
        return answer()
    }

    private func answer() -> TrackingEvent {
        let may: NativeAccess = switch ATTrackingManager.trackingAuthorizationStatus {
        case .notDetermined: .canAsk
        case .authorized: .allowed
        case .restricted: .forbidden
        default: .settingsOnly
        }
        return .access(may)
    }
}
