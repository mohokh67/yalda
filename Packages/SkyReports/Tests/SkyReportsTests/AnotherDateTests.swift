import Foundation
import SkyReports
import Testing

@Suite struct AnotherDateTests {
    @Test func onlyTheDayWithThePresentMomentIsToday() throws {
        let tokyo = try USNODay.at("Tokyo", "2026-06-21")
        let midnight = try tokyo.time("00:00")
        for (now, isToday) in [
            (midnight - 1, false), (midnight, true), (midnight + 24 * 3600 - 1, true), (midnight + 24 * 3600, false),
        ] {
            let report = SkyReport(place: tokyo.place, day: tokyo.noon, now: now, phoneTimeZone: phoneTimeZone)
            #expect(report.isToday == isToday)
        }
    }

    /// The disc of the Sun on the arc shows the present moment, and that is not on this day.
    @Test func hasNoPositionOfTheSunNow() throws {
        let london = try USNODay.at("London", "2026-06-21")
        #expect(report(for: london.place, at: london.noon).sun?.now != nil)
        let sun = try #require(reportOfAnotherDay(london).sun)
        #expect(sun.now == nil)
    }

    /// The highest point of the Sun is 90° minus the distance to latitude 23.44° N or S. On these days, it is
    /// 3 minutes from 12:00 in Sydney, and 18 minutes in Tromsø.
    @Test(arguments: [("Sydney", "2026-06-21", 32.69), ("Tromsø", "2026-12-21", -3.09)])
    func hasTheColorOfTheSkyAtNoon(place: String, date: String, altitude: Double) throws {
        let sun = try #require(reportOfAnotherDay(try USNODay.at(place, date)).sun)
        #expect(abs(sun.skyAltitude - altitude) <= altitudeLimit)
    }

    /// The clocks in Tokyo are 8 hours ahead of London in June, and 9 hours in December.
    @Test(arguments: [("2026-06-21", 8.0), ("2026-12-21", 9)])
    func hasTheTimeDifferenceOfThatDate(date: String, hours: Double) throws {
        #expect(reportOfAnotherDay(try USNODay.at("Tokyo", date)).timeDifference == hours * 3600)
    }

    @Test func todayHasTheColorOfTheSkyAtThePresentMoment() throws {
        let london = try USNODay.at("London", "2026-06-21")
        let morning = try #require(london.civilTwilightBegins.first)
        let sun = try #require(report(for: london.place, at: morning).sun)
        #expect(sun.skyAltitude == sun.now?.altitude)
    }
}

@Suite struct SelectedDateTests {
    /// The user selects 21 June in London, and then changes the Place.
    @Test(arguments: ["London", "Tokyo", "Sydney", "Tromsø"], ["Europe/London", "America/Los_Angeles"])
    func isTheSameDateAtEachPlace(place: String, phone: String) throws {
        let phoneTimeZone = try #require(TimeZone(identifier: phone))
        let (london, usno) = (try USNODay.at("London", "2026-06-21"), try USNODay.at(place, "2026-06-21"))
        for clock in ["00:00", "23:59"] {
            let date = CalendarDate(of: try london.time(clock), in: london.place.timeZone)
            let report = SkyReport(place: usno.place, date: date, now: halfAYear(before: usno), phoneTimeZone: phoneTimeZone)
            #expect(try report.day.start == usno.time("00:00"))
            #expect(report.date == date)
        }
    }

    @Test func withNoPlaceItIsADateOnThePhone() throws {
        let date = CalendarDate(of: try instant("2026-06-21T12:00:00Z"), in: phoneTimeZone)
        let report = SkyReport(place: nil, date: date, now: try instant("2026-12-30T12:00:00Z"), phoneTimeZone: phoneTimeZone)
        #expect(report.day.start == (try instant("2026-06-20T23:00:00Z")))
    }

    @Test func withNoDateItIsTheReportOfToday() throws {
        let tokyo = try USNODay.at("Tokyo", "2026-06-21")
        let now = try tokyo.time("00:30")
        #expect(
            SkyReport(place: tokyo.place, date: nil, now: now, phoneTimeZone: phoneTimeZone) == report(for: tokyo.place, at: now))
    }

    /// In Apia, 30 December 2011 did not exist, because the island went across the date line.
    @Test func aDateThatDoesNotExistIsTheNextDay() throws {
        let date = CalendarDate(of: try instant("2011-12-30T12:00:00Z"), in: phoneTimeZone)
        let report = SkyReport(place: apia, date: date, now: try instant("2026-12-30T12:00:00Z"), phoneTimeZone: phoneTimeZone)
        // The clocks went from 24:00 on 29 December to 00:00 on 31 December.
        #expect(report.day.start == (try instant("2011-12-30T10:00:00Z")))
    }

    @Test(arguments: ["London", "Tokyo", "Sydney", "Tromsø"])
    func canBeFrom1900To2100(place: String) throws {
        for (date, saved) in [
            (CalendarDate.selectable.lowerBound, "1900-01-01"), (CalendarDate.selectable.upperBound, "2100-12-31"),
        ] {
            let usno = try USNODay.at(place, saved)
            let report = SkyReport(
                place: usno.place, date: date, now: try instant("2026-12-30T12:00:00Z"), phoneTimeZone: phoneTimeZone)
            #expect(try report.day.start == usno.time("00:00"))
        }
    }
}

/// The date picker of iOS stops the app near a date that does not exist, such as 30 December 2011 in Apia. In
/// Santiago, 6 September 2026 starts at 01:00.
@Suite struct DatePickerTests {
    @Test(arguments: [("America/Santiago", "2026-09-06"), ("Pacific/Apia", "2011-12-30")])
    func eachDateHas24HoursInItsTimeZone(zone: String, date: String) throws {
        let place = try #require(TimeZone(identifier: zone))
        let picker = place.withoutClockChanges(at: try instant("2026-12-30T12:00:00Z"))
        let date = CalendarDate(of: try instant("\(date)T12:00:00Z"), in: phoneTimeZone)
        let noon = date.noon(in: picker)
        #expect(CalendarDate(of: noon - 12 * 3600, in: picker) == date)
        #expect(CalendarDate(of: noon + 12 * 3600 - 1, in: picker) == date)
        #expect(CalendarDate(of: noon - 12 * 3600 - 1, in: picker) < date)
        #expect(CalendarDate(of: noon + 12 * 3600, in: picker) > date)
    }

    /// The picker marks the date of Today. In Tokyo it is already 31 December.
    @Test func todayIsTheDateAtThePlace() throws {
        let tokyo = try USNODay.at("Tokyo", "2026-12-21").place.timeZone
        let now = try instant("2026-12-30T17:30:00Z")
        #expect(CalendarDate(of: now, in: tokyo.withoutClockChanges(at: now)) == CalendarDate(of: now, in: tokyo))
    }
}

@Suite struct OldClocksTests {
    /// In Paris, the clocks were 9 minutes and 21 seconds ahead of UTC until 11 March 1911. In Kolkata, they were
    /// 5 h 21 min 10 s ahead of UTC until 1 January 1906, and then 5 h 30 min. So that day started at 00:08:50.
    @Test(arguments: [
        ("Paris", "Europe/Paris", 48.8566, 2.3522, "1900-01-01"), ("Kolkata", "Asia/Kolkata", 22.5726, 88.3639, "1906-01-01"),
    ])
    func timesAreFullMinutesOnTheClock(name: String, zone: String, latitude: Double, longitude: Double, date: String) throws {
        let place = try Place(
            name: name, latitude: latitude, longitude: longitude, timeZone: #require(TimeZone(identifier: zone)))
        let report = report(for: place, at: try instant("\(date)T12:00:00Z"))
        let sun = try #require(report.sun)
        guard case .morningAndEvening(let morning?, let evening?) = sun.goldenHour,
            case .risesOrSets(.onThisDay(let moonrise), .onThisDay(let moonset)) = report.moon.riseAndSet
        else {
            Issue.record("\(report)")
            return
        }
        let times = [
            sun.sunrise, sun.sunset, sun.nextEvent?.time, morning.start, morning.end, evening.start, evening.end,
            moonrise, moonset, report.moon.nextFullMoon, report.comingUp().solstice.time,
        ]
        for time in times { #expect(isFullMinute(try #require(time), in: place.timeZone)) }
    }

    /// The label on the screen has no seconds.
    @Test func theDifferenceFromThePhoneIsInFullMinutes() throws {
        let paris = try USNODay.at("Paris", "1900-01-01")
        #expect(report(for: paris.place, at: paris.noon).timeDifference == 9 * 60)
    }
}

/// In Apia, 30 December 2011 does not exist.
let apia = Place(name: "Apia", latitude: -13.83, longitude: -171.77, timeZone: TimeZone(identifier: "Pacific/Apia")!)
/// In Santiago, 6 September 2026 starts at 01:00.
let santiago = Place(name: "Santiago", latitude: -33.45, longitude: -70.67, timeZone: TimeZone(identifier: "America/Santiago")!)

private func reportOfAnotherDay(_ usno: USNODay) -> SkyReport {
    SkyReport(place: usno.place, day: usno.noon, now: halfAYear(before: usno), phoneTimeZone: phoneTimeZone)
}

private func halfAYear(before usno: USNODay) -> Date { usno.noon - 182 * 24 * 3600 }
