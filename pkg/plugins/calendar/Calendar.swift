import EventKit

final class CalendarPlugin: Plugin, CalendarCalls {
    private let calendar = EKEventStore()

    func here() async throws -> CalendarEvent { .here(CalendarHere(agenda: .yes, reminders: .yes)) }

    private var may: NativeAccess {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .notDetermined: .canAsk
        case .fullAccess: .allowed
        case .writeOnly: .partly
        case .restricted: .forbidden
        default: .settingsOnly
        }
    }
    func access() async throws -> CalendarEvent { .access(may) }
    func ask() async throws -> CalendarEvent {
        _ = try? await calendar.requestFullAccessToEvents()
        return .access(may)
    }

    func add(appointment a: CalendarAppointment) async throws -> CalendarEvent {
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

    func agenda(from: Double, to: Double) async throws -> CalendarEvent {
        guard try await calendar.requestFullAccessToEvents() else { throw Failure(.denied, "The app may not read your calendar.") }
        let found = calendar.events(matching: calendar.predicateForEvents(withStart: Date(timeIntervalSince1970: from), end: Date(timeIntervalSince1970: to), calendars: nil))
        return .agenda(found.map {
            CalendarAppointment(title: $0.title ?? "", from: $0.startDate.timeIntervalSince1970, to: $0.endDate.timeIntervalSince1970, place: $0.location ?? "", notes: $0.notes ?? "")
        })
    }

    private func mayRemind() async throws {
        guard try await calendar.requestFullAccessToReminders() else { throw Failure(.denied, "The app may not see your reminders.") }
    }
    func remind(reminder r: CalendarReminder) async throws -> CalendarEvent {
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
    func reminders() async throws -> CalendarEvent {
        try await mayRemind()
        let wanted = calendar.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: nil)
        let found: [CalendarReminder] = await withCheckedContinuation { waiting in
            calendar.fetchReminders(matching: wanted) { all in
                waiting.resume(returning: (all ?? []).map {
                    CalendarReminder(title: $0.title ?? "", due: $0.dueDateComponents.flatMap { Calendar.current.date(from: $0) }?.timeIntervalSince1970 ?? 0,
                                   notes: $0.notes ?? "", done: $0.isCompleted, id: $0.calendarItemIdentifier)
                })
            }
        }
        return .reminders(found)
    }
    func complete(id: String) async throws -> CalendarEvent {
        try await mayRemind()
        guard let found = calendar.calendarItem(withIdentifier: id) as? EKReminder else { throw Failure(.missing, "There is no such reminder.") }
        found.isCompleted = true
        try calendar.save(found, commit: true)
        return .completed(id)
    }
}
