// The dates iOS gives for a repeating note's components: scripts/test/note-times-test.sh. It asks the trigger what comes
// after a day of our choosing, which its public call cannot, with a method Apple does not publish: a test only.
import Foundation
import UserNotifications

@main struct NoteTimesTest {
    static func main() {
        let zone = TimeZone(identifier: "America/New_York")!
        NSTimeZone.default = zone
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let words = DateFormatter()
        words.locale = Locale(identifier: "en_US_POSIX")
        words.timeZone = zone
        words.dateFormat = "MM-dd HH:mm"
        var failed = false
        for line in CommandLine.arguments.dropFirst() {
            // name | hour minute weekday day | month day of 2027 | the dates that come
            let part = line.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }
            let time = part[1].split(separator: " ").map { Int($0)! }, from = part[2].split(separator: "-").map { Int($0)! }
            let trigger = UNCalendarNotificationTrigger(dateMatching: NoteTimes.matching(hour: time[0], minute: time[1], weekday: time[2] == 0 ? nil : time[2], day: time[3] == 0 ? nil : time[3]), repeats: true)
            let next = NSSelectorFromString("nextTriggerDateAfterDate:withRequestedDate:")
            typealias Next = @convention(c) (AnyObject, Selector, Date?, Date?) -> Unmanaged<NSDate>?
            let ask = unsafeBitCast(trigger.method(for: next), to: Next.self)
            let start = calendar.date(from: DateComponents(year: 2027, month: from[0], day: from[1], hour: 12))!
            var at = start, came: [String] = []
            for _ in part[3].split(separator: ",") {
                at = ask(trigger, next, at, start)!.takeUnretainedValue() as Date
                came.append(words.string(from: at))
            }
            let got = came.joined(separator: ", ")
            print(got == part[3] ? "ok " : "NOT", part[0], got == part[3] ? "" : "-> \(got)")
            if got != part[3] { failed = true }
        }
        exit(failed ? 1 : 0)
    }
}
