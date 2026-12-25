import UniformTypeIdentifiers

/// `../FilesRules.swift`, run on a Mac: see run.sh.
@main
struct Rules {
    static func main() {
        var wrong = 0
        func check(_ kinds: [String], _ want: [UTType]) {
            let got = FilesRules.types(kinds)
            if got != want { print("\(kinds) lets the person pick \(got.map(\.identifier)), not \(want.map(\.identifier))"); wrong += 1 }
        }
        check(["application/pdf"], [.pdf])
        check(["com.adobe.pdf"], [.pdf])
        check(["text/csv", "image/png"], [.commaSeparatedText, .png])
        check(["application/pdf", "public.image"], [.pdf, .image])
        check(["image/*", "video/*", "audio/*", "text/*"], [.image, .movie, .audio, .text])
        check(["*/*"], [.item])
        check([], [.item])
        if wrong > 0 { fatalError("\(wrong) of the kinds are read wrongly") }
        print("iPhone: the kinds of file are read")
    }
}
