import AstronomyEngine
import Foundation
import Testing

/// Every Solar Eclipse on Earth from 2017 to 2026, compared with the saved USNO values for each
/// Place. This includes the eclipses that a Place cannot see.
@Suite struct SolarEclipseTests {
    @Test func solarEclipses() throws {
        let moments: [(event: String, usnoName: String, time: KeyPath<astro_local_solar_eclipse_t, astro_time_t>)] = [
            ("Solar Eclipse begins", "Eclipse Begins", \.partial_begin.time),
            ("Solar Eclipse, maximum", "Maximum Eclipse", \.peak.time),
            ("Solar Eclipse ends", "Eclipse Ends", \.partial_end.time),
        ]
        let saved = try Reference.json("usno-solar-eclipses.json", as: [SavedSolarEclipse].self)

        for moment in moments {
            var comparison = Comparison(event: moment.event)
            for eclipse in saved {
                let place = try Reference.place(named: eclipse.place)
                let calculated = try visibleEclipse(on: eclipse.date, at: place)
                let expected = try eclipse.time(of: moment.usnoName)
                // USNO does not list a moment when the Sun is below the horizon.
                if eclipse.isVisible, calculated != nil, expected == nil { continue }
                comparison.add(
                    reference: expected,
                    calculated: calculated?[keyPath: moment.time].date,
                    label: "\(eclipse.place) \(eclipse.date)",
                    decidesResult: place.decidesResult
                )
            }
            comparison.check()
        }
    }
}

/// The Solar Eclipse of this date, or `nil` if the Place cannot see it.
private func visibleEclipse(on date: String, at place: TestCases.Place) throws -> astro_local_solar_eclipse_t? {
    let day = try Date("\(date)T00:00:00Z", strategy: .iso8601)
    let next = Astronomy_SearchLocalSolarEclipse(astro_time_t(day.addingTimeInterval(-86_400)), place.observer)
    try #require(next.status == ASTRO_SUCCESS)
    return next.peak.time.date < day.addingTimeInterval(2 * 86_400) ? next : nil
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

    var isVisible: Bool { response.properties != nil }

    func time(of phenomenon: String) throws -> Date? {
        guard let properties = response.properties,
              let moment = properties.localData.first(where: { $0.phenomenon == phenomenon })
        else { return nil }
        let day = String(format: "%04d-%02d-%02d", properties.year, properties.month, try #require(Int(moment.day)))
        return try Date("\(day)T\(moment.time)Z", strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true))
    }
}
