import Foundation

/// A Bing edition with its own daily picture. Each one changes at midnight in its own time zone.
public struct Region: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    let timeZone: String

    /// What Bing shows in countries without an edition of their own.
    static let international = Region(id: "en-WW", name: "International", timeZone: "America/Los_Angeles")

    public static let all: [Region] = [
        international,
        Region(id: "pt-BR", name: "Brazil", timeZone: "America/Sao_Paulo"),
        Region(id: "en-CA", name: "Canada", timeZone: "America/Toronto"),
        Region(id: "zh-CN", name: "China", timeZone: "Asia/Shanghai"),
        Region(id: "fr-FR", name: "France", timeZone: "Europe/Paris"),
        Region(id: "de-DE", name: "Germany", timeZone: "Europe/Berlin"),
        Region(id: "en-IN", name: "India", timeZone: "Asia/Kolkata"),
        Region(id: "it-IT", name: "Italy", timeZone: "Europe/Rome"),
        Region(id: "ja-JP", name: "Japan", timeZone: "Asia/Tokyo"),
        Region(id: "es-ES", name: "Spain", timeZone: "Europe/Madrid"),
        Region(id: "en-GB", name: "United Kingdom", timeZone: "Europe/London"),
        Region(id: "en-US", name: "United States", timeZone: "America/Los_Angeles"),
    ]

    public static func named(_ id: String) -> Region? { all.first { $0.id == id } }

    /// The edition for the country set on the Mac, or International if Bing has none for it.
    public static func automatic(country: String?) -> Region {
        country.flatMap { code in all.first { $0.id.hasSuffix("-" + code) } } ?? international
    }

    /// 15 minutes after this edition gets its new picture, in local time.
    public func defaultSchedule(now: Date = Date(), calendar: Calendar = .current) -> Schedule {
        var theirs = Calendar(identifier: .gregorian)
        theirs.timeZone = TimeZone(identifier: timeZone)!
        let change = calendar.dateComponents([.hour, .minute], from: theirs.startOfDay(for: now))
        return Schedule(minuteOfDay: change.hour! * 60 + change.minute! + 15)
    }
}
