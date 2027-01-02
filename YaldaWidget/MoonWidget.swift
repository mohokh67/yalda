import SkyReports
import SwiftUI
import WidgetKit

/// The Moon now and the next Full Moon. With a Place, the date is in its time zone and the picture is as a person there
/// sees it.
struct MoonWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "Moon", intent: PlaceSelection.self, provider: SkyReportTimeline()) { entry in
            MoonWidgetView(entry: entry)
                .normalLines()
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

    static let groundHeight: CGFloat = 52

    var body: some View {
        let groundInk = SkyColors.withNoSun(scheme: scheme).inks(hasBackground: hasBackground).ground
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
                    .padding(.top, 10)
                    .padding(.bottom, 5)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .horizonLine(groundInk)
                    NextTime(
                        name: "Next Full Moon", time: moon.nextFullMoon, alignment: .center, font: .caption2,
                        timeFont: .caption2.weight(.semibold)
                    )
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 12)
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
                PlaceName(place: place, report: entry.report).inList
            }
            MoonPhaseName(moon: moon, alignment: .leading, font: .headline, detailsFont: .subheadline)
            // It gets the room that the text does not need.
            picture.frame(minHeight: 20, idealHeight: 20, maxHeight: .infinity)
            NextTime(
                name: "Next Full Moon", time: moon.nextFullMoon, alignment: .leading, font: .caption2,
                timeFont: .caption2.weight(.semibold)
            )
            // On a small iPhone, a long date with 12-hour time needs two lines. In one line, it would make all the text
            // smaller.
            .lineLimit(2)
            .frame(idealWidth: 120, maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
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
