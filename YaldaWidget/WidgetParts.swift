import SkyReports
import SwiftUI
import WidgetKit

// What more than one widget shows.

struct PlaceName: View {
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

    /// In a `FittingText`.
    var inList: some View {
        font(.caption2)
            // A long name must not make all the text smaller.
            .frame(minWidth: 0, idealWidth: 0, maxWidth: .infinity, alignment: .leading)
    }
}

/// Text as large as the user wants, but all values must be visible.
struct FittingText<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ViewThatFits {
            ForEach(DynamicTypeSize.allCases.reversed(), id: \.self) {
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

    private static let buttonHeight: CGFloat = 38

    var body: some View {
        VStack(spacing: 0) {
            content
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

    @ViewBuilder private var content: some View {
        let picture = MoonPicture(phaseAngle: moon.phaseAngle, isUpsideDown: moon.isUpsideDown)
        switch family {
        case .systemSmall:
            VStack(spacing: 6) {
                picture.frame(width: 62, height: 62)
                MoonPhaseName(
                    moon: moon, alignment: .center, font: .footnote.weight(.semibold), detailsFont: .caption2,
                    hasIllumination: !textSize.isTooLargeForPicture
                )
            }
        case .systemMedium:
            HStack(spacing: 16) {
                picture.frame(width: 88, height: 88)
                details(alignment: .leading).frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 14)
        default:
            VStack(spacing: 16) {
                picture.frame(width: 160, height: 160)
                details(alignment: .center)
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
