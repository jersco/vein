/// Who has a drag on an editor (pkg/native/ios/ScrollRules.swift): the editor while its words can go that way.
@main struct Test {
    static func main() {
        func both(_ offset: Double, _ content: Double) -> [Bool] {
            [true, false].map { ScrollRules.further(offset: offset, content: content, box: 200, back: $0) }
        }
        // Words that fit leave every drag to the page.
        precondition(both(0, 120) == [false, false])
        precondition(both(0, 200) == [false, false])
        // At the start only on, at the end only back, between them both.
        precondition(both(0, 500) == [false, true])
        precondition(both(300, 500) == [true, false])
        precondition(both(299.8, 500) == [true, false])
        precondition(both(100, 500) == [true, true])
        // Pulled past an end and springing back is still at it.
        precondition(both(-40, 500) == [false, true])
        precondition(both(340, 500) == [true, false])
        // Room around the words is part of the way.
        precondition(ScrollRules.further(offset: 0, content: 500, box: 200, before: 12, back: true))
        precondition(ScrollRules.further(offset: 300, content: 500, box: 200, after: 12, back: false))
        print("iPhone: an editor has a drag while its words can go that way")
    }
}
