import SkyReports
import SwiftUI

/// Sunrise, Daylight and Sunset. They are on the arc, as in the design. When the Sun is low, when
/// the day is long, or when the text is large, there is not sufficient room, so they are below it.
struct SunTimes: View {
    let sun: SkyReport.Sun
    let day: DateInterval
    let geometry: ArcGeometry
    let sky: SkyColors

    /// The room that Daylight needs above the horizon.
    @ScaledMetric private var daylightHeight = 50

    var body: some View {
        ViewThatFits(in: .horizontal) {
            if let columns {
                ColumnLayout(columns: columns) { values(alignment: .center) }
                    .padding(.bottom, 8)
                    .frame(height: geometry.rise, alignment: .bottom)
                    .padding(.bottom, geometry.depth)
                    .foregroundStyle(sky.horizonInk)
            }
            HStack(alignment: .top, spacing: 12) {
                values(alignment: .center).fixedSize().frame(maxWidth: .infinity)
            }
            .modifier(BelowArc(geometry: geometry, sky: sky))
            VStack(alignment: .leading, spacing: 16) {
                values(alignment: .leading).frame(maxWidth: .infinity, alignment: .leading)
            }
            .modifier(BelowArc(geometry: geometry, sky: sky))
        }
    }

    @ViewBuilder private func values(alignment: HorizontalAlignment) -> some View {
        SunValue(name: "Sunrise", alignment: alignment) { time(sun.sunrise) }
        SunValue(name: "Daylight", alignment: alignment) { daylight }
        SunValue(name: "Sunset", alignment: alignment) { time(sun.sunset) }
    }

    @ViewBuilder private func time(_ time: Date?) -> some View {
        if let time {
            Text(time, format: .dateTime.hour().minute())
        } else {
            Text("None today", comment: "In the place of the time, on a day with no Sunrise or no Sunset")
        }
    }

    private var daylight: some View {
        let length = Duration.seconds(sun.daylight)
        let (hours, minutes) = Int(sun.daylight / 60).quotientAndRemainder(dividingBy: 60)
        return Text("\(hours) h \(minutes) min", comment: "The length of Daylight in hours and minutes")
            .accessibilityLabel(Text(length, format: .units(allowed: [.hours, .minutes], width: .wide)))
    }

    /// The parts of the width that are free, from 0 to 1: before Sunrise, below the arc, and after Sunset.
    private var columns: [ClosedRange<Double>]? {
        let high = sun.path.filter { geometry.y(altitude: $0.altitude) < geometry.rise - daylightHeight }
        guard let sunrise = sun.sunrise, let sunset = sun.sunset, sunrise < sunset,
              let first = high.first, let last = high.last
        else { return nil }
        return [
            0...day.fraction(at: sunrise),
            day.fraction(at: first.time)...day.fraction(at: last.time),
            day.fraction(at: sunset)...1,
        ]
    }
}

private struct SunValue<Value: View>: View {
    let name: LocalizedStringKey
    let alignment: HorizontalAlignment
    @ViewBuilder let value: Value

    var body: some View {
        VStack(alignment: alignment, spacing: 1) {
            Text(name).font(.caption)
            value.font(.headline).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}

private struct BelowArc: ViewModifier {
    let geometry: ArcGeometry
    let sky: SkyColors

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, HorizonScreen.sideMargin)
            .padding(.top, geometry.height + 16)
            .foregroundStyle(sky.groundInk)
    }
}

/// Puts each view at the bottom of its own column. The ideal width is the width where each view
/// fits in its column, so `ViewThatFits` uses a different layout when there is less room.
private struct ColumnLayout: Layout {
    /// Parts of the full width, from 0 to 1.
    let columns: [ClosedRange<Double>]

    /// The Sun must not cover the text when it goes through the horizon.
    private static let margin = ArcGeometry.sunSize / 2 + 1

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let widths = zip(sizes, columns).map { size, column in
            (size.width + 2 * Self.margin) / (column.upperBound - column.lowerBound)
        }
        return CGSize(width: proposal.width ?? widths.max() ?? 0, height: sizes.map(\.height).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, column) in zip(subviews, columns) {
            let center = (column.lowerBound + column.upperBound) / 2
            subview.place(
                at: CGPoint(x: bounds.minX + center * bounds.width, y: bounds.maxY),
                anchor: .bottom, proposal: .unspecified
            )
        }
    }
}
