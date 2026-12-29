import AstronomyEngine
import Foundation
import Testing

/// Twilight, Golden Hour and Blue Hour, compared with saved sunrise-sunset.org v2 values.
///
/// The altitudes are the definitions of sunrise-sunset.org, and they are the same as in
/// `GLOSSARY.md`. All of them are for the center of the Sun, in degrees above the horizon.
@Suite struct TwilightTests {
    @Test func nauticalTwilight() throws {
        try compare("Nautical Twilight begins", .morning, altitude: -12) { $0.nauticalTwilightBegin }
        try compare("Nautical Twilight ends", .evening, altitude: -12) { $0.nauticalTwilightEnd }
    }

    @Test func astronomicalTwilight() throws {
        try compare("Astronomical Twilight begins", .morning, altitude: -18) { $0.astronomicalTwilightBegin }
        try compare("Astronomical Twilight ends", .evening, altitude: -18) { $0.astronomicalTwilightEnd }
    }

    @Test func goldenHour() throws {
        try compare("Morning Golden Hour begins", .morning, altitude: -4) { $0.goldenHour.morning.begin }
        try compare("Morning Golden Hour ends", .morning, altitude: 6) { $0.goldenHour.morning.end }
        try compare("Evening Golden Hour begins", .evening, altitude: 6) { $0.goldenHour.evening.begin }
        try compare("Evening Golden Hour ends", .evening, altitude: -4) { $0.goldenHour.evening.end }
    }

    @Test func blueHour() throws {
        try compare("Morning Blue Hour begins", .morning, altitude: -6) { $0.blueHour.morning.begin }
        try compare("Morning Blue Hour ends", .morning, altitude: -4) { $0.blueHour.morning.end }
        try compare("Evening Blue Hour begins", .evening, altitude: -4) { $0.blueHour.evening.begin }
        try compare("Evening Blue Hour ends", .evening, altitude: -6) { $0.blueHour.evening.end }
    }
}

private struct SavedPlace: Decodable {
    let place: String
    let days: [Day]

    struct Day: Decodable {
        let date: String
        let nauticalTwilightBegin: Date?
        let nauticalTwilightEnd: Date?
        let astronomicalTwilightBegin: Date?
        let astronomicalTwilightEnd: Date?
        let goldenHour: MorningAndEvening
        let blueHour: MorningAndEvening
    }

    struct MorningAndEvening: Decodable {
        let morning: Period
        let evening: Period
    }

    struct Period: Decodable {
        let begin: Date?
        let end: Date?
    }
}

private enum HalfDay {
    case morning, evening
}

private func compare(
    _ event: String,
    _ half: HalfDay,
    altitude: Double,
    sourceLocation: SourceLocation = #_sourceLocation,
    reference: (SavedPlace.Day) -> Date?
) throws {
    var comparison = Comparison(event: event)
    for saved in try Reference.json("sunrise-sunset-days.json", as: [SavedPlace].self) {
        let place = try Reference.place(named: saved.place)
        for day in saved.days {
            comparison.add(
                reference: reference(day),
                calculated: try sunCrosses(altitude: altitude, half, of: day.date, at: place),
                label: "\(saved.place) \(day.date)",
                decidesResult: place.decidesResult
            )
        }
    }
    comparison.check(sourceLocation: sourceLocation)
}

/// Searches from solar noon back to the night before, or on to the night after. The result
/// thus belongs to this day, also when the time is after midnight. sunrise-sunset.org does the same.
private func sunCrosses(
    altitude: Double, _ half: HalfDay, of date: String, at place: TestCases.Place
) throws -> Date? {
    let noon = Astronomy_SearchHourAngleEx(BODY_SUN, place.observer, 0, astro_time_t(try midnight(date, at: place)), 1)
    #expect(noon.status == ASTRO_SUCCESS)
    let result = switch half {
    case .morning: Astronomy_SearchAltitude(BODY_SUN, place.observer, DIRECTION_RISE, noon.time, -0.5, altitude)
    case .evening: Astronomy_SearchAltitude(BODY_SUN, place.observer, DIRECTION_SET, noon.time, 0.5, altitude)
    }
    return result.status == ASTRO_SUCCESS ? result.time.date : nil
}

private func midnight(_ date: String, at place: TestCases.Place) throws -> Date {
    let timeZone = try #require(TimeZone(identifier: place.timeZone))
    return try Date(date, strategy: Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day())
}
