import SkyReports
import SwiftUI

/// Today and the 6 days after it, so that the user can compare them. A tap on a day shows all its data.
struct Week: View {
    let place: Place
    /// Any moment of Today.
    let now: Date
    @Binding var selectedDate: CalendarDate?

    var body: some View {
        let week = SkyReport.week(place: place, now: now, phoneTimeZone: .autoupdatingCurrent)
        VStack(alignment: .leading, spacing: 8) {
            Text("Next 7 days")
                .font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            // All rows have the same layout, so that the user can compare them.
            ViewThatFits(in: .horizontal) {
                rows(week, columns: week)
                rows(week, columns: nil)
            }
        }
    }

    private func rows(_ week: [SkyReport], columns: [SkyReport]?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(week, id: \.day.start) { report in
                let row = WeekRow(report: report, columns: columns)
                if report.isToday {
                    row
                } else {
                    Button { selectedDate = report.date } label: { row }
                        .buttonStyle(.plain)
                }
            }
        }
    }
}

/// The Sunrise, Daylight, Sunset and Moon of one day.
struct WeekRow: View {
    let report: SkyReport
    /// The reports of all rows, so that each column is as wide as its longest text. `nil` when the text is too
    /// large for columns. The values are then below each other.
    let columns: [SkyReport]?

    var body: some View {
        Group {
            if let columns { line(columns) } else { list }
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    private func line(_ columns: [SkyReport]) -> some View {
        HStack(spacing: 10) {
            cell(\.shortDayName, columns, weight: report.isToday ? .bold : .regular).fontWeight(.bold)
            if let sun = report.sun {
                cell(\.sunriseText, columns).fontWeight(.medium)
                VStack(spacing: 2) {
                    DaylightBar(sun: sun, day: report.day)
                    // Not in the bar, because there is no room for it on a short winter day. The columns next to
                    // it are empty when the Sun stays up or down all day, so that text can be wider than the bar.
                    Text(sun.daylight.hoursAndMinutes)
                        .opacity(sun.allDayText == nil ? 1 : 0)
                        .overlay { sun.allDayText.map { Text($0).fixedSize() } }
                        .font(.caption)
                }
                cell(\.sunsetText, columns).fontWeight(.medium)
            }
            moon.frame(width: 24, height: 24)
        }
        .font(.subheadline)
        .monospacedDigit()
        .lineLimit(1)
    }

    private func cell(_ text: KeyPath<SkyReport, String>, _ columns: [SkyReport], weight: Font.Weight? = nil) -> some View {
        ZStack(alignment: .leading) {
            ForEach(Set(columns.map { $0[keyPath: text] }).sorted(), id: \.self) { Text($0).hidden() }
            Text(report[keyPath: text]).fontWeight(weight)
        }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 10) {
                Text(report.dayName).font(.headline)
                moon.frame(width: 40, height: 40)
            }
            ForEach(sunTexts(daylight: \.hoursAndMinutes), id: \.self) { Text($0) }
            Text(report.moon.phase.name)
        }
        .font(.subheadline)
        .padding(.vertical, 8)
    }

    private var moon: some View {
        SmallMoonPicture(phaseAngle: report.moon.phaseAngle, isUpsideDown: report.moon.isUpsideDown)
    }

    private var spoken: String {
        let day = report.isToday ? report.dayName : report.format.weekday(.wide).day().month(.wide).format(report.day.start)
        let texts = [day] + sunTexts(daylight: \.hoursAndMinutesInWords) + [String(localized: report.moon.phase.name)]
        return texts.joined(separator: ", ")
    }

    /// Such as "Sunrise 08:06", "Sunset 16:01" and "Daylight 7 h 55 min", or why there is no Sunrise and no Sunset.
    private func sunTexts(daylight: KeyPath<TimeInterval, String>) -> [String] {
        guard let sun = report.sun else { return [] }
        if let text = sun.allDayText { return [text] }
        return [
            sun.sunrise == nil ? report.sunriseText : String(localized: "Sunrise \(report.sunriseText)"),
            sun.sunset == nil ? report.sunsetText : String(localized: "Sunset \(report.sunsetText)"),
            String(localized: "Daylight \(sun.daylight[keyPath: daylight])"),
        ]
    }
}

/// The parts of the day when the Sun is up, from midnight on the left to midnight on the right.
private struct DaylightBar: View {
    let sun: SkyReport.Sun
    let day: DateInterval

    var body: some View {
        GeometryReader { proxy in
            ForEach(sun.timesAboveHorizon, id: \.start) { time in
                Rectangle()
                    .fill(LinearGradient(colors: Self.colors, startPoint: .leading, endPoint: .trailing))
                    .frame(width: time.duration / day.duration * proxy.size.width)
                    .offset(x: day.fraction(at: time.start) * proxy.size.width)
            }
        }
        .frame(minWidth: 60, maxWidth: .infinity)
        .frame(height: 10)
        .background(.foreground.opacity(0.14))
        .clipShape(.capsule)
    }

    /// The light is golden at Sunrise and at Sunset.
    private static let colors = [LightColors.light.golden.color, RGB.accent.color, LightColors.light.golden.color]
}

private extension SkyReport {
    /// In the time zone of the Place.
    var format: Date.FormatStyle { Date.FormatStyle(timeZone: timeZone) }

    var dayName: String { isToday ? String(localized: "Today") : format.weekday(.wide).format(day.start) }
    var shortDayName: String { isToday ? dayName : format.weekday().format(day.start) }

    /// Empty on a Polar Night or a day with Midnight Sun, because `allDayText` says why there is no time.
    var sunriseText: String { text(for: sun?.sunrise, whenMissing: "No Sunrise") }
    var sunsetText: String { text(for: sun?.sunset, whenMissing: "No Sunset") }

    private func text(for time: Date?, whenMissing text: LocalizedStringResource) -> String {
        if let time { return format.hour().minute().format(time) }
        return sun?.allDay == nil ? String(localized: text) : ""
    }
}

private extension SkyReport.Sun {
    /// `nil` on a day with a Sunrise or a Sunset.
    var allDayText: String? {
        switch allDay {
        case .polarNight: String(localized: "Sun stays down all day")
        case .midnightSun: String(localized: "Sun stays up all day")
        case nil: nil
        }
    }
}
