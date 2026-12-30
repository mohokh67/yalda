import SkyReports
import SwiftUI

/// The size of the picture, and the position of the Sun in it.
nonisolated struct ArcGeometry {
    /// Points above and below the horizon.
    let rise: CGFloat
    let depth: CGFloat

    var height: CGFloat { rise + depth }

    /// The distance from the top of the picture.
    func y(altitude: Double) -> CGFloat {
        altitude >= 0
            ? rise - (rise - Self.sunSize / 2) * room(for: altitude, bend: 30)
            : rise + depth * room(for: -altitude, bend: 12)
    }

    /// 0 at the horizon and 1 at 90°. It is not a straight scale: the first degrees get the most
    /// room, because the light changes most there.
    private func room(for degrees: Double, bend: Double) -> Double {
        degrees / (degrees + bend) * (90 + bend) / 90
    }

    static let sunSize: CGFloat = 26
}

/// The way of the Sun through one day, from midnight on the left to midnight on the right.
struct SunArc: View {
    let sun: SkyReport.Sun
    let day: DateInterval
    let geometry: ArcGeometry
    let isDarkMode: Bool

    var body: some View {
        GeometryReader { proxy in
            let points = sun.path.map { point(for: $0, width: proxy.size.width) }
            let arc = Path { $0.addLines(points) }
            arc.stroke(
                isDarkMode ? .black.opacity(0.45) : RGB.almostBlack.color.opacity(0.3),
                style: StrokeStyle(lineWidth: 7.5, lineJoin: .round)
            )
            arc.stroke(light, style: StrokeStyle(lineWidth: 5, lineJoin: .round))
            SunDisc(altitude: sun.now.altitude)
                .position(point(for: sun.now, width: proxy.size.width))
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
        let table = isDarkMode ? Self.darkTable : Self.lightTable
        return LinearGradient(
            stops: sun.path.map {
                .init(color: table.color(at: $0.altitude), location: day.fraction(at: $0.time))
            },
            startPoint: .leading, endPoint: .trailing
        )
    }

    private static let lightTable = ColorTable([
        (-18, [0x1F2747]), (-12, [0x3E4680]), (-7, [0x5A63B4]), (-5, [0x2F62E8]),
        (-3, [0xFFA51F]), (5, [0xFFA51F]), (8, [0xFFE05A]),
    ])
    private static let darkTable = ColorTable([
        (-18, [0x4A5172]), (-12, [0x5A609C]), (-7, [0x6F78C8]), (-5, [0x5B8CFF]),
        (-3, [0xFFA51F]), (5, [0xFFA51F]), (8, [0xFFE05A]),
    ])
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
                    .fill(RadialGradient(
                        colors: [glow.opacity(0.75), glow.opacity(0)],
                        center: .center, startRadius: 8, endRadius: ArcGeometry.sunSize * 1.5
                    ))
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
