import UIKit

/// The iPhone and Mac side of `myplugin`. `vein` writes `MypluginCalls`, `MypluginViews` and `MypluginEvent` from
/// myplugin.blood: there is one function for each call and each view.
final class MypluginPlugin: Plugin, MypluginCalls, MypluginViews {
    func greet(name: String) async throws -> MypluginEvent {
        // Throw `Failure(.unavailable, "why")` for what this phone cannot do. `screen` is the screen on top, and
        // `emit(MypluginEvent.pressed)` tells the app something that it did not ask for.
        .greeted("Hello \(name), from your \(UIDevice.current.model)")
    }

    func button() -> any MypluginButtonView { GreetingButton() }
}

private final class GreetingButton: NativeView, MypluginButtonView {
    private let button = UIButton(type: .system)

    override init(frame: CGRect) {
        super.init(frame: frame)
        // The color of text, so that it sits well in light and dark.
        button.tintColor = .label
        button.addAction(UIAction { [weak self] _ in self?.say(MypluginEvent.pressed) }, for: .touchUpInside)
        addSubview(button)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        button.frame = bounds
    }

    /// Once after it is made, and again whenever the app's values change.
    func update(label: String) { button.setTitle(label, for: .normal) }
}
