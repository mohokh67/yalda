import Foundation
import SkyReports
import Testing

@Suite struct WeekTests {
    /// In London, the clocks go forward on 29 March. In Tromsø, 15 January has the first Sunrise after the Polar Night.
    @Test(arguments: [
        Week("London", ["2026-03-27", "2026-03-28", "2026-03-29", "2026-03-30", "2026-03-31", "2026-04-01", "2026-04-02"], shortDay: 2),
        Week("Tromsø", ["2027-01-12", "2027-01-13", "2027-01-14", "2027-01-15", "2027-01-16", "2027-01-17", "2027-01-18"]),
    ])
    func isTodayAndThe6DaysAfterIt(saved: Week) throws {
        let days = try saved.dates.map { try USNODay.at(saved.place, $0) }
        for clock in ["00:00", "12:00", "23:59"] {
            let week = try week(at: days[0].place, now: days[0].time(clock))
            #expect(week.map(\.isToday) == [true, false, false, false, false, false, false])
            #expect(week.map(\.day.duration) == days.indices.map { $0 == saved.shortDay ? 23 * 3600 : 24 * 3600 })
            for (report, usno) in zip(week, days) {
                let sun = try #require(report.sun)
                #expect(report.day.contains(usno.noon))
                #expect(isClose(sun.sunrise, usno.sunrise) && isClose(sun.sunset, usno.sunset))
                #expect(abs(sun.daylight - usno.daylight) <= timeLimit)
                #expect((sun.allDay != nil) == (usno.sunrise == nil))
                #expect(report.moon.phase == usno.phase)
            }
        }
    }

    struct Week: Sendable {
        let place: String
        let dates: [String]
        /// The position of the day with 23 hours.
        let shortDay: Int?

        init(_ place: String, _ dates: [String], shortDay: Int? = nil) {
            (self.place, self.dates, self.shortDay) = (place, dates, shortDay)
        }
    }

    /// In London, the clocks go back on 25 October, so that day has 25 hours.
    @Test func hasEachDateOnlyOnceWhenTheClocksGoBack() throws {
        let london = try USNODay.at("London", "2026-06-21").place
        for now in ["2026-10-21T23:00:00Z", "2026-10-22T22:59:00Z"] {
            let week = try week(at: london, now: instant(now))
            #expect(week.map(\.day.duration) == [24, 24, 24, 25, 24, 24, 24].map { $0 * 3600 })
            #expect(try week.map(\.date) == (22...28).map { CalendarDate(of: try instant("2026-10-\($0)T12:00:00Z"), in: phoneTimeZone) })
        }
    }

    /// It is then 16:00 on 20 June on the phone in London.
    @Test func startsAtMidnightAtThePlace() throws {
        let tokyo = try USNODay.at("Tokyo", "2026-06-21")
        #expect(try week(at: tokyo.place, now: tokyo.time("00:00")).first?.date == CalendarDate(of: tokyo.noon, in: tokyo.place.timeZone))
    }

    @Test func onlyTodayHasTheNextEvent() throws {
        let london = try USNODay.at("London", "2026-06-21")
        #expect(week(at: london.place, now: london.noon).map { $0.sun?.nextEvent != nil } == [true] + Array(repeating: false, count: 6))
    }

    /// Apia has no 30 December in 2011, because the island went across the date line.
    @Test func has7DaysAlsoWhenADateDoesNotExist() throws {
        let dates = try week(at: apia, now: instant("2011-12-28T22:00:00Z")).map(\.date)
        let expected = try [28, 29, 31, 32, 33, 34, 35].map {
            CalendarDate(of: try instant("2011-12-01T12:00:00Z") + ($0 - 1) * 24 * 3600, in: phoneTimeZone)
        }
        #expect(dates == expected)
    }

    @Test func withNoPlaceItHasTheMoonOnThePhone() throws {
        let week = week(at: nil, now: try instant("2026-06-21T23:30:00Z"))
        #expect(week.count == 7 && week.allSatisfy { $0.sun == nil && $0.timeZone == phoneTimeZone })
    }

    private func week(at place: Place?, now: Date) -> [SkyReport] {
        SkyReport.week(place: place, now: now, phoneTimeZone: phoneTimeZone)
    }
}
