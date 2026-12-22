import Foundation

/// A Bing edition with its own daily picture. Each one changes at midnight in its own time zone.
public struct Region: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    let timeZone: String

    public static let all: [Region] = [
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

    /// True if this edition changes between midnight and 7 AM local time, so 7 AM gets today's picture.
    func isFreshByMorning(now: Date, calendar: Calendar) -> Bool {
        var theirs = Calendar(identifier: .gregorian)
        theirs.timeZone = TimeZone(identifier: timeZone)!
        return calendar.component(.hour, from: theirs.startOfDay(for: now)) < Schedule.hour
    }

    /// The Mac's own country if its picture is ready by 7 AM, otherwise an English edition that is.
    public static func automatic(country: String?, now: Date = Date(), calendar: Calendar = .current) -> Region {
        let own = country.flatMap { code in all.first { $0.id.hasSuffix("-" + code) } }
        let candidates = [own] + ["en-GB", "en-IN", "en-US"].map(named)
        return candidates.compactMap { $0 }.first { $0.isFreshByMorning(now: now, calendar: calendar) }
            ?? own ?? named("en-GB")!
    }
}
