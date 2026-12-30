import SkyReports
import SwiftUI

/// A landscape. The sky has its color for this moment, or for noon when the day is not Today. The arc of the Sun
/// goes through the horizon.
struct HorizonScreen: View {
    let place: Place?
    let report: SkyReport
    @Binding var selectedDate: CalendarDate?
    let findPlace: () -> Void
    let pickDate: () -> Void

    static let sideMargin: CGFloat = 22

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var textSize

    private var geometry: ArcGeometry { textSize.isAccessibilitySize ? .small : .normal }

    var body: some View {
        // With no Place, the picture shows the Moon at night.
        let sky = SkyColors(altitude: report.sun?.skyAltitude ?? SkyReport.TwilightDepth.astronomical, scheme: scheme)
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
                    if let place, let sun = report.sun {
                        SunTimes(sun: sun, day: report.day, isToday: report.isToday, geometry: geometry, sky: sky)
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
                        MoonBand(moon: report.moon, isToday: report.isToday, sky: sky)
                            .padding(.top, 34)
                        // On a different date, the reader could think that these are the days after that date.
                        if report.isToday {
                            // Noon does not change each minute, as the present moment does. So SwiftUI calculates the
                            // 7 days only when the day or the Place changes.
                            Week(place: place, noon: report.date.noon(in: report.timeZone), selectedDate: $selectedDate)
                                .foregroundStyle(sky.groundInk)
                                .padding(.horizontal, Self.sideMargin)
                                .padding(.top, 34)
                        }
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
            // A new date starts at the top.
            .id(selectedDate)
            .safeAreaBar(edge: .bottom) {
                if !report.isToday {
                    Button("Back to Today", systemImage: "arrow.uturn.backward") { selectedDate = nil }
                        .buttonStyle(.glass)
                        .controlSize(.large)
                        // It stays on top of the content, so it must not become too large.
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                        .accessibilityShowsLargeContentViewer()
                        .padding(.bottom, 8)
                }
            }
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
        // Next to the buttons, there is no room for very large text.
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top))
        return layout {
            VStack(alignment: .leading, spacing: 3) {
                title
                    .font(.title2.weight(.semibold))
                Text(report.day.start, format: report.isToday ? Self.date : Self.date.year())
                    .font(.subheadline)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 8) {
                Button("Pick a date", systemImage: "calendar", action: pickDate)
                if place != nil {
                    Button("Find a place", systemImage: "magnifyingglass", action: findPlace)
                }
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .controlSize(.large)
            // The glass follows the sky behind it, not the mode of the phone.
            .environment(\.colorScheme, sky.isSkyDark ? .dark : .light)
        }
        .foregroundStyle(sky.skyInk)
        .padding(.horizontal, Self.sideMargin)
        .padding(.top, 8)
    }

    private var title: Text {
        if let place { return Text(place.name) }
        return report.isToday ? Text("The Moon today") : Text("The Moon")
    }

    private static let date = Date.FormatStyle.dateTime.weekday(.wide).day().month(.wide)
}
