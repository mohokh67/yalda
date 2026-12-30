import Foundation

/// All Sun data for one Place, or for no Place, on one day, as seen from one present moment.
public struct SkyReport: Equatable, Sendable {
    /// The time zone of the Place, or of the phone when there is no Place. Show all times in it.
    public let timeZone: TimeZone
    /// From midnight to midnight in `timeZone`. It is not always 24 hours long.
    public let day: DateInterval
    /// `nil` when there is no Place.
    public let sun: Sun?

    public struct Sun: Equatable, Sendable {
        /// `nil` on a day with no Sunrise.
        public let sunrise: Date?
        /// `nil` on a day with no Sunset.
        public let sunset: Date?
        /// How long the Sun is up on this day, in seconds. 0 on a Polar Night, the full day on a day with Midnight Sun.
        public let daylight: TimeInterval
        /// Where the Sun is at the present moment. It gives the color of the sky.
        public let now: SunPosition
        /// Where the Sun is during the day, from midnight to midnight, in steps of about 10 minutes.
        public let path: [SunPosition]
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
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let day = calendar.dateInterval(of: .day, for: day)!
        self.day = day
        sun = place.map { Sun(calculator: SunCalculator(place: $0), day: day, now: now) }
    }
}

private extension SkyReport.Sun {
    init(calculator: SunCalculator, day: DateInterval, now: Date) {
        let sunrises = calculator.horizonCrossings(.rise, in: day).map(day.nearestMinute)
        let sunsets = calculator.horizonCrossings(.set, in: day).map(day.nearestMinute)
        // A day can have two Sunsets, for example at 00:01 and at 23:59 in Reykjavik in June.
        sunrise = sunrises.first
        sunset = sunsets.last

        let isUpAtStart = if let sunrise = sunrises.first {
            sunsets.first.map { $0 < sunrise } ?? false
        } else {
            !sunsets.isEmpty || calculator.isAboveHorizonAllDay(day)
        }
        // Midnight can divide the time that the Sun is up, so add the parts that are in this day.
        let starts = (isUpAtStart ? [day.start] : []) + sunrises
        let ends = sunsets + [day.end]
        daylight = zip(starts, ends).reduce(0) { $0 + $1.1.timeIntervalSince($1.0) }

        func position(at time: Date) -> SkyReport.SunPosition {
            SkyReport.SunPosition(time: time, altitude: calculator.altitude(at: time))
        }
        self.now = position(at: now)
        let steps = 144
        path = (0...steps).map { position(at: day.start + day.duration * Double($0) / Double(steps)) }
    }
}

private extension DateInterval {
    /// The last 30 seconds of the day stay in the day, because 00:00 looks like its start.
    func nearestMinute(to date: Date) -> Date {
        let minutes = (date.timeIntervalSince(start) / 60).rounded()
        return start + min(minutes * 60, duration - 60)
    }
}
