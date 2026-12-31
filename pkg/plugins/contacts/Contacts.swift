import ContactsUI

final class ContactsPlugin: Plugin, ContactsCalls, CNContactPickerDelegate {
    private let contacts = CNContactStore()
    private var picking: CheckedContinuation<ContactsEvent, any Error>?

    func here() async throws -> ContactsEvent { .here(.yes) }

    private var may: NativeAccess {
        switch CNContactStore.authorizationStatus(for: .contacts) {
        case .notDetermined: .canAsk
        case .authorized: .allowed
        case .restricted: .forbidden
        case .denied: .settingsOnly
        // iOS 18 lets the person choose which contacts.
        default: .partly
        }
    }
    func access() async throws -> ContactsEvent { .access(may) }
    func ask() async throws -> ContactsEvent {
        _ = try? await contacts.requestAccess(for: .contacts)
        return .access(may)
    }

    func pick() async throws -> ContactsEvent {
        try needsWindow()
        guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
        picking?.resume(throwing: Failure(.cancelled, "Nobody was picked."))
        return try await withCheckedThrowingContinuation { waiting in
            picking = waiting
            let picker = CNContactPickerViewController()
            picker.delegate = self
            screen.present(picker, animated: true)
        }
    }
    func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
        picking?.resume(returning: .picked(Self.person(contact)))
        picking = nil
    }
    func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
        picking?.resume(throwing: Failure(.cancelled, "Nobody was picked."))
        picking = nil
    }
    private nonisolated static func person(_ c: CNContact) -> ContactsContact {
        ContactsContact(name: CNContactFormatter.string(from: c, style: .fullName) ?? "", given: c.givenName, family: c.familyName,
                        phones: c.phoneNumbers.map { ContactsPhone(number: $0.value.stringValue, label: label($0.label)) },
                        emails: c.emailAddresses.map { ContactsEmail(address: $0.value as String, label: label($0.label)) })
    }
    /// Apple's own labels are told in our words. One a person wrote is left as they wrote it.
    private nonisolated static func label(_ said: String?) -> String {
        guard let said else { return "" }
        switch said {
        case CNLabelPhoneNumberMobile, CNLabelPhoneNumberiPhone: return "mobile"
        case CNLabelHome: return "home"
        case CNLabelWork: return "work"
        case CNLabelEmailiCloud, CNLabelPhoneNumberAppleWatch: return "other"
        default: return said.hasPrefix("_$!<") ? "other" : said
        }
    }

    func all() async throws -> ContactsEvent {
        guard (try? await contacts.requestAccess(for: .contacts)) == true else { throw Failure(.denied, "The app may not see your contacts.") }
        // Reading thousands of people would hold the screen still.
        return .all(try await Task.detached { [contacts] in
            let wanted = [CNContactFormatter.descriptorForRequiredKeys(for: .fullName), CNContactGivenNameKey as CNKeyDescriptor, CNContactFamilyNameKey as CNKeyDescriptor, CNContactPhoneNumbersKey as CNKeyDescriptor, CNContactEmailAddressesKey as CNKeyDescriptor]
            let request = CNContactFetchRequest(keysToFetch: wanted)
            request.sortOrder = .userDefault
            var found: [ContactsContact] = []
            try contacts.enumerateContacts(with: request) { c, _ in found.append(Self.person(c)) }
            return found
        }.value)
    }
}
