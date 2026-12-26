/// When a drag that starts on a view full of words is the view's own, and when it is the page's (see `NativeViews`):
/// as UIKit has a scroll view inside another, the inner one has it while it can go that way.
enum ScrollRules {
    /// Whether words `content` high in a box `box` high, scrolled to `offset`, can go further: `back` towards their
    /// start, else towards their end. `before` and `after` pad them. Half a point is not further.
    static func further(offset: Double, content: Double, box: Double, before: Double = 0, after: Double = 0, back: Bool) -> Bool {
        back ? offset > 0.5 - before : offset < content + after - box - 0.5
    }
}
