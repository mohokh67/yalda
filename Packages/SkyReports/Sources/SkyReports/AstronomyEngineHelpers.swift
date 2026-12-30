internal import AstronomyEngine
import Foundation

/// All other errors mean that the input is not a point on Earth, or that the library has a fault.
func require(_ status: astro_status_t) {
    precondition(status == ASTRO_SUCCESS, "Astronomy Engine failed with status \(status)")
}

private let secondsPerDay = 86_400.0

extension astro_time_t {
    /// 2000-01-01 12:00 UTC, the zero point of `ut`.
    private static let j2000 = Date(timeIntervalSince1970: 946_728_000)

    init(_ date: Date) {
        self = Astronomy_TimeFromDays(date.timeIntervalSince(Self.j2000) / secondsPerDay)
    }

    var date: Date {
        Self.j2000.addingTimeInterval(ut * secondsPerDay)
    }
}

extension astro_observer_t {
    init(_ place: Place) {
        self = Astronomy_MakeObserver(place.latitude, place.longitude, 0)
    }

    /// The center of the Sun or the Moon, as seen from the Place.
    /// - Returns: The height in degrees, without the effect of the air, and the distance in kilometers.
    func center(of body: astro_body_t, at date: Date) -> (altitude: Double, distance: Double) {
        var time = astro_time_t(date)
        let position = Astronomy_Equator(body, &time, self, EQUATOR_OF_DATE, ABERRATION)
        require(position.status)
        let horizon = Astronomy_Horizon(&time, self, position.ra, position.dec, REFRACTION_NONE)
        return (horizon.altitude, position.dist * KM_PER_AU)
    }

    /// The direction and the distance from the Place to the center of the Sun or the Moon.
    func position(of body: astro_body_t, at date: Date) -> astro_vector_t {
        var time = astro_time_t(date)
        let position = Astronomy_Equator(body, &time, self, EQUATOR_J2000, ABERRATION)
        require(position.status)
        return position.vec
    }

    /// The next moment when the Sun or the Moon is exactly north or south of the Place.
    /// - Parameter isHighest: Whether it is then near its highest point of the day, or near its lowest one.
    func transit(of body: astro_body_t, isHighest: Bool, after start: Date) -> Date {
        let result = Astronomy_SearchHourAngleEx(body, self, isHighest ? 0 : 12, astro_time_t(start), +1)
        require(result.status)
        return result.time.date
    }
}
