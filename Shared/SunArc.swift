import SkyReports
import SwiftUI

/// The size of the picture, and the position of the Sun in it.
nonisolated struct ArcGeometry {
    /// Points above and below the horizon.
    let rise: CGFloat
    let depth: CGFloat

    /// Whether there is room for the names of the Twilight stages.
    var hasDepthLabels = false
    /// Whether Sunrise, Daylight and Sunset can be on the arc.
    var hasRoomForTimes = true
    /// Whether the picture shows where the Sun is now.
    var hasSun = true
    var lineWidth: CGFloat = 5

    static let normal = ArcGeometry(rise: 260, depth: 120, hasDepthLabels: true)
    /// Next to a second column, the picture stays on the screen, so all of it must fit there. Times on this arc would
    /// be too close to the fold of iPhone Duo, and `horizonInk` does not fit so far above the horizon.
    static let low = ArcGeometry(rise: 140, depth: 120, hasDepthLabels: true, hasRoomForTimes: false)
    /// Very large text needs the room more than the picture does.
    static let small = ArcGeometry(rise: 130, depth: 48)
    /// A widget changes only some times each day, so the Sun would be at a wrong position most of the time.
    static func widget(rise: CGFloat, groundHeight: CGFloat) -> ArcGeometry {
        ArcGeometry(rise: rise, depth: groundHeight + 14, hasSun: false, lineWidth: 3.5)
    }

    var height: CGFloat { rise + depth }

    /// The distance from the top of the picture.
    func y(altitude: Double) -> CGFloat {
        altitude >= 0
            ? rise - (rise - topMargin) * room(for: altitude, bend: 30)
            : rise + depth * room(for: -altitude, bend: 12)
    }

    /// 0 at the horizon and 1 at 90°. It is not a straight scale: the first degrees get the most
    /// room, because the light changes most there.
    private func room(for degrees: Double, bend: Double) -> Double {
        degrees / (degrees + bend) * (90 + bend) / 90
    }

    /// The room for the part of the line or of the Sun that is above its center.
    private var topMargin: CGFloat { hasSun ? Self.sunSize / 2 : lineWidth }

    static let sunSize: CGFloat = 26
}

/// The way of the Sun through one day, from midnight on the left to midnight on the right.
struct SunArc: View {
    let sun: SkyReport.Sun
    let day: DateInterval
    let geometry: ArcGeometry
    let sky: SkyColors

    var body: some View {
        GeometryReader { proxy in
            if geometry.hasDepthLabels {
                DepthLabels(geometry: geometry, center: center(width: proxy.size.width))
                    .foregroundStyle(sky.groundInk)
            }
            let points = sun.path.map { point(for: $0, width: proxy.size.width) }
            let arc = Path { $0.addLines(points) }
            arc.stroke(
                .black.opacity(sky.isDarkMode ? 0.45 : 0.3),
                style: StrokeStyle(lineWidth: geometry.lineWidth * 1.5, lineJoin: .round)
            )
            arc.stroke(light, style: StrokeStyle(lineWidth: geometry.lineWidth, lineJoin: .round))
            if geometry.hasSun, let now = sun.now {
                SunDisc(altitude: now.altitude)
                    .position(point(for: now, width: proxy.size.width))
            }
        }
        .frame(height: geometry.height)
        // The times next to the picture say the same in words.
        .accessibilityHidden(true)
    }

    private func point(for position: SkyReport.SunPosition, width: CGFloat) -> CGPoint {
        CGPoint(x: day.fraction(at: position.time) * width, y: geometry.y(altitude: position.altitude))
    }

    /// The color of the light at each moment of the day.
    private var light: LinearGradient {
        let lights = sky.lights
        let table = ColorTable([
            (-18, lights.fullDarkness), (-12, lights.astronomical), (-7, lights.nautical), (-5, lights.blue),
            (-3, lights.golden), (5, lights.golden), (8, RGB(0xFFE05A)),
        ])
        return LinearGradient(
            stops: sun.path.map {
                .init(color: table.color(at: $0.altitude), location: day.fraction(at: $0.time))
            },
            startPoint: .leading, endPoint: .trailing
        )
    }

    /// The labels are below the part of the arc that is above the horizon, because the arc is not
    /// there. `nil` when that part is too narrow. The arc is then deep below the horizon at midnight,
    /// so there is room at the edge.
    private func center(width: CGFloat) -> CGFloat? {
        let high = sun.path.filter { $0.altitude > 0 }
        guard let first = high.first, let last = high.last else { return nil }
        let (left, right) = (day.fraction(at: first.time) * width, day.fraction(at: last.time) * width)
        return right - left > 100 ? (left + right) / 2 : nil
    }
}

/// The names of the Twilight stages below the horizon, with a line where each one ends.
private struct DepthLabels: View {
    let geometry: ArcGeometry
    let center: CGFloat?

    /// The heights of the center of the Sun in degrees. The last one has no end, so its label is near its line.
    private let stages: [(name: LocalizedStringKey, start: Double, end: Double)] = {
        typealias Depth = SkyReport.TwilightDepth
        return [
            ("Civil", 0, Depth.civil), ("Nautical", Depth.civil, Depth.nautical),
            ("Astronomical", Depth.nautical, Depth.astronomical), ("Fully dark", Depth.astronomical, -30),
        ]
    }()

    var body: some View {
        ForEach(stages.indices, id: \.self) { index in
            let stage = stages[index]
            let (top, bottom) = (geometry.y(altitude: stage.start), geometry.y(altitude: stage.end))
            if index > 0 {
                Rectangle().opacity(0.13).frame(height: 1).offset(y: top)
            }
            Text(stage.name)
                .font(.caption2)
                .opacity(0.75)
                .frame(maxWidth: center.map { $0 * 2 } ?? .infinity, alignment: center == nil ? .leading : .center)
                .padding(.leading, center == nil ? 12 : 0)
                .frame(height: bottom - top)
                .offset(y: top)
        }
        // They are a part of the picture. The section "Twilight" has the same names in large text.
        .dynamicTypeSize(...DynamicTypeSize.large)
    }
}

struct SunDisc: View {
    let altitude: Double

    var body: some View {
        Circle()
            .fill(Self.table.color(at: altitude))
            .strokeBorder(.white, lineWidth: 2.5)
            .frame(width: ArcGeometry.sunSize, height: ArcGeometry.sunSize)
            .background {
                let glow = RGB(0xFFF2B8).color
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [glow.opacity(0.75), glow.opacity(0)],
                            center: .center, startRadius: 8, endRadius: ArcGeometry.sunSize * 1.5
                        )
                    )
                    .frame(width: ArcGeometry.sunSize * 3, height: ArcGeometry.sunSize * 3)
                    // The Sun loses its glow while it goes below the horizon.
                    .opacity(min(max(altitude + 2, 0), 2) / 2)
            }
    }

    private static let table = ColorTable([(-2, [0xE8702A]), (6, [0xFFD84A])])
}

extension DateInterval {
    /// 0 at the start and 1 at the end.
    func fraction(at time: Date) -> Double {
        time.timeIntervalSince(start) / duration
    }
}
