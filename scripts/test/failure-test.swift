// The iPhone's and the Mac's Failure, packed and read back, with the kit's own code and without one.
@main struct FailureTest {
    static func main() {
        for theirs in ["card_declined", ""] {
            var w = PacketWriter()
            Failure(.failed, "The card was declined.", theirCode: theirs).write(into: &w)
            let r = PacketReader(w.bytes)
            let words = [r.text(), r.text(), r.text()]
            precondition(words == ["failed", "The card was declined.", theirs], "\(words)")
            let again = Failure(PacketReader(w.bytes))
            precondition(again.code == .failed && again.theirCode == theirs)
        }
        print("✓ iPhone and Mac: a failure carries the kit's code")
    }
}
