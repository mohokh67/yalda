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
    /// The difference from UTC in hours.
    private let offset: Double
    /// In time order.
    private let events: [Event]

    private struct Event {
        let name: String
        let time: Date
    }

    var testDescription: String { "\(place.name) \(date)" }
    /// 12:00 on the clocks of the Place.
    let noon: Date

    /// The moment when the clocks of the Place show this time. USNO gives one offset for the full day.
    func time(_ clock: String) throws -> Date {
        try Self.instant(date, clock, offset: offset)
    }

    /// `nil` when the event does not occur on this day.
    var sunrise: Date? { times(of: "Rise").first }
    /// A day can have two Sunsets. This is the one in the evening.
    var sunset: Date? { sunsets.last }
    var sunsets: [Date] { times(of: "Set") }
    /// The center of the Sun is 6° below the horizon.
    var civilTwilightBegins: [Date] { times(of: "Begin Civil Twilight") }
    var civilTwilightEnds: [Date] { times(of: "End Civil Twilight") }
    /// The Sun is at its highest point.
    var upperTransit: Date? { times(of: "Upper Transit").first }

    /// How long the Sun is up between the first and the last minute of the day, in seconds.
    let daylight: TimeInterval

    static let all: [USNODay] = {
        do {
            let days = try ["usno-days.json", "usno-short-days.json", "usno-next-events.json"].flatMap { try read($0, as: [Saved].self) }
            return try days.map { try USNODay($0, place: TestCases.place(named: $0.place)) }
        } catch {
            fatalError("Cannot read the saved USNO values: \(error)")
        }
    }()

    static func at(_ place: String, _ date: String) throws -> USNODay {
        try #require(all.first { $0.place.name == place && $0.date == date })
    }

    private init(_ saved: Saved, place: Place) throws {
        let data = saved.response.properties.data
        func instant(_ time: String) throws -> Date {
            try Self.instant(saved.date, time, offset: data.tz)
        }
        self.place = place
        date = saved.date
        offset = data.tz
        noon = try instant("12:00")
        events = try data.sundata.compactMap { phenomenon in
            // A note such as "Object continuously above the Horizon" has no time.
            try phenomenon.time.map { Event(name: phenomenon.phen, time: try instant($0)) }
        }

        // The Sun is up before each Sunset, and after a Sunrise that is the last event of the day.
        let horizonEvents = events.filter { ["Rise", "Set"].contains($0.name) }
        var isUp = horizonEvents.first?.name == "Set"
            || data.sundata.contains { $0.phen == "Object continuously above the Horizon" }
        let midnight = try instant("00:00")
        var (daylight, start) = (0.0, midnight)
        for event in horizonEvents {
            if isUp { daylight += event.time.timeIntervalSince(start) }
            (isUp, start) = (event.name == "Rise", event.time)
        }
        if isUp { daylight += (midnight + 24 * 3600).timeIntervalSince(start) }
        self.daylight = daylight
    }

    private static func instant(_ date: String, _ clock: String, offset: Double) throws -> Date {
        try Date("\(date)T\(clock):00Z", strategy: .iso8601).addingTimeInterval(-offset * 3600)
    }

    private func times(of event: String) -> [Date] {
        events.filter { $0.name == event }.map(\.time)
    }
}

/// The change of Daylight from the day before, from the saved sunrise-sunset.org values.
struct SavedDaylight: Sendable, CustomTestStringConvertible {
    let place: String
    let date: String
    /// In seconds.
    let change: TimeInterval

    var testDescription: String { "\(place) \(date)" }

    static let all: [SavedDaylight] = {
        do {
            return try read("sunrise-sunset-daylight.json", as: [SavedSeconds].self).flatMap { saved in
                try saved.seconds.sorted { $0.key < $1.key }.compactMap { date, seconds in
                    let day = Date.ISO8601FormatStyle().year().month().day()
                    let dayBefore = try day.parse(date) - 24 * 3600
                    // The file also has the day before each test day, and that one has no day before it.
                    return saved.seconds[dayBefore.formatted(day)].map {
                        SavedDaylight(place: saved.place, date: date, change: seconds - $0)
                    }
                }
            }
        } catch {
            fatalError("Cannot read the saved Daylight: \(error)")
        }
    }()
}

private struct SavedSeconds: Decodable {
    let place: String
    /// The Daylight of each date.
    let seconds: [String: TimeInterval]
}

/// Reads a saved file. The tests never use the network.
func read<Value: Decodable>(
    _ file: String, as type: Value.Type, decoder: JSONDecoder = JSONDecoder()
) throws -> Value {
    let folder = URL(filePath: #filePath).appending(path: "../../../../AstronomyEngine/Tests/AstronomyEngineTests/Reference")
    return try decoder.decode(type, from: Data(contentsOf: folder.appending(path: file).standardizedFileURL))
}

struct TestCases: Decodable {
    private struct Place: Decodable {
        let name: String
        let latitude: Double
        let longitude: Double
        let timeZone: String
    }

    private struct Group: Decodable { let places: [Place] }

    private let places: [Place]
    private let shortDaysAndNights: Group
    private let lightPeriods: Group

    private static let saved = Result { try read("test-cases.json", as: TestCases.self) }

    static func place(named name: String) throws -> SkyReports.Place {
        let cases = try saved.get()
        let places = cases.places + cases.shortDaysAndNights.places + cases.lightPeriods.places
        let place = try #require(places.first { $0.name == name })
        return SkyReports.Place(
            name: place.name, latitude: place.latitude, longitude: place.longitude,
            timeZone: try #require(TimeZone(identifier: place.timeZone))
        )
    }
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
