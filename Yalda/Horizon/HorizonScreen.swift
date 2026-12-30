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

    private var geometry: ArcGeometry { textSize.isAccessibilitySize ? .small : .normal }

    var body: some View {
        // With no Place, the picture shows the Moon at night.
        let sky = SkyColors(altitude: report.sun?.now.altitude ?? SkyReport.TwilightDepth.astronomical, scheme: scheme)
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    header(sky)
                    if let place, let sun = report.sun {
                        VStack(alignment: .leading, spacing: 10) {
                            NextEventHeadline(sun: sun)
                            timeDifference(at: place)
                        }
                        .foregroundStyle(sky.skyInk)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, Self.sideMargin)
                        .padding(.top, 28)
                    } else {
                        Spacer(minLength: 24)
                        MoonHero(moon: report.moon)
                            .foregroundStyle(sky.skyInk)
                    }
                    Spacer(minLength: 24)
                    if let sun = report.sun {
                        SunTimes(sun: sun, day: report.day, geometry: geometry, sky: sky)
                            .background(alignment: .top) {
                                SunArc(sun: sun, day: report.day, geometry: geometry, sky: sky)
                            }
                            .alignmentGuide(.horizon) { [geometry] _ in geometry.rise }
                        VStack(alignment: .leading, spacing: 34) {
                            GoldenAndBlueHour(sun: sun, sky: sky)
                            Twilight(sun: sun, sky: sky)
                        }
                        .padding(.horizontal, Self.sideMargin)
                        .padding(.top, 26)
                        MoonBand(moon: report.moon, sky: sky)
                            .padding(.top, 34)
                    } else {
                        FirstStart(findPlace: findPlace)
                            .foregroundStyle(sky.groundInk)
                            .alignmentGuide(.horizon) { $0[.top] }
                    }
                    ComingUp(report: report, sky: sky)
                        .padding(.top, 34)
                }
                .padding(.bottom, 24)
                .frame(minHeight: proxy.size.height)
                .background(alignment: Alignment(horizontal: .center, vertical: .horizon)) {
                    Landscape(sky: sky, rise: geometry.rise)
                }
            }
            .background { sky.ground.color.ignoresSafeArea() }
        }
        // `Text` shows dates in the time zone of the environment, and ignores the one of a format.
        .environment(\.timeZone, report.timeZone)
    }

    /// A label, so that nobody reads the times as times of the phone.
    @ViewBuilder private func timeDifference(at place: Place) -> some View {
        if report.timeDifference != 0 {
            let length = abs(report.timeDifference).hoursAndMinutesInWords
            Label {
                report.timeDifference > 0
                    ? Text("\(place.name) time, \(length) ahead of your iPhone")
                    : Text("\(place.name) time, \(length) behind your iPhone")
            } icon: {
                Image(systemName: "clock")
            }
            .font(.footnote)
        }
    }

    private func header(_ sky: SkyColors) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                (place.map { Text($0.name) } ?? Text("The Moon today"))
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
