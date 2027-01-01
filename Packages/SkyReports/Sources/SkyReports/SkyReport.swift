import Foundation

/// All Sun and Moon data for one Place, or for no Place, on one day, as seen from one present moment.
public struct SkyReport: Equatable, Sendable {
    /// The time zone of the Place, or of the phone when there is no Place. Show all times in it.
    public let timeZone: TimeZone
    /// How far the clocks at the Place are ahead of the phone, in seconds, but only full minutes. It is
    /// negative when they are behind, and 0 when they show the same time. It is the difference at the
    /// present moment, or at noon when the day is not Today: Tokyo is 9 hours ahead of London in December,
    /// and 8 hours in June.
    public let timeDifference: TimeInterval
    /// From midnight to midnight in `timeZone`. It is not always 24 hours long.
    public let day: DateInterval
    /// Whether the present moment is on this day.
    public let isToday: Bool
    /// `nil` when there is no Place.
    public let sun: Sun?
    public let moon: Moon
    /// The first moment when a report for that moment has a different day, Next Event, time difference, Illumination or
    /// next Full Moon. The Moon Phase changes only with the day. The time until the Next Event, the exact height of the
    /// Sun and the angle of the light on the Moon always change, so they do not count. `nil` when the day is not Today,
    /// because such a report has no present moment.
    public let outOfDateAt: Date?
    let place: Place?
    /// An event that comes up is after this moment. For Today it is the present moment, and for another
    /// day it is just before the start of the day, so that an event at 00:00 is also on the day.
    let start: Date

    public struct Sun: Equatable, Sendable {
        /// `nil` on a day with no Sunrise.
        public let sunrise: Date?
        /// `nil` on a day with no Sunset.
        public let sunset: Date?
        /// A Polar Night or a day with Midnight Sun. `nil` on a day with a Sunrise or a Sunset, also if it has only one of them.
        public let allDay: AllDay?
        /// The parts of this day when the Sun is up, in time order. Midnight can divide a Daylight, so in the
        /// far north there can be two of them. There is none on a Polar Night, and one on a day with Midnight Sun.
        public let timesAboveHorizon: [DateInterval]
        /// How long the Sun is up on this day, in seconds. 0 on a Polar Night, the full day on a day with Midnight Sun.
        public var daylight: TimeInterval { timesAboveHorizon.duration }
        /// `daylight` minus the Daylight of the day before, in full seconds. Close to a Solstice, it is
        /// only some seconds, so it comes from times that are not rounded to the minute.
        public let daylightChange: TimeInterval
        /// The first Sunrise or Sunset after the present moment. `nil` when the day is not Today.
        public let nextEvent: NextEvent?
        /// Whether to highlight `sunrise` or `sunset`. After Sunset, the Next Event is on a different day, so both are `false`.
        public var isSunriseNext: Bool { sunrise != nil && sunrise == nextEvent?.time }
        public var isSunsetNext: Bool { sunset != nil && sunset == nextEvent?.time }
        /// From 4° below to 6° above the horizon.
        public let goldenHour: LightPeriods
        /// From 6° to 4° below the horizon.
        public let blueHour: LightPeriods
        /// From 6° below the horizon to Sunrise, and from Sunset to 6° below the horizon.
        public let civilTwilight: LightPeriods
        /// From 12° to 6° below the horizon.
        public let nauticalTwilight: LightPeriods
        /// From 18° to 12° below the horizon.
        public let astronomicalTwilight: LightPeriods
        /// More than 18° below the horizon. In summer, there are nights when the sky does not get fully dark.
        public let fullDarkness: LightPeriods
        /// Where the Sun is at the present moment. `nil` when the day is not Today.
        public let now: SunPosition?
        /// The height of the Sun that gives the color of the sky, in degrees: the one at the present moment, or
        /// at noon when the day is not Today.
        public let skyAltitude: Double
        /// The same for a picture that stays until the Next Event: the lowest height of this day when the Sun is
        /// down, and the highest one when it is up. On a Polar Night, it is also the highest one, because the
        /// Twilight around noon is the only light.
        public var skyAltitudeUntilNextEvent: Double {
            let heights = path.map(\.altitude)
            return nextEvent?.kind == .sunrise && allDay == nil ? heights.min()! : heights.max()!
        }
        /// Where the Sun is during the day, from midnight to midnight, in steps of about 10 minutes.
        public let path: [SunPosition]
    }

    /// A day when the Sun does not cross the horizon.
    public enum AllDay: Equatable, Sendable {
        /// The Sun stays down all day.
        case polarNight(nextSunrise: Date)
        /// The Sun stays up all day.
        case midnightSun(nextSunset: Date)
    }

    public struct NextEvent: Equatable, Sendable {
        public enum Kind: Sendable {
            case sunrise, sunset
        }

        public let kind: Kind
        public let time: Date
        /// 0 for Today and 1 for tomorrow. It can be weeks away.
        public let daysFromToday: Int
        /// In full minutes: the time on the clock now plus this value is `time`.
        public let timeLeft: TimeInterval
    }

    /// The lowest height of the center of the Sun in each stage of Twilight, in degrees.
    public enum TwilightDepth {
        public static let civil = -6.0
        public static let nautical = -12.0
        public static let astronomical = -18.0
    }

    /// When the center of the Sun is at the heights of one kind of light, for example Golden Hour.
    ///
    /// For these periods, the day goes from the lowest point of the Sun in the night before to its
    /// lowest point in the night after. So it has one morning and one evening, and an evening that
    /// goes on after midnight stays with the day on which it started.
    public enum LightPeriods: Equatable, Sendable {
        /// One of them can be `nil`, because the Sun does not go low enough in that night. Only less
        /// than about 50 km from a pole, the reason can also be that it does not go high enough.
        case morningAndEvening(morning: Period?, evening: Period?)
        /// One period around noon, because the Sun does not go higher. It can have a Sunrise and a Sunset in it.
        case unbroken(Period)
        case doesNotOccur(Reason)

        public enum Reason: Sendable {
            /// The Sun does not go low enough on this day.
            case sunTooHigh
            /// The Sun does not go high enough on this day.
            case sunTooLow
        }
    }

    public struct Period: Equatable, Sendable {
        /// `nil` when it is the same period as in the evening before, because it goes on all night.
        public let start: Date?
        /// `nil` when it goes on all night, until the next morning.
        public let end: Date?
        /// In seconds. When the period goes on all night, it is the part before or after the lowest point of the Sun.
        public let duration: TimeInterval
        /// Set when no part of the period is on the calendar day of the report. Show it, because the
        /// times look like times of this day. In London, the evening of 21 May gets fully dark at 00:36.
        public let otherDay: OtherDay?
    }

    public enum OtherDay: Sendable {
        case dayBefore, nextDay
    }

    public struct SunPosition: Equatable, Sendable {
        public let time: Date
        /// The height of the center of the Sun in degrees. It is negative below the horizon.
        public let altitude: Double
    }

    /// - Parameters:
    ///   - day: Any moment of the day that the report is about. For Today, use the same value as `now`.
    ///   - now: The present moment.
    public init(place: Place?, day: Date, now: Date, phoneTimeZone: TimeZone) {
        self.place = place
        let timeZone = place?.timeZone ?? phoneTimeZone
        self.timeZone = timeZone
        func secondsAhead(at moment: Date) -> TimeInterval {
            let seconds = timeZone.secondsFromGMT(for: moment) - phoneTimeZone.secondsFromGMT(for: moment)
            return (Double(seconds) / 60).rounded() * 60
        }
        let calendar = Calendar(gregorianIn: timeZone)
        let day = calendar.day(of: day)
        self.day = day
        isToday = day.start <= now && now < day.end
        start = isToday ? now : day.start - 1
        let now = isToday ? now : nil
        let moment = now ?? calendar.noon(of: day.start)
        timeDifference = secondsAhead(at: moment)
        sun = place.map {
            Sun(calculator: SunCalculator(place: $0), calendar: calendar, day: day, now: now, moment: moment)
        }
        moon = Moon(place: place, calendar: calendar, day: day, moment: moment, start: start)

        guard let now else {
            outOfDateAt = nil
            return
        }
        // Often, the clocks at the Place and on the phone change at the same moment, and the difference stays.
        let clockChanges = [timeZone, phoneTimeZone]
            .compactMap { $0.nextDaylightSavingTimeTransition(after: now) }
            .filter { secondsAhead(at: $0) != secondsAhead(at: now) }
        let moonChanges = [moon.nextFullMoon, MoonPhases.changeOfIllumination(after: now)]
        outOfDateAt = ([day.end, sun?.nextEvent?.time].compactMap(\.self) + moonChanges + clockChanges).min()
    }
}

private extension SkyReport.Sun {
    /// - Parameters:
    ///   - now: `nil` when the day is not Today.
    ///   - moment: The moment that the pictures show.
    init(calculator: SunCalculator, calendar: Calendar, day: DateInterval, now: Date?, moment: Date) {
        let dayBefore = calendar.day(of: day.start - 1)
        // All events of the two days, and the first one after them.
        var exactEvents: [HorizonCrossing] = []
        for crossing in calculator.horizonCrossings(from: dayBefore.start) {
            exactEvents.append(crossing)
            if crossing.time >= day.end { break }
        }
        // In full minutes, as the user sees them.
        let events = exactEvents.map {
            HorizonCrossing(isRise: $0.isRise, time: calendar.nearestMinute(to: $0.time))
        }

        let today = events.filter { day.start <= $0.time && $0.time < day.end }
        // A day can have two Sunsets, for example at 00:01 and at 23:59 in Reykjavik in June.
        sunrise = today.first { $0.isRise }?.time
        sunset = today.last { !$0.isRise }?.time
        if today.isEmpty, let eventAfterDay = events.last {
            // Until a Sunrise the Sun is down, and until a Sunset it is up.
            allDay =
                eventAfterDay.isRise
                ? .polarNight(nextSunrise: eventAfterDay.time)
                : .midnightSun(nextSunset: eventAfterDay.time)
        } else {
            allDay = nil
        }

        timesAboveHorizon = events.timesAboveHorizon(in: day)
        let (daylight, daylightBefore) = (exactEvents.timesAboveHorizon(in: day), exactEvents.timesAboveHorizon(in: dayBefore))
        daylightChange = (daylight.duration - daylightBefore.duration).rounded()

        if let now, let event = events.first(where: { $0.time > now }) {
            nextEvent = SkyReport.NextEvent(
                kind: event.isRise ? .sunrise : .sunset,
                time: event.time,
                daysFromToday: calendar.days(from: now, to: event.time),
                timeLeft: (event.time.timeIntervalSince(now) / 60).rounded(.up) * 60
            )
        } else {
            nextEvent = nil
        }

        // The morning and the evening around the highest point of the Sun on this day. The search starts at
        // the same moment as for the events, so that Civil Twilight ends exactly at Sunrise.
        let halfDays = Array(
            calculator.halfDays(from: dayBefore.start).drop { !$0.isRising || $0.end.time < day.start }.prefix(2)
        )
        func periods(_ heights: Range<Double>) -> SkyReport.LightPeriods {
            SkyReport.LightPeriods(
                heights: heights, morning: halfDays[0], evening: halfDays[1], day: day, calculator: calculator, calendar: calendar
            )
        }
        typealias Depth = SkyReport.TwilightDepth
        goldenHour = periods(-4..<6)
        blueHour = periods(Depth.civil ..< -4)
        civilTwilight = periods(Depth.civil..<SunCalculator.altitudeAtHorizon)
        nauticalTwilight = periods(Depth.nautical..<Depth.civil)
        astronomicalTwilight = periods(Depth.astronomical..<Depth.nautical)
        fullDarkness = periods(-90..<Depth.astronomical)

        let position = calculator.position(at: moment)
        self.now = now == nil ? nil : position
        skyAltitude = position.altitude
        let steps = 144
        path = (0...steps).map { calculator.position(at: day.start + day.duration * Double($0) / Double(steps)) }
    }
}

private extension SkyReport.LightPeriods {
    /// - Parameter heights: The heights of the center of the Sun in degrees, as in `GLOSSARY.md`.
    init(
        heights: Range<Double>, morning: HalfDay, evening: HalfDay, day: DateInterval,
        calculator: SunCalculator, calendar: Calendar
    ) {
        func period(from start: Date, to end: Date) -> SkyReport.Period {
            let (firstMinute, lastMinute) = (calendar.nearestMinute(to: start), calendar.nearestMinute(to: end))
            let otherDay: SkyReport.OtherDay? =
                if lastMinute < day.start {
                    .dayBefore
                } else if firstMinute >= day.end {
                    .nextDay
                } else {
                    nil
                }
            return SkyReport.Period(
                start: start == morning.start.time ? nil : firstMinute,
                end: end == evening.end.time ? nil : lastMinute,
                duration: lastMinute.timeIntervalSince(firstMinute),
                otherDay: otherDay
            )
        }

        switch (calculator.interval(in: heights, of: morning), calculator.interval(in: heights, of: evening)) {
        case let (morningTime?, eveningTime?) where heights.contains(morning.end.altitude):
            self = .unbroken(period(from: morningTime.start, to: eveningTime.end))
        case (nil, nil):
            self = .doesNotOccur(morning.end.altitude < heights.lowerBound ? .sunTooLow : .sunTooHigh)
        case let (morningTime, eveningTime):
            self = .morningAndEvening(
                morning: morningTime.map { period(from: $0.start, to: $0.end) },
                evening: eveningTime.map { period(from: $0.start, to: $0.end) }
            )
        }
    }
}

private extension [HorizonCrossing] {
    /// The list must have all events of the day, and the first one after it.
    func timesAboveHorizon(in day: DateInterval) -> [DateInterval] {
        // The Sun is up before each Sunset. Midnight can divide that time, and only the part in this day counts.
        var (times, start) = ([DateInterval](), day.start)
        for event in self where event.time >= day.start {
            let end = Swift.min(event.time, day.end)
            if !event.isRise, start < end { times.append(DateInterval(start: start, end: end)) }
            start = end
        }
        return times
    }
}

private extension [DateInterval] {
    /// Of all parts together, in seconds.
    var duration: TimeInterval { map(\.duration).reduce(0, +) }
}

extension Calendar {
    init(gregorianIn timeZone: TimeZone) {
        self.init(identifier: .gregorian)
        self.timeZone = timeZone
    }

    /// From midnight to midnight.
    func day(of date: Date) -> DateInterval {
        dateInterval(of: .day, for: date)!
    }

    /// The nearest full minute on the clock. Old clocks can have a difference from UTC with a part of a
    /// minute, such as 9 minutes and 21 seconds in Paris in 1900.
    func nearestMinute(to date: Date) -> Date {
        let secondsAhead = Double(timeZone.secondsFromGMT(for: date))
        let minutes = ((date.timeIntervalSinceReferenceDate + secondsAhead) / 60).rounded()
        let minute = Date(timeIntervalSinceReferenceDate: minutes * 60 - secondsAhead)
        // The last 30 seconds of the day stay in the day, because 00:00 looks like its start.
        return minute == day(of: date).end ? minute - 60 : minute
    }

    func noon(of date: Date) -> Date {
        self.date(bySettingHour: 12, minute: 0, second: 0, of: date)!
    }

    /// The number of midnights between the two dates. It counts from noon to noon, because in some
    /// time zones a day can start at 01:00, and the full day after it is then too short.
    func days(from start: Date, to end: Date) -> Int {
        dateComponents([.day], from: noon(of: start), to: noon(of: end)).day!
    }
}
