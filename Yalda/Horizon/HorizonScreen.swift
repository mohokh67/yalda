import SkyReports
import SwiftUI

/// A landscape. The sky has its color for this moment, and the arc of the Sun goes through the horizon.
struct HorizonScreen: View {
    let place: Place?
    let report: SkyReport
    let findPlace: () -> Void

    static let sideMargin: CGFloat = 22

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var textSize

    /// Very large text needs the room more than the picture does.
    private var geometry: ArcGeometry {
        textSize.isAccessibilitySize ? ArcGeometry(rise: 130, depth: 48) : ArcGeometry(rise: 260, depth: 96)
    }

    var body: some View {
        // With no Place, the picture shows a Sunrise.
        let sky = SkyColors(altitude: report.sun?.now.altitude ?? 0.5, scheme: scheme)
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    header(sky)
                    Spacer(minLength: 24)
                    if let sun = report.sun {
                        SunTimes(sun: sun, day: report.day, geometry: geometry, sky: sky)
                            .background(alignment: .top) {
                                SunArc(sun: sun, day: report.day, geometry: geometry, isDarkMode: sky.isDarkMode)
                            }
                            .alignmentGuide(.horizon) { [geometry] _ in geometry.rise }
                    } else {
                        FirstStart(findPlace: findPlace)
                            .foregroundStyle(sky.groundInk)
                            .alignmentGuide(.horizon) { $0[.top] }
                    }
                }
                .padding(.bottom, 24)
                .frame(minHeight: proxy.size.height)
                .background(alignment: Alignment(horizontal: .center, vertical: .horizon)) {
                    Landscape(sky: sky)
                }
            }
            .background { sky.ground.color.ignoresSafeArea() }
        }
        // `Text` shows dates in the time zone of the environment, and ignores the one of a format.
        .environment(\.timeZone, report.timeZone)
    }

    private func header(_ sky: SkyColors) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                Text(place?.name ?? "Yalda")
                    .font(.title2.weight(.semibold))
                Text(report.day.start, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.subheadline)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Spacer()
            if place != nil {
                Button("Find a place", systemImage: "magnifyingglass", action: findPlace)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .controlSize(.large)
                    // The glass follows the sky behind it, not the mode of the phone.
                    .environment(\.colorScheme, sky.isSkyDark ? .dark : .light)
            }
        }
        .foregroundStyle(sky.skyInk)
        .padding(.horizontal, Self.sideMargin)
        .padding(.top, 8)
    }
}
