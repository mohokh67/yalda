import Foundation
import SkyReports
import Testing

/// A June or December Solstice, as USNO gives it.
struct SavedSolstice: Decodable, Sendable, CustomTestStringConvertible {
    let year, month, day: Int
    /// UTC, rounded to the minute.
    private let time: String

    var isInJune: Bool { month == 6 }
    var testDescription: String { "\(year)-\(month)" }

    func moment() throws -> Date {
        try USNODay.instant(String(format: "%04d-%02d-%02d", year, month, day), time, offset: 0)
    }

    static let all = saved { try read("usno-solstices.json", as: [SavedSolstice].self) }
}

/// An eclipse in the saved NASA catalogs, from 2001 to 2100. It is the same for all Places.
struct CatalogEclipse: Sendable, CustomTestStringConvertible {
    /// `nil` for a penumbral Lunar Eclipse.
    let kind: SkyReport.Eclipse.Kind?
    let maximum: Date
    /// The columns after the type.
    fileprivate let details: [Double?]

    var testDescription: String { maximum.formatted(.iso8601) }

    static let lunar = saved { try all(in: "nasa-lunar-eclipses.txt") }
    static let solar = saved { try all(in: "nasa-solar-eclipses.txt") }

    /// The date is in UTC.
    static func lunar(on date: String) throws -> CatalogEclipse {
        try #require(lunar.first { $0.maximum.formatted(.iso8601.year().month().day()) == date })
    }

    /// The columns are: number, year, month, day, Terrestrial Time of the maximum, delta T in seconds, lunation, Saros, type.
    private init(row: Substring) throws {
        let columns = row.split(separator: " ").map(String.init)
        let format = Date.ParseStrategy(
            format:
                "\(year: .defaultDigits) \(month: .abbreviated) \(day: .twoDigits) \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits):\(second: .twoDigits)",
            locale: Locale(identifier: "en_US_POSIX"), timeZone: .gmt
        )
        maximum = try Date(columns[1...4].joined(separator: " "), strategy: format) - #require(Double(columns[5]))
        kind =
            switch columns[8].first {
            case "P": .partial
            case "A": .annular
            // "H" is for hybrid: total at the maximum, and annular where the path of the shadow starts or ends.
            case "T", "H": .total
            default: nil
            }
        details = columns[9...].map(Double.init)
    }

    private static func all(in file: String) throws -> [CatalogEclipse] {
        try readText(file).split(separator: "\n").map(CatalogEclipse.init)
    }
}

/// The columns of the catalog of Lunar Eclipses.
extension CatalogEclipse {
    /// "Gamma": the distance between the centers of the Moon and the shadow, in radii of the Earth. It is
    /// negative when the Moon is south of the shadow.
    private var gamma: Double? { details[1] }
    /// "Umbral Magnitude": the part of the diameter of the Moon that is in the shadow.
    private var umbralMagnitude: Double? { details[3] }
    private var minutesOfPartialPhase: Double? { details[5] }
    private var minutesOfTotalPhase: Double? { details[6] }

    /// The time when the Moon is in the dark inner shadow of the Earth. `nil` for a penumbral eclipse.
    var partialPhase: DateInterval? { phase(minutes: minutesOfPartialPhase) }
    var totalPhase: DateInterval? { phase(minutes: minutesOfTotalPhase) }

    /// The percentage of the area of the Moon that is in the shadow at the maximum. NASA does not give it.
    /// The lengths here are radii of the Moon.
    func coverageOfTheMoon() throws -> Double {
        let moonInRadiiOfTheEarth = 0.2725
        let distance = try abs(#require(gamma)) / moonInRadiiOfTheEarth
        let shadow = try 2 * #require(umbralMagnitude) - 1 + distance
        // Divide the Moon into small squares, and count the ones in the shadow.
        let steps = stride(from: -1, through: 1, by: 0.02)
        let moon = steps.flatMap { x in steps.map { y in (x, y) } }.filter { x, y in x * x + y * y < 1 }
        return Double(moon.count { x, y in (x - distance) * (x - distance) + y * y < shadow * shadow }) / Double(moon.count) * 100
    }

    private func phase(minutes: Double?) -> DateInterval? {
        minutes.map { DateInterval(start: maximum - $0 * 30, duration: $0 * 60) }
    }
}

/// One Solar Eclipse at one Place, as USNO gives it.
struct USNOSolarEclipse: Decodable, Sendable, CustomTestStringConvertible {
    let place, date: String
    private let response: Response

    private struct Response: Decodable {
        /// `nil` when the Place cannot see the eclipse.
        let properties: Properties?
    }

    private struct Properties: Decodable {
        let year, month: Int
        /// Such as "Sun in Partial Eclipse at this Location".
        let description: String
        /// The percentage of the Sun that is covered at the maximum, such as "15.2%". USNO also gives it when the
        /// maximum is below the horizon.
        let obscuration: String
        // The name in the file from USNO.
        // swift-format-ignore: AlwaysUseLowerCamelCase
        let local_data: [Phenomenon]
    }

    private struct Phenomenon: Decodable {
        let phenomenon, day, time: String
    }

    var testDescription: String { "\(place) \(date)" }
    var isVisible: Bool { response.properties != nil }

    func kind() throws -> SkyReport.Eclipse.Kind {
        let description = try #require(response.properties).description
        return if description.contains("Total") { .total } else if description.contains("Annular") { .annular } else { .partial }
    }

    func coverage() throws -> Double {
        let obscuration = try #require(response.properties).obscuration
        return try #require(Double(obscuration.dropLast()))
    }

    /// `nil` when this moment is below the horizon, and for a Sunrise or a Sunset that is not during the eclipse.
    func time(of phenomenon: String) throws -> Date? {
        let properties = try #require(response.properties)
        return try properties.local_data.first { $0.phenomenon == phenomenon }.map {
            // Sunrise and Sunset have no seconds.
            let time = $0.time.count == 5 ? $0.time + ":00.0" : $0.time
            let day = String(format: "%04d-%02d-%02d", properties.year, properties.month, try #require(Int($0.day)))
            return try Date("\(day)T\(time)Z", strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true))
        }
    }

    /// Every Solar Eclipse from 2017 to 2026 for the four test Places, and special ones at more Places.
    static let all = saved {
        try ["usno-solar-eclipses.json", "usno-more-solar-eclipses.json"].flatMap { try read($0, as: [USNOSolarEclipse].self) }
    }
}

/// A Solar Eclipse at one Place, calculated from the Besselian Elements of NASA. It is the full eclipse, also
/// when the Sun is below the horizon.
struct LocalSolarEclipse: Decodable, Sendable, CustomTestStringConvertible {
    /// "worldwide" for the first and the last moment on Earth.
    let place, date: String
    /// `nil` when the shadow of the Moon does not reach the Place.
    let eclipse: Moments?

    struct Moments: Decodable, Sendable {
        let begins, maximum, ends: Date
        /// The percentage of the Sun that is covered at the maximum. `nil` for "worldwide".
        let coverage: Double?
        /// The same at Sunrise or Sunset.
        let coverageAt: Coverage?
    }

    struct Coverage: Decodable, Sendable {
        let time: Date
        let coverage: Double
    }

    var testDescription: String { "\(place) \(date)" }

    static let all = saved {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try read("nasa-local-solar-eclipses.json", as: [LocalSolarEclipse].self, decoder: decoder)
    }
}

/// The tests cannot run without the saved values.
private func saved<Value>(_ read: () throws -> Value) -> Value {
    do {
        return try read()
    } catch {
        fatalError("Cannot read the saved eclipses: \(error)")
    }
}
