import AstronomyEngine
import Foundation
import Testing

/// All Lunar Eclipses from 2001 to 2100, compared with the saved NASA table. The times are the same
/// for all Places. A penumbral eclipse has no partial phase and no total phase.
///
/// This test fails for 6 eclipses in which the Moon moves along the edge of the shadow (2013, 2015,
/// 2034, 2042, 2082 and 2097). The cause is a definition: NASA makes the shadow of the Earth larger
/// with the rule of Danjon, and Astronomy Engine adds 88 km of atmosphere. Its shadow has a radius
/// that is 17 km larger, so each phase is at least 34 s longer, and much longer in those 6 eclipses.
/// The eclipse of 2042 is penumbral for NASA, but partial for Astronomy Engine. The project owner
/// decides what to do. See issue #2.
@Suite struct LunarEclipseTests {
    @Test func lunarEclipses() throws {
        let published = try Reference.text("nasa-lunar-eclipses.txt")
            .split(separator: "\n").map(LunarEclipse.init(nasaRow:))
        #expect(published.count == 228, "the NASA page gives 228 eclipses")

        let calculated = try published.map { eclipse in
            let dayBefore = eclipse.greatest.addingTimeInterval(-secondsPerDay)
            return try LunarEclipse(Astronomy_SearchLunarEclipse(astro_time_t(dayBefore)))
        }

        let moments: [(event: String, time: KeyPath<LunarEclipse, Date?>)] = [
            ("Lunar Eclipse, partial phase begins", \.partialPhaseBegins),
            ("Lunar Eclipse, total phase begins", \.totalPhaseBegins),
            ("Lunar Eclipse, greatest", \.greatestMoment),
            ("Lunar Eclipse, total phase ends", \.totalPhaseEnds),
            ("Lunar Eclipse, partial phase ends", \.partialPhaseEnds),
        ]
        for (event, time) in moments {
            var comparison = Comparison(event: event)
            for (expected, actual) in zip(published, calculated) {
                comparison.add(
                    reference: expected[keyPath: time],
                    calculated: actual[keyPath: time],
                    place: nil,
                    date: expected.greatest.formatted(.iso8601.year().month().day())
                )
            }
            comparison.check()
        }
    }
}

private struct LunarEclipse {
    let greatest: Date
    /// Half of the length of each phase, in minutes. `nil` when the eclipse does not have the phase.
    let partialSemiDuration: Double?
    let totalSemiDuration: Double?

    var greatestMoment: Date? { greatest }
    var partialPhaseBegins: Date? { moment(-1, partialSemiDuration) }
    var totalPhaseBegins: Date? { moment(-1, totalSemiDuration) }
    var totalPhaseEnds: Date? { moment(1, totalSemiDuration) }
    var partialPhaseEnds: Date? { moment(1, partialSemiDuration) }

    private func moment(_ sign: Double, _ semiDuration: Double?) -> Date? {
        semiDuration.map { greatest.addingTimeInterval(sign * $0 * 60) }
    }

    init(_ eclipse: astro_lunar_eclipse_t) throws {
        try #require(eclipse.status == ASTRO_SUCCESS)
        greatest = eclipse.peak.date
        partialSemiDuration = eclipse.sd_partial > 0 ? eclipse.sd_partial : nil
        totalSemiDuration = eclipse.sd_total > 0 ? eclipse.sd_total : nil
    }

    /// The columns are: number, year, month, day, Terrestrial Time of greatest eclipse, delta T in
    /// seconds, lunation, Saros, type, QSE, gamma, 2 magnitudes, and the durations of the penumbral,
    /// partial and total phases in minutes. A phase that does not occur has "-".
    init(nasaRow: Substring) throws {
        let columns = nasaRow.split(separator: " ").map(String.init)
        try #require(columns.count == 18, "\(nasaRow)")
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        let month = try #require(months.firstIndex(of: columns[2])) + 1

        let date = "\(columns[1])-\(String(format: "%02d", month))-\(columns[3])"
        let deltaT = try #require(Double(columns[5]))
        greatest = try Date(utc: date, columns[4]).addingTimeInterval(-deltaT)
        partialSemiDuration = Double(columns[14]).map { $0 / 2 }
        totalSemiDuration = Double(columns[15]).map { $0 / 2 }
    }
}
