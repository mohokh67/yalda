internal import AstronomyEngine
import Foundation

/// The light of the Sun on the Moon. It is the same for all Places.
enum MoonPhases {
    /// The part of the visible face of the Moon that is lit, from 0 to 1, and the angle for a picture of it.
    static func light(at date: Date) -> (illumination: Double, angle: Double) {
        let moon = Astronomy_Illumination(BODY_MOON, astro_time_t(date))
        require(moon.status)
        // The angle of the library is 180° at New Moon and 0° at Full Moon, on both sides of them.
        let isBeforeFullMoon = elongation(at: date) < 180
        return (moon.phase_fraction, isBeforeFullMoon ? 180 - moon.phase_angle : 180 + moon.phase_angle)
    }

    /// The first New Moon, First Quarter, Full Moon or Last Quarter after this moment.
    static func quarter(after date: Date) -> (quarter: MoonQuarter, time: Date) {
        let next = MoonQuarter(rawValue: (Int(elongation(at: date) / 90) + 1) % 4)!
        return (next, time(of: next, after: date))
    }

    static func time(of quarter: MoonQuarter, after date: Date) -> Date {
        let angle = Double(quarter.rawValue) * 90 - aberration
        let result = Astronomy_SearchMoonPhase(angle < 0 ? angle + 360 : angle, astro_time_t(date), 40)
        require(result.status)
        return result.time.date
    }

    /// How far the Moon is ahead of the Sun, from 0° to 360°.
    private static func elongation(at date: Date) -> Double {
        let result = Astronomy_MoonPhase(astro_time_t(date))
        require(result.status)
        return (result.angle + aberration).truncatingRemainder(dividingBy: 360)
    }

    /// The Earth moves, so we see the Sun 20.5″ behind its geometric position. The Moon Phases of Astronomy
    /// Engine use the geometric position, and the Moon needs about 40 s for this distance. USNO uses the
    /// position that we see.
    private static let aberration = 20.5 / 3600
}

/// How far the Moon is ahead of the Sun, in steps of 90°.
enum MoonQuarter: Int {
    case newMoon, firstQuarter, fullMoon, lastQuarter
}
