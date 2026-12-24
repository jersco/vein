import ContactsUI
import EventKit

final class PeoplePlugin: Plugin, PeopleCalls, CNContactPickerDelegate {
    private let calendar = EKEventStore()
    private let contacts = CNContactStore()
    private var picking: CheckedContinuation<PeopleEvent, any Error>?

    func here() async throws -> PeopleEvent { .here(contacts: true, reminders: true) }

    func pick() async throws -> PeopleEvent {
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
    private nonisolated static func person(_ c: CNContact) -> PeopleContact {
        PeopleContact(name: CNContactFormatter.string(from: c, style: .fullName) ?? "",
                      phones: c.phoneNumbers.map { $0.value.stringValue }, emails: c.emailAddresses.map { $0.value as String })
    }

    func all() async throws -> PeopleEvent {
        guard (try? await contacts.requestAccess(for: .contacts)) == true else { throw Failure(.denied, "The app may not see your contacts.") }
        // Reading thousands of people would hold the screen still.
        return .all(try await Task.detached { [contacts] in
            let wanted = [CNContactFormatter.descriptorForRequiredKeys(for: .fullName), CNContactPhoneNumbersKey as CNKeyDescriptor, CNContactEmailAddressesKey as CNKeyDescriptor]
            let request = CNContactFetchRequest(keysToFetch: wanted)
            request.sortOrder = .userDefault
            var found: [PeopleContact] = []
            try contacts.enumerateContacts(with: request) { c, _ in found.append(Self.person(c)) }
            return found
        }.value)
    }

    func add(appointment a: PeopleAppointment) async throws -> PeopleEvent {
        guard try await calendar.requestWriteOnlyAccessToEvents() else { throw Failure(.denied, "The app may not add to your calendar.") }
        let event = EKEvent(eventStore: calendar)
        event.title = a.title
        event.startDate = Date(timeIntervalSince1970: a.from)
        event.endDate = Date(timeIntervalSince1970: a.to)
        event.location = a.place
        event.notes = a.notes
        event.calendar = calendar.defaultCalendarForNewEvents
        try calendar.save(event, span: .thisEvent)
        return .added(event.eventIdentifier ?? "")
    }

    func agenda(from: Double, to: Double) async throws -> PeopleEvent {
        guard try await calendar.requestFullAccessToEvents() else { throw Failure(.denied, "The app may not read your calendar.") }
        let found = calendar.events(matching: calendar.predicateForEvents(withStart: Date(timeIntervalSince1970: from), end: Date(timeIntervalSince1970: to), calendars: nil))
        return .agenda(found.map {
            PeopleAppointment(title: $0.title ?? "", from: $0.startDate.timeIntervalSince1970, to: $0.endDate.timeIntervalSince1970, place: $0.location ?? "", notes: $0.notes ?? "")
        })
    }

    private func mayRemind() async throws {
        guard try await calendar.requestFullAccessToReminders() else { throw Failure(.denied, "The app may not see your reminders.") }
    }
    func remind(reminder r: PeopleReminder) async throws -> PeopleEvent {
        try await mayRemind()
        let made = EKReminder(eventStore: calendar)
        made.title = r.title
        made.notes = r.notes
        made.isCompleted = r.done
        made.calendar = calendar.defaultCalendarForNewReminders()
        if r.due > 0 {
            let due = Date(timeIntervalSince1970: r.due)
            made.dueDateComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: due)
            // Without an alarm the day passes in silence.
            made.addAlarm(EKAlarm(absoluteDate: due))
        }
        try calendar.save(made, commit: true)
        return .added(made.calendarItemIdentifier)
    }
    func reminders() async throws -> PeopleEvent {
        try await mayRemind()
        let wanted = calendar.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: nil)
        let found: [PeopleReminder] = await withCheckedContinuation { waiting in
            calendar.fetchReminders(matching: wanted) { all in
                waiting.resume(returning: (all ?? []).map {
                    PeopleReminder(title: $0.title ?? "", due: $0.dueDateComponents.flatMap { Calendar.current.date(from: $0) }?.timeIntervalSince1970 ?? 0,
                                   notes: $0.notes ?? "", done: $0.isCompleted, id: $0.calendarItemIdentifier)
                })
            }
        }
        return .reminders(found)
    }
    func finish(id: String) async throws -> PeopleEvent {
        try await mayRemind()
        guard let found = calendar.calendarItem(withIdentifier: id) as? EKReminder else { throw Failure(.missing, "There is no such reminder.") }
        found.isCompleted = true
        try calendar.save(found, commit: true)
        return .finished(id)
    }
}
