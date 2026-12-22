import Foundation

/// Decides when a new picture is due. Comparing against the last 7 AM, rather than waiting for a
/// timer to fire at 7 AM, is what makes a Mac that was asleep or off catch up when it is opened.
public enum Schedule {
    public static let hour = 7

    /// The latest 7 AM that is not in the future.
    public static func lastChange(before now: Date, calendar: Calendar = .current) -> Date {
        let today = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: now)!
        return today <= now ? today : calendar.date(byAdding: .day, value: -1, to: today)!
    }

    public static func nextChange(after now: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: 1, to: lastChange(before: now, calendar: calendar))!
    }

    public static func isDue(lastUpdated: Date?, now: Date, calendar: Calendar = .current) -> Bool {
        guard let lastUpdated else { return true }
        return lastUpdated < lastChange(before: now, calendar: calendar)
    }
}
