import SkyReports
import SwiftUI

/// A landscape. The sky has its color for this moment, or for noon when the day is not Today. The arc of the Sun
/// goes through the horizon.
struct HorizonScreen: View {
    let store: PlaceStore
    let place: SavedPlace?
    /// Whether the phone gives no new position for Current Location.
    let isLastKnown: Bool
    let report: SkyReport
    @Binding var selectedDate: CalendarDate?
    let showPlaces: () -> Void
    let pickDate: () -> Void
    let showAbout: () -> Void

    static let sideMargin: CGFloat = 22

    /// Whether the sky above the arc is behind the status bar. `skyInk` fits all of it.
    @State private var isSkyBehindStatusBar = true
    /// Whether the list of the next days is long. It stays so when the user looks at a day and comes back.
    @State private var hasLongList = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.horizontalSizeClass) private var sizeClass

    /// Very large text needs the full width.
    private var hasTwoColumns: Bool { sizeClass == .regular && !textSize.isAccessibilitySize }
    private var geometry: ArcGeometry {
        if textSize.isAccessibilitySize { return .small }
        return hasTwoColumns ? .low : .normal
    }

    var body: some View {
        // With no Place, the picture shows the Moon at night.
        let sky = SkyColors(altitude: report.sun?.skyAltitude ?? SkyReport.TwilightDepth.astronomical, scheme: scheme)
        GeometryReader { proxy in
            // The fold of iPhone Duo is at the center of the screen, and the safe area can be larger on one side.
            let insets = proxy.safeAreaInsets
            let firstWidth = hasTwoColumns ? (insets.leading + proxy.size.width + insets.trailing) / 2 - insets.leading : nil
            let layout =
                hasTwoColumns
                ? AnyLayout(HStackLayout(alignment: .top, spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
            ScrollView {
                layout {
                    VStack(spacing: 0) { picture(sky, middleOfBar: insets.top / 2) }
                        .frame(width: firstWidth)
                        .frame(minHeight: hasTwoColumns ? proxy.size.height : nil)
                        // Without this, the sky becomes as high as the data next to it.
                        .fixedSize(horizontal: false, vertical: hasTwoColumns)
                        // Without this, VoiceOver mixes the two columns. It must be before the background, which is much
                        // higher, because VoiceOver sorts by position.
                        .accessibilityElement(children: .contain)
                        .background(alignment: Alignment(horizontal: .center, vertical: .horizon)) {
                            Landscape(sky: sky, rise: geometry.rise)
                                .padding(.leading, -insets.leading)
                                .padding(.trailing, hasTwoColumns ? 0 : -insets.trailing)
                        }
                        // Next to the data, it stays on the screen while the data scrolls. If it is higher than the
                        // screen, it first scrolls until its end shows.
                        .visualEffect { [hasTwoColumns, screenHeight = proxy.size.height] column, position in
                            let gapBelow = screenHeight - position.frame(in: .scrollView).maxY
                            return column.offset(y: hasTwoColumns ? max(gapBelow, 0) : 0)
                        }
                    VStack(spacing: 0) { data(sky) }
                        .padding(.bottom, 24)
                        .frame(maxWidth: .infinity)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityElement(children: .contain)
                }
                .frame(minHeight: hasTwoColumns ? nil : proxy.size.height)
            }
            .background { sky.ground.color.ignoresSafeArea() }
            .background {
                // In two columns, the data is behind the status bar.
                if store.isOnScreen(place) {
                    StatusBarInk(isWhite: isSkyBehindStatusBar && !hasTwoColumns ? sky.isSkyDark : nil)
                }
            }
            // A new date starts at the top.
            .id(selectedDate)
            .safeAreaBar(edge: .bottom) {
                // VoiceOver also reads the bars of the pages next to this one, although `PlacePager` hides these pages.
                if !report.isToday, store.isOnScreen(place) {
                    Button("Back to Today", systemImage: "arrow.uturn.backward") { selectedDate = nil }
                        .buttonStyle(.glass)
                        .controlSize(.large)
                        // It stays on top of the content, so it must not become too large.
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                        .accessibilityShowsLargeContentViewer()
                        .padding(.bottom, 8)
                        .frame(maxWidth: .infinity)
                        .padding(.leading, firstWidth ?? 0)
                }
            }
        }
        // `Text` shows dates in the time zone of the environment, and ignores the one of a format.
        .environment(\.timeZone, report.timeZone)
    }

    /// The sky with the Next Event and the arc of the Sun. With no Place, it has the Moon.
    /// Only the free sky changes its height. The texts have a fixed height, so that they do not become smaller for it.
    @ViewBuilder private func picture(_ sky: SkyColors, middleOfBar: CGFloat) -> some View {
        header(sky)
            .fixedSize(horizontal: false, vertical: true)
        if let place, let sun = report.sun {
            VStack(alignment: .leading, spacing: 10) {
                NextEventHeadline(sun: sun)
                timeDifference(at: place)
                if isLastKnown {
                    Label("Last known position", systemImage: "location.slash").font(.footnote)
                }
            }
            .foregroundStyle(sky.skyInk)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Self.sideMargin)
            .padding(.top, 28)
            .fixedSize(horizontal: false, vertical: true)
        } else {
            Spacer(minLength: 24)
            MoonHero(moon: report.moon)
                .foregroundStyle(sky.skyInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        Spacer(minLength: 24)
            .onGeometryChange(for: Bool.self) {
                $0.frame(in: .global).maxY > middleOfBar
            } action: {
                isSkyBehindStatusBar = $0
            }
        if let sun = report.sun {
            SunTimes(sun: sun, day: report.day, isToday: report.isToday, geometry: geometry, sky: sky)
                .fixedSize(horizontal: false, vertical: true)
                .background(alignment: .top) {
                    SunArc(sun: sun, day: report.day, geometry: geometry, sky: sky)
                }
                .alignmentGuide(.horizon) { [geometry] _ in geometry.rise }
        }
    }

    /// All that is on the ground.
    @ViewBuilder private func data(_ sky: SkyColors) -> some View {
        if let place, let sun = report.sun {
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
                // days only when the day or the Place changes.
                NextDays(
                    place: place.place, noon: report.date.noon(in: report.timeZone), isLong: $hasLongList,
                    selectedDate: $selectedDate
                )
                .foregroundStyle(sky.groundInk)
                .padding(.horizontal, Self.sideMargin)
                .padding(.top, 34)
            }
        } else {
            FirstStart(addPlace: showPlaces)
                .foregroundStyle(sky.groundInk)
        }
        ComingUp(report: report, sky: sky)
            .padding(.top, 34)
        Button(action: showAbout) {
            Label("About Yalda", systemImage: "info.circle")
                .font(.subheadline)
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .foregroundStyle(sky.groundInk)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Self.sideMargin)
        .padding(.top, 24)
    }

    /// A label, so that nobody reads the times as times of the phone.
    @ViewBuilder private func timeDifference(at place: SavedPlace) -> some View {
        if let text = report.timeDifferenceText(at: place) {
            Label {
                text
            } icon: {
                Image(systemName: "clock")
            }
            .font(.footnote)
        }
    }

    private func header(_ sky: SkyColors) -> some View {
        // Next to the buttons, there is no room for very large text.
        let layout =
            textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top))
        return layout {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        title
                            .font(.title2.weight(.semibold))
                        if let place, place.isCurrentLocation {
                            Image(systemName: "location.fill")
                                .font(.subheadline)
                                .accessibilityLabel("Current Location")
                                // The title already says it when there is no name.
                                .accessibilityHidden(place.place.name == nil)
                        }
                    }
                    Text(report.day.start, format: report.isToday ? Self.date : Self.date.year())
                        .font(.subheadline)
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                if let place, store.places.count > 1 {
                    PageDots(store: store, place: place, ink: sky.skyInk)
                        .fixedSize()
                        // The control has empty space before the first dot.
                        .padding(.leading, -15)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 8) {
                Button("Pick a date", systemImage: "calendar", action: pickDate)
                if place != nil {
                    Button("Places", systemImage: "list.bullet", action: showPlaces)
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
