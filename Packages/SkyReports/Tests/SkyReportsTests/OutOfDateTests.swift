import Foundation
import SkyReports
import Testing

/// A widget shows a report until this moment, and then the report of this moment. The Illumination can change every
/// two hours, so the tests for the other changes start a short time before them.
@Suite struct OutOfDateTests {
    @Test(arguments: [\.sunrise, \.sunset] as [KeyPath<USNODay, Date?> & Sendable])
    func aReportIsOutOfDateWhenTheNextEventChanges(event: KeyPath<USNODay, Date?> & Sendable) throws {
        let london = try USNODay.at("London", "2026-06-21")
        let time = try #require(london[keyPath: event])
        #expect(isClose(report(for: london.place, at: time - 300).outOfDateAt, time))
    }

    /// After Sunset, the Next Event is on the next day. On a Polar Night or a day with Midnight Sun, it is weeks away.
    @Test(arguments: [
        ("Tokyo", "2026-06-21"), ("London", "2026-12-21"), ("Tromsø", "2026-12-21"), ("Tromsø", "2026-06-21"),
    ])
    func atMidnightAtThePlaceWhenTheNextEventIsOnADifferentDay(place: String, date: String) throws {
        let usno = try USNODay.at(place, date)
        #expect(try report(for: usno.place, at: usno.time("23:59")).outOfDateAt == usno.time("24:00"))
    }

    /// The Illumination is 100% for some hours around it, so with no Place nothing else changes in these 2 minutes.
    @Test(arguments: MoonPhaseMoment.all.filter { $0.phase == "Full Moon" })
    func atTheFullMoon(usno: MoonPhaseMoment) throws {
        let fullMoon = try usno.time(offset: 0)
        let outOfDateAt = try #require(report(for: nil, at: fullMoon - 120).outOfDateAt)
        #expect(abs(outOfDateAt.timeIntervalSince(fullMoon)) <= fullMoonLimit)
    }

    /// The report of a different day always stays the same.
    @Test func neverWhenTheDayIsNotToday() throws {
        let london = try USNODay.at("London", "2026-06-21")
        for now in try [london.time("00:00") - 1, london.time("24:00")] {
            let report = SkyReport(place: london.place, day: london.noon, now: now, phoneTimeZone: phoneTimeZone)
            #expect(report.outOfDateAt == nil)
        }
    }

    /// The first two are days of 23 and 25 hours in London, when the phone is there too. In Santiago,
    /// 6 September starts at 01:00, because midnight does not exist. In Apia, 30 December 2011 does not exist.
    @Test(arguments: [
        ("Europe/London", "2026-03-29T22:59:00Z", "2026-03-29T23:00:00Z"),
        ("Europe/London", "2026-10-25T23:59:00Z", "2026-10-26T00:00:00Z"),
        ("America/Santiago", "2026-09-06T03:59:00Z", "2026-09-06T04:00:00Z"),
        ("America/Santiago", "2026-09-07T02:59:00Z", "2026-09-07T03:00:00Z"),
        ("Pacific/Apia", "2011-12-30T09:59:00Z", "2011-12-30T10:00:00Z"),
    ])
    func atTheEndOfTheDayAlsoWhenTheClocksChange(zone: String, now: String, midnight: String) throws {
        let london = try USNODay.at("London", "2026-06-21").place
        let place = try #require([london, santiago, apia].first { $0.timeZone.identifier == zone })
        let report = report(for: place, at: try instant(now))
        #expect(try report.outOfDateAt == instant(midnight))
    }

    @Test func withNoPlaceAtMidnightOnThePhone() throws {
        #expect(try report(for: nil, at: instant("2026-06-21T22:59:00Z")).outOfDateAt == instant("2026-06-21T23:00:00Z"))
    }

    /// A widget shows these reports one after the other, so it must not miss an event and must not stop. The saved
    /// days include days with two Sunsets, with only a Sunrise, with no event, and with a very short night. The phone
    /// is at the Place, so the Next Event changes at no other moment, also on a day when the clocks change.
    @Test(arguments: USNODay.all)
    func theNextReportsShowEachEventOfTheDay(usno: USNODay) throws {
        let day = SkyReport(place: usno.place, day: usno.noon, now: usno.noon, phoneTimeZone: usno.place.timeZone).day
        let reports = reports(for: usno.place, from: day.start, through: day.end, phoneTimeZone: usno.place.timeZone)
        #expect(reports.last?.moment == day.end)
        let changes = zip(reports, reports.dropFirst()).filter {
            $0.report.sun?.nextEvent?.time != $1.report.sun?.nextEvent?.time
        }
        let events = (usno.sunsets + [usno.sunrise].compactMap(\.self)).sorted()
        #expect(changes.count == events.count)
        #expect(zip(changes.map(\.1.moment), events).allSatisfy(isClose))
    }

    /// From noon to noon, it goes from one USNO value to the next one and shows each percent between them: when it
    /// becomes more, when it becomes less, before a Full Moon and after a New Moon.
    @Test(arguments: [
        ("Sydney", "2026-06-22", "2026-06-23"), ("Sydney", "2026-06-08", "2026-06-09"),
        ("London", "2026-03-31", "2026-04-01"), ("Tromsø", "2026-05-17", "2026-05-18"),
    ])
    func theNextReportsShowEachPercentOfTheIllumination(place: String, date: String, nextDate: String) throws {
        let (usno, nextDay) = (try USNODay.at(place, date), try USNODay.at(place, nextDate))
        for place in [usno.place, nil] {
            let percents = reports(for: place, from: usno.noon, through: nextDay.noon).map(\.report.moon.illumination)
            #expect(try abs(#require(percents.first) - usno.illumination) <= illuminationLimit)
            #expect(try abs(#require(percents.last) - nextDay.illumination) <= illuminationLimit)
            #expect(zip(percents, percents.dropFirst()).allSatisfy { abs($0 - $1) <= 1 })
        }
    }

    /// Not too early and not too late. This is the week with the Full Moon on 1 May 2026 and a clock change in no
    /// time zone.
    @Test(arguments: ["London", "Tokyo", "Sydney", "Tromsø", nil])
    func aReportStaysTheSameUntilThen(place: String?) throws {
        let place = try place.map(TestCases.place)
        let start = try instant("2026-04-27T12:00:00Z")
        func shown(at moment: Date) -> some Equatable {
            let report = report(for: place, at: moment)
            return Shown(
                nextEvent: report.sun?.nextEvent?.time, day: report.day, phase: report.moon.phase,
                illumination: report.moon.illumination, nextFullMoon: report.moon.nextFullMoon
            )
        }
        let end = start + 7 * 24 * 3600
        let moments = reports(for: place, from: start, through: end).map(\.moment)
        // Each midnight is one of them, so the last one is on the last day.
        #expect(try #require(moments.last) > end - 24 * 3600)
        for (moment, next) in zip(moments, moments.dropFirst()) {
            #expect(shown(at: next - 1) == shown(at: moment))
            #expect(shown(at: next) != shown(at: moment))
        }
    }

    private struct Shown: Equatable {
        let nextEvent: Date?
        let day: DateInterval
        let phase: SkyReport.Moon.Phase
        let illumination: Int
        let nextFullMoon: Date
    }

    /// Each report starts at the moment when the one before it is out of date.
    private func reports(
        for place: Place?, from start: Date, through end: Date, phoneTimeZone: TimeZone = phoneTimeZone
    ) -> [(moment: Date, report: SkyReport)] {
        var reports: [(moment: Date, report: SkyReport)] = []
        var next: Date? = start
        // The limit stops a test when the moments do not go forward.
        while let moment = next, moment <= end, reports.count < 200 {
            let report = SkyReport(place: place, day: moment, now: moment, phoneTimeZone: phoneTimeZone)
            reports.append((moment, report))
            next = report.outOfDateAt
        }
        return reports
    }

    /// The time difference is a part of the report. On 8 March 2026, the clocks in New York change at 07:00 UTC, in
    /// the morning in London. On 29 March, the clocks in London and in Paris change at the same moment, 01:00 UTC.
    @Test(arguments: [
        ("Europe/London", "America/New_York", "2026-03-08T06:50:00Z", true, "2026-03-08T07:00:00Z"),
        ("America/New_York", "Europe/London", "2026-03-08T06:50:00Z", true, "2026-03-08T07:00:00Z"),
        ("Europe/Paris", "Europe/London", "2026-03-29T00:50:00Z", false, "2026-03-29T01:00:00Z"),
    ])
    func whenTheTimeDifferenceChanges(place: String, phone: String, now: String, isOutOfDate: Bool, clockChange: String) throws {
        let (now, clockChange) = (try instant(now), try instant(clockChange))
        let report = try SkyReport(
            place: Place(name: place, latitude: 51.5, longitude: 0, timeZone: #require(TimeZone(identifier: place))),
            day: now, now: now, phoneTimeZone: #require(TimeZone(identifier: phone))
        )
        #expect((report.outOfDateAt == clockChange) == isOutOfDate)
    }
}
