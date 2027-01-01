import Foundation

/// A day on the calendar, such as 21 June 2027. It is not a moment, so it is the same date at each Place.
public struct CalendarDate: Hashable, Comparable, Sendable {
    /// The dates that the user can select.
    public static let selectable = CalendarDate(year: 1900, month: 1, day: 1)...CalendarDate(year: 2100, month: 12, day: 31)

    private let year, month, day: Int

    /// The date that the clocks in this time zone show at this moment.
    public init(of moment: Date, in timeZone: TimeZone) {
        let date = Calendar(gregorianIn: timeZone).dateComponents([.year, .month, .day], from: moment)
        (year, month, day) = (date.year!, date.month!, date.day!)
    }

    private init(year: Int, month: Int, day: Int) {
        (self.year, self.month, self.day) = (year, month, day)
    }

    /// 12:00 on this date. In some time zones, a day can start at 01:00, but each day has a noon. When the
    /// date does not exist, because the Place went across the date line, it is the next day.
    public func noon(in timeZone: TimeZone) -> Date {
        Calendar(gregorianIn: timeZone).date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    public static func < (a: CalendarDate, b: CalendarDate) -> Bool {
        (a.year, a.month, a.day) < (b.year, b.month, b.day)
    }
}

extension TimeZone {
    /// The clocks of this time zone at this moment, but they never change. Give it to the date picker of iOS.
    /// With the real time zone, the picker stops the app near a date that does not exist, such as 30 December
    /// 2011 in Apia.
    public func withoutClockChanges(at moment: Date) -> TimeZone {
        TimeZone(secondsFromGMT: secondsFromGMT(for: moment))!
    }
}

extension SkyReport {
    /// - Parameters:
    ///   - date: `nil` for Today.
    ///   - now: The present moment.
    public init(place: Place?, date: CalendarDate?, now: Date, phoneTimeZone: TimeZone) {
        let day = date?.noon(in: place?.timeZone ?? phoneTimeZone) ?? now
        self.init(place: place, day: day, now: now, phoneTimeZone: phoneTimeZone)
    }

    /// The reports of Today and the days after it. This does not depend on the date that the user selected.
    ///
    /// - Parameter count: The number of days, with Today.
    public static func nextDays(_ count: Int, place: Place?, now: Date, phoneTimeZone: TimeZone) -> [SkyReport] {
        let today = SkyReport(place: place, day: now, now: now, phoneTimeZone: phoneTimeZone)
        // The end of one day is the start of the next one, also when the clocks change or when a date does not exist.
        return Array(
            sequence(first: today) {
                SkyReport(place: place, day: $0.day.end, now: now, phoneTimeZone: phoneTimeZone)
            }.prefix(count))
    }

    public var date: CalendarDate { CalendarDate(of: day.start, in: timeZone) }
}
