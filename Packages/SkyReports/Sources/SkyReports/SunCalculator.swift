internal import AstronomyEngine
import Foundation

/// The Sun as a person at one Place sees it. The altitude is the one of its center, without the effect
/// of the air. The altitudes in `GLOSSARY.md` are of the same type.
struct SunCalculator: BodyCalculator {
    private let observer: astro_observer_t

    init(place: Place) {
        observer = astro_observer_t(place)
    }

    /// The top edge is 16′ above the center, and near the horizon the air lifts the Sun by 34′. USNO uses
    /// the same values.
    static let altitudeAtHorizon = -50.0 / 60

    func altitude(at date: Date) -> Double {
        observer.center(of: BODY_SUN, at: date).altitude
    }

    /// Only less than about 50 km from a pole, the highest and the lowest point can be at a different
    /// time, because the seasons move the Sun there more than the day does. A search can then miss events.
    func turningPoint(isHighest: Bool, after start: Date) -> Date {
        observer.transit(of: BODY_SUN, isHighest: isHighest, after: start)
    }

    func position(at date: Date) -> SkyReport.SunPosition {
        SkyReport.SunPosition(time: date, altitude: altitude(at: date))
    }

    /// The part of the half day when the center of the Sun is at one of these heights.
    func interval(in heights: Range<Double>, of half: HalfDay) -> DateInterval? {
        /// The limit that the Sun crosses near this end of the half day.
        func edge(at point: HalfDay.Point) -> Date? {
            if heights.contains(point.altitude) { return point.time }
            return crossing(of: point.altitude < heights.lowerBound ? heights.lowerBound : heights.upperBound, in: half)
        }
        guard let start = edge(at: half.start), let end = edge(at: half.end) else { return nil }
        return DateInterval(start: start, end: end)
    }
}
