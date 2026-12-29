import AstronomyEngine
import Foundation
import Testing

/// Sun and Moon events of one day at one Place, compared with saved USNO values.
@Suite struct SunAndMoonTests {
    @Test func sunrise() throws {
        try compareWithUSNO("Sunrise", phenomenon: "Rise", in: \.sundata) { place, day in
            try horizonCrossings(BODY_SUN, DIRECTION_RISE, at: place, in: day)
        }
    }

    @Test func sunset() throws {
        try compareWithUSNO("Sunset", phenomenon: "Set", in: \.sundata) { place, day in
            try horizonCrossings(BODY_SUN, DIRECTION_SET, at: place, in: day)
        }
    }

    @Test func civilTwilightBegins() throws {
        try compareWithUSNO("Civil Twilight begins", phenomenon: "Begin Civil Twilight", in: \.sundata) { place, day in
            try altitudeCrossings(-6, DIRECTION_RISE, at: place, in: day)
        }
    }

    @Test func civilTwilightEnds() throws {
        try compareWithUSNO("Civil Twilight ends", phenomenon: "End Civil Twilight", in: \.sundata) { place, day in
            try altitudeCrossings(-6, DIRECTION_SET, at: place, in: day)
        }
    }

    @Test func moonrise() throws {
        try compareWithUSNO("Moonrise", phenomenon: "Rise", in: \.moondata) { place, day in
            try horizonCrossings(BODY_MOON, DIRECTION_RISE, at: place, in: day)
        }
    }

    @Test func moonset() throws {
        try compareWithUSNO("Moonset", phenomenon: "Set", in: \.moondata) { place, day in
            try horizonCrossings(BODY_MOON, DIRECTION_SET, at: place, in: day)
        }
    }

    /// USNO gives a full percent for noon, so the limit is 1 percentage point.
    @Test func illumination() throws {
        var comparison = Comparison(event: "Illumination", limit: 1, unit: "percentage points")
        for day in try Reference.json("usno-days.json", as: [USNODay].self) {
            let noon = try day.period.start.addingTimeInterval(12 * 3600)
            let moon = Astronomy_Illumination(BODY_MOON, astro_time_t(noon))
            try #require(moon.status == ASTRO_SUCCESS)
            comparison.add(
                reference: [try day.illumination],
                calculated: [moon.phase_fraction * 100],
                place: try Reference.place(named: day.place),
                date: day.date
            )
        }
        comparison.check()
    }
}

/// The times when the top edge of the Sun or the Moon crosses the horizon.
private func horizonCrossings(
    _ body: astro_body_t, _ direction: astro_direction_t, at place: TestCases.Place, in day: DateInterval
) throws -> [Date] {
    try events(in: day) { start, limitDays in
        Astronomy_SearchRiseSetEx(body, place.observer, direction, start, limitDays, 0)
    }
}

/// The times when the center of the Sun crosses an altitude, in degrees above the horizon.
private func altitudeCrossings(
    _ altitude: Double, _ direction: astro_direction_t, at place: TestCases.Place, in day: DateInterval
) throws -> [Date] {
    try events(in: day) { start, limitDays in
        Astronomy_SearchAltitude(BODY_SUN, place.observer, direction, start, limitDays, altitude)
    }
}
