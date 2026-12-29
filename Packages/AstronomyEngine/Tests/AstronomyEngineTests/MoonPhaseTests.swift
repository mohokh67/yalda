import AstronomyEngine
import Foundation
import Testing

/// The Moon Phases of one year, compared with saved USNO values. They are the same for all Places.
///
/// Astronomy Engine gives each phase about 40 s too late, because `Astronomy_SearchMoonQuarter`
/// does not include the aberration of the Sun (20.5 arcseconds). This is inside the limit.
@Suite struct MoonPhaseTests {
    private struct Response: Decodable { let phasedata: [Phase] }

    private struct Phase: Decodable {
        let phase: String
        let year: Int
        let month: Int
        let day: Int
        /// UTC, rounded to the minute.
        let time: String

        var instant: Date {
            get throws {
                try Date(String(format: "%04d-%02d-%02dT", year, month, day) + "\(time):00Z", strategy: .iso8601)
            }
        }
    }

    /// The names that USNO uses, in the order of `astro_moon_quarter_t.quarter`.
    private static let names = ["New Moon", "First Quarter", "Full Moon", "Last Quarter"]

    @Test func moonPhases() throws {
        let phases = try Reference.json("usno-moon-phases.json", as: Response.self).phasedata
        let first = try #require(phases.first)

        var comparison = Comparison(event: "Moon Phase")
        var calculated = Astronomy_SearchMoonQuarter(astro_time_t(try first.instant.addingTimeInterval(-86_400)))
        for phase in phases {
            #expect(calculated.status == ASTRO_SUCCESS)
            #expect(Self.names[Int(calculated.quarter)] == phase.phase)
            comparison.add(
                reference: [try phase.instant],
                calculated: [calculated.time.date],
                label: "\(phase.phase) \(phase.year)-\(phase.month)-\(phase.day)",
                decidesResult: true
            )
            calculated = Astronomy_NextMoonQuarter(calculated)
        }
        comparison.check()
    }
}
