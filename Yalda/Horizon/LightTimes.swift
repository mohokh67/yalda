import SkyReports
import SwiftUI

/// Golden Hour is first and has larger text than Blue Hour, because photographers plan with it.
struct GoldenAndBlueHour: View {
    let sun: SkyReport.Sun
    let sky: SkyColors

    var body: some View {
        LightSection(title: "Golden Hour and Blue Hour", sky: sky) {
            LightBars(sun: sun, colors: sky.lights)
            LightRow(name: "Golden Hour", color: sky.lights.golden, periods: sun.goldenHour, isImportant: true)
            LightRow(name: "Blue Hour", color: sky.lights.blue, periods: sun.blueHour)
        }
    }
}

/// The three stages of Twilight, and Full Darkness.
struct Twilight: View {
    let sun: SkyReport.Sun
    let sky: SkyColors

    var body: some View {
        LightSection(title: "Twilight", sky: sky) {
            LightRow(name: "Civil", color: sky.lights.blue, periods: sun.civilTwilight)
            LightRow(name: "Nautical", color: sky.lights.nautical, periods: sun.nauticalTwilight)
            LightRow(name: "Astronomical", color: sky.lights.astronomical, periods: sun.astronomicalTwilight)
            LightRow(
                name: "Fully dark", color: sky.lights.fullDarkness, periods: sun.fullDarkness,
                whenTooHigh: "The sky does not get fully dark"
            )
        }
    }
}

private struct LightSection<Content: View>: View {
    let title: LocalizedStringKey
    let sky: SkyColors
    @ViewBuilder let content: Content

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            if !textSize.isAccessibilitySize {
                MorningAndEvening { Text("Morning") } evening: { Text("Evening") }
                    .font(.footnote)
                    // VoiceOver reads these words in each row.
                    .accessibilityHidden(true)
            }
            content
        }
        .foregroundStyle(sky.groundInk)
    }
}

/// The name of one kind of light, and below it the times, or the reason why it does not occur.
private struct LightRow: View {
    let name: LocalizedStringKey
    let color: RGB
    let periods: SkyReport.LightPeriods
    var isImportant = false
    var whenTooHigh: LocalizedStringResource = "None, because the Sun stays too high"

    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.timeZone) private var timeZone
    @ScaledMetric private var dotSize = 9

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 7) {
                Circle().fill(color.color).frame(width: dotSize, height: dotSize)
                Text(name).font(isImportant ? .headline : .subheadline)
            }
            switch periods {
            case .morningAndEvening(let morning, let evening):
                MorningAndEvening {
                    half("Morning", morning) { Text("Morning, \($0)") }
                } evening: {
                    half("Evening", evening) { Text("Evening, \($0)") }
                }
            case .unbroken(let period):
                let text = PeriodText(period, in: timeZone)
                times(text).accessibilityLabel(text.spoken)
                Text("One period, from morning to evening").font(.footnote)
            case .doesNotOccur(.sunTooHigh):
                Text(whenTooHigh).font(.subheadline)
            case .doesNotOccur(.sunTooLow):
                Text("None, because the Sun stays too low").font(.subheadline)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// - Parameter label: Adds the name of the half day for VoiceOver, because the title of the column is not in this row.
    private func half(
        _ name: LocalizedStringKey, _ period: SkyReport.Period?, label: (String) -> Text
    ) -> some View {
        let text = period.map { PeriodText($0, in: timeZone) }
        return VStack(alignment: .leading, spacing: 0) {
            if textSize.isAccessibilitySize {
                Text(name).font(.footnote)
            }
            if let text {
                times(text)
                if let otherDay = text.otherDay {
                    Text(otherDay).font(.footnote)
                }
            } else {
                Text(whenTooHigh).font(.footnote)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label(text?.spoken ?? String(localized: whenTooHigh)))
    }

    private func times(_ text: PeriodText) -> some View {
        Text(text.visible)
            .font(isImportant ? .title3.weight(.semibold) : .body)
            .monospacedDigit()
    }
}

/// Two equal columns. Very large text does not fit in a column, so the evening is then below the morning.
private struct MorningAndEvening<Morning: View, Evening: View>: View {
    @ViewBuilder let morning: Morning
    @ViewBuilder let evening: Evening

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(alignment: .top, spacing: columnSpacing))
        layout {
            morning.frame(maxWidth: .infinity, alignment: .leading)
            evening.frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// The times of one period, such as "05:48 – 06:53".
private struct PeriodText {
    let visible: String
    /// With words in the place of the dash, and with `otherDay`.
    let spoken: String
    let otherDay: String?

    init(_ period: SkyReport.Period, in timeZone: TimeZone) {
        func time(_ date: Date) -> String {
            date.formatted(Date.FormatStyle(timeZone: timeZone).hour().minute())
        }
        let otherDay: String? = switch period.otherDay {
        case .dayBefore: String(localized: "on the day before")
        case .nextDay: String(localized: "on the next day")
        case nil: nil
        }
        self.otherDay = otherDay

        let spoken: String
        switch (period.start, period.end) {
        case let (start?, end?):
            var calendar = Calendar.current
            calendar.timeZone = timeZone
            // The interval style writes "AM" only one time. But it adds the dates when midnight is in the period.
            visible = calendar.isDate(start, inSameDayAs: end)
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

/// The order of Golden Hour and Blue Hour, and how long they are in relation to each other. There is
/// one bar for the morning and one for the evening, or one long bar when a period goes across noon.
private struct LightBars: View {
    let sun: SkyReport.Sun
    let colors: LightColors

    var body: some View {
        let bars = bars
        if bars.contains(where: { !$0.isEmpty }) {
            HStack(spacing: columnSpacing) {
                ForEach(bars.indices, id: \.self) { bar(bars[$0]) }
            }
            // The rows say the same in words.
            .accessibilityHidden(true)
        }
    }

    private typealias Part = (color: RGB, duration: TimeInterval)

    private var bars: [[Part]] {
        func parts(_ periods: SkyReport.LightPeriods, _ color: RGB) -> (morning: [Part], noon: [Part], evening: [Part]) {
            func part(_ period: SkyReport.Period?) -> [Part] { period.map { [(color, $0.duration)] } ?? [] }
            return switch periods {
            case .morningAndEvening(let morning, let evening): (part(morning), [], part(evening))
            case .unbroken(let period): ([], part(period), [])
            case .doesNotOccur: ([], [], [])
            }
        }
        let (blue, golden) = (parts(sun.blueHour, colors.blue), parts(sun.goldenHour, colors.golden))
        let noon = blue.noon + golden.noon
        return noon.isEmpty
            ? [blue.morning + golden.morning, golden.evening + blue.evening]
            : [blue.morning + noon + blue.evening]
    }

    private func bar(_ parts: [Part]) -> some View {
        GeometryReader { proxy in
            let gap = 2.0
            let width = proxy.size.width - gap * Double(parts.count - 1)
            // A period can be shorter than half a minute, and its duration is then 0.
            let duration = max(parts.map(\.duration).reduce(0, +), 1)
            HStack(spacing: gap) {
                ForEach(parts.indices, id: \.self) {
                    parts[$0].color.color.frame(width: max(width * parts[$0].duration / duration, 0))
                }
            }
        }
        .frame(height: 12)
        .clipShape(.capsule)
    }
}

/// The space between the morning and the evening.
private let columnSpacing: CGFloat = 22
