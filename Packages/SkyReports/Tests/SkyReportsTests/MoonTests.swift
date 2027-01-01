import Foundation
import SkyReports
import Testing

/// In percent. USNO and the Sky Report give full percents, so a small difference can change the number by
/// one. The project owner set no limit for the Illumination.
let illuminationLimit = 1

/// In seconds. USNO and the Sky Report give full minutes, so a difference of some seconds can change the
/// minute by one. The project owner set 2 minutes for all times, but the correction for the Full Moon is
/// only 40 s, so that limit does not find an error in it.
let fullMoonLimit = 60.0

@Suite struct IlluminationTests {
    /// USNO gives the Illumination at noon.
    @Test(arguments: USNODay.all)
    func agreesWithUSNO(usno: USNODay) throws {
        let moon = report(for: usno.place, at: usno.noon).moon
        #expect(abs(moon.illumination - usno.illumination) <= illuminationLimit)
    }

    /// The Illumination in Sydney is 52% at noon on 22 June and 62% at noon on 23 June.
    @Test func ofTodayIsTheOneAtThePresentMoment() throws {
        let (day, nextDay) = (try USNODay.at("Sydney", "2026-06-22"), try USNODay.at("Sydney", "2026-06-23"))
        let moon = report(for: day.place, at: try day.time("23:59")).moon
        #expect(abs(moon.illumination - (day.illumination + nextDay.illumination) / 2) <= illuminationLimit)
    }

    @Test(arguments: ["00:00", "23:59"])
    func ofAnotherDayIsTheOneAtNoon(clock: String) throws {
        let day = try USNODay.at("Sydney", "2026-06-22")
        let moon = SkyReport(
            place: day.place, day: try day.time(clock), now: day.noon - 24 * 3600, phoneTimeZone: phoneTimeZone
        ).moon
        #expect(abs(moon.illumination - day.illumination) <= illuminationLimit)
    }
}

@Suite struct MoonPhaseTests {
    @Test(arguments: USNODay.all)
    func agreesWithUSNO(usno: USNODay) throws {
        #expect(report(for: usno.place, at: usno.noon).moon.phase == usno.phase)
    }

    /// `clocks` shows midnight a short time before or after the moment that USNO gives.
    @Test(arguments: MoonPhaseMoment.all)
    func theDayWithTheMomentHasItsName(usno: MoonPhaseMoment) throws {
        let phase = try #require(phasesByUSNOName[usno.phase])
        func phaseOfTheDay(thatStartsAt midnight: Date) throws -> SkyReport.Moon.Phase {
            let secondsOfTheDay = Int(midnight.timeIntervalSince1970) % (24 * 3600)
            let clocks = try #require(TimeZone(secondsFromGMT: (secondsOfTheDay < 12 * 3600 ? 0 : 24 * 3600) - secondsOfTheDay))
            let report = SkyReport(place: nil, day: midnight, now: midnight, phoneTimeZone: clocks)
            try #require(report.day.start == midnight)
            return report.moon.phase
        }
        #expect(try phaseOfTheDay(thatStartsAt: usno.time(offset: 0) - momentLimit) == phase)
        #expect(try phaseOfTheDay(thatStartsAt: usno.time(offset: 0) + momentLimit) != phase)
    }

    /// In seconds. USNO rounds to the minute, so 30 s of it are the rounding. The app shows the time of a
    /// Full Moon to the minute, so the limit of 2 minutes for times is too large here. The project owner
    /// set no smaller limit.
    private let momentLimit = 45.0
}

@Suite struct MoonPictureTests {
    /// The part of the circle that is lit is (1 - cos angle) / 2.
    @Test(arguments: USNODay.all)
    func theAngleAgreesWithTheIlluminationOfUSNO(usno: USNODay) throws {
        let angle = report(for: usno.place, at: usno.noon).moon.phaseAngle
        #expect(abs((1 - cos(angle * .pi / 180)) / 2 * 100 - Double(usno.illumination)) <= Double(illuminationLimit))
    }

    /// The Moon is lit on one side before the Full Moon and on the other side after it.
    @Test(arguments: MoonPhaseMoment.all)
    func theAngleIsFrom0To180BeforeAFullMoonAndFrom180To360AfterIt(usno: MoonPhaseMoment) throws {
        let time = try usno.time(offset: 0)
        let (dayBefore, dayAfter) = (angle(at: time - 24 * 3600), angle(at: time + 24 * 3600))
        switch try #require(phasesByUSNOName[usno.phase]) {
        case .newMoon: #expect(330 < dayBefore && dayBefore < 360 && 0 < dayAfter && dayAfter < 30)
        case .firstQuarter: #expect(60 < dayBefore && dayBefore < 90 && 90 < dayAfter && dayAfter < 120)
        case .fullMoon: #expect(150 < dayBefore && dayBefore < 180 && 180 < dayAfter && dayAfter < 210)
        case .lastQuarter: #expect(240 < dayBefore && dayBefore < 270 && 270 < dayAfter && dayAfter < 300)
        default: Issue.record("USNO gives only the four moments")
        }
    }

    private func angle(at time: Date) -> Double { report(for: nil, at: time).moon.phaseAngle }

    @Test(arguments: [("London", false), ("Tokyo", false), ("Tromsø", false), ("Sydney", true)])
    func isUpsideDownSouthOfTheEquator(place: String, isUpsideDown: Bool) throws {
        let place = try TestCases.place(named: place)
        #expect(report(for: place, at: try instant("2026-06-21T12:00:00Z")).moon.isUpsideDown == isUpsideDown)
    }
}

@Suite struct MoonWithNoPlaceTests {
    /// Only Moonrise and Moonset need a Place.
    @Test(arguments: USNODay.all.filter { $0.place.name == "London" })
    func isTheMoonOfThePlaceWithoutMoonriseAndMoonset(usno: USNODay) throws {
        let (noPlace, london) = (report(for: nil, at: usno.noon).moon, report(for: usno.place, at: usno.noon).moon)
        #expect(noPlace.phase == usno.phase)
        #expect(noPlace.phaseAngle == london.phaseAngle)
        #expect(abs(noPlace.illumination - usno.illumination) <= illuminationLimit)
        #expect(noPlace.nextFullMoon == london.nextFullMoon)
        #expect(!noPlace.isUpsideDown)
        #expect(london.riseAndSet != nil && noPlace.riseAndSet == nil)
    }

    /// The Full Moon is at 22:09 on 1 February on a phone in London, and at 07:09 on 2 February on a phone in Tokyo.
    @Test(arguments: [("Europe/London", "2026-02-01"), ("Asia/Tokyo", "2026-02-02")])
    func theDayOfAFullMoonIsTheDayOnThePhone(phone: String, date: String) throws {
        let clocks = try #require(TimeZone(identifier: phone))
        let format = Date.ISO8601FormatStyle(timeZone: clocks).year().month().day()
        for day in ["2026-02-01", "2026-02-02"] {
            let midnight = try format.parse(day)
            let report = SkyReport(place: nil, day: midnight, now: midnight, phoneTimeZone: clocks)
            #expect((report.moon.phase == .fullMoon) == (day == date))
        }
    }
}

@Suite struct NextFullMoonTests {
    private static let fullMoons = MoonPhaseMoment.all.filter { $0.phase == "Full Moon" }

    /// Also with no Place. Both values are full minutes.
    @Test(arguments: fullMoons)
    func agreesWithUSNO(usno: MoonPhaseMoment) throws {
        let fullMoon = try usno.time(offset: 0)
        for now in [fullMoon - 25 * 24 * 3600, fullMoon - 3600] {
            let next = report(for: nil, at: now).moon.nextFullMoon
            #expect(abs(next.timeIntervalSince(fullMoon)) <= fullMoonLimit)
        }
    }

    /// In 2100, the difference is 1 or 2 minutes. The time that the Earth needs to turn changes slowly, and
    /// nobody can know how much. For 2100, Astronomy Engine and USNO expect values that are about 90 s apart.
    @Test(arguments: USNODay.all.filter { usno in usno.nearestFullMoon.map { $0 > usno.noon } ?? false })
    func isInsideTheLimitForTimesInAllYears(usno: USNODay) throws {
        #expect(isClose(report(for: usno.place, at: usno.noon).moon.nextFullMoon, usno.nearestFullMoon))
    }

    /// There are two Full Moons in May 2026. They are the same moments for all Places.
    @Test(arguments: ["London", "Sydney"])
    func isTheFirstOneAfterThePresentMoment(place: String) throws {
        let place = try TestCases.place(named: place)
        let (first, second) = (try Self.fullMoon("2026-05-01"), try Self.fullMoon("2026-05-31"))
        for (now, fullMoon) in [(first - 120, first), (first + 120, second)] {
            #expect(abs(report(for: place, at: now).moon.nextFullMoon.timeIntervalSince(fullMoon)) <= fullMoonLimit)
        }
    }

    /// As for the Next Event.
    @Test(arguments: fullMoons)
    func isOverAtTheStartOfItsOwnMinute(usno: MoonPhaseMoment) throws {
        let fullMoon = report(for: nil, at: try usno.time(offset: 0) - 3600).moon.nextFullMoon
        #expect(report(for: nil, at: fullMoon - 1).moon.nextFullMoon == fullMoon)
        #expect(report(for: nil, at: fullMoon).moon.nextFullMoon > fullMoon + 29 * 24 * 3600)
    }

    /// The present moment has no meaning for that day.
    @Test(arguments: ["2025-12-30T12:00:00Z", "2026-05-02T12:00:00Z"])
    func ofAnotherDayIsTheFirstOneAfterTheStartOfThatDay(now: String) throws {
        let first = try Self.fullMoon("2026-05-01")
        let report = SkyReport(place: nil, day: first + 5 * 3600, now: try instant(now), phoneTimeZone: phoneTimeZone)
        #expect(report.moon.phase == .fullMoon)
        #expect(abs(report.moon.nextFullMoon.timeIntervalSince(first)) <= fullMoonLimit)
    }

    private static func fullMoon(_ date: String) throws -> Date {
        try #require(fullMoons.first { $0.date == date }).time(offset: 0)
    }
}

/// `USNODay.all` also has days with no Moonrise, with no Moonset, with two of them, and days in the far
/// north when the Moon is up or down for less than one hour.
@Suite struct MoonriseAndMoonsetTests {
    /// On a day with two Moonrises or two Moonsets, they are the first Moonrise and the last Moonset.
    /// The Moon is up between these two.
    @Test(arguments: USNODay.all)
    func agreeWithUSNO(usno: USNODay) throws {
        let (moonrise, moonset) = times(of: try moonriseAndMoonset(on: usno))
        #expect(isClose(moonrise, usno.moonrises.first))
        #expect(isClose(moonset, usno.moonsets.last))
    }

    @Test(arguments: USNODay.all)
    func areFullMinutes(usno: USNODay) throws {
        let times: [Date] =
            switch try moonriseAndMoonset(on: usno) {
            case .risesOrSets(let moonrise, let moonset):
                [moonrise, moonset].map { event in
                    switch event {
                    case .onThisDay(let time), .notOnThisDay(next: let time): time
                    }
                }
            case .staysUp(let next), .staysDown(let next): [next]
            }
        for time in times { #expect(isFullMinute(time, in: usno.place.timeZone)) }
    }

    /// The Moon is up for only 29 minutes. With these clocks, the day starts a few minutes before that.
    @Test(arguments: 1...5)
    func canBeAtTheStartOfTheDay(minutesAfterMidnight: Int) throws {
        let usno = try USNODay.at("Longyearbyen", "2027-02-07")
        let moonrise = try #require(usno.moonrises.first)
        let minuteOfTheDay = Int(moonrise.timeIntervalSince1970 / 60) % (24 * 60)
        let clocks = try #require(TimeZone(secondsFromGMT: (minutesAfterMidnight - minuteOfTheDay) * 60))
        let report = report(for: usno.place.with(timeZone: clocks), at: moonrise)
        let times = times(of: try #require(report.moon.riseAndSet))
        #expect(isClose(times.moonrise, moonrise))
        #expect(isClose(times.moonset, usno.moonsets.first))
    }

    @Test(arguments: [("London", "2026-04-05", "2026-04-06"), ("Sydney", "2026-06-08", "2026-06-09")])
    func aDayWithNoMoonriseHasTheTimeOfTheNextOne(place: String, date: String, nextDate: String) throws {
        let (usno, nextDay) = (try USNODay.at(place, date), try USNODay.at(place, nextDate))
        guard case .risesOrSets(.notOnThisDay(next: let next), .onThisDay) = try moonriseAndMoonset(on: usno) else {
            Issue.record("This day has only a Moonset")
            return
        }
        #expect(isClose(next, nextDay.moonrises.first))
    }

    @Test(arguments: [
        ("London", "2026-04-20", "2026-04-21"), ("Sydney", "2026-06-22", "2026-06-23"), ("Tromsø", "2027-01-14", "2027-01-15"),
    ])
    func aDayWithNoMoonsetHasTheTimeOfTheNextOne(place: String, date: String, nextDate: String) throws {
        let (usno, nextDay) = (try USNODay.at(place, date), try USNODay.at(place, nextDate))
        guard case .risesOrSets(.onThisDay, .notOnThisDay(next: let next)) = try moonriseAndMoonset(on: usno) else {
            Issue.record("This day has only a Moonrise")
            return
        }
        #expect(isClose(next, nextDay.moonsets.first))
    }

    @Test func theMoonCanStayUpForDays() throws {
        let (usno, lastDay) = (try USNODay.at("Tromsø", "2026-12-21"), try USNODay.at("Tromsø", "2026-12-26"))
        guard case .staysUp(let nextMoonset) = try moonriseAndMoonset(on: usno) else {
            Issue.record("The Moon stays up")
            return
        }
        #expect(isClose(nextMoonset, lastDay.moonsets.first))
    }

    @Test func theMoonCanStayDownForDays() throws {
        let (usno, lastDay) = (try USNODay.at("Tromsø", "2026-04-05"), try USNODay.at("Tromsø", "2026-04-12"))
        guard case .staysDown(let nextMoonrise) = try moonriseAndMoonset(on: usno) else {
            Issue.record("The Moon stays down")
            return
        }
        #expect(isClose(nextMoonrise, lastDay.moonrises.first))
    }

    @Test(arguments: USNODay.all)
    func theMoonStaysUpOrDownOnlyWhenUSNOSaysSo(usno: USNODay) throws {
        let (staysUp, staysDown) =
            switch try moonriseAndMoonset(on: usno) {
            case .risesOrSets: (false, false)
            case .staysUp: (true, false)
            case .staysDown: (false, true)
            }
        #expect(staysUp == usno.isMoonAlwaysUp)
        #expect(staysDown == usno.isMoonAlwaysDown)
    }

    private func moonriseAndMoonset(on usno: USNODay) throws -> SkyReport.Moon.RiseAndSet {
        try #require(report(for: usno.place, at: usno.noon).moon.riseAndSet)
    }

    private func times(of riseAndSet: SkyReport.Moon.RiseAndSet) -> (moonrise: Date?, moonset: Date?) {
        func time(_ event: SkyReport.Moon.Event) -> Date? {
            if case .onThisDay(let time) = event { time } else { nil }
        }
        guard case .risesOrSets(let moonrise, let moonset) = riseAndSet else { return (nil, nil) }
        return (time(moonrise), time(moonset))
    }
}
