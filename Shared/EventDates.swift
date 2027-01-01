import SkyReports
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

/// An event that can be on a different day, so its date is before its time.
struct NextTime: View {
    let name: LocalizedStringKey
    let time: Date
    let alignment: HorizontalAlignment
    var font: Font = .subheadline
    var timeFont: Font = .headline

    var body: some View {
        VStack(alignment: alignment, spacing: 1) {
            Text(name).font(font)
            DayAndTime(time: time).font(timeFont)
        }
        .accessibilityElement(children: .combine)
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

/// The times of one period, such as "05:48 – 06:53".
struct PeriodText {
    let visible: String
    /// With words in the place of the dash, and with `otherDay`.
    let spoken: String
    let otherDay: String?
    /// `visible` with `otherDay`.
    var inOneLine: String { otherDay.map { String(localized: "\(visible), \($0)") } ?? visible }

    init(_ period: SkyReport.Period, in timeZone: TimeZone) {
        func time(_ date: Date) -> String {
            date.formatted(Date.FormatStyle(timeZone: timeZone).hour().minute())
        }
        let otherDay: String? =
            switch period.otherDay {
            case .dayBefore: String(localized: "on the day before")
            case .nextDay: String(localized: "on the next day")
            case nil: nil
            }
        self.otherDay = otherDay

        let spoken: String
        switch (period.start, period.end) {
        case let (start?, end?):
            let calendar = Calendar.current(in: timeZone)
            // The interval style writes "AM" only one time. But it adds the dates when midnight is in the period.
            visible =
                calendar.isDate(start, inSameDayAs: end)
                ? (start..<end).formatted(Date.IntervalFormatStyle(calendar: calendar, timeZone: timeZone).hour().minute())
                : String(localized: "\(time(start)) – \(time(end))")
            spoken = String(localized: "from \(time(start)) to \(time(end))")
        case (nil, let end?):
            visible = String(localized: "until \(time(end))")
            spoken = visible
        case (let start?, nil):
            visible = String(localized: "from \(time(start))")
            spoken = visible
        case (nil, nil):
            visible = String(localized: "all day")
            spoken = visible
        }
        self.spoken = otherDay.map { String(localized: "\(spoken), \($0)") } ?? spoken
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
            comment:
                "VoiceOver reads this for a period. The values are the times when it starts and ends. They can have a date, such as \"Monday 2 August 2027 at 09:04\""
        )
    }
}
