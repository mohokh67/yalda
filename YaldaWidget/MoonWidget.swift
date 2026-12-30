import SkyReports
import SwiftUI
import WidgetKit

/// The Moon now and the next Full Moon. With a Place, the date is in its time zone and the picture is as a person there
/// sees it.
struct MoonWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "Moon", intent: PlaceSelection.self, provider: SkyReportTimeline()) { entry in
            MoonWidgetView(entry: entry)
                .containerBackground(for: .widget) { MoonWidgetBackground() }
                .widgetURL(entry.place?.link)
        }
        .configurationDisplayName("Moon")
        .description("Moon Phase, Illumination and the next Full Moon. It works without a place too.")
        .supportedFamilies([.systemSmall])
        // The horizon goes from one edge to the other.
        .contentMarginsDisabled()
    }
}

struct MoonWidgetView: View {
    let entry: SkyReportEntry

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.showsWidgetContainerBackground) private var hasBackground

    static let groundHeight: CGFloat = 44

    var body: some View {
        let groundInk = hasBackground ? SkyColors.withNoSun(scheme: scheme).groundInk : .primary
        let moon = entry.report.moon
        Group {
            if textSize.isTooLargeForPicture {
                FittingText { list }
                    .padding(12)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else {
                VStack(spacing: 0) {
                    VStack(spacing: 3) {
                        if let place = entry.place {
                            PlaceName(place: place, report: entry.report).font(.caption)
                        }
                        picture
                        MoonPhaseName(moon: moon, alignment: .center, font: .footnote.weight(.semibold), detailsFont: .caption2)
                    }
                    .padding(.horizontal, 13)
                    .padding(.top, 11)
                    .padding(.bottom, 5)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .overlay(alignment: .bottom) { groundInk.opacity(0.5).frame(height: 1).offset(y: 1) }
                    NextTime(
                        name: "Next Full Moon", time: moon.nextFullMoon, alignment: .center, font: .caption2,
                        timeFont: .caption2.weight(.semibold)
                    )
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 8)
                    .frame(height: Self.groundHeight)
                    .foregroundStyle(groundInk)
                }
                .lineLimit(1)
            }
        }
        .foregroundStyle(hasBackground ? .white : .primary)
        // `Text` shows times in the time zone of the environment.
        .environment(\.timeZone, entry.report.timeZone)
    }

    private var picture: some View {
        MoonPicture(phaseAngle: entry.report.moon.phaseAngle, isUpsideDown: entry.report.moon.isUpsideDown)
    }

    /// For large text.
    private var list: some View {
        let moon = entry.report.moon
        return VStack(alignment: .leading, spacing: 2) {
            if let place = entry.place {
                PlaceName(place: place, report: entry.report)
                    .font(.caption2)
                    // A long name must not make all the text smaller.
                    .frame(minWidth: 0, idealWidth: 0, maxWidth: .infinity, alignment: .leading)
            }
            MoonPhaseName(moon: moon, alignment: .leading, font: .headline, detailsFont: .subheadline)
            // Only as large as the room that the text does not need.
            picture.frame(minHeight: 0, idealHeight: 0, maxHeight: .infinity)
            NextTime(
                name: "Next Full Moon", time: moon.nextFullMoon, alignment: .leading, font: .caption2,
                timeFont: .caption2.weight(.semibold)
            )
            .minimumScaleFactor(0.8)
        }
        .lineLimit(1)
    }
}

struct MoonWidgetBackground: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let sky = SkyColors.withNoSun(scheme: scheme)
        VStack(spacing: 0) {
            sky.moonGradient
            if !textSize.isTooLargeForPicture {
                sky.ground.color.frame(height: MoonWidgetView.groundHeight)
            }
        }
    }
}

private extension SkyColors {
    /// The Moon is in the night sky, also in Daylight.
    static func withNoSun(scheme: ColorScheme) -> SkyColors {
        SkyColors(altitude: SkyReport.TwilightDepth.astronomical, scheme: scheme)
    }
}
