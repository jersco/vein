import UniformTypeIdentifiers

/// The kinds of file `files.pick` takes, as an iPhone knows them.
enum FilesRules {
    /// An Apple name such as "com.adobe.pdf", or a MIME type such as "application/pdf" or "image/*", as Android and the
    /// web take them too.
    static func type(_ kind: String) -> UTType? {
        guard kind.contains("/") else { return UTType(kind) }
        // A whole family has no MIME type of its own here.
        switch kind {
        case "*/*": return .item
        case "image/*": return .image
        case "video/*": return .movie
        case "audio/*": return .audio
        case "text/*": return .text
        default: return UTType(mimeType: kind)
        }
    }
    /// What the picker lets a person choose. With nothing it knows, anything.
    static func types(_ kinds: [String]) -> [UTType] {
        let known = kinds.compactMap(type)
        return known.isEmpty ? [.item] : known
    }
}
