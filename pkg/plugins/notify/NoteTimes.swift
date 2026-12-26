import Foundation

/// The times of day a repeating note is matched against, for iOS to find the next one. `weekday` is 1 for Sunday.
///
/// iOS brings a monthly note on the 1st of the month after, where a month has no such day; Android and the web do the
/// same (NoteTimes.kt, times.js). Tested by scripts/test/note-times-test.sh.
enum NoteTimes {
    static func matching(hour: Int, minute: Int, weekday: Int? = nil, day: Int? = nil) -> DateComponents {
        // By the calendar the others count in, not the phone's, which may be the Islamic or the Hebrew one.
        DateComponents(calendar: Calendar(identifier: .gregorian), day: day, hour: hour, minute: minute, weekday: weekday)
    }
}
