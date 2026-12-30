import SkyReports
import SwiftUI
import WidgetKit

/// Sunrise, Sunset and Daylight of Today at one Place, with the Next Event in large text.
struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "Today", intent: PlaceSelection.self, provider: SkyReportTimeline()) { entry in
            TodayWidgetView(entry: entry)
                .containerBackground(for: .widget) { TodayWidgetBackground(entry: entry) }
                .widgetURL(entry.place?.link)
        }
        .configurationDisplayName("Today")
        .description("Sunrise, Sunset and Daylight for one place.")
        .supportedFamilies([.systemSmall])
        // The horizon goes from one edge to the other.
        .contentMarginsDisabled()
    }
}

/// Everything except the colors of the sky and the ground. iOS removes these on a tinted or clear Home Screen and in
/// StandBy, so nothing here needs them.
struct TodayWidgetView: View {
    let entry: SkyReportEntry

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.showsWidgetContainerBackground) private var hasBackground

    var body: some View {
        let sky = SkyColors(entry, scheme: scheme)
        // Without the background, the color of the text comes from the mode of the phone.
        let (skyInk, groundInk) = hasBackground ? (sky.skyInk, sky.groundInk) : (.primary, .primary)
        Group {
            if let place = entry.place, let sun = entry.report.sun {
                if textSize.isTooLargeForPicture {
                    TodayList(place: place, report: entry.report, sun: sun).foregroundStyle(skyInk)
                } else {
                    TodayPicture(place: place, report: entry.report, sun: sun, sky: sky, skyInk: skyInk, groundInk: groundInk)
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

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let sky = SkyColors(entry, scheme: scheme)
        if entry.place == nil {
            VStack(spacing: 0) {
                LinearGradient(colors: sky.moonBand.map(\.color), startPoint: .top, endPoint: .bottom)
                RGB.accent.color.frame(height: NoPlace.buttonHeight)
            }
        } else if textSize.isTooLargeForPicture {
            // `skyInk` fits only this part of the sky.
            LinearGradient(colors: [sky.zenith.color, sky.middle.color], startPoint: .top, endPoint: .bottom)
        } else {
            VStack(spacing: 0) {
                // On a small iPhone, the time ends at 85% of the sky.
                sky.gradient(middleLocation: 0.85)
                sky.ground.color.frame(height: TodayPicture.groundHeight)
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

    static let groundHeight: CGFloat = 44

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                PlaceName(place: place, report: report).font(.caption)
                NextEventText(sun: sun, timeFont: .largeTitle.weight(.light))
            }
            .foregroundStyle(skyInk)
            .padding([.top, .horizontal], 13)
            .layoutPriority(1)
            // The arc gets the room that the text does not need, so it is lower on a small iPhone.
            GeometryReader { arc(rise: min($0.size.height, 40)).frame(maxHeight: .infinity, alignment: .bottom) }
                .frame(minHeight: 12)
            // The text of all columns has the same size.
            ViewThatFits(in: .horizontal) {
                times.font(.caption2)
                times.font(.caption2.scaled(by: 0.9))
                times.font(.caption2.scaled(by: 0.8))
            }
            .padding(.horizontal, 8)
            .frame(height: Self.groundHeight)
            .foregroundStyle(groundInk)
        }
    }

    @ViewBuilder private var times: some View {
        if sun.allDay == nil {
            HStack(spacing: 2) {
                SunValues(sun: sun) { name, value in
                    VStack(spacing: 0) {
                        name
                        value.fontWeight(.semibold)
                    }
                    .fixedSize()
                    .frame(maxWidth: .infinity)
                }
            }
        } else {
            AllDayEnd(sun: sun)
        }
    }

    /// The ground hides the arc, because the times are there. On a Polar Night, all of the arc is below the horizon,
    /// so it stays visible next to the date.
    private func arc(rise: CGFloat) -> some View {
        let isPolarNight = if case .polarNight = sun.allDay { true } else { false }
        return SunArc(sun: sun, day: report.day, geometry: .widget(rise: rise), sky: sky)
            .frame(height: rise + (isPolarNight ? Self.groundHeight : 0), alignment: .top)
            .clipped()
            .padding(.leading, isPolarNight ? 72 : 0)
            .frame(height: rise, alignment: .top)
            .overlay(alignment: .bottom) { groundInk.opacity(0.5).frame(height: 1).offset(y: 1) }
    }
}

/// All values below each other, for large text. The Next Event is the first one.
private struct TodayList: View {
    let place: SavedPlace
    let report: SkyReport
    let sun: SkyReport.Sun

    var body: some View {
        // As large as the user wants, but all values must be visible.
        ViewThatFits {
            ForEach(DynamicTypeSize.allCases.reversed(), id: \.self) {
                list.dynamicTypeSize(...$0)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 1) {
            PlaceName(place: place, report: report)
                .font(.caption2)
                // A long name must not make all the text smaller.
                .frame(minWidth: 0, idealWidth: 0, maxWidth: .infinity, alignment: .leading)
            NextEventText(sun: sun, timeFont: .title.weight(.medium))
            Spacer(minLength: 2)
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
}

private struct PlaceName: View {
    let place: SavedPlace
    let report: SkyReport

    var body: some View {
        HStack(spacing: 4) {
            Text(place.name)
            // Without a name, the text already says it.
            if place.isCurrentLocation, place.place.name != nil {
                Image(systemName: "location.fill")
                    .imageScale(.small)
                    .accessibilityLabel("Current Location")
            }
            if let text = report.timeDifferenceText(at: place) {
                Text(verbatim: report.timeDifference.signedHours)
                    .fontWeight(.semibold)
                    .layoutPriority(1)
                    .accessibilityLabel(text)
            }
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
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

    var body: some View {
        if let next = sun.nextEvent {
            VStack(alignment: .leading, spacing: 0) {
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

/// The Moon, because it needs no Place, and what the user must do.
private struct NoPlace: View {
    let moon: SkyReport.Moon
    let hasBackground: Bool

    static let buttonHeight: CGFloat = 38

    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 6) {
                picture.frame(width: 62, height: 62)
                VStack(spacing: 0) {
                    Text(moon.phase.name)
                        .font(.footnote.weight(.semibold))
                        .accessibilityLabel(Text("Moon Phase, \(String(localized: moon.phase.name))"))
                    if !textSize.isTooLargeForPicture {
                        Text("\(moon.illumination)% lit").font(.caption2)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            .foregroundStyle(hasBackground ? .white : .primary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            Label("Add a place", systemImage: "plus")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(hasBackground ? RGB.accentInk.color : .primary)
                .frame(height: Self.buttonHeight)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        // Larger text does not fit.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    @ViewBuilder private var picture: some View {
        let moon = MoonPicture(phaseAngle: moon.phaseAngle, isUpsideDown: moon.isUpsideDown)
        if renderingMode == .fullColor {
            moon
        } else {
            // iOS gives all colors the same white, so the dark side must be transparent.
            moon.luminanceToAlpha()
        }
    }
}

private extension SkyColors {
    /// The sky changes only with the entry, so it shows the middle of the day or of the night.
    init(_ entry: SkyReportEntry, scheme: ColorScheme) {
        let altitude = entry.report.sun?.skyAltitudeUntilNextEvent ?? SkyReport.TwilightDepth.astronomical
        self.init(altitude: altitude, scheme: scheme)
        // On the Home Screen of iOS 27, a layer of glass makes the sky up to 13% lighter. White text is then hard to
        // read on the brightest skies that have it, so these have the color of -3.5°.
        if !isDarkMode, isSkyDark { self.init(altitude: min(altitude, -3.5), scheme: scheme) }
    }
}

private extension DynamicTypeSize {
    /// The text of the picture has room only for the standard size. For larger text, there is a list.
    var isTooLargeForPicture: Bool { self > .large }
}

private extension TimeInterval {
    /// Such as "+9h" or "−5h 30m".
    var signedHours: String { (self < 0 ? "\u{2212}" : "+") + abs(self).narrowHoursAndMinutes }
}
