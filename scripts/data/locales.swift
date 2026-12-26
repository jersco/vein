// What the Mac's own formatters print for the regions the tests use, so that no value is written from memory:
//   swift scripts/data/locales.swift
// The first block per region is what its host sends (`ui.Locale.read`), for the presets in pkg/testing/locales.blood. The second is
// what Vein should write, for locales_tests.blood. The names there are English, as an app without translations has them.
import Foundation

let regions = ["en_US", "de_DE", "fr_FR", "en_IN", "en_EG", "en_GB", "ja_JP", "de_CH", "sv_SE", "es_ES", "tr_TR", "ko_KR"]
let utc = TimeZone(identifier: "UTC")!

func shown(_ s: String) -> String {
    s.unicodeScalars.map { $0.value >= 32 && $0.value < 127 ? String($0) : String(format: "\\u{%X}", $0.value) }.joined()
}

func number(_ id: String, _ x: Double, _ places: Int, _ style: NumberFormatter.Style = .decimal) -> String {
    let f = NumberFormatter()
    f.locale = Locale(identifier: id)
    f.numberStyle = style
    f.minimumFractionDigits = places
    f.maximumFractionDigits = places
    f.roundingMode = .halfUp
    return f.string(from: NSNumber(value: x))!
}

func date(_ id: String, _ template: String, _ y: Int, _ m: Int, _ d: Int, _ h: Int = 13, _ min: Int = 5) -> String {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = utc
    let f = DateFormatter()
    f.locale = Locale(identifier: id)
    f.calendar = calendar
    f.timeZone = utc
    f.setLocalizedDateFormatFromTemplate(template)
    return f.string(from: calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!)
}

for region in regions {
    var calendar = Calendar(identifier: .gregorian)
    calendar.locale = Locale(identifier: region)
    print("== \(region)")
    let sends = ["\(calendar.firstWeekday - 1)", number(region, -1234567.8, 1), number(region, 1234, 0),
                 number(region, 0.25, 0, .percent), date(region, "yMd", 2026, 1, 5), date(region, "jm", 2026, 1, 5), date(region, "jm", 2026, 1, 5, 9)]
    print("sends  " + sends.map(shown).joined(separator: "\\n"))
    let english = "en_" + region.split(separator: "_")[1]
    let writes = [number(region, 1234567, 0), number(region, -1234.5, 2), number(region, 9300, 0), number(region, -0.4, 0),
                  date(region, "yMd", 2026, 12, 24), date(english, "yMMMd", 2026, 12, 24), date(english, "yMMMMEEEEd", 2026, 12, 24),
                  date(english, "MMMd", 2026, 12, 24), date(region, "jm", 2026, 12, 24, 14, 5), date(region, "jm", 2026, 12, 24, 9, 5)]
    print("writes " + writes.map(shown).joined(separator: " | "))
}
