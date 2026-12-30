import Foundation
import SkyReports
import Testing

@Suite struct DayTests {
    @Test func todayChangesAtMidnightAtThePlace() throws {
        let tokyo = try USNODay.at("Tokyo", "2026-06-21")
        // It is then 16:00 on 20 June on the phone in London.
        let midnight = try instant("2026-06-20T15:00:00Z")

        let before = report(for: tokyo.place, at: midnight - 1)
        #expect(before.day.end == midnight)

        let after = report(for: tokyo.place, at: midnight)
        #expect(after.day.start == midnight)
        #expect(isClose(after.sun?.sunrise, tokyo.sunrise))
    }

    @Test(arguments: [("2026-03-29", 23.0), ("2026-06-21", 24), ("2026-10-25", 25)])
    func dayIsShorterOrLongerWhenTheClocksChange(date: String, hours: Double) throws {
        let london = try USNODay.at("London", date)
        #expect(report(for: london.place, at: london.noon).day.duration == hours * 3600)
    }

    @Test func timesAreInTheTimeZoneOfThePlace() throws {
        let tokyo = try USNODay.at("Tokyo", "2026-06-21")
        #expect(report(for: tokyo.place, at: tokyo.noon).timeZone.identifier == "Asia/Tokyo")
    }

    @Test func theDayCanBeDifferentFromToday() throws {
        let london = try USNODay.at("London", "2026-06-21")
        let sun = try #require(SkyReport(
            place: london.place, day: london.noon, now: instant("2026-12-30T12:00:00Z"), phoneTimeZone: phoneTimeZone
        ).sun)
        #expect(isClose(sun.sunrise, london.sunrise))
    }

    @Test func withNoPlaceThereIsNoSunAndTheDayIsTheDayOnThePhone() throws {
        let noPlace = report(for: nil, at: try instant("2026-06-21T23:30:00Z"))
        #expect(noPlace.sun == nil)
        #expect(noPlace.timeZone == phoneTimeZone)
        // It is 00:30 on 22 June in London.
        #expect(noPlace.day.start == (try instant("2026-06-21T23:00:00Z")))
    }
}

/// `USNODay.all` has London, Tokyo, Sydney and Tromsø, on both Solstices, on an equinox and on
/// the days when the clocks change. It also has Inuvik, on days with a very short Daylight or night.
@Suite struct SunriseAndSunsetTests {
    @Test(arguments: USNODay.all)
    func agreeWithUSNO(usno: USNODay) throws {
        let sun = try #require(report(for: usno.place, at: usno.noon).sun)
        #expect(isClose(sun.sunrise, usno.sunrise))
        #expect(isClose(sun.sunset, usno.sunset))
    }

    /// The search of Astronomy Engine finds this Sunrise only for some of these time zones.
    @Test(arguments: -12...14)
    func doNotDependOnTheTimeZone(hoursFromGMT: Int) throws {
        let usno = try USNODay.at("Inuvik", "2027-01-07")
        let clocks = try #require(TimeZone(secondsFromGMT: hoursFromGMT * 3600))
        let sunrise = try #require(usno.sunrise)
        #expect(isClose(report(for: usno.place.with(timeZone: clocks), at: sunrise).sun?.sunrise, sunrise))
    }

    /// With these clocks, Sunset in London is close to midnight. One step in longitude is 12 seconds.
    @Test(arguments: Array(stride(from: -0.6, through: 0.6, by: 0.05)))
    func areFullMinutesOfTheSameDay(longitude: Double) throws {
        let usno = try USNODay.at("London", "2026-06-21")
        let clocks = try #require(TimeZone(secondsFromGMT: (3 * 60 + 38) * 60))
        let report = report(for: usno.place.with(longitude: longitude, timeZone: clocks), at: usno.noon)
        let sun = try #require(report.sun)
        // Where Sunset is after midnight, this day has none.
        for time in [sun.sunrise, sun.sunset].compactMap(\.self) {
            #expect(time.timeIntervalSince(report.day.start).truncatingRemainder(dividingBy: 60) == 0)
            #expect(report.day.start <= time && time < report.day.end)
        }
    }

    /// This occurs in Reykjavik in June. In London in October, Sunset comes 2 minutes earlier each
    /// day, so with these clocks one day has a Sunset at 00:01 and at 23:59.
    @Test func onADayWithTwoSunsetsTheSunsetIsTheOneInTheEvening() throws {
        let usno = try USNODay.at("London", "2026-10-04")
        let clocks = try #require(TimeZone(secondsFromGMT: (6 * 60 + 29) * 60))
        let firstSunset = try #require(usno.sunset)
        let sun = try #require(report(for: usno.place.with(timeZone: clocks), at: firstSunset + 3600).sun)
        #expect(isClose(sun.sunset, firstSunset + 24 * 3600 - 2 * 60))
    }
}

@Suite struct DaylightTests {
    @Test(arguments: USNODay.all)
    func isTheTimeThatTheSunIsUp(usno: USNODay) throws {
        let sun = try #require(report(for: usno.place, at: usno.noon).sun)
        #expect(abs(sun.daylight - usno.daylight) <= timeLimit)
        // The three values on the screen must agree with each other.
        if let sunrise = sun.sunrise, let sunset = sun.sunset, sunrise < sunset {
            #expect(sun.daylight == sunset.timeIntervalSince(sunrise))
        }
    }

    @Test(arguments: [("2026-12-21", 0.0), ("2026-06-21", 24)])
    func isNothingOnAPolarNightAndTheFullDayOnAMidnightSunDay(date: String, hours: Double) throws {
        let tromsø = try USNODay.at("Tromsø", date)
        let sun = try #require(report(for: tromsø.place, at: tromsø.noon).sun)
        #expect(sun.sunrise == nil && sun.sunset == nil)
        #expect(sun.daylight == hours * 3600)
    }

    /// This occurs in Reykjavik in June. With the clocks of Dubai, Sunset in London is at 00:22.
    @Test func countsTheTimeBeforeASunsetThatIsAfterMidnight() throws {
        let usno = try USNODay.at("London", "2026-06-21")
        let (sunrise, sunset) = (try #require(usno.sunrise), try #require(usno.sunset))
        let clocks = try #require(TimeZone(identifier: "Asia/Dubai"))
        let sun = try #require(report(for: usno.place.with(timeZone: clocks), at: sunset + 3600).sun)
        #expect(isClose(sun.sunset, sunset))
        #expect(isClose(sun.sunrise, sunrise + 24 * 3600))
        #expect(abs(sun.daylight - sunset.timeIntervalSince(sunrise)) <= timeLimit)
    }
}

@Suite struct SunPositionTests {
    /// USNO rounds to the minute, and the Sun moves up to 0.25° in one minute.
    @Test(arguments: USNODay.all)
    func theSunIs6DegreesBelowTheHorizonWhenCivilTwilightBegins(usno: USNODay) throws {
        guard let now = usno.civilTwilightBegins else { return }
        let sun = try #require(report(for: usno.place, at: now).sun)
        #expect(sun.now.time == now)
        #expect(abs(sun.now.altitude - -6) <= 0.25)
    }

    @Test(arguments: USNODay.all)
    func thePathIsFromMidnightToMidnightAndHighestAtUpperTransit(usno: USNODay) throws {
        let report = report(for: usno.place, at: usno.noon)
        let path = try #require(report.sun).path
        #expect(path.first?.time == report.day.start)
        #expect(path.last?.time == report.day.end)
        #expect(zip(path, path.dropFirst()).allSatisfy { $0.time < $1.time })

        // USNO gives no Upper Transit when the Sun is not up.
        guard let upperTransit = usno.upperTransit else { return }
        let highest = try #require(path.max { $0.altitude < $1.altitude })
        #expect(abs(highest.time.timeIntervalSince(upperTransit)) <= 10 * 60)
    }

    /// On the June Solstice, the Sun is over latitude 23.44°, so at noon it is 90° minus the
    /// distance to that latitude above the horizon.
    @Test(arguments: [("London", 61.93), ("Tokyo", 77.76), ("Sydney", 32.69), ("Tromsø", 43.79)])
    func theHighestPointOnTheJuneSolstice(place: String, altitude: Double) throws {
        let usno = try USNODay.at(place, "2026-06-21")
        let sun = try #require(report(for: usno.place, at: usno.noon).sun)
        #expect(abs(try #require(sun.path.map(\.altitude).max()) - altitude) <= 0.1)
    }
}

private let phoneTimeZone = TimeZone(identifier: "Europe/London")!

/// The report for Today.
private func report(for place: Place?, at now: Date) -> SkyReport {
    SkyReport(place: place, day: now, now: now, phoneTimeZone: phoneTimeZone)
}

private func instant(_ text: String) throws -> Date {
    try Date(text, strategy: .iso8601)
}

/// The limit of issue #1 for times, in seconds.
private let timeLimit = 120.0

/// A missing event agrees only with a missing event.
private func isClose(_ time: Date?, _ reference: Date?) -> Bool {
    guard let time, let reference else { return time == reference }
    return abs(time.timeIntervalSince(reference)) <= timeLimit
}

private extension Place {
    /// A different time zone moves midnight to a different height of the Sun.
    func with(longitude: Double? = nil, timeZone: TimeZone) -> Place {
        Place(name: name, latitude: latitude, longitude: longitude ?? self.longitude, timeZone: timeZone)
    }
}
