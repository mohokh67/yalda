internal import AstronomyEngine
import Foundation

/// Two round discs in the sky, one in front of the other. All values are degrees.
struct Discs {
    /// The disc that is behind.
    let coveredRadius: Double
    /// The disc that is in front.
    let coveringRadius: Double
    /// Between the centers.
    let distance: Double

    var isCovered: Bool { distance < coveredRadius + coveringRadius }

    var kind: SkyReport.Eclipse.Kind {
        guard distance < abs(coveringRadius - coveredRadius) else { return .partial }
        return coveringRadius > coveredRadius ? .total : .annular
    }

    /// The part of the area of the disc behind that is covered, from 0 to 1.
    var coverage: Double {
        guard isCovered else { return 0 }
        let areaBehind = .pi * coveredRadius * coveredRadius
        guard kind == .partial else { return min(1, .pi * coveringRadius * coveringRadius / areaBehind) }
        /// A straight line goes through the two points where the edges cross. This is the area of the part of a
        /// disc on the other side of that line.
        func area(radius: Double, other: Double) -> Double {
            let angle = acos((distance * distance + radius * radius - other * other) / (2 * distance * radius))
            return radius * radius * (angle - sin(angle) * cos(angle))
        }
        return (area(radius: coveredRadius, other: coveringRadius) + area(radius: coveringRadius, other: coveredRadius))
            / areaBehind
    }
}

extension Discs {
    /// The Moon in front of the Sun, as a person at the Place sees them. It ignores the horizon.
    static func sunAndMoon(at date: Date, seenFrom observer: astro_observer_t) -> Discs {
        Discs(sun: observer.position(of: BODY_SUN, at: date), moon: observer.position(of: BODY_MOON, at: date))
    }

    /// The Moon in front of the Sun, at the point on Earth where they are closest together.
    static func sunAndMoonWorldwide(at date: Date) -> Discs {
        let time = astro_time_t(date)
        let sun = Astronomy_GeoVector(BODY_SUN, time, ABERRATION)
        require(sun.status)
        let moon = Astronomy_GeoMoon(time)
        // How far the Moon moves in relation to the Sun when a person goes from the center of the Earth to
        // its edge. At the poles, the Earth has a smaller radius. The type of an eclipse depends on this
        // small difference only when the shadow touches the Earth there.
        let earth = EARTH_EQUATORIAL_RADIUS_KM * EARTH_FLATTENING
        return Discs(sun: sun, moon: moon, parallax: moon.angle(ofRadius: earth) - sun.angle(ofRadius: earth))
    }

    /// The shadow of the Earth in front of the Moon. It is the same for all Places.
    /// - Parameter start: The start of the eclipse. The library does not give the size of the shadow, but at this
    ///   moment, its edge touches the edge of the Moon.
    static func moonAndShadow(at date: Date, start: Date) -> Discs {
        let (now, atStart) = (moonNearShadow(at: date), moonNearShadow(at: start))
        return Discs(
            coveredRadius: now.radius, coveringRadius: atStart.distance - atStart.radius, distance: now.distance
        )
    }

    /// The radius of the Moon, and its distance to the center of the shadow. The shadow is opposite the Sun.
    private static func moonNearShadow(at date: Date) -> (radius: Double, distance: Double) {
        let time = astro_time_t(date)
        let angle = Astronomy_AngleFromSun(BODY_MOON, time)
        require(angle.status)
        return (Astronomy_GeoMoon(time).angle(ofRadius: moonRadius), 180 - angle.angle)
    }

    private init(sun: astro_vector_t, moon: astro_vector_t, parallax: Double = 0) {
        coveredRadius = sun.angle(ofRadius: SUN_RADIUS_KM)
        coveringRadius = moon.angle(ofRadius: moonRadius)
        let angle = Astronomy_AngleBetween(sun, moon)
        require(angle.status)
        distance = max(0, angle.angle - parallax)
    }
}

/// In km, as NASA uses it for total eclipses. The radius in the library is 1.4 km larger. But an eclipse is total
/// only when no light goes through the valleys at the edge of the Moon.
private let moonRadius = 0.272281 * EARTH_EQUATORIAL_RADIUS_KM

private extension astro_vector_t {
    /// The radius of a ball at this position, as an angle.
    func angle(ofRadius kilometers: Double) -> Double {
        asin(kilometers / (Astronomy_VectorLength(self) * KM_PER_AU)) * 180 / .pi
    }
}
