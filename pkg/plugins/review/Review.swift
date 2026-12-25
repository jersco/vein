import StoreKit
import UIKit

final class ReviewPlugin: Plugin, ReviewCalls {
    func request() async throws {
        if let scene = screen?.view.window?.windowScene { AppStore.requestReview(in: scene) }
    }
}
