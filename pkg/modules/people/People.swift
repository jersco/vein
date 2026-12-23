import ContactsUI
import EventKit

final class PeopleModule: Module, CNContactPickerDelegate {
    private let calendar = EKEventStore()
    private var picking: Call?

    override func setup() {
        on("pick") { [unowned self] call in
            guard let screen else { throw Failure(.unavailable, "The app is not on screen.") }
            let picker = CNContactPickerViewController()
            picker.delegate = self
            picking = call
            screen.present(picker, animated: true)
        }
        on("add", waiting: { [unowned self] call in
            guard try await calendar.requestWriteOnlyAccessToEvents() else { throw Failure(.denied, "The app may not add to your calendar.") }
            let event = EKEvent(eventStore: calendar), a = call.args
            event.title = a.text()
            event.startDate = a.date()
            event.endDate = a.date()
            event.location = a.text()
            event.notes = a.text()
            event.calendar = calendar.defaultCalendarForNewEvents
            try calendar.save(event, span: .thisEvent)
            call.reply("added") { $0.text(event.eventIdentifier ?? "") }
        })
        on("agenda", waiting: { [unowned self] call in
            guard try await calendar.requestFullAccessToEvents() else { throw Failure(.denied, "The app may not read your calendar.") }
            let found = calendar.events(matching: calendar.predicateForEvents(withStart: call.args.date(), end: call.args.date(), calendars: nil))
            call.reply("agenda") {
                $0.list(found) { $0.text($1.title ?? ""); $0.date($1.startDate); $0.date($1.endDate); $0.text($1.location ?? ""); $0.text($1.notes ?? "") }
            }
        })
    }
    func contactPicker(_ picker: CNContactPickerViewController, didSelect c: CNContact) {
        picking?.reply("picked") {
            $0.text(CNContactFormatter.string(from: c, style: .fullName) ?? "")
            $0.list(c.phoneNumbers) { $0.text($1.value.stringValue) }
            $0.list(c.emailAddresses) { $0.text($1.value as String) }
        }
        picking = nil
    }
    func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
        picking?.fail(.cancelled, "Nobody was picked.")
        picking = nil
    }
}
