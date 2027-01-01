import Foundation
import SkyReports
import Testing

/// The saved USNO values for the Sun and the Moon on one day at one Place.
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
    private let moonEvents: [Event]

    private struct Event {
        let name: String
        let time: Date
    }

    var testDescription: String { "\(place.name ?? "") \(date)" }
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

    var moonrises: [Date] { times(of: "Rise", in: moonEvents) }
    var moonsets: [Date] { times(of: "Set", in: moonEvents) }
    /// Whether USNO says that the Moon is above or below the horizon all day.
    let isMoonAlwaysUp, isMoonAlwaysDown: Bool
    /// The percentage of the Moon that is lit at noon.
    let illumination: Int
    /// USNO gives the nearest New Moon, First Quarter, Full Moon or Last Quarter with its time. If it is on
    /// this day, this day has its name. USNO also gives the name Full Moon or New Moon to a day near this
    /// moment, when the Illumination at noon is 100% or 0%. In `GLOSSARY.md`, that day has the name before or
    /// after the moment.
    let phase: SkyReport.Moon.Phase
    /// The Full Moon that is nearer than each other moment of this type. `nil` when a different one is nearer.
    let nearestFullMoon: Date?

    /// The parts of the day when the Sun is up, in time order.
    let timesAboveHorizon: [DateInterval]
    /// In seconds.
    var daylight: TimeInterval { timesAboveHorizon.map(\.duration).reduce(0, +) }

    static let all: [USNODay] = {
        do {
            let days = try [
                "usno-days.json", "usno-short-days.json", "usno-next-events.json", "usno-moon-days.json",
                "usno-lunar-eclipse-days.json", "usno-week-days.json", "usno-first-and-last-years.json",
            ].flatMap { try read($0, as: [Saved].self) }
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
        func events(_ phenomena: [Saved.Phenomenon]) throws -> [Event] {
            // A note such as "Object continuously above the Horizon" has no time.
            try phenomena.compactMap { phenomenon in
                try phenomenon.time.map { Event(name: phenomenon.phen, time: try instant($0)) }
            }
        }
        self.events = try events(data.sundata)
        moonEvents = try events(data.moondata)
        isMoonAlwaysUp = data.moondata.contains { $0.phen == "Object continuously above the Horizon" }
        isMoonAlwaysDown = data.moondata.contains { $0.phen == "Object continuously below the Horizon" }
        illumination = try #require(Int(data.fracillum.dropLast()))
        // The clocks can change on this day, and USNO uses one offset. So compare with the day at the Place.
        let moment = try data.closestphase.time(offset: data.tz)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = place.timeZone
        let (nearest, name) = (
            try #require(phasesByUSNOName[data.closestphase.phase]), try #require(phasesByUSNOName[data.curphase])
        )
        nearestFullMoon = nearest == .fullMoon ? moment : nil
        phase =
            if calendar.isDate(moment, inSameDayAs: noon) {
                nearest
            } else if name == nearest {
                switch (nearest, moment < noon) {
                case (.newMoon, false): .waningCrescent
                case (.newMoon, true): .waxingCrescent
                case (.fullMoon, false): .waxingGibbous
                case (.fullMoon, true): .waningGibbous
                default: throw CocoaError(.formatting)
                }
            } else {
                name
            }

        // The Sun is up before each Sunset, and after a Sunrise that is the last event of the day.
        let horizonEvents = self.events.filter { ["Rise", "Set"].contains($0.name) }
        var isUp =
            horizonEvents.first?.name == "Set"
            || data.sundata.contains { $0.phen == "Object continuously above the Horizon" }
        let midnight = try instant("00:00")
        var (times, start) = ([DateInterval](), midnight)
        for event in horizonEvents {
            if isUp { times.append(DateInterval(start: start, end: event.time)) }
            (isUp, start) = (event.name == "Rise", event.time)
        }
        if isUp { times.append(DateInterval(start: start, end: midnight + 24 * 3600)) }
        timesAboveHorizon = times
    }

    static func instant(_ date: String, _ clock: String, offset: Double) throws -> Date {
        try Date("\(date)T\(clock):00Z", strategy: .iso8601).addingTimeInterval(-offset * 3600)
    }

    private func times(of event: String) -> [Date] {
        times(of: event, in: events)
    }

    private func times(of event: String, in events: [Event]) -> [Date] {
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

/// USNO has two names for the Last Quarter.
let phasesByUSNOName: [String: SkyReport.Moon.Phase] = [
    "New Moon": .newMoon, "Waxing Crescent": .waxingCrescent, "First Quarter": .firstQuarter,
    "Waxing Gibbous": .waxingGibbous, "Full Moon": .fullMoon, "Waning Gibbous": .waningGibbous,
    "Last Quarter": .lastQuarter, "Third Quarter": .lastQuarter, "Waning Crescent": .waningCrescent,
]

/// Reads a saved file. The tests never use the network.
func read<Value: Decodable>(
    _ file: String, as type: Value.Type, decoder: JSONDecoder = JSONDecoder()
) throws -> Value {
    try decoder.decode(type, from: Data(contentsOf: savedFile(file)))
}

func readText(_ file: String) throws -> String {
    try String(contentsOf: savedFile(file), encoding: .utf8)
}

private func savedFile(_ name: String) -> URL {
    let folder = URL(filePath: #filePath).appending(path: "../../../../AstronomyEngine/Tests/AstronomyEngineTests/Reference")
    return folder.appending(path: name).standardizedFileURL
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
    private let solarEclipses: Group
    private let firstAndLastYears: Group

    private static let saved = Result { try read("test-cases.json", as: TestCases.self) }

    static func place(named name: String) throws -> SkyReports.Place {
        let cases = try saved.get()
        let places =
            cases.places
            + [cases.shortDaysAndNights, cases.lightPeriods, cases.solarEclipses, cases.firstAndLastYears].flatMap(\.places)
        let place = try #require(places.first { $0.name == name })
        return SkyReports.Place(
            name: place.name, latitude: place.latitude, longitude: place.longitude,
            timeZone: try #require(TimeZone(identifier: place.timeZone))
        )
    }
}

/// A New Moon, a First Quarter, a Full Moon or a Last Quarter, as USNO gives it.
struct MoonPhaseMoment: Decodable, Sendable, CustomTestStringConvertible {
    let phase: String
    let year, month, day: Int
    /// Rounded to the minute.
    let time: String

    var date: String { String(format: "%04d-%02d-%02d", year, month, day) }
    var testDescription: String { "\(phase) \(date)" }

    func time(offset: Double) throws -> Date {
        try USNODay.instant(date, time, offset: offset)
    }

    /// All 50 of 2026, in UTC. They are the same for all Places.
    static let all: [MoonPhaseMoment] = {
        do {
            return try read("usno-moon-phases.json", as: SavedPhases.self).phasedata
        } catch {
            fatalError("Cannot read the saved Moon Phases: \(error)")
        }
    }()

    private struct SavedPhases: Decodable { let phasedata: [MoonPhaseMoment] }
}

private struct Saved: Decodable {
    struct Response: Decodable { let properties: Properties }
    struct Properties: Decodable { let data: SkyData }
    struct SkyData: Decodable {
        let tz: Double
        let sundata: [Phenomenon]
        let moondata: [Phenomenon]
        /// Such as "45%".
        let fracillum: String
        let curphase: String
        let closestphase: MoonPhaseMoment
    }
    struct Phenomenon: Decodable {
        let phen: String
        let time: String?
    }

    let place: String
    let date: String
    let response: Response
}
