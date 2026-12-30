internal import AstronomyEngine
import Foundation

/// The Moon as a person at one Place sees it. The altitude is the one of its top edge, without the
/// effect of the air. The size of the Moon in the sky changes with its distance, so the altitude of its
/// center at Moonrise is not always the same.
struct MoonCalculator: BodyCalculator {
    private let observer: astro_observer_t

    init(place: Place) {
        observer = astro_observer_t(place)
    }

    /// Near the horizon, the air lifts the Moon by 34′. USNO uses the same value.
    static let altitudeAtHorizon = -34.0 / 60

    func altitude(at date: Date) -> Double {
        let center = observer.center(of: BODY_MOON, at: date)
        return center.altitude + asin(MOON_EQUATORIAL_RADIUS_KM / center.distance) * 180 / .pi
    }

    /// The Moon can go 7° north or south in one day. So it is not at its highest point when it is exactly
    /// south of the Place: in Tromsø, the difference is up to 15 minutes, and near the poles it is hours.
    func turningPoint(isHighest: Bool, after start: Date) -> Date {
        let transit = observer.transit(of: BODY_MOON, isHighest: isHighest, after: start)
        // A quarter of the time between two transits on the same side. In this period, the altitude goes only
        // up and then down, or only down and then up.
        let reach = 6.2 * 3600
        let step = 30.0
        return firstMoment(from: max(start, transit - reach), to: transit + reach, precision: step) {
            (altitude(at: $0 + step) < altitude(at: $0)) == isHighest
        }
    }
}
