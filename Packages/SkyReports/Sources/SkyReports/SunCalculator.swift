internal import AstronomyEngine
import Foundation

/// The Sun as a person at one Place sees it. This is the only file that uses Astronomy Engine.
struct SunCalculator {
    private let observer: astro_observer_t

    init(place: Place) {
        observer = Astronomy_MakeObserver(place.latitude, place.longitude, 0)
    }

    enum Direction {
        case rise, set
    }

    /// The moments when the top edge of the Sun crosses the horizon. A period can have none.
    func horizonCrossings(_ direction: Direction, in period: DateInterval) -> [Date] {
        var crossings: [Date] = []
        var start = period.start
        while start < period.end {
            let result = Astronomy_SearchRiseSetEx(
                BODY_SUN, observer, direction == .rise ? DIRECTION_RISE : DIRECTION_SET,
                astro_time_t(start), period.end.timeIntervalSince(start) / secondsPerDay, 0
            )
            // Astronomy Engine has only this status for "no event".
            if result.status == ASTRO_SEARCH_FAILURE { break }
            require(result.status)
            crossings.append(result.time.date)
            // Go past this event, so that the next search does not find it again.
            start = result.time.date.addingTimeInterval(60)
        }
        return crossings
    }

    /// Only for a day when the Sun does not cross the horizon.
    func isAboveHorizonAllDay(_ day: DateInterval) -> Bool {
        // The mean of two heights that are 12 hours apart is far from the horizon, also on a day
        // when the Sun almost touches the horizon.
        (altitude(at: day.start) + altitude(at: day.start + day.duration / 2)) / 2 > Self.altitudeAtSunrise
    }

    /// The height of the center of the Sun in degrees, without the effect of the air. The altitudes in `GLOSSARY.md` are of the same type.
    func altitude(at date: Date) -> Double {
        var time = astro_time_t(date)
        let position = Astronomy_Equator(BODY_SUN, &time, observer, EQUATOR_OF_DATE, ABERRATION)
        require(position.status)
        return Astronomy_Horizon(&time, observer, position.ra, position.dec, REFRACTION_NONE).altitude
    }

    /// The top edge of the Sun is 0.27° above its center, and the air lifts the Sun by 0.57° near the horizon.
    private static let altitudeAtSunrise = -0.83
}

private let secondsPerDay = 86_400.0

/// All other errors mean that the input is not a point on Earth, or that the library has a fault.
private func require(_ status: astro_status_t) {
    precondition(status == ASTRO_SUCCESS, "Astronomy Engine failed with status \(status)")
}

private extension astro_time_t {
    /// 2000-01-01 12:00 UTC, the zero point of `ut`.
    static let j2000 = Date(timeIntervalSince1970: 946_728_000)

    init(_ date: Date) {
        self = Astronomy_TimeFromDays(date.timeIntervalSince(Self.j2000) / secondsPerDay)
    }

    var date: Date {
        Self.j2000.addingTimeInterval(ut * secondsPerDay)
    }
}
