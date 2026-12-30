import Foundation

/// A day on the calendar, such as 21 June 2027. It is not a moment, so it is the same date at each Place.
public struct CalendarDate: Hashable, Sendable {
    private let year, month, day: Int

    /// The date that the clocks in this time zone show at this moment.
    public init(of moment: Date, in timeZone: TimeZone) {
        let date = Calendar(gregorianIn: timeZone).dateComponents([.year, .month, .day], from: moment)
        (year, month, day) = (date.year!, date.month!, date.day!)
    }

    init(year: Int, month: Int, day: Int) {
        (self.year, self.month, self.day) = (year, month, day)
    }

    /// 12:00 on this date. In some time zones, a day can start at 01:00, but each day has a noon. When the
    /// date does not exist, because the Place went across the date line, it is the next day.
    func noon(in calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }
}

extension SkyReport {
    /// - Parameters:
    ///   - date: `nil` for Today.
    ///   - now: The present moment.
    public init(place: Place?, date: CalendarDate?, now: Date, phoneTimeZone: TimeZone) {
        let calendar = Calendar(gregorianIn: place?.timeZone ?? phoneTimeZone)
        self.init(place: place, day: date?.noon(in: calendar) ?? now, now: now, phoneTimeZone: phoneTimeZone)
    }

    /// The reports of Today and the 6 days after it. This does not depend on the date that the user selected.
    public static func week(place: Place?, now: Date, phoneTimeZone: TimeZone) -> [SkyReport] {
        let today = SkyReport(place: place, day: now, now: now, phoneTimeZone: phoneTimeZone)
        // The end of one day is the start of the next one, also when the clocks change or when a date does not exist.
        return Array(sequence(first: today) {
            SkyReport(place: place, day: $0.day.end, now: now, phoneTimeZone: phoneTimeZone)
        }.prefix(7))
    }

    public var date: CalendarDate { CalendarDate(of: day.start, in: timeZone) }

    /// All moments of the dates that the user can select.
    public var selectableDates: ClosedRange<Date> {
        let calendar = Calendar(gregorianIn: timeZone)
        let (first, last) = (CalendarDate(year: 1900, month: 1, day: 1), CalendarDate(year: 2100, month: 12, day: 31))
        return calendar.day(of: first.noon(in: calendar)).start...(calendar.day(of: last.noon(in: calendar)).end - 1)
    }
}
