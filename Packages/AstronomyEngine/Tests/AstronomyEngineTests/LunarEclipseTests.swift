import AstronomyEngine
import Foundation
import Testing

/// All partial and total Lunar Eclipses from 2001 to 2100, compared with the saved NASA table.
/// The times are the same for all Places.
///
/// This test fails for 5 eclipses in which the Moon moves along the edge of the shadow (2013, 2015,
/// 2034, 2082 and 2097). The cause is a definition: NASA makes the shadow of the Earth larger with
/// the rule of Danjon, and Astronomy Engine adds 88 km of atmosphere, which gives a radius that is
/// 17 km larger. Each phase thus begins at least 17 s earlier and ends at least 17 s later, and much
/// more in those 5 eclipses. The project owner decides what to do. See issue #2.
@Suite struct LunarEclipseTests {
    @Test func lunarEclipses() throws {
        let published = try Reference.text("nasa-lunar-eclipses.txt")
            .split(separator: "\n").map(LunarEclipse.init(nasaRow:)).filter { !$0.isPenumbral }
        #expect(published.count == 142, "the NASA page gives 57 partial and 85 total eclipses")

        let calculated = try published.map { eclipse in
            let dayBefore = eclipse.greatest.addingTimeInterval(-86_400)
            return try LunarEclipse(Astronomy_SearchLunarEclipse(astro_time_t(dayBefore)))
        }

        let moments: [(event: String, time: KeyPath<LunarEclipse, Date?>)] = [
            ("Lunar Eclipse, partial phase begins", \.partialPhaseBegins),
            ("Lunar Eclipse, total phase begins", \.totalPhaseBegins),
            ("Lunar Eclipse, greatest", \.greatestMoment),
            ("Lunar Eclipse, total phase ends", \.totalPhaseEnds),
            ("Lunar Eclipse, partial phase ends", \.partialPhaseEnds),
        ]
        for moment in moments {
            var comparison = Comparison(event: moment.event)
            for (expected, actual) in zip(published, calculated) {
                comparison.add(
                    reference: expected[keyPath: moment.time],
                    calculated: actual[keyPath: moment.time],
                    label: expected.greatest.formatted(.iso8601.year().month().day()),
                    decidesResult: true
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

    var isPenumbral: Bool { partialSemiDuration == nil }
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
        let terrestrialTime = try Date("\(date)T\(columns[4])Z", strategy: .iso8601)
        greatest = terrestrialTime.addingTimeInterval(-(try #require(Double(columns[5]))))
        partialSemiDuration = Double(columns[14]).map { $0 / 2 }
        totalSemiDuration = Double(columns[15]).map { $0 / 2 }
    }
}
