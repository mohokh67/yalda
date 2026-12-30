import SkyReports
import SwiftUI
import WidgetKit

/// Sunrise, Sunset and Daylight of Today at one Place, with the Next Event in large text. The medium size also has
/// Golden Hour and the Moon.
struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "Today", intent: PlaceSelection.self, provider: SkyReportTimeline()) { entry in
            TodayWidgetView(entry: entry)
                .containerBackground(for: .widget) { TodayWidgetBackground(entry: entry) }
                .widgetURL(entry.place?.link)
        }
        .configurationDisplayName("Today")
        .description("Sunrise, Sunset and Daylight for one place. The wide size also has Golden Hour and the Moon Phase.")
        .supportedFamilies([.systemSmall, .systemMedium])
        // The horizon goes from one edge to the other.
        .contentMarginsDisabled()
    }
}

/// Everything except the colors of the sky and the ground. iOS removes these on a tinted or clear Home Screen and in
/// StandBy, so nothing here needs them.
struct TodayWidgetView: View {
    let entry: SkyReportEntry

    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.showsWidgetContainerBackground) private var hasBackground

    var body: some View {
        let sky = SkyColors(entry, scheme: scheme)
        let (skyInk, groundInk) = sky.inks(hasBackground: hasBackground)
        let isWide = family == .systemMedium
        Group {
            if let place = entry.place, let sun = entry.report.sun {
                if textSize.isTooLargeForPicture {
                    TodayList(place: place, report: entry.report, sun: sun, isWide: isWide).foregroundStyle(skyInk)
                } else {
                    TodayPicture(
                        place: place, report: entry.report, sun: sun, sky: sky, skyInk: skyInk, groundInk: groundInk,
                        isWide: isWide
                    )
                }
            } else {
                NoPlace(moon: entry.report.moon, hasBackground: hasBackground)
            }
        }
        // `Text` shows times in the time zone of the environment.
        .environment(\.timeZone, entry.report.timeZone)
    }
}

/// The sky and the ground, or only the sky when the text needs all the room.
struct TodayWidgetBackground: View {
    let entry: SkyReportEntry

    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let sky = SkyColors(entry, scheme: scheme)
        if entry.place == nil {
            NoPlace.Background(sky: sky)
        } else if textSize.isTooLargeForPicture {
            // `skyInk` fits only this part of the sky.
            LinearGradient(colors: [sky.zenith.color, sky.middle.color], startPoint: .top, endPoint: .bottom)
        } else {
            VStack(spacing: 0) {
                // On a small iPhone, the time ends at 85% of the sky.
                sky.gradient(middleLocation: 0.85)
                sky.ground.color.frame(height: TodayPicture.groundHeight(isWide: family == .systemMedium))
            }
        }
    }
}

/// The picture of the main screen in small: the arc of the Sun above the horizon, and the times below it.
private struct TodayPicture: View {
    let place: SavedPlace
    let report: SkyReport
    let sun: SkyReport.Sun
    let sky: SkyColors
    let skyInk: Color
    let groundInk: Color
    let isWide: Bool

    static func groundHeight(isWide: Bool) -> CGFloat { isWide ? 58 : 44 }
    private var groundHeight: CGFloat { Self.groundHeight(isWide: isWide) }
    private var isPolarNight: Bool { if case .polarNight = sun.allDay { true } else { false } }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if isWide {
                headline
                    .frame(maxHeight: .infinity, alignment: .top)
                    // Below the Moon.
                    .background { if !isPolarNight { arc(maxRise: 48).padding(.top, 48) } }
                    .horizonLine(groundInk)
            } else {
                headline.layoutPriority(1)
                // The arc gets the room that the text does not need, so it is lower on a small iPhone.
                arc(maxRise: 40).frame(minHeight: 12).horizonLine(groundInk)
            }
            // The text of all columns has the same size.
            ViewThatFits(in: .horizontal) {
                ForEach([1, 0.9, 0.8], id: \.self) {
                    if isWide { wideGround(textScale: $0) } else { ground.font(.caption2.scaled(by: $0)) }
                }
                if isWide { wideGroundInRows }
            }
            .padding(.horizontal, isWide ? 14 : 8)
            .frame(height: groundHeight)
            .foregroundStyle(groundInk)
        }
    }

    private var headline: some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                PlaceName(place: place, report: report).font(.caption)
                NextEventText(sun: sun, timeFont: .largeTitle.weight(.light))
            }
            if isWide {
                Spacer(minLength: 0)
                HStack(spacing: 8) {
                    MoonPhaseName(
                        moon: report.moon, alignment: .trailing, font: .caption.weight(.semibold), detailsFont: .caption
                    )
                    SmallMoonPicture(phaseAngle: report.moon.phaseAngle, isUpsideDown: report.moon.isUpsideDown)
                        .frame(width: 34, height: 34)
                }
                .fixedSize()
                .readAfterSun()
            }
        }
        .foregroundStyle(skyInk)
        .padding([.top, .horizontal], 13)
    }

    @ViewBuilder private var ground: some View {
        if sun.allDay == nil {
            HStack(spacing: 2) {
                SunValues(sun: sun) { column($0, $1).frame(maxWidth: .infinity) }
            }
        } else {
            AllDayEnd(sun: sun)
        }
    }

    @ViewBuilder private func wideGround(textScale: CGFloat) -> some View {
        let (font, valueFont) = (Font.caption2.scaled(by: textScale), Font.footnote.scaled(by: textScale))
        if sun.allDay == nil {
            VStack(spacing: 3) {
                HStack(spacing: 2) {
                    SunValues(sun: sun) { column($0, $1.font(valueFont)).frame(maxWidth: .infinity) }
                }
                GoldenHour(periods: sun.goldenHour) { name, value in
                    HStack(spacing: 5) {
                        Circle().fill(sky.lights.golden.color).frame(width: 7, height: 7).accessibilityHidden(true)
                        name
                        value.fontWeight(.semibold)
                    }
                }
            }
            .font(font)
        } else {
            HStack(spacing: 12) {
                AllDayEnd(sun: sun).fixedSize()
                if isPolarNight { arcBelowHorizon } else { Spacer(minLength: 0) }
                GoldenHour(periods: sun.goldenHour) { column($0, $1) }
            }
            .font(valueFont)
        }
    }

    /// For a Golden Hour that starts after midnight on a day with Midnight Sun, because its text is very long.
    private var wideGroundInRows: some View {
        VStack(alignment: .leading, spacing: 1) {
            AllDayEnd(sun: sun, isInOneLine: true)
            GoldenHour(periods: sun.goldenHour, row: nameAboveValue)
        }
        .font(.caption2)
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// On a Polar Night, all of the arc is below the horizon, so it is between the texts. The text ends above its ends.
    private var arcBelowHorizon: some View {
        SunArc(sun: sun, day: report.day, geometry: .widget(rise: 0, groundHeight: groundHeight), sky: sky)
            .frame(height: groundHeight, alignment: .top)
            .clipped()
            .padding(.horizontal, -30)
    }

    private func column(_ name: Text, _ value: Text) -> some View {
        VStack(spacing: 0) {
            name
            value.fontWeight(.semibold)
        }
        .fixedSize()
    }

    private func arc(maxRise: CGFloat) -> some View {
        GeometryReader { arc(rise: min($0.size.height, maxRise)).frame(maxHeight: .infinity, alignment: .bottom) }
    }

    /// The ground hides the arc, because the times are there. On a Polar Night, all of the arc is below the horizon,
    /// so in the small size it stays visible next to the date.
    private func arc(rise: CGFloat) -> some View {
        // The room for the text next to the arc.
        let leading: CGFloat = if isWide { 130 } else if isPolarNight { 72 } else { 0 }
        return SunArc(sun: sun, day: report.day, geometry: .widget(rise: rise, groundHeight: groundHeight), sky: sky)
            .frame(height: rise + (isPolarNight ? groundHeight : 0), alignment: .top)
            .clipped()
            .padding(.leading, leading)
            .frame(height: rise, alignment: .top)
    }
}

/// All values below each other, for large text. The Next Event is the first one.
private struct TodayList: View {
    let place: SavedPlace
    let report: SkyReport
    let sun: SkyReport.Sun
    let isWide: Bool

    var body: some View {
        FittingText {
            if isWide { wideList } else { list }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 1) {
            headline
            Spacer(minLength: 2)
            values
        }
    }

    private var wideList: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 1) { headline }
                    // Without this, VoiceOver reads the first value of the other column before the Next Event.
                    .accessibilitySortPriority(1)
                VStack(alignment: .leading, spacing: 1) {
                    values
                    HStack(spacing: 6) {
                        SmallMoonPicture(phaseAngle: report.moon.phaseAngle, isUpsideDown: report.moon.isUpsideDown)
                            .frame(width: 20, height: 20)
                        MoonPhaseName(
                            moon: report.moon, alignment: .leading, font: .caption2.weight(.semibold), detailsFont: .caption2,
                            hasIllumination: false
                        )
                        .lineLimit(1)
                    }
                    .readAfterSun()
                }
                // As wide as its longest row, so that only the name of the Place can be cut off.
                .fixedSize(horizontal: true, vertical: false)
            }
            // Without this, the stack offers less height, and the text of the Next Event becomes small.
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 2)
            GoldenHour(periods: sun.goldenHour, row: nameAboveValue).font(.caption2)
        }
    }

    @ViewBuilder private var headline: some View {
        PlaceName(place: place, report: report).inList
        NextEventText(sun: sun, timeFont: .title.weight(.medium))
    }

    @ViewBuilder private var values: some View {
        if sun.allDay == nil {
            SunValues(sun: sun, isNextHidden: true) { name, value in
                HStack(spacing: 6) {
                    name.frame(maxWidth: .infinity, alignment: .leading)
                    value.fontWeight(.semibold).layoutPriority(1)
                }
            }
            .font(.caption2)
        } else {
            AllDayEnd(sun: sun).font(.caption)
        }
    }
}

/// The Next Event in large text. On a Polar Night or a day with Midnight Sun, it says why there is none on this day.
private struct NextEventText: View {
    let sun: SkyReport.Sun
    let timeFont: Font

    var body: some View {
        if let allDay = sun.allDay {
            Text(allDay.text)
                .font(.subheadline.weight(.semibold))
                // The ideal width is for `TodayList`. Without it, large text would become small to fit in one line.
                .frame(idealWidth: 120, maxWidth: .infinity, alignment: .leading)
        } else if let next = sun.nextEvent {
            VStack(alignment: .leading, spacing: 0) {
                Text(next.title).font(.caption.weight(.semibold))
                EventTime(next: next).font(timeFont)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .accessibilityElement(children: .combine)
            .accessibilityValue("Next Event")
        }
    }
}

/// When the Polar Night or the Midnight Sun ends.
private struct AllDayEnd: View {
    let sun: SkyReport.Sun
    var isInOneLine = false

    var body: some View {
        if let next = sun.nextEvent {
            let layout = isInOneLine
                ? AnyLayout(HStackLayout(spacing: 5)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            layout {
                Text(next.title)
                EventTime(next: next).fontWeight(.semibold)
            }
            .lineLimit(1)
            .accessibilityElement(children: .combine)
        }
    }
}

/// The time, or the date when the event is more than one day away.
private struct EventTime: View {
    let next: SkyReport.NextEvent

    var body: some View {
        if next.isFarAway {
            Text(next.time, format: .dateTime.weekday().day().month())
                .accessibilityLabel(Text(next.time, format: .dateTime.weekday(.wide).day().month(.wide)))
        } else {
            Text(next.time, format: .dateTime.hour().minute()).monospacedDigit()
        }
    }
}

private func nameAboveValue(_ name: Text, _ value: Text) -> some View {
    VStack(alignment: .leading, spacing: 1) {
        name
        value.fontWeight(.semibold)
    }
}

/// The times of Golden Hour in one line.
private struct GoldenHour<Row: View>: View {
    let periods: SkyReport.LightPeriods
    /// The layout of the name and the times.
    @ViewBuilder let row: (Text, Text) -> Row

    @Environment(\.timeZone) private var timeZone

    var body: some View {
        row(Text("Golden Hour"), times)
            .lineLimit(1)
            .accessibilityElement(children: .combine)
    }

    private var times: Text {
        switch periods {
        case .morningAndEvening(let morning, let evening):
            let (morning, evening) = (morning.map { PeriodText($0, in: timeZone) }, evening.map { PeriodText($0, in: timeZone) })
            let tooHigh = String(localized: "None, because the Sun stays too high")
            let spoken = [
                String(localized: "Morning, \(morning?.spoken ?? tooHigh)"), String(localized: "Evening, \(evening?.spoken ?? tooHigh)"),
            ]
            let text = switch (morning, evening) {
            case let (morning?, evening?): Text("\(morning.inOneLine) and \(evening.inOneLine)")
            case let (morning?, nil): Text("Morning, \(morning.inOneLine)")
            case let (nil, evening?): Text("Evening, \(evening.inOneLine)")
            case (nil, nil): Text("None")
            }
            return text.accessibilityLabel(Text(verbatim: spoken.joined(separator: ", ")))
        case .unbroken(let period):
            let text = PeriodText(period, in: timeZone)
            let spoken = [text.spoken, String(localized: "One period, from morning to evening")]
            return Text(verbatim: text.inOneLine).accessibilityLabel(Text(verbatim: spoken.joined(separator: ", ")))
        case .doesNotOccur(.sunTooHigh):
            return Text("None").accessibilityLabel(Text("None, because the Sun stays too high"))
        case .doesNotOccur(.sunTooLow):
            return Text("None").accessibilityLabel(Text("None, because the Sun stays too low"))
        }
    }
}

/// Sunrise, Daylight and Sunset.
private struct SunValues<Row: View>: View {
    let sun: SkyReport.Sun
    /// Whether to leave out the event that is already in large text.
    var isNextHidden = false
    /// The layout of a name and its value.
    @ViewBuilder let row: (Text, Text) -> Row

    var body: some View {
        Group {
            if !(isNextHidden && sun.isSunriseNext) { row(Text("Sunrise"), time(sun.sunrise)) }
            row(
                Text("Daylight"),
                Text(verbatim: sun.daylight.narrowHoursAndMinutes)
                    .accessibilityLabel(Text(verbatim: sun.daylight.hoursAndMinutesInWords))
            )
            if !(isNextHidden && sun.isSunsetNext) { row(Text("Sunset"), time(sun.sunset)) }
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
    }

    private func time(_ time: Date?) -> Text {
        if let time { return Text(time, format: .dateTime.hour().minute()).monospacedDigit() }
        return Text("None").accessibilityLabel(Text("None today"))
    }
}
