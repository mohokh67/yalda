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
        #expect(before.sun?.nextEvent?.daysFromToday == 1)

        let after = report(for: tokyo.place, at: midnight)
        #expect(after.day.start == midnight)
        #expect(after.sun?.nextEvent?.daysFromToday == 0)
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
        let sun = try #require(
            SkyReport(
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

@Suite struct TimeDifferenceTests {
    @Test(arguments: [
        ("Asia/Tokyo", "Europe/London", "2026-06-21T12:00:00Z", 8.0),
        ("Asia/Tokyo", "Europe/London", "2026-12-21T12:00:00Z", 9),
        ("Europe/London", "Asia/Kolkata", "2026-12-21T12:00:00Z", -5.5),
        // The clocks in New York go forward 3 weeks before the clocks in London.
        ("America/New_York", "Europe/London", "2026-03-07T12:00:00Z", -5),
        ("America/New_York", "Europe/London", "2026-03-09T12:00:00Z", -4),
        // Two time zones can have the same time for a part of the year, or always.
        ("Africa/Lagos", "Europe/London", "2026-06-21T12:00:00Z", 0),
        ("Africa/Lagos", "Europe/London", "2026-12-21T12:00:00Z", 1),
        ("Europe/Oslo", "Europe/Berlin", "2026-06-21T12:00:00Z", 0),
    ])
    func comparesTheClocksAtThePresentMoment(place: String, phone: String, now: String, hours: Double) throws {
        let report = try SkyReport(
            place: Place(name: place, latitude: 0, longitude: 0, timeZone: #require(TimeZone(identifier: place))),
            day: instant(now), now: instant(now), phoneTimeZone: #require(TimeZone(identifier: phone))
        )
        #expect(report.timeDifference == hours * 3600)
    }

    @Test func withNoPlaceThereIsNoDifference() throws {
        #expect(report(for: nil, at: try instant("2026-06-21T12:00:00Z")).timeDifference == 0)
    }
}

/// `USNODay.all` has London, Tokyo, Sydney and Tromsø, on both Solstices, on an equinox and on
/// the days when the clocks change. It also has Inuvik, on days with a very short Daylight or night,
/// and Tromsø, on the first and last days of the Polar Night and the Midnight Sun.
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

@Suite struct NextEventTests {
    /// The next day that has the event can be weeks away.
    @Test(arguments: [
        Moment("London", "2026-06-21", "00:30", .sunrise, on: "2026-06-21", daysFromToday: 0),
        Moment("London", "2026-06-21", "12:00", .sunset, on: "2026-06-21", daysFromToday: 0),
        Moment("London", "2026-06-21", "23:30", .sunrise, on: "2026-06-22", daysFromToday: 1),
        // This day has no Sunset. The next one is 2 minutes after midnight.
        Moment("Tromsø", "2026-05-16", "12:00", .sunset, on: "2026-05-17", daysFromToday: 1),
        // After the last Sunrise before the Midnight Sun, and the last Sunset before the Polar Night.
        Moment("Tromsø", "2026-05-18", "12:00", .sunset, on: "2026-07-26", daysFromToday: 69),
        Moment("Tromsø", "2026-11-27", "12:00", .sunrise, on: "2027-01-15", daysFromToday: 49),
        Moment("Tromsø", "2026-12-21", "12:00", .sunrise, on: "2027-01-15", daysFromToday: 25),
        Moment("Tromsø", "2026-06-21", "12:00", .sunset, on: "2026-07-26", daysFromToday: 35),
        // The first Sunset of this day is at 00:13, before the Sunrise. The second one is at 23:59.
        Moment("Tromsø", "2026-07-27", "00:05", .sunset, on: "2026-07-27", daysFromToday: 0),
        Moment("Tromsø", "2026-07-27", "00:30", .sunrise, on: "2026-07-27", daysFromToday: 0),
        Moment("Tromsø", "2026-07-27", "12:00", .sunset, on: "2026-07-27", daysFromToday: 0),
    ])
    func isTheFirstSunriseOrSunsetAfterThePresentMoment(moment: Moment) throws {
        let day = try USNODay.at(moment.place, moment.date)
        let now = try day.time(moment.clock)
        let report = report(for: day.place, at: now)
        let next = try #require(report.sun?.nextEvent)
        #expect(next.kind == moment.next)

        let usno = try USNODay.at(moment.place, moment.nextDate)
        #expect(isClose(next.time, next.kind == .sunrise ? usno.sunrise : usno.sunsets.first { $0 > now }))
        #expect(next.daysFromToday == moment.daysFromToday)
        // The data of Today stays, also when the Next Event is on a different day.
        #expect(try report.day.start == day.time("00:00"))
    }

    struct Moment: Sendable, CustomTestStringConvertible {
        let place, date, clock: String
        let next: SkyReport.NextEvent.Kind
        let nextDate: String
        let daysFromToday: Int

        init(
            _ place: String, _ date: String, _ clock: String,
            _ next: SkyReport.NextEvent.Kind, on nextDate: String, daysFromToday: Int
        ) {
            (self.place, self.date, self.clock) = (place, date, clock)
            (self.next, self.nextDate, self.daysFromToday) = (next, nextDate, daysFromToday)
        }

        var testDescription: String { "\(place) \(date) \(clock)" }
    }

    /// The screen highlights the Sunrise or the Sunset of this day only when it is the Next Event.
    @Test(arguments: [
        ("London", "2026-06-21", "00:30", true, false),
        ("London", "2026-06-21", "12:00", false, true),
        // The Next Event is the Sunrise of the next day.
        ("London", "2026-06-21", "23:30", false, false),
        // The Next Event is the first Sunset of the day, but `sunset` is the second one.
        ("Tromsø", "2026-07-27", "00:05", false, false),
        // The day has no Sunset.
        ("Tromsø", "2026-05-16", "12:00", false, false),
        ("Tromsø", "2026-12-21", "12:00", false, false),
    ])
    func canBeTheSunriseOrTheSunsetOfThisDay(
        place: String, date: String, clock: String, isSunrise: Bool, isSunset: Bool
    ) throws {
        let usno = try USNODay.at(place, date)
        let sun = try #require(report(for: usno.place, at: usno.time(clock)).sun)
        #expect(sun.isSunriseNext == isSunrise)
        #expect(sun.isSunsetNext == isSunset)
    }

    /// The clock shows 12:00 during the full minute.
    @Test(arguments: [0, 1, 59.9])
    func theTimeLeftFitsTheTimeOnTheClock(seconds: Double) throws {
        let london = try USNODay.at("London", "2026-06-21")
        let next = try #require(report(for: london.place, at: london.noon + seconds).sun?.nextEvent)
        #expect(next.timeLeft == next.time.timeIntervalSince(london.noon))
    }

    @Test func anEventIsNotTheNextEventInItsOwnMinute() throws {
        let london = try USNODay.at("London", "2026-06-21")
        let sunset = try #require(report(for: london.place, at: london.noon).sun?.sunset)
        #expect(report(for: london.place, at: sunset - 1).sun?.nextEvent?.time == sunset)
        #expect(report(for: london.place, at: sunset).sun?.nextEvent?.kind == .sunrise)
    }

    /// In Santiago, the clocks go forward at midnight, so this day starts at 01:00 and has 23 hours.
    @Test func afterSunsetItIsTomorrowAlsoOnADayWithNoMidnight() throws {
        let evening = report(for: santiago, at: try instant("2026-09-07T01:00:00Z"))
        #expect(evening.day.duration == 23 * 3600)
        #expect(evening.sun?.nextEvent?.daysFromToday == 1)
    }

    @Test(arguments: [("London", "2026-06-21"), ("Tromsø", "2026-12-21")])
    func aDayThatIsNotTodayHasNoNextEvent(place: String, date: String) throws {
        let usno = try USNODay.at(place, date)
        let midnight = try usno.time("00:00")
        for now in [usno.noon - 24 * 3600, midnight - 1, midnight + 24 * 3600] {
            let report = SkyReport(place: usno.place, day: usno.noon, now: now, phoneTimeZone: phoneTimeZone)
            let sun = try #require(report.sun)
            #expect(sun.nextEvent == nil && !sun.isSunriseNext && !sun.isSunsetNext)
        }
    }
}

@Suite struct PolarNightAndMidnightSunTests {
    @Test(arguments: ["2026-12-21", "2027-01-14"])
    func onAPolarNightThereIsADateForTheNextSunrise(date: String) throws {
        let tromsø = try USNODay.at("Tromsø", date)
        let firstDay = try USNODay.at("Tromsø", "2027-01-15")
        guard case .polarNight(let nextSunrise) = report(for: tromsø.place, at: tromsø.noon).sun?.allDay else {
            Issue.record("This day is a Polar Night")
            return
        }
        #expect(isClose(nextSunrise, firstDay.sunrise))
    }

    @Test(arguments: ["2026-06-21", "2026-07-25"])
    func onAMidnightSunDayThereIsADateForTheNextSunset(date: String) throws {
        let tromsø = try USNODay.at("Tromsø", date)
        let firstDay = try USNODay.at("Tromsø", "2026-07-26")
        guard case .midnightSun(let nextSunset) = report(for: tromsø.place, at: tromsø.noon).sun?.allDay else {
            Issue.record("This day has Midnight Sun")
            return
        }
        #expect(isClose(nextSunset, firstDay.sunset))
    }

    /// The date comes from the day of the report, so it is also there when the day is not Today.
    @Test func theDateDoesNotDependOnThePresentMoment() throws {
        let tromsø = try USNODay.at("Tromsø", "2026-12-21")
        let today = report(for: tromsø.place, at: tromsø.noon)
        let fromLondonInJune = SkyReport(
            place: tromsø.place, day: tromsø.noon, now: try USNODay.at("London", "2026-06-21").noon,
            phoneTimeZone: phoneTimeZone
        )
        #expect(today.sun?.allDay != nil)
        #expect(fromLondonInJune.sun?.allDay == today.sun?.allDay)
    }

    /// The saved days include days with only a Sunrise, with a Sunset before the Sunrise, with two
    /// Sunsets, and with a Daylight or a night of less than one hour.
    @Test(arguments: USNODay.all)
    func aDayWithASunriseOrASunsetIsNotOneOfThem(usno: USNODay) throws {
        let sun = try #require(report(for: usno.place, at: usno.noon).sun)
        #expect((sun.allDay == nil) == (usno.sunrise != nil || usno.sunset != nil))
    }
}

@Suite struct DaylightTests {
    @Test(arguments: USNODay.all)
    func isTheTimeThatTheSunIsUp(usno: USNODay) throws {
        let sun = try #require(report(for: usno.place, at: usno.noon).sun)
        #expect(abs(sun.daylight - usno.daylight) <= timeLimit)
        // The three values on the screen must agree with each other.
        if let sunrise = sun.sunrise, let sunset = sun.sunset, sunrise < sunset, usno.sunsets.count == 1 {
            #expect(sun.daylight == sunset.timeIntervalSince(sunrise))
        }
    }

    /// Midnight can divide a Daylight, so a day can have two parts. USNO has the same number of parts.
    @Test(arguments: USNODay.all)
    func hasThePartsOfTheDayWhenTheSunIsUp(usno: USNODay) throws {
        let sun = try #require(report(for: usno.place, at: usno.noon).sun)
        #expect(sun.timesAboveHorizon.count == usno.timesAboveHorizon.count)
        for (time, saved) in zip(sun.timesAboveHorizon, usno.timesAboveHorizon) {
            #expect(isClose(time.start, saved.start) && isClose(time.end, saved.end))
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

/// `SavedDaylight.all` has London, Tokyo, Sydney and Tromsø on the days of `usno-days.json`, to the second.
@Suite struct DaylightChangeTests {
    @Test(arguments: SavedDaylight.all)
    func isTheDifferenceFromTheDayBefore(saved: SavedDaylight) throws {
        let usno = try USNODay.at(saved.place, saved.date)
        let sun = try #require(report(for: usno.place, at: usno.noon).sun)
        #expect(abs(sun.daylightChange - saved.change) <= changeLimit)
        #expect(sun.daylightChange == sun.daylightChange.rounded())
    }

    /// In seconds. It is only the rounding: the source gives full seconds for each of the two days, and
    /// the Sky Report rounds the change. The project owner set no limit for Daylight Change.
    private let changeLimit = 2.0
}

/// `SavedLight.all` has the days of `usno-days.json`, and days when a period goes on across noon or midnight.
@Suite struct LightPeriodsTests {
    typealias Light = KeyPath<SkyReport.Sun, SkyReport.LightPeriods> & Sendable

    @Test(arguments: SavedLight.all)
    func agreeWithSunriseSunset(saved: SavedLight) throws {
        let sun = try #require(report(for: saved.place, at: saved.solarNoon).sun)
        #expect(isClose(sun.goldenHour, saved.goldenHour))
        #expect(isClose(sun.blueHour, saved.blueHour))
        #expect(isClose(sun.civilTwilight, saved.civilTwilight))
        #expect(isClose(sun.nauticalTwilight, saved.nauticalTwilight))
        #expect(isClose(sun.astronomicalTwilight, saved.astronomicalTwilight))
        #expect(isClose(sun.fullDarkness, saved.fullDarkness))
    }

    /// In Trondheim, the Sun rises and sets on this day, but it stays below 6°.
    @Test(
        arguments: [
            ("Tromsø", \.goldenHour), ("Trondheim", \.goldenHour),
            ("Honningsvåg", \.blueHour), ("Longyearbyen", \.nauticalTwilight),
        ] as [(String, Light)])
    func areOneUnbrokenPeriodWhenTheSunDoesNotGoHigher(place: String, light: Light) throws {
        let periods = try periods(of: light, in: place, on: "2026-12-21")
        guard case .unbroken = periods else {
            Issue.record("\(periods)")
            return
        }
    }

    @Test(
        arguments: [
            ("London", "2026-06-21", \.astronomicalTwilight),
            ("Anchorage", "2026-06-21", \.blueHour),
            ("Tromsø", "2026-06-21", \.goldenHour),
            ("London", "2026-12-21", \.fullDarkness),
        ] as [(String, String, Light)])
    func canGoOnAllNight(place: String, date: String, light: Light) throws {
        let periods = try periods(of: light, in: place, on: date)
        guard case .morningAndEvening(let morning?, let evening?) = periods else {
            Issue.record("\(periods)")
            return
        }
        #expect(morning.start == nil && morning.end != nil)
        #expect(evening.start != nil && evening.end == nil)
    }

    /// The Sun goes to 15.1° below the horizon in London, and it stays 3.1° above it in Tromsø.
    @Test(
        arguments: [
            ("London", \.fullDarkness),
            ("Tromsø", \.blueHour), ("Tromsø", \.civilTwilight), ("Tromsø", \.nauticalTwilight),
            ("Tromsø", \.astronomicalTwilight), ("Tromsø", \.fullDarkness),
        ] as [(String, Light)])
    func doNotOccurWhenTheSunStaysTooHigh(place: String, light: Light) throws {
        #expect(try periods(of: light, in: place, on: "2026-06-21") == .doesNotOccur(.sunTooHigh))
    }

    /// At noon, the Sun is 4.4° below the horizon in Honningsvåg, and 11.7° in Longyearbyen.
    @Test(
        arguments: [
            ("Honningsvåg", \.goldenHour),
            ("Longyearbyen", \.goldenHour), ("Longyearbyen", \.blueHour), ("Longyearbyen", \.civilTwilight),
        ] as [(String, Light)])
    func doNotOccurWhenTheSunStaysTooLow(place: String, light: Light) throws {
        #expect(try periods(of: light, in: place, on: "2026-12-21") == .doesNotOccur(.sunTooLow))
    }

    /// These are the last and the first night in London that get fully dark.
    @Test(arguments: [("2026-05-22", true), ("2026-07-21", false)])
    func canOccurOnlyInTheMorningOrOnlyInTheEvening(date: String, isInTheMorning: Bool) throws {
        let periods = try periods(of: \.fullDarkness, in: "London", on: date)
        guard case .morningAndEvening(let morning, let evening) = periods else {
            Issue.record("\(periods)")
            return
        }
        #expect((morning != nil) == isInTheMorning)
        #expect((evening != nil) == !isInTheMorning)
    }

    @Test(arguments: USNODay.all)
    func civilTwilightAgreesWithUSNO(usno: USNODay) throws {
        let times = try civilTwilightTimes(around: usno)
        let day = report(for: usno.place, at: usno.noon).day
        func isEqual(_ times: [Date?], _ reference: [Date]) -> Bool {
            let times = times.compactMap { $0 }.filter { day.start <= $0 && $0 < day.end }
            return times.count == reference.count && zip(times, reference).allSatisfy(isClose)
        }
        #expect(isEqual(times.map(\.morningStart), usno.civilTwilightBegins))
        #expect(isEqual(times.map(\.eveningEnd), usno.civilTwilightEnds))
    }

    /// Twilight is the time before Sunrise and after Sunset, so the times on the screen must be equal.
    @Test(arguments: USNODay.all)
    func civilTwilightEndsAtSunriseAndStartsAtSunset(usno: USNODay) throws {
        let sun = try #require(report(for: usno.place, at: usno.noon).sun)
        let times = try civilTwilightTimes(around: usno)
        if usno.sunrise != nil { #expect(times.map(\.morningEnd).contains(try #require(sun.sunrise))) }
        if usno.sunset != nil { #expect(times.map(\.eveningStart).contains(try #require(sun.sunset))) }
    }

    /// Civil Twilight of the day before, this day and the day after. USNO gives the times of a calendar
    /// day, and an evening can start or end after midnight.
    private func civilTwilightTimes(around usno: USNODay) throws -> [SavedLight.Times] {
        try [-1.0, 0, 1].map {
            times(of: try #require(report(for: usno.place, at: usno.noon + $0 * 24 * 3600).sun).civilTwilight)
        }
    }

    /// In London, the sky gets fully dark at 00:36 on 22 May. In Tromsø, the Sun sets at 00:13 on 27 July.
    @Test(
        arguments: [("London", "2026-05-21", \.fullDarkness), ("Tromsø", "2026-07-26", \.civilTwilight)]
            as [(String, String, Light)])
    func anEveningThatStartsAfterMidnightIsOnTheNextDay(place: String, date: String, light: Light) throws {
        let usno = try USNODay.at(place, "2026-06-21")
        let sun = try #require(report(for: usno.place, at: try instant("\(date)T12:00:00Z")).sun)
        guard case .morningAndEvening(let morning?, let evening?) = sun[keyPath: light] else {
            Issue.record("\(sun[keyPath: light])")
            return
        }
        #expect(morning.otherDay == nil)
        #expect(evening.otherDay == .nextDay)
    }

    /// In London, full darkness ends at 00:29 UTC on 21 May. That is 23:29 on 20 May where the clocks are one hour behind UTC.
    @Test func aMorningThatEndsBeforeMidnightIsOnTheDayBefore() throws {
        let place = try USNODay.at("London", "2026-06-21").place.with(timeZone: #require(TimeZone(secondsFromGMT: -3600)))
        let sun = try #require(report(for: place, at: try instant("2026-05-21T12:00:00Z")).sun)
        guard case .morningAndEvening(let morning?, _) = sun.fullDarkness else {
            Issue.record("\(sun.fullDarkness)")
            return
        }
        #expect(morning.otherDay == .dayBefore)
    }

    /// In Anchorage, Golden Hour is from 22:16 to 00:47.
    @Test(arguments: [("London", "2026-12-21"), ("Anchorage", "2026-06-21")])
    func aPeriodWithAPartOnThisDayIsNotOnAnOtherDay(place: String, date: String) throws {
        guard case .morningAndEvening(let morning?, let evening?) = try periods(of: \.goldenHour, in: place, on: date) else {
            Issue.record("Golden Hour occurs")
            return
        }
        #expect(morning.otherDay == nil)
        #expect(evening.otherDay == nil)
    }

    /// In Anchorage, the Blue Hour goes on all night. The lowest point of the Sun is 12 hours before
    /// its highest point, at 02:01, and the Blue Hour ends at 03:16.
    @Test func theDurationIsOnlyThePartOfThisDay() throws {
        guard case .morningAndEvening(let blue?, _) = try periods(of: \.blueHour, in: "Anchorage", on: "2026-06-21"),
            case .unbroken(let golden) = try periods(of: \.goldenHour, in: "Tromsø", on: "2026-12-21")
        else {
            Issue.record("Both occur")
            return
        }
        #expect(abs(blue.duration - 75 * 60) <= timeLimit)
        let (start, end) = (try #require(golden.start), try #require(golden.end))
        #expect(golden.duration == end.timeIntervalSince(start))
    }

    private func periods(of light: Light, in place: String, on date: String) throws -> SkyReport.LightPeriods {
        let saved = try SavedLight.at(place, date)
        return try #require(report(for: saved.place, at: saved.solarNoon).sun)[keyPath: light]
    }
}

@Suite struct SunPositionTests {
    /// USNO rounds to the minute, and the Sun moves up to 0.25° in one minute.
    @Test(arguments: USNODay.all)
    func theSunIs6DegreesBelowTheHorizonWhenCivilTwilightBegins(usno: USNODay) throws {
        guard let now = usno.civilTwilightBegins.first else { return }
        let position = try #require(report(for: usno.place, at: now).sun?.now)
        #expect(position.time == now)
        #expect(abs(position.altitude - -6) <= 0.25)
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
        #expect(abs(try #require(sun.path.map(\.altitude).max()) - altitude) <= altitudeLimit)
    }

    /// On a Solstice, the lowest point is 90° minus the distance to latitude 23.44° on the other side of the Earth,
    /// below the horizon.
    @Test(arguments: [
        ("London", "2026-06-21", "00:30", -15.05), ("London", "2026-06-21", "12:00", 61.93),
        ("London", "2026-06-21", "23:30", -15.05),
        // On a Polar Night and a day with Midnight Sun, it is the highest point, also at midnight.
        ("Tromsø", "2026-12-21", "00:00", -3.09), ("Tromsø", "2026-06-21", "00:00", 43.79),
    ])
    func theSkyUntilTheNextEventIsTheMiddleOfTheDayOrOfTheNight(
        place: String, date: String, clock: String, altitude: Double
    ) throws {
        let usno = try USNODay.at(place, date)
        let sun = try #require(report(for: usno.place, at: usno.time(clock)).sun)
        #expect(abs(sun.skyAltitudeUntilNextEvent - altitude) <= altitudeLimit)
    }
}

let phoneTimeZone = TimeZone(identifier: "Europe/London")!

/// The report for Today.
func report(for place: Place?, at now: Date) -> SkyReport {
    SkyReport(place: place, day: now, now: now, phoneTimeZone: phoneTimeZone)
}

func instant(_ text: String) throws -> Date {
    try Date(text, strategy: .iso8601)
}

/// The limit of issue #1 for times, in seconds.
let timeLimit = 120.0

/// The limit for the highest and the lowest height of the Sun, in degrees. The path has steps of 10 minutes, and 12:00
/// is up to 18 minutes from the highest point. In these examples, the height changes by less than 0.1° in that time.
let altitudeLimit = 0.1

/// Whether the clocks in this time zone show a full minute. Old clocks can have a difference from UTC
/// with a part of a minute.
func isFullMinute(_ time: Date, in timeZone: TimeZone) -> Bool {
    (time.timeIntervalSince1970 + Double(timeZone.secondsFromGMT(for: time))).truncatingRemainder(dividingBy: 60) == 0
}

/// A missing event agrees only with a missing event.
func isClose(_ time: Date?, _ reference: Date?) -> Bool {
    guard let time, let reference else { return time == reference }
    return abs(time.timeIntervalSince(reference)) <= timeLimit
}

private func isClose(_ light: SkyReport.LightPeriods, _ saved: SavedLight.Times) -> Bool {
    let times = times(of: light)
    return isClose(times.morningStart, saved.morningStart) && isClose(times.morningEnd, saved.morningEnd)
        && isClose(times.eveningStart, saved.eveningStart) && isClose(times.eveningEnd, saved.eveningEnd)
}

private func times(of light: SkyReport.LightPeriods) -> SavedLight.Times {
    switch light {
    case .morningAndEvening(let morning, let evening):
        .init(morningStart: morning?.start, morningEnd: morning?.end, eveningStart: evening?.start, eveningEnd: evening?.end)
    case .unbroken(let period): .init(morningStart: period.start, eveningEnd: period.end)
    case .doesNotOccur: .init()
    }
}

extension Place {
    /// A different time zone moves midnight to a different height of the Sun.
    func with(longitude: Double? = nil, timeZone: TimeZone) -> Place {
        Place(name: name, latitude: latitude, longitude: longitude ?? self.longitude, timeZone: timeZone)
    }
}
