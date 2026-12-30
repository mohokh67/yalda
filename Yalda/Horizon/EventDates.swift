import SwiftUI

extension FormatStyle where Self == Date.FormatStyle {
    /// Such as "Mon 6 Apr at 00:15". It has no year, so use it only for an event in the next months.
    static var dayAndTime: Self { .dateTime.weekday().day().month().hour().minute() }
    /// The same with full words, for VoiceOver.
    static var spokenDayAndTime: Self { .dateTime.weekday(.wide).day().month(.wide).hour().minute() }
}

struct DayAndTime: View {
    let time: Date

    var body: some View {
        Text(time, format: .dayAndTime)
            .accessibilityLabel(Text(time, format: .spokenDayAndTime))
    }
}

/// In the place of the time, on a day with no Sunrise, Sunset, Moonrise or Moonset.
struct NoEvent: View {
    let isToday: Bool

    var body: some View {
        isToday ? Text("None today") : Text("None on this day")
    }
}

extension Calendar {
    /// The calendar of the user, with the days of a different time zone.
    static func current(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar.current
        calendar.timeZone = timeZone
        return calendar
    }
}

/// A period that can be years away, such as "Mon, 2 Aug 2027, 09:04 – 10:59". After midnight, it has two dates.
struct DatedPeriodText {
    let visible: String
    /// With full words, for VoiceOver.
    let spoken: String

    init(_ period: DateInterval, in timeZone: TimeZone) {
        let calendar = Calendar.current(in: timeZone)
        visible = (period.start..<period.end).formatted(
            Date.IntervalFormatStyle(calendar: calendar, timeZone: timeZone).weekday().day().month().year().hour().minute()
        )

        let time = Date.FormatStyle(timeZone: timeZone).hour().minute()
        let dateAndTime = time.weekday(.wide).day().month(.wide).year()
        let isOneDay = calendar.isDate(period.start, inSameDayAs: period.end)
        let (start, end) = (period.start.formatted(dateAndTime), period.end.formatted(isOneDay ? time : dateAndTime))
        spoken = String(
            localized: "from \(start) to \(end)",
            comment: "VoiceOver reads this for a period. The values are the times when it starts and ends. They can have a date, such as \"Monday 2 August 2027 at 09:04\""
        )
    }
}
