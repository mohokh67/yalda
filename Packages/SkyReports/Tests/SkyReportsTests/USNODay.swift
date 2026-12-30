import Foundation
import SkyReports
import Testing

/// The saved USNO values for the Sun on one day at one Place.
///
/// The files belong to the tests of the Astronomy Engine package. These tests read the same
/// files, so that there is only one copy. See `SOURCES.md` next to the files.
struct USNODay: Sendable, CustomTestStringConvertible {
    let place: Place
    let date: String
    private let events: [String: Date]

    var testDescription: String { "\(place.name) \(date)" }
    /// 12:00 on the clocks of the Place.
    let noon: Date

    /// `nil` when the event does not occur on this day.
    var sunrise: Date? { events["Rise"] }
    var sunset: Date? { events["Set"] }
    /// The center of the Sun is 6° below the horizon.
    var civilTwilightBegins: Date? { events["Begin Civil Twilight"] }
    /// The Sun is at its highest point.
    var upperTransit: Date? { events["Upper Transit"] }

    /// How long the Sun is up between the first and the last minute of the day, in seconds.
    let daylight: TimeInterval

    static let all: [USNODay] = {
        do {
            let cases = try read("test-cases.json", as: TestCases.self)
            let places = cases.places + cases.shortDaysAndNights.places
            let days = try ["usno-days.json", "usno-short-days.json"].flatMap { try read($0, as: [Saved].self) }
            return try days.map { saved in
                try USNODay(saved, place: #require(places.first { $0.name == saved.place }))
            }
        } catch {
            fatalError("Cannot read the saved USNO values: \(error)")
        }
    }()

    static func at(_ place: String, _ date: String) throws -> USNODay {
        try #require(all.first { $0.place.name == place && $0.date == date })
    }

    private init(_ saved: Saved, place: TestCases.Place) throws {
        let data = saved.response.properties.data
        // USNO gives local time and one offset, in hours, for the full day.
        func instant(_ time: String) throws -> Date {
            try Date("\(saved.date)T\(time):00Z", strategy: .iso8601).addingTimeInterval(-data.tz * 3600)
        }
        self.place = Place(
            name: place.name, latitude: place.latitude, longitude: place.longitude,
            timeZone: try #require(TimeZone(identifier: place.timeZone))
        )
        date = saved.date
        noon = try instant("12:00")
        events = try data.sundata.reduce(into: [:]) { events, phenomenon in
            // A note such as "Object continuously above the Horizon" has no time.
            if let time = phenomenon.time { events[phenomenon.phen] = try instant(time) }
        }
        let fullDay = 24.0 * 3600
        if let sunrise = events["Rise"], let sunset = events["Set"] {
            let time = sunset.timeIntervalSince(sunrise)
            daylight = time > 0 ? time : fullDay + time
        } else {
            daylight = data.sundata.contains { $0.phen == "Object continuously above the Horizon" } ? fullDay : 0
        }
    }

    private static func read<Value: Decodable>(_ file: String, as type: Value.Type) throws -> Value {
        let folder = URL(filePath: #filePath).appending(path: "../../../../AstronomyEngine/Tests/AstronomyEngineTests/Reference")
        return try JSONDecoder().decode(type, from: Data(contentsOf: folder.appending(path: file).standardizedFileURL))
    }
}

private struct TestCases: Decodable {
    struct Place: Decodable {
        let name: String
        let latitude: Double
        let longitude: Double
        let timeZone: String
    }

    struct Group: Decodable { let places: [Place] }

    let places: [Place]
    let shortDaysAndNights: Group
}

private struct Saved: Decodable {
    struct Response: Decodable { let properties: Properties }
    struct Properties: Decodable { let data: SunData }
    struct SunData: Decodable {
        let tz: Double
        let sundata: [Phenomenon]
    }
    struct Phenomenon: Decodable {
        let phen: String
        let time: String?
    }

    let place: String
    let date: String
    let response: Response
}
