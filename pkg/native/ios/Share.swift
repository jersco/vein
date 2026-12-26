import UIKit

/// The app's share screen: an extension, a process of its own, in which Blood's view draws the screen written in the
/// app's `share/`. The `receive` plugin takes what was shared from here.
@objc(BloodShareScreen) final class BloodShareScreen: UIViewController {
    /// The screen that is up. The system may make another in the same process for the next share.
    static weak var current: BloodShareScreen?

    override func viewDidLoad() {
        super.viewDidLoad()
        BloodShareScreen.current = self
        blood_native_launched()
        // Until the first picture: the launch screen's color, so that nothing flashes.
        view.backgroundColor = UIColor(named: "LaunchGround") ?? .systemBackground
        let blood = BloodViewController(snapshotURL: BloodStateURL())!
        addChild(blood)
        blood.view.frame = view.bounds
        blood.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(blood.view)
        blood.didMove(toParent: self)
    }
}
