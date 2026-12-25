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

    private func fill(_ event: EKEvent, with a: CalendarAppointment) {
        let from = Date(timeIntervalSince1970: a.from), to = Date(timeIntervalSince1970: a.to)
        event.title = a.title
        event.isAllDay = a.allDay
        // A whole day's end is a moment in its last day, not the midnight after it.
        event.startDate = a.allDay ? Calendar.current.startOfDay(for: from) : from
        event.endDate = a.allDay ? Calendar.current.startOfDay(for: max(from, to - 1)) : to
        event.location = a.place
        event.notes = a.notes
        event.alarms = a.alarms.map { EKAlarm(relativeOffset: Double($0) * -60) }
    }

    private func told(_ event: EKEvent) -> CalendarAppointment {
        var from = event.startDate ?? .distantPast, to = event.endDate ?? from
        if event.isAllDay {
            from = Calendar.current.startOfDay(for: from)
            to = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: max(from, to - 1))) ?? to
        }
        // One that rings after the start is not told: there is no way to say it.
        let alarms = (event.alarms ?? []).compactMap { alarm -> Int? in
            let before = alarm.absoluteDate.map { from.timeIntervalSince($0) } ?? -alarm.relativeOffset
            return before >= 0 ? Int((before / 60).rounded()) : nil
        }
        return CalendarAppointment(title: event.title ?? "", from: from.timeIntervalSince1970, to: to.timeIntervalSince1970,
                                   place: event.location ?? "", notes: event.notes ?? "", allDay: event.isAllDay, alarms: alarms, id: event.eventIdentifier ?? "")
    }

    private func mayRead() async throws {
        guard try await calendar.requestFullAccessToEvents() else { throw Failure(.denied, "The app may not read your calendar.") }
    }

    /// The appointment `change` and `remove` are about.
    private func one(_ id: String) async throws -> EKEvent {
        try await mayRead()
        guard let found = calendar.event(withIdentifier: id) else { throw Failure(.missing, "There is no such appointment.") }
        guard !found.hasRecurrenceRules && !found.isDetached else { throw Failure(.unavailable, "A repeating appointment cannot be changed or removed yet.") }
        return found
    }

    func add(appointment a: CalendarAppointment) async throws -> CalendarEvent {
        guard try await calendar.requestWriteOnlyAccessToEvents() else { throw Failure(.denied, "The app may not add to your calendar.") }
        let event = EKEvent(eventStore: calendar)
        fill(event, with: a)
        event.calendar = calendar.defaultCalendarForNewEvents
        try calendar.save(event, span: .thisEvent)
        return .added(event.eventIdentifier ?? "")
    }

    func agenda(from: Double, to: Double) async throws -> CalendarEvent {
        try await mayRead()
        let found = calendar.events(matching: calendar.predicateForEvents(withStart: Date(timeIntervalSince1970: from), end: Date(timeIntervalSince1970: to), calendars: nil))
        return .agenda(found.map { told($0) })
    }

    func change(appointment a: CalendarAppointment) async throws -> CalendarEvent {
        let event = try await one(a.id)
        fill(event, with: a)
        try calendar.save(event, span: .thisEvent)
        return .changed(a.id)
    }
    func remove(id: String) async throws -> CalendarEvent {
        let event = try await one(id)
        try calendar.remove(event, span: .thisEvent)
        return .removed(id)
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
