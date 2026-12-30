import AstronomyEngine
import Foundation
import Testing

/// Every Solar Eclipse on Earth from 2017 to 2026, compared with the saved USNO values for each
/// Place. This includes the eclipses that a Place cannot see.
@Suite struct SolarEclipseTests {
    @Test func solarEclipses() throws {
        let moments: [(event: String, usnoName: String, moment: KeyPath<astro_local_solar_eclipse_t, astro_eclipse_event_t>)] = [
            ("Solar Eclipse begins", "Eclipse Begins", \.partial_begin),
            ("Solar Eclipse, maximum", "Maximum Eclipse", \.peak),
            ("Solar Eclipse ends", "Eclipse Ends", \.partial_end),
        ]
        let saved = try Reference.json("usno-solar-eclipses.json", as: [SavedSolarEclipse].self)

        for (event, usnoName, moment) in moments {
            var comparison = Comparison(event: event)
            for eclipse in saved {
                let place = try Reference.place(named: eclipse.place)
                comparison.add(
                    reference: try eclipse.time(of: usnoName),
                    calculated: try localEclipse(on: eclipse.date, at: place)?[keyPath: moment].visibleDate,
                    place: place,
                    date: eclipse.date
                )
            }
            comparison.check()
        }
    }
}

extension astro_eclipse_event_t {
    /// `nil` when the Sun is below the horizon. The top edge of the Sun decides, as for Sunrise and
    /// Sunset. `altitude` is for the center, and the radius of the Sun is 16 arcminutes.
    fileprivate var visibleDate: Date? {
        altitude > -16.0 / 60 ? time.date : nil
    }
}

/// The Solar Eclipse of this date, or `nil` if the Place cannot see it.
private func localEclipse(on date: String, at place: TestCases.Place) throws -> astro_local_solar_eclipse_t? {
    let day = try Date(utc: date)
    let next = Astronomy_SearchLocalSolarEclipse(astro_time_t(day.addingTimeInterval(-secondsPerDay)), place.observer)
    try #require(next.status == ASTRO_SUCCESS)
    return next.peak.time.date < day.addingTimeInterval(2 * secondsPerDay) ? next : nil
}

/// One saved answer of the USNO service "Solar Eclipse Calculator".
private struct SavedSolarEclipse: Decodable {
    struct Response: Decodable {
        /// `nil` when the Place cannot see the eclipse.
        let properties: Properties?
    }

    struct Properties: Decodable {
        let year: Int
        let month: Int
        /// USNO does not list a moment when the Sun is below the horizon.
        let localData: [Phenomenon]
    }

    struct Phenomenon: Decodable {
        let phenomenon: String
        let day: String
        /// UT1, for example "17:17:16.5".
        let time: String
    }

    let place: String
    let date: String
    let response: Response

    func time(of phenomenon: String) throws -> Date? {
        guard let properties = response.properties,
              let moment = properties.localData.first(where: { $0.phenomenon == phenomenon })
        else { return nil }
        let day = String(format: "%04d-%02d-%02d", properties.year, properties.month, try #require(Int(moment.day)))
        return try Date("\(day)T\(moment.time)Z", strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true))
    }
}
