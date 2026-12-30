import Foundation

/// All Sun data for one Place, or for no Place, on one day, as seen from one present moment.
public struct SkyReport: Equatable, Sendable {
    /// The time zone of the Place, or of the phone when there is no Place. Show all times in it.
    public let timeZone: TimeZone
    /// How far the clocks at the Place are ahead of the phone at the present moment, in seconds. It is
    /// negative when they are behind, and 0 when they show the same time.
    public let timeDifference: TimeInterval
    /// From midnight to midnight in `timeZone`. It is not always 24 hours long.
    public let day: DateInterval
    /// `nil` when there is no Place.
    public let sun: Sun?

    public struct Sun: Equatable, Sendable {
        /// `nil` on a day with no Sunrise.
        public let sunrise: Date?
        /// `nil` on a day with no Sunset.
        public let sunset: Date?
        /// A Polar Night or a day with Midnight Sun. `nil` on a day with a Sunrise or a Sunset, also if it has only one of them.
        public let allDay: AllDay?
        /// How long the Sun is up on this day, in seconds. 0 on a Polar Night, the full day on a day with Midnight Sun.
        public let daylight: TimeInterval
        /// `daylight` minus the Daylight of the day before, in full seconds. Close to a Solstice, it is
        /// only some seconds, so it comes from times that are not rounded to the minute.
        public let daylightChange: TimeInterval
        /// The first Sunrise or Sunset after the present moment. `nil` when the day is not Today.
        public let nextEvent: NextEvent?
        /// Whether to highlight `sunrise` or `sunset`. After Sunset, the Next Event is on a different day, so both are `false`.
        public var isSunriseNext: Bool { sunrise != nil && sunrise == nextEvent?.time }
        public var isSunsetNext: Bool { sunset != nil && sunset == nextEvent?.time }
        /// Where the Sun is at the present moment. It gives the color of the sky.
        public let now: SunPosition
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

    public struct SunPosition: Equatable, Sendable {
        public let time: Date
        /// The height of the center of the Sun in degrees. It is negative below the horizon.
        public let altitude: Double
    }

    /// - Parameters:
    ///   - day: Any moment of the day that the report is about. For Today, use the same value as `now`.
    ///   - now: The present moment.
    public init(place: Place?, day: Date, now: Date, phoneTimeZone: TimeZone) {
        timeZone = place?.timeZone ?? phoneTimeZone
        timeDifference = TimeInterval(timeZone.secondsFromGMT(for: now) - phoneTimeZone.secondsFromGMT(for: now))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let day = calendar.day(of: day)
        self.day = day
        sun = place.map { [calendar] in
            Sun(calculator: SunCalculator(place: $0), calendar: calendar, day: day, now: now)
        }
    }
}

private extension SkyReport.Sun {
    init(calculator: SunCalculator, calendar: Calendar, day: DateInterval, now: Date) {
        let dayBefore = calendar.day(of: day.start - 1)
        // All events of the two days, and the first one after them.
        var exactEvents: [HorizonCrossing] = []
        for crossing in calculator.horizonCrossings(from: dayBefore.start) {
            exactEvents.append(crossing)
            if crossing.time >= day.end { break }
        }
        // In full minutes, as the user sees them.
        let events = exactEvents.map {
            HorizonCrossing(kind: $0.kind, time: calendar.day(of: $0.time).nearestMinute(to: $0.time))
        }

        let today = events.filter { day.start <= $0.time && $0.time < day.end }
        // A day can have two Sunsets, for example at 00:01 and at 23:59 in Reykjavik in June.
        sunrise = today.first { $0.kind == .sunrise }?.time
        sunset = today.last { $0.kind == .sunset }?.time
        if today.isEmpty, let eventAfterDay = events.last {
            // Until a Sunrise the Sun is down, and until a Sunset it is up.
            switch eventAfterDay.kind {
            case .sunrise: allDay = .polarNight(nextSunrise: eventAfterDay.time)
            case .sunset: allDay = .midnightSun(nextSunset: eventAfterDay.time)
            }
        } else {
            allDay = nil
        }

        daylight = events.daylight(in: day)
        daylightChange = (exactEvents.daylight(in: day) - exactEvents.daylight(in: dayBefore)).rounded()

        let isToday = day.start <= now && now < day.end
        if isToday, let event = events.first(where: { $0.time > now }) {
            nextEvent = SkyReport.NextEvent(
                kind: event.kind,
                time: event.time,
                daysFromToday: calendar.days(from: now, to: event.time),
                timeLeft: (event.time.timeIntervalSince(now) / 60).rounded(.up) * 60
            )
        } else {
            nextEvent = nil
        }

        func position(at time: Date) -> SkyReport.SunPosition {
            SkyReport.SunPosition(time: time, altitude: calculator.altitude(at: time))
        }
        self.now = position(at: now)
        let steps = 144
        path = (0...steps).map { position(at: day.start + day.duration * Double($0) / Double(steps)) }
    }
}

private extension [HorizonCrossing] {
    /// The list must have all events of the day, and the first one after it.
    func daylight(in day: DateInterval) -> TimeInterval {
        // The Sun is up before each Sunset. Midnight can divide that time, and only the part in this day counts.
        var (daylight, start) = (0.0, day.start)
        for event in self where event.time >= day.start {
            let end = Swift.min(event.time, day.end)
            if event.kind == .sunset { daylight += end.timeIntervalSince(start) }
            start = end
        }
        return daylight
    }
}

private extension Calendar {
    /// From midnight to midnight.
    func day(of date: Date) -> DateInterval {
        dateInterval(of: .day, for: date)!
    }

    /// The number of midnights between the two dates. It counts from noon to noon, because in some
    /// time zones a day can start at 01:00, and the full day after it is then too short.
    func days(from start: Date, to end: Date) -> Int {
        func noon(of date: Date) -> Date { self.date(bySettingHour: 12, minute: 0, second: 0, of: date)! }
        return dateComponents([.day], from: noon(of: start), to: noon(of: end)).day!
    }
}

private extension DateInterval {
    /// The last 30 seconds of the day stay in the day, because 00:00 looks like its start.
    func nearestMinute(to date: Date) -> Date {
        let minutes = (date.timeIntervalSince(start) / 60).rounded()
        return start + min(minutes * 60, duration - 60)
    }
}
