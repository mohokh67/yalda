import Foundation
import SkyReports
import Testing

@Suite struct SolsticeTests {
    @Test(arguments: SavedSolstice.all)
    func agreesWithUSNO(usno: SavedSolstice) throws {
        for daysBefore in [150.0, 1] {
            let solstice = report(for: nil, at: try usno.moment() - daysBefore * 24 * 3600).comingUp().solstice
            #expect(isClose(solstice.time, try usno.moment()))
            #expect(solstice.effect == (usno.isInJune ? .sunFarthestNorth : .sunFarthestSouth))
        }
    }

    /// In Tromsø, the Sun stays up for weeks around the June Solstice, so many days have the longest
    /// Daylight. Kampala and Quito are so close to the equator that their shortest Daylight is months away
    /// from the Solstice. Singapore is a little farther north.
    @Test(
        arguments: [
            ("London", 51.5, .longestDaylight, .shortestDaylight),
            ("Tokyo", 35.7, .longestDaylight, .shortestDaylight),
            ("Sydney", -33.9, .shortestDaylight, .longestDaylight),
            ("Tromsø", 69.6, .sunFarthestNorth, .sunFarthestSouth),
            ("McMurdo", -77.8, .sunFarthestNorth, .sunFarthestSouth),
            ("Pontianak", 0, .sunFarthestNorth, .sunFarthestSouth),
            ("Quito", -0.18, .sunFarthestNorth, .sunFarthestSouth),
            ("Kampala", 0.35, .sunFarthestNorth, .sunFarthestSouth),
            ("Singapore", 1.3, .longestDaylight, .shortestDaylight),
        ] as [(String, Double, SkyReport.Solstice.Effect, SkyReport.Solstice.Effect)])
    func givesTheLongestOrTheShortestDaylightAtThePlace(
        name: String, latitude: Double, inJune: SkyReport.Solstice.Effect, inDecember: SkyReport.Solstice.Effect
    ) throws {
        let place = Place(name: name, latitude: latitude, longitude: 0, timeZone: .gmt)
        #expect(report(for: place, at: try instant("2026-06-20T12:00:00Z")).comingUp().solstice.effect == inJune)
        #expect(report(for: place, at: try instant("2026-12-20T12:00:00Z")).comingUp().solstice.effect == inDecember)
    }

    /// As for the Next Event.
    @Test(arguments: SavedSolstice.all)
    func isOverAtTheStartOfItsOwnMinute(usno: SavedSolstice) throws {
        let solstice = report(for: nil, at: try usno.moment() - 3600).comingUp().solstice.time
        #expect(report(for: nil, at: solstice - 1).comingUp().solstice.time == solstice)
        #expect(report(for: nil, at: solstice).comingUp().solstice.time > solstice + 170 * 24 * 3600)
    }

    /// The present moment has no meaning for that day.
    @Test(arguments: ["2025-12-30T12:00:00Z", "2026-06-23T12:00:00Z"])
    func ofAnotherDayIsTheFirstOneAfterTheStartOfThatDay(now: String) throws {
        let usno = try #require(SavedSolstice.all.first { $0.year == 2026 && $0.isInJune }).moment()
        let report = SkyReport(place: nil, day: usno + 5 * 3600, now: try instant(now), phoneTimeZone: phoneTimeZone)
        #expect(isClose(report.comingUp().solstice.time, usno))
    }
}

/// The date comes from the Persian calendar, so the Place and the time zone do not change it.
@Suite struct YaldaNightTests {
    /// The dates in issue #55. The rule of the calendar gives the same ones: a year starts on the day of the March
    /// equinox, or one day later when the equinox is after noon in Iran.
    private static let dates = [
        "2026-12-21", "2027-12-21", "2028-12-20", "2029-12-20", "2030-12-21", "2031-12-21", "2032-12-20",
    ]
    /// Sydney is in the Southern Hemisphere, where December has the shortest nights. In Tromsø, it is a Polar Night.
    private static let places = [nil, "London", "Sydney", "Tromsø"]

    @Test(arguments: dates, places)
    func isTheEveningBeforeTheTenthMonth(date: String, place: String?) throws {
        let place = try place.map(TestCases.place)
        let noon = try instant("\(date)T12:00:00Z")
        for daysBefore in [300.0, 30, 1, 0] {
            #expect(report(for: place, at: noon - daysBefore * 24 * 3600).comingUp().yaldaNight == (try calendarDate(date)))
        }
    }

    /// The clocks in Auckland are 23 hours ahead of the ones in Honolulu.
    @Test(arguments: dates, ["Pacific/Auckland", "Pacific/Honolulu"])
    func isTheSameDateInAllTimeZones(date: String, timeZone: String) throws {
        let clocks = try #require(TimeZone(identifier: timeZone))
        let date = try calendarDate(date)
        for place in [nil, try TestCases.place(named: "London").with(timeZone: clocks)] {
            let now = date.noon(in: clocks) - 24 * 3600
            let report = SkyReport(place: place, day: now, now: now, phoneTimeZone: clocks)
            #expect(report.comingUp().yaldaNight == date)
        }
    }

    @Test(arguments: places)
    func staysUntilMidnight(place: String?) throws {
        let place = try place.map(TestCases.place)
        for (date, nextDate) in zip(Self.dates, Self.dates.dropFirst()) {
            let day = report(for: place, at: try instant("\(date)T12:00:00Z")).day
            #expect(report(for: place, at: day.start).comingUp().yaldaNight == (try calendarDate(date)))
            #expect(report(for: place, at: day.end - 1).comingUp().yaldaNight == (try calendarDate(date)))
            #expect(report(for: place, at: day.end).comingUp().yaldaNight == (try calendarDate(nextDate)))
        }
    }

    /// The present moment has no meaning for that day.
    @Test(arguments: ["2025-12-30T12:00:00Z", "2035-12-30T12:00:00Z"], places)
    func ofAnotherDayIsTheFirstOneOnThatDayOrAfterIt(now: String, place: String?) throws {
        let place = try place.map(TestCases.place)
        func next(on day: String) throws -> CalendarDate {
            SkyReport(
                place: place, date: try calendarDate(day), now: try instant(now), phoneTimeZone: phoneTimeZone
            ).comingUp().yaldaNight
        }
        #expect(try next(on: "2028-12-19") == calendarDate("2028-12-20"))
        #expect(try next(on: "2028-12-20") == calendarDate("2028-12-20"))
        #expect(try next(on: "2028-12-21") == calendarDate("2029-12-20"))
    }

    /// The screen has dates from 1900 to 2100. The night is always in the week of the December Solstice.
    @Test func isThereForEachYearOfTheCalendar() throws {
        for year in 1900...2100 {
            let next = report(for: nil, at: try instant("\(year)-01-01T12:00:00Z")).comingUp().yaldaNight
            #expect(try calendarDate("\(year)-12-19") < next && next < calendarDate("\(year)-12-23"), "\(year)")
        }
    }

    private func calendarDate(_ text: String) throws -> CalendarDate {
        CalendarDate(of: try instant("\(text)T12:00:00Z"), in: .gmt)
    }
}

/// All eclipses from 2001 to 2100, compared with the NASA catalogs.
@Suite struct WorldwideEclipseTests {
    /// NASA also gives penumbral eclipses. They must not show, so the next one of the other types does.
    @Test func theNextLunarEclipseAgreesWithNASA() throws {
        #expect(CatalogEclipse.lunar.count == 228, "the NASA page gives 228 eclipses")
        for (index, eclipse) in CatalogEclipse.lunar.enumerated() {
            let next = report(for: nil, at: eclipse.maximum - 24 * 3600).comingUp().lunarEclipse
            guard let nasa = CatalogEclipse.lunar[index...].first(where: { $0.kind != nil }) else {
                // The last eclipses of the catalog are penumbral, so the next one is after its end.
                #expect(next.maximum > (try instant("2101-01-01T00:00:00Z")), "\(eclipse)")
                continue
            }
            #expect(next.kind == nasa.kind, "\(nasa)")
            #expect(isClose(next.period, nasa.partialPhase), "\(nasa)")
            #expect(isClose(next.maximum, nasa.maximum), "\(nasa)")
        }
    }

    @Test func theNextSolarEclipseAgreesWithNASA() throws {
        #expect(CatalogEclipse.solar.count == 224, "the NASA page gives 224 eclipses")
        for nasa in CatalogEclipse.solar {
            let next = report(for: nil, at: nasa.maximum - 24 * 3600).comingUp().solarEclipse
            #expect(next.kind == nasa.kind, "\(nasa)")
            #expect(isClose(next.maximum, nasa.maximum), "\(nasa)")
        }
    }

    /// From the first moment on Earth to the last one.
    @Test(arguments: LocalSolarEclipse.all.filter { $0.place == "worldwide" })
    func theTimeOfASolarEclipseIsForAllOfTheEarth(nasa: LocalSolarEclipse) throws {
        let moments = try #require(nasa.eclipse)
        let next = report(for: nil, at: moments.begins - 24 * 3600).comingUp().solarEclipse
        #expect(isClose(next.period, DateInterval(start: moments.begins, end: moments.ends)))
    }
}

@Suite struct VisibleSolarEclipseTests {
    /// USNO does not list a moment that is below the horizon. It then gives Sunrise or Sunset.
    @Test(arguments: USNOSolarEclipse.all.filter(\.isVisible))
    func agreesWithUSNO(usno: USNOSolarEclipse) throws {
        let next = try nextSolarEclipse(at: usno.place, from: usno.date)
        let (sunrise, sunset) = (try usno.time(of: "Sunrise"), try usno.time(of: "Sunset"))
        let (begins, ends) = (try usno.time(of: "Eclipse Begins"), try usno.time(of: "Eclipse Ends"))
        #expect(next.kind == (try usno.kind()))
        #expect(isClose(next.period.start, begins ?? sunrise))
        #expect(isClose(next.period.end, ends ?? sunset))
        #expect(isClose(next.maximum, try usno.time(of: "Maximum Eclipse") ?? sunrise ?? sunset))
        #expect(next.startsAtRise == (begins == nil))
        #expect(next.endsAtSet == (ends == nil))
    }

    /// For example, the eclipse of 12 August 2026 is visible in London and Tromsø, but not in Tokyo and Sydney.
    @Test(arguments: USNOSolarEclipse.all.filter { !$0.isVisible })
    func isALaterOneWhenThePlaceCannotSeeAnEclipse(usno: USNOSolarEclipse) throws {
        let next = try nextSolarEclipse(at: usno.place, from: usno.date)
        #expect(next.period.start > (try instant("\(usno.date)T00:00:00Z")) + 48 * 3600)
    }

    /// USNO gives no local data after 2026. The total eclipse of 2 August 2027 is partial in London, and it is
    /// not visible in Tokyo and Tromsø.
    @Test(arguments: LocalSolarEclipse.all.filter { $0.place != "worldwide" && $0.eclipse?.coverageAt == nil })
    func agreesWithNASA(nasa: LocalSolarEclipse) throws {
        let next = try nextSolarEclipse(at: nasa.place, from: nasa.date)
        guard let moments = nasa.eclipse else {
            #expect(next.period.start > (try instant("\(nasa.date)T00:00:00Z")) + 48 * 3600)
            return
        }
        #expect(next.kind == .partial)
        #expect(isClose(next.period, DateInterval(start: moments.begins, end: moments.ends)))
        #expect(isClose(next.maximum, moments.maximum))
    }
}

private func nextSolarEclipse(at place: String, from date: String) throws -> SkyReport.Eclipse {
    let dayBefore = try instant("\(date)T00:00:00Z") - 24 * 3600
    return report(for: try TestCases.place(named: place), at: dayBefore).comingUp().solarEclipse
}

/// NASA gives the times of the eclipse, and USNO gives Moonrise and Moonset at the Place.
@Suite struct VisibleLunarEclipseTests {
    @Test(arguments: [
        Case("Tokyo", "2026-03-03", .total, maximum: .ofTheEclipse),
        Case("London", "2028-12-31", .total, startsAtMoonrise: true, maximum: .ofTheEclipse),
        Case("London", "2026-08-28", .partial, endsAtMoonset: true, maximum: .ofTheEclipse),
        // The Moon rises in the total phase, 19 minutes after the maximum.
        Case("London", "2025-09-07", .total, startsAtMoonrise: true, maximum: .atMoonrise),
        // The Moon rises after the total phase, so nobody in Sydney sees a total eclipse.
        Case("Sydney", "2025-03-14", .partial, startsAtMoonrise: true, maximum: .atMoonrise),
    ])
    func isOnlyThePartAboveTheHorizon(eclipse: Case) throws {
        let day = try USNODay.at(eclipse.place, eclipse.date)
        let nasa = try CatalogEclipse.lunar(on: eclipse.date)
        let phase = try #require(nasa.partialPhase)
        let next = report(for: day.place, at: nasa.maximum - 24 * 3600).comingUp().lunarEclipse
        #expect(next.kind == eclipse.kind)
        #expect(isClose(next.period.start, eclipse.startsAtMoonrise ? day.moonrises.first : phase.start))
        #expect(isClose(next.period.end, eclipse.endsAtMoonset ? day.moonsets.first : phase.end))
        #expect(isClose(next.maximum, eclipse.maximum == .atMoonrise ? day.moonrises.first : nasa.maximum))
        #expect(next.startsAtRise == eclipse.startsAtMoonrise)
        #expect(next.endsAtSet == eclipse.endsAtMoonset)
    }

    struct Case: Sendable, CustomTestStringConvertible {
        enum Maximum { case ofTheEclipse, atMoonrise }

        let place, date: String
        let kind: SkyReport.Eclipse.Kind
        let startsAtMoonrise, endsAtMoonset: Bool
        let maximum: Maximum

        init(
            _ place: String, _ date: String, _ kind: SkyReport.Eclipse.Kind,
            startsAtMoonrise: Bool = false, endsAtMoonset: Bool = false, maximum: Maximum
        ) {
            (self.place, self.date, self.kind, self.maximum) = (place, date, kind, maximum)
            (self.startsAtMoonrise, self.endsAtMoonset) = (startsAtMoonrise, endsAtMoonset)
        }

        var testDescription: String { "\(place) \(date)" }
    }

    /// This eclipse is close to an equinox, so the Moon is up from about 18:00 to 06:00 in the mean time of each
    /// longitude. At these longitudes, from 146° east across 180° to 4° east, it is up for at least a part of
    /// the eclipse. At some of them, it rises or sets before, in or after the total phase.
    @Test(arguments: Array(stride(from: 146.0, through: 364, by: 2)))
    func isTotalOnlyWhenAPartOfTheTotalPhaseIsVisible(longitude: Double) throws {
        let place = try TestCases.place(named: "Sydney")
            .with(longitude: longitude > 180 ? longitude - 360 : longitude, timeZone: .gmt)
        let nasa = try CatalogEclipse.lunar(on: "2025-03-14")
        let next = report(for: place, at: nasa.maximum - 24 * 3600).comingUp().lunarEclipse
        let secondsFromMaximum = abs(next.maximum.timeIntervalSince(nasa.maximum))
        #expect(secondsFromMaximum < (try #require(nasa.partialPhase).duration / 2 + timeLimit))
        let totalPhase = try #require(nasa.totalPhase).duration / 2
        #expect(next.kind == .total ? secondsFromMaximum < totalPhase + timeLimit : secondsFromMaximum > totalPhase - timeLimit)
    }

    /// The total eclipse of 3 March 2026 is at noon in London.
    @Test func anEclipseBelowTheHorizonIsNotTheNextOne() throws {
        let london = try TestCases.place(named: "London")
        let (hidden, visible) = (try CatalogEclipse.lunar(on: "2026-03-03"), try CatalogEclipse.lunar(on: "2026-08-28"))
        for now in [hidden.maximum - 24 * 3600, hidden.maximum] {
            #expect(isClose(report(for: london, at: now).comingUp().lunarEclipse.maximum, visible.maximum))
        }
    }
}

@Suite struct EclipseCoverageTests {
    @Test(arguments: USNOSolarEclipse.all.filter(\.isVisible))
    func ofASolarEclipseAgreesWithUSNO(usno: USNOSolarEclipse) throws {
        let next = try nextSolarEclipse(at: usno.place, from: usno.date)
        let coverage = try #require(next.coverage)
        #expect((coverage == 100) == (try usno.kind() == .total))
        // USNO gives the maximum of the eclipse also when it is below the horizon.
        guard try usno.time(of: "Maximum Eclipse") != nil else { return }
        #expect(abs(Double(coverage) - (try usno.coverage())) <= coverageLimit)
    }

    /// In Rome, 95.5% of the Sun is covered at the maximum, but the Sun is then below the horizon.
    @Test(arguments: LocalSolarEclipse.all.filter { $0.place != "worldwide" && $0.eclipse != nil })
    func isTheHighestOneAboveTheHorizon(nasa: LocalSolarEclipse) throws {
        let moments = try #require(nasa.eclipse)
        let next = try nextSolarEclipse(at: nasa.place, from: nasa.date)
        let (time, coverage) =
            try moments.coverageAt.map { ($0.time, $0.coverage) }
            ?? (moments.maximum, #require(moments.coverage))
        #expect(isClose(next.maximum, time))
        #expect(abs(Double(try #require(next.coverage)) - coverage) <= coverageLimit)
    }

    @Test func ofALunarEclipseAgreesWithNASA() throws {
        for nasa in CatalogEclipse.lunar where nasa.kind != nil {
            let coverage = try #require(report(for: nil, at: nasa.maximum - 3600).comingUp().lunarEclipse.coverage)
            #expect((coverage == 100) == (nasa.kind == .total), "\(nasa)")
            #expect(abs(Double(coverage) - (try nasa.coverageOfTheMoon())) <= coverageLimit, "\(nasa)")
        }
    }

    @Test func ofASolarEclipseWithNoPlaceIsNotKnown() throws {
        #expect(report(for: nil, at: try instant("2026-06-21T12:00:00Z")).comingUp().solarEclipse.coverage == nil)
    }

    /// In percentage points. The coverage changes up to 2.5 points in one minute, and Sunrise and Sunset are
    /// rounded to the minute, so half a minute off. The project owner set no limit for the coverage.
    private let coverageLimit = 2.0
}

@Suite struct NextEclipseTests {
    typealias Eclipse = KeyPath<SkyReport.ComingUp, SkyReport.Eclipse> & Sendable

    /// An eclipse in progress stays. In Rome and London, the horizon ends these eclipses, and not the shadow.
    @Test(
        arguments: [
            (nil, "2027-02-01", \.solarEclipse), (nil, "2026-08-27", \.lunarEclipse),
            ("London", "2026-08-01", \.solarEclipse), ("Rome", "2026-08-01", \.solarEclipse),
            ("London", "2026-08-01", \.lunarEclipse), ("Tokyo", "2026-03-01", \.lunarEclipse),
        ] as [(String?, String, Eclipse)])
    func staysUntilThePersonSeesNothingOfIt(place: String?, date: String, eclipse: Eclipse) throws {
        let place = try place.map(TestCases.place)
        func next(at now: Date) -> SkyReport.Eclipse { report(for: place, at: now).comingUp()[keyPath: eclipse] }

        let first = next(at: try instant("\(date)T00:00:00Z"))
        #expect(next(at: first.period.start) == first)
        #expect(next(at: first.maximum - 1) == first)
        #expect(next(at: first.period.end - 1) == first)
        // The end is in full minutes, so the eclipse is over at the start of that minute.
        #expect(next(at: first.period.end).period.start > first.period.end)
    }

    /// The present moment has no meaning for that day. In Tokyo, the eclipse is from 18:50 to 22:17 on 3 March.
    @Test(arguments: ["2025-12-30T12:00:00Z", "2030-12-30T12:00:00Z"])
    func ofAnotherDayIsTheFirstOneAfterTheStartOfThatDay(now: String) throws {
        let tokyo = try TestCases.place(named: "Tokyo")
        let nasa = try CatalogEclipse.lunar(on: "2026-03-03")
        func next(on day: String) throws -> SkyReport.Eclipse {
            SkyReport(
                place: tokyo, day: try instant("\(day)T12:00:00+09:00"), now: try instant(now), phoneTimeZone: phoneTimeZone
            ).comingUp().lunarEclipse
        }
        #expect(isClose(try next(on: "2026-03-03").maximum, nasa.maximum))
        #expect(try next(on: "2026-03-04").period.start > nasa.maximum + 24 * 3600)
    }

    /// The eclipse of 31 December 2028 is from 15:08 to 18:36 UTC, so where the clocks are 7 hours ahead it is
    /// after midnight on 1 January when the total phase ends.
    @Test func ofADayCanBeAnEclipseThatStartsOnTheDayBefore() throws {
        let nasa = try CatalogEclipse.lunar(on: "2028-12-31")
        let clocks = try #require(TimeZone(secondsFromGMT: 7 * 3600))
        let nextDay = nasa.maximum + 12 * 3600
        let report = SkyReport(place: nil, day: nextDay, now: try instant("2026-12-30T12:00:00Z"), phoneTimeZone: clocks)
        #expect(nasa.maximum < report.day.start)
        #expect(isClose(report.comingUp().lunarEclipse.maximum, nasa.maximum))
    }

    /// The screen has dates from 1900 to 2100, and the next eclipse can be after 2100. In a scan of the
    /// Earth, the longest time without a Visible Eclipse was 18.5 years, for the Sun.
    @Test(arguments: [nil, "London", "Tokyo", "Sydney", "Tromsø", "Longyearbyen"], ["1900-01-01", "2100-12-31"])
    func isAlsoThereAtTheLimitsOfTheCalendar(place: String?, date: String) throws {
        let place = try place.map(TestCases.place)
        let report = report(for: place, at: try instant("\(date)T12:00:00Z"))
        let comingUp = report.comingUp()
        for eclipse in [comingUp.solarEclipse, comingUp.lunarEclipse] {
            #expect(report.day.start < eclipse.period.end && eclipse.period.start < report.day.end + 19 * 366 * 24 * 3600)
        }
    }

    @Test(arguments: [nil, "London", "Sydney", "Rome"])
    func hasTimesInFullMinutes(place: String?) throws {
        let comingUp = report(for: try place.map(TestCases.place), at: try instant("2026-08-01T00:00:00Z")).comingUp()
        for eclipse in [comingUp.solarEclipse, comingUp.lunarEclipse] {
            for time in [eclipse.period.start, eclipse.maximum, eclipse.period.end] {
                #expect(time.timeIntervalSince1970.truncatingRemainder(dividingBy: 60) == 0)
            }
        }
    }
}

private func isClose(_ period: DateInterval, _ reference: DateInterval?) -> Bool {
    isClose(period.start, reference?.start) && isClose(period.end, reference?.end)
}
