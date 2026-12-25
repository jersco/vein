import Foundation
import FoundationModels

/// Apple's model on the phone, from iOS 26 with Apple Intelligence.
final class AiPlugin: Plugin, AiCalls {
    func here() async throws -> AiEvent {
        guard #available(iOS 26, macCatalyst 26, *) else { return .here(.noneHere) }
        return switch SystemLanguageModel.default.availability {
        case .available: .here(.yes)
        case .unavailable(.modelNotReady): .here(.notYet)
        case .unavailable(.appleIntelligenceNotEnabled): .here(.turnedOff)
        default: .here(.noneHere)
        }
    }

    func write(prompt: String, instructions: String, longest: Int, answers: Answers<AiEvent>) async throws {
        guard #available(iOS 26, macCatalyst 26, *) else { throw Self.none }
        try begin(instructions, answers) { session in
            var said = ""
            for try await part in session.streamResponse(to: prompt, options: GenerationOptions(maximumResponseTokens: longest > 0 ? longest : nil)) {
                try Task.checkCancellation()
                said = part.content
                answers.send(.writing(said))
            }
            // A stopped stream ends without an error.
            try Task.checkCancellation()
            answers.send(.done(said))
        }
    }

    func fill(prompt: String, instructions: String, shape: String, answers: Answers<AiEvent>) async throws {
        guard #available(iOS 26, macCatalyst 26, *) else { throw Self.none }
        let shape = try AiShape(shape)
        let schema = try shape.schema()
        try begin(instructions, answers) { session in
            let answer = try await session.respond(to: prompt, schema: schema).content
            try Task.checkCancellation()
            var w = PacketWriter()
            try shape.write(answer, into: &w)
            answers.send(.filled(w.bytes))
        }
    }

    private static let none = Failure(.unavailable, "This phone has no model to ask.")

    /// Runs one question, which `native.stop` cancels. What goes wrong is an answer too.
    @available(iOS 26, macCatalyst 26, *)
    private func begin(_ instructions: String, _ answers: Answers<AiEvent>,
                       _ body: @escaping @MainActor (LanguageModelSession) async throws -> Void) throws {
        guard SystemLanguageModel.default.isAvailable else { throw Self.none }
        let task = Task { @MainActor in
            let session = instructions.isEmpty ? LanguageModelSession() : LanguageModelSession(instructions: instructions)
            do { try await body(session) } catch {
                if Task.isCancelled { return }
                if let said = Self.said(error) { answers.send(said) } else { answers.fail(Self.plain(error)) }
            }
            answers.end()
        }
        answers.onStop { task.cancel() }
    }

    /// What else goes wrong comes in Apple's words for its own people, such as a domain and a number: those go to the log.
    private static func plain(_ error: Error) -> Failure {
        if let ours = error as? Failure { return ours }
        NSLog("Blood: ai: the model could not answer: %@", "\(error)")
        return Failure(.failed, "The phone's model could not answer this.")
    }

    /// The errors that have a case of their own.
    @available(iOS 26, macCatalyst 26, *)
    private static func said(_ error: Error) -> AiEvent? {
        #if compiler(>=6.4)
        if #available(iOS 27, macCatalyst 27, *), let e = error as? LanguageModelError {
            switch e {
            case .contextSizeExceeded: return .tooLong
            case .rateLimited: return .rateLimited
            case .guardrailViolation, .refusal: return .refused(e.localizedDescription)
            default: return nil
            }
        }
        #endif
        guard let e = error as? LanguageModelSession.GenerationError else { return nil }
        return switch e {
        case .exceededContextWindowSize: .tooLong
        case .rateLimited: .rateLimited
        case .guardrailViolation, .refusal: .refused(e.localizedDescription)
        default: nil
        }
    }
}

/// What `ai.Answer` says a struct looks like, as Apple's model wants it and as Blood reads it back.
@available(iOS 26, macCatalyst 26, *)
struct AiShape {
    private struct Field: Decodable { let name: String, type: String?, doc: String? }
    private struct Variant: Decodable { let name: String, fields: [Field] }
    private struct Kind: Decodable { let path: String, doc: String?, fields: [Field]?, variants: [Variant]? }
    private struct Said: Decodable { let of: String, types: [Kind] }
    private let of: String
    private var types: [String: Kind] = [:]

    init(_ json: String) throws {
        let said = try JSONDecoder().decode(Said.self, from: Data(json.utf8))
        of = said.of
        for t in said.types { types[t.path] = t }
    }

    func schema() throws -> GenerationSchema { try GenerationSchema(root: schema(of, []), dependencies: []) }

    private func schema(_ type: String, _ inside: Set<String>) throws -> DynamicGenerationSchema {
        if type.hasSuffix("?") { return try schema(String(type.dropLast()), inside) }
        if type.hasPrefix("[") { return DynamicGenerationSchema(arrayOf: try schema(String(type.dropFirst().dropLast()), inside)) }
        switch type {
        case "flag": return DynamicGenerationSchema(type: Bool.self)
        case "int": return DynamicGenerationSchema(type: Int.self)
        case "num": return DynamicGenerationSchema(type: Double.self)
        case "text": return DynamicGenerationSchema(type: String.self)
        default: break
        }
        guard let kind = types[type] else { throw Failure(.failed, "The model cannot write a \(type).") }
        if inside.contains(type) { throw Failure(.failed, "\(type) holds itself, which the model cannot write.") }
        let name = type.replacingOccurrences(of: ".", with: "_")
        if let variants = kind.variants {
            if variants.contains(where: { !$0.fields.isEmpty }) { throw Failure(.failed, "\(type) has variants with fields, which the model cannot write.") }
            return DynamicGenerationSchema(name: name, description: kind.doc, anyOf: variants.map(\.name))
        }
        let properties = try (kind.fields ?? []).map { f in
            let t = f.type ?? "text"
            return DynamicGenerationSchema.Property(name: f.name, description: (f.doc ?? "").isEmpty ? nil : f.doc,
                schema: try schema(t, inside.union([type])), isOptional: t.hasSuffix("?"))
        }
        return DynamicGenerationSchema(name: name, description: kind.doc, properties: properties)
    }

    /// Packs what the model wrote the way `native.Data` reads it: fields in order, an option as a flag and the value,
    /// an enum as the number of its variant.
    func write(_ content: GeneratedContent, into w: inout PacketWriter) throws { try write(content, of, into: &w) }

    private func write(_ content: GeneratedContent, _ type: String, into w: inout PacketWriter) throws {
        if type.hasSuffix("?") {
            if case .null = content.kind { return w.flag(false) }
            w.flag(true)
            return try write(content, String(type.dropLast()), into: &w)
        }
        if type.hasPrefix("[") {
            let items = try content.value([GeneratedContent].self)
            w.int(items.count)
            for item in items { try write(item, String(type.dropFirst().dropLast()), into: &w) }
            return
        }
        switch type {
        case "flag": w.flag(try content.value(Bool.self))
        case "int": w.int(try content.value(Int.self))
        case "num": w.num(try content.value(Double.self))
        case "text": w.text(try content.value(String.self))
        default:
            guard let kind = types[type] else { throw Failure(.failed, "The model cannot write a \(type).") }
            if let variants = kind.variants {
                let said = try content.value(String.self)
                guard let n = variants.firstIndex(where: { $0.name == said }) else { throw Failure(.failed, "The model wrote \(said), which is not a \(type).") }
                return w.int(n)
            }
            guard case .structure(let properties, _) = content.kind else { throw Failure(.failed, "The model wrote something else than a \(type).") }
            for f in kind.fields ?? [] {
                let t = f.type ?? "text"
                if let value = properties[f.name] { try write(value, t, into: &w) }
                else if t.hasSuffix("?") { w.flag(false) }
                else { throw Failure(.failed, "The model left out \(f.name).") }
            }
        }
    }
}
