import Foundation
import SkyReports
import Testing

/// The saved sunrise-sunset.org times of Golden Hour, Blue Hour and Twilight on one day at one Place.
struct SavedLight: Sendable, CustomTestStringConvertible {
    let place: Place
    let date: String
    let solarNoon: Date
    let goldenHour, blueHour, civilTwilight, nauticalTwilight, astronomicalTwilight, fullDarkness: Times

    /// A time is `nil` when the light does not start or does not end in that half of the day. The
    /// evening goes on until the lowest point of the Sun, so it can have times after midnight.
    struct Times {
        var morningStart, morningEnd, eveningStart, eveningEnd: Date?
    }

    var testDescription: String { "\(place.name ?? "") \(date)" }

    static let all: [SavedLight] = {
        do {
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            decoder.dateDecodingStrategy = .iso8601
            return try ["sunrise-sunset-days.json", "sunrise-sunset-light.json"].flatMap { file in
                try read(file, as: [SavedPlace].self, decoder: decoder).flatMap { saved in
                    let place = try TestCases.place(named: saved.place)
                    return saved.days.map { SavedLight($0, place: place) }
                }
            }
        } catch {
            fatalError("Cannot read the saved sunrise-sunset.org values: \(error)")
        }
    }()

    static func at(_ place: String, _ date: String) throws -> SavedLight {
        try #require(all.first { $0.place.name == place && $0.date == date })
    }

    private init(_ day: SavedPlace.Day, place: Place) {
        self.place = place
        date = day.date
        solarNoon = day.solarNoon
        goldenHour = day.goldenHour.times
        blueHour = day.blueHour.times
        // The source gives only the outer limits of Twilight. Each stage starts or ends at the limit of the next one.
        civilTwilight = Times(
            morningStart: day.civilTwilightBegin, morningEnd: day.sunrise,
            eveningStart: day.sunset, eveningEnd: day.civilTwilightEnd
        )
        nauticalTwilight = Times(
            morningStart: day.nauticalTwilightBegin, morningEnd: day.civilTwilightBegin,
            eveningStart: day.civilTwilightEnd, eveningEnd: day.nauticalTwilightEnd
        )
        astronomicalTwilight = Times(
            morningStart: day.astronomicalTwilightBegin, morningEnd: day.nauticalTwilightBegin,
            eveningStart: day.nauticalTwilightEnd, eveningEnd: day.astronomicalTwilightEnd
        )
        fullDarkness = Times(morningEnd: day.astronomicalTwilightBegin, eveningStart: day.astronomicalTwilightEnd)
    }
}

private struct SavedPlace: Decodable {
    let place: String
    let days: [Day]

    struct Day: Decodable {
        let date: String
        let solarNoon: Date
        let sunrise, sunset: Date?
        let civilTwilightBegin, civilTwilightEnd: Date?
        let nauticalTwilightBegin, nauticalTwilightEnd: Date?
        let astronomicalTwilightBegin, astronomicalTwilightEnd: Date?
        let goldenHour, blueHour: MorningAndEvening
    }

    struct MorningAndEvening: Decodable {
        let morning: Period
        let evening: Period

        var times: SavedLight.Times {
            .init(morningStart: morning.begin, morningEnd: morning.end, eveningStart: evening.begin, eveningEnd: evening.end)
        }
    }

    struct Period: Decodable {
        let begin: Date?
        let end: Date?
    }
}
