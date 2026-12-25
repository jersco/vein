#if canImport(CoreNFC)
@preconcurrency import CoreNFC

/// NFC tags with Core NFC: the system's sheet asks for the tag.
final class NfcPlugin: Plugin, NfcCalls {
    private var sheet: TagSheet?

    func here() async throws -> NfcEvent { .here(NFCNDEFReaderSession.readingAvailable ? .yes : .noneHere) }
    func read(message: String, answers: Answers<NfcEvent>) async throws { try hold(nil, message, answers) }
    func write(records: [NfcRecord], message: String, answers: Answers<NfcEvent>) async throws {
        guard !records.isEmpty else { throw Failure(.failed, "Give at least one record.") }
        try hold(NFCNDEFMessage(records: records.map(payload)), message, answers)
    }

    private func hold(_ wanted: NFCNDEFMessage?, _ message: String, _ answers: Answers<NfcEvent>) throws {
        guard NFCNDEFReaderSession.readingAvailable else { throw Failure(.unavailable, "This device cannot reach NFC tags.") }
        sheet?.close(Failure(.cancelled, "Another tag was asked for."))
        let now = TagSheet(wanted, answers)
        sheet = now
        answers.onStop { now.stop() }
        now.open(message)
    }

    private func payload(_ r: NfcRecord) throws -> NFCNDEFPayload {
        let made: NFCNDEFPayload? = switch r.kind {
        case .text: NFCNDEFPayload.wellKnownTypeTextPayload(string: r.text, locale: .current)
        case .link: NFCNDEFPayload.wellKnownTypeURIPayload(string: r.text)
        case .data: NFCNDEFPayload(format: .media, type: Data(r.mime.utf8), identifier: Data(), payload: r.bytes)
        }
        guard let made else { throw Failure(.failed, "\"\(r.text)\" cannot be written to a tag.") }
        return made
    }
}

/// One showing of the sheet, which ends with a tag or without one.
@MainActor
private final class TagSheet: NSObject, @preconcurrency NFCNDEFReaderSessionDelegate {
    private let wanted: NFCNDEFMessage?
    private let answers: Answers<NfcEvent>
    private var session: NFCNDEFReaderSession?
    private var done = false

    init(_ wanted: NFCNDEFMessage?, _ answers: Answers<NfcEvent>) {
        self.wanted = wanted
        self.answers = answers
    }
    func open(_ message: String) {
        let session = NFCNDEFReaderSession(delegate: self, queue: .main, invalidateAfterFirstRead: false)
        session.alertMessage = message
        session.begin()
        self.session = session
    }
    func stop() {
        done = true
        session?.invalidate()
    }
    func close(_ why: Failure) {
        guard !done else { return }
        done = true
        answers.fail(why)
        answers.end()
        session?.invalidate()
    }
    private func finish(_ event: NfcEvent) {
        guard !done else { return }
        done = true
        answers.send(event)
        answers.end()
        session?.invalidate()
    }

    func readerSessionDidBecomeActive(_ session: NFCNDEFReaderSession) {}
    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {}
    func readerSession(_ session: NFCNDEFReaderSession, didDetect tags: [NFCNDEFTag]) {
        guard tags.count == 1, let tag = tags.first else {
            session.alertMessage = "Hold only one tag near."
            return session.restartPolling()
        }
        Task { @MainActor in
            do {
                try await session.connect(to: tag)
                let (status, room) = try await tag.queryNDEFStatus()
                guard status != .notSupported else { return close(Failure(.unavailable, "This tag holds no NDEF records.")) }
                guard let wanted else {
                    var records: [NfcRecord] = []
                    do { records = try await tag.readNDEF().records.filter { $0.typeNameFormat != .empty }.map(record) }
                    // A blank tag says so with an error.
                    catch let e as NFCReaderError where e.code == .ndefReaderSessionErrorZeroLengthMessage {}
                    return finish(.read(NfcTag(id: "", records: records, writable: status == .readWrite, room: room)))
                }
                guard status == .readWrite else { return close(Failure(.denied, "This tag cannot be written.")) }
                guard wanted.length <= room else { return close(Failure(.failed, "This tag holds \(room) bytes, and that is \(wanted.length).")) }
                try await tag.writeNDEF(wanted)
                finish(.written)
            } catch {
                close(Failure(.failed, "The tag was lost. Hold it still."))
            }
        }
    }
    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        let code = (error as? NFCReaderError)?.code
        if code == .readerSessionInvalidationErrorUserCanceled { close(Failure(.cancelled, "Closed without a tag.")) }
        else if code == .readerSessionInvalidationErrorSessionTimeout { close(Failure(.cancelled, "No tag was held near in time.")) }
        else { close(Failure(.failed, error.localizedDescription)) }
    }

    private func record(_ p: NFCNDEFPayload) -> NfcRecord {
        if let url = p.wellKnownTypeURIPayload() { return NfcRecord(kind: .link, mime: "", text: url.absoluteString, bytes: Data()) }
        if let words = p.wellKnownTypeTextPayload().0 { return NfcRecord(kind: .text, mime: "", text: words, bytes: Data()) }
        let type = String(decoding: p.type, as: UTF8.self)
        if p.typeNameFormat == .absoluteURI { return NfcRecord(kind: .link, mime: "", text: type, bytes: Data()) }
        return NfcRecord(kind: .data, mime: p.typeNameFormat == .media || p.typeNameFormat == .nfcExternal ? type : "", text: "", bytes: p.payload)
    }
}
#else
/// A Mac reaches no tags.
final class NfcPlugin: Plugin, NfcCalls {
    func here() async throws -> NfcEvent { .here(.noneHere) }
    func read(message: String, answers: Answers<NfcEvent>) async throws { throw Failure(.unavailable, "A Mac cannot reach NFC tags.") }
    func write(records: [NfcRecord], message: String, answers: Answers<NfcEvent>) async throws { throw Failure(.unavailable, "A Mac cannot reach NFC tags.") }
}
#endif
