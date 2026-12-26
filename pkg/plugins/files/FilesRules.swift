import UniformTypeIdentifiers

/// The kinds of file `files.pick` takes, as an iPhone knows them.
enum FilesRules {
    /// The type of a MIME type, as `ui.mime_of_kind` gives them.
    static func type(_ mime: String) -> UTType? {
        switch mime {
        case "*/*": return .item
        case "image/*": return .image
        case "video/*": return .movie
        case "audio/*": return .audio
        case "text/*": return .text
        default: return UTType(mimeType: mime)
        }
    }

    /// What the picker offers: any file when the app names no kind, and nothing but what it names otherwise.
    static func types(_ mimes: [String]) -> [UTType] { mimes.isEmpty ? [.item] : mimes.compactMap(type) }
}
