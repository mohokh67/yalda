import SkyReports
import SwiftUI
import WidgetKit

// What more than one widget shows.

struct PlaceName: View {
    let place: SavedPlace
    let report: SkyReport

    var body: some View {
        HStack(spacing: 4) {
            // It can be the home of the user. The settings of iOS can hide it while the phone is locked.
            Text(place.name).privacySensitive()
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

    /// In a `FittingText`.
    var inList: some View {
        font(.caption2)
            // A long name must not make all the text smaller.
            .frame(minWidth: 0, idealWidth: 0, maxWidth: .infinity, alignment: .leading)
    }
}

/// The Next Event in large text. On a Polar Night or a day with Midnight Sun, it says why there is none on this day.
struct NextEventText: View {
    let sun: SkyReport.Sun
    let timeFont: Font
    /// Negative for a very large time, because its line has free space above the digits.
    var timeSpacing: CGFloat = 0

    var body: some View {
        if let allDay = sun.allDay {
            Text(allDay.text)
                .font(.subheadline.weight(.semibold))
                // The ideal width is for `TodayList`. Without it, large text would become small to fit in one line.
                .frame(idealWidth: 120, maxWidth: .infinity, alignment: .leading)
        } else if let next = sun.nextEvent {
            VStack(alignment: .leading, spacing: timeSpacing) {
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
struct AllDayEnd: View {
    let sun: SkyReport.Sun
    var isInOneLine = false

    var body: some View {
        if let next = sun.nextEvent {
            let layout =
                isInOneLine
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

/// Text as large as the user wants, but all values must be visible.
struct FittingText<Content: View>: View {
    @ViewBuilder let content: Content

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        ViewThatFits {
            // Only the sizes that can change something, because each one takes much time on iOS 26.
            ForEach(DynamicTypeSize.allCases.filter { $0 <= textSize }.reversed(), id: \.self) {
                content.dynamicTypeSize(...$0)
            }
        }
    }
}

/// The Moon, because it needs no Place, and what the user must do.
struct NoPlace: View {
    let moon: SkyReport.Moon
    let hasBackground: Bool

    @Environment(\.widgetFamily) private var family
    @Environment(\.dynamicTypeSize) private var textSize

    private static let buttonHeight: CGFloat = 46

    var body: some View {
        VStack(spacing: 0) {
            content
                .padding(.vertical, 8)
                .foregroundStyle(hasBackground ? .white : .primary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Label(family == .systemSmall ? "Add a place" : "Add a place to see Sunrise and Sunset", systemImage: "plus")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(hasBackground ? RGB.accentInk.color : .primary)
                .padding(.horizontal, 12)
                .frame(height: Self.buttonHeight)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        // Larger text does not fit.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    /// The Moon gets the room that the text does not need.
    @ViewBuilder private var content: some View {
        let picture = MoonPicture(phaseAngle: moon.phaseAngle, isUpsideDown: moon.isUpsideDown)
        switch family {
        case .systemSmall:
            VStack(spacing: 6) {
                picture.frame(maxHeight: 62)
                MoonPhaseName(
                    moon: moon, alignment: .center, font: .footnote.weight(.semibold), detailsFont: .caption2,
                    hasIllumination: !textSize.isTooLargeForPicture
                )
                .layoutPriority(1)
            }
            .padding(.horizontal, 12)
        case .systemMedium:
            HStack(spacing: 16) {
                picture.frame(maxHeight: 88)
                FittingText { details(alignment: .leading) }.frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 14)
        default:
            VStack(spacing: 16) {
                picture.frame(maxHeight: 160)
                details(alignment: .center).layoutPriority(1)
            }
        }
    }

    private func details(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 6) {
            MoonPhaseName(moon: moon, alignment: alignment, font: .title3.weight(.semibold), detailsFont: .subheadline)
            NextTime(
                name: "Next Full Moon", time: moon.nextFullMoon, alignment: alignment, font: .caption,
                timeFont: .caption.weight(.semibold)
            )
        }
    }

    struct Background: View {
        let sky: SkyColors

        var body: some View {
            VStack(spacing: 0) {
                sky.moonGradient
                RGB.accent.color.frame(height: NoPlace.buttonHeight)
            }
        }
    }
}

extension SkyColors {
    /// The sky changes only with the entry, so it shows the middle of the day or of the night.
    init(_ entry: SkyReportEntry, scheme: ColorScheme) {
        let altitude = entry.report.sun?.skyAltitudeUntilNextEvent ?? SkyReport.TwilightDepth.astronomical
        self.init(altitude: altitude, scheme: scheme)
        // On the Home Screen of iOS 27, a layer of glass makes the sky up to 13% lighter. White text is then hard to
        // read on the brightest skies that have it, so these have the color of -5.5°.
        if !isDarkMode, isSkyDark { self.init(altitude: min(altitude, -5.5), scheme: scheme) }
    }

    /// The colors of the text. Without the background, they come from the mode of the phone.
    func inks(hasBackground: Bool) -> (sky: Color, ground: Color) {
        hasBackground ? (skyInk, groundInk) : (.primary, .primary)
    }
}

extension View {
    /// The line between the sky and the ground, directly below this view.
    func horizonLine(_ ink: Color) -> some View {
        overlay(alignment: .bottom) { ink.opacity(0.5).frame(height: 1).offset(y: 1) }
    }

    /// Lines that do not depend on the languages of the phone. Without this, iOS makes each line of a widget 4 to 7 points
    /// higher when one of these languages has a tall script, such as Arabic, Hindi or Thai, also when the app is in English.
    func normalLines() -> some View { lineHeight(.normal) }

    /// VoiceOver reads the Moon last, as in the app.
    func readAfterSun() -> some View { accessibilitySortPriority(-1) }
}

extension DynamicTypeSize {
    /// The text of the pictures has room only for the standard size. For larger text, there is a list.
    var isTooLargeForPicture: Bool { self > .large }
}

private extension TimeInterval {
    /// Such as "+9h" or "−5h 30m".
    var signedHours: String { (self < 0 ? "\u{2212}" : "+") + abs(self).narrowHoursAndMinutes }
}
