import Foundation

/// Decides when a new picture is due. Comparing against the last time a change should have happened,
/// rather than waiting for a timer to fire then, is what makes a Mac that was asleep or off catch up
/// when it is opened.
public struct Schedule: Equatable, Sendable {
    /// The time of day to change, in minutes after midnight.
    public let minuteOfDay: Int

    public init(minuteOfDay: Int) {
        let day = 24 * 60
        self.minuteOfDay = (minuteOfDay % day + day) % day
    }

    /// The latest change time that is not in the future.
    public func lastChange(before now: Date, calendar: Calendar = .current) -> Date {
        let today = calendar.date(bySettingHour: minuteOfDay / 60, minute: minuteOfDay % 60, second: 0, of: now)!
        return today <= now ? today : calendar.date(byAdding: .day, value: -1, to: today)!
    }

    public func nextChange(after now: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: 1, to: lastChange(before: now, calendar: calendar))!
    }

    public func isDue(lastUpdated: Date?, now: Date, calendar: Calendar = .current) -> Bool {
        guard let lastUpdated else { return true }
        return lastUpdated < lastChange(before: now, calendar: calendar)
    }
}
