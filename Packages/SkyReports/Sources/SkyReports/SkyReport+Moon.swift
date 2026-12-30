import Foundation

extension SkyReport {
    /// The Moon at the present moment. On a day that is not Today, it is the Moon at noon.
    public struct Moon: Equatable, Sendable {
        /// The same name for the full day.
        public let phase: Phase
        /// The part of the visible face of the Moon that is lit, in full percent.
        public let illumination: Int
        /// For a picture of the Moon: 0° at New Moon, 90° at First Quarter, 180° at Full Moon and 270° at
        /// Last Quarter. It agrees with `illumination`, so it can be 5° different at New Moon and Full Moon.
        public let phaseAngle: Double
        /// Whether to turn the picture by 180°, because the Place is south of the equator.
        public let isUpsideDown: Bool
        /// The first Full Moon after the present moment. On a day that is not Today, it is the first one
        /// after the start of that day.
        public let nextFullMoon: Date
        /// `nil` when there is no Place.
        public let riseAndSet: RiseAndSet?

        /// New Moon, First Quarter, Full Moon and Last Quarter are moments. A day has the name of such a
        /// moment when the moment is on that day. All other days have one of the four names between them.
        public enum Phase: Sendable {
            case newMoon, waxingCrescent, firstQuarter, waxingGibbous, fullMoon, waningGibbous, lastQuarter, waningCrescent
        }

        /// What the Moon does at the horizon on this day.
        public enum RiseAndSet: Equatable, Sendable {
            /// At least one of them is on this day.
            case risesOrSets(moonrise: Event, moonset: Event)
            /// The Moon is above the horizon all day. In the far north and south, this can go on for days.
            case staysUp(nextMoonset: Date)
            /// The Moon is below the horizon all day.
            case staysDown(nextMoonrise: Date)
        }

        /// A Moonrise or a Moonset.
        public enum Event: Equatable, Sendable {
            case onThisDay(Date)
            /// The Moon rises and sets about 50 minutes later each day, so each month has a day with no
            /// Moonrise and a day with no Moonset.
            case notOnThisDay(next: Date)
        }
    }
}

extension SkyReport.Moon {
    init(place: Place?, calendar: Calendar, day: DateInterval, now: Date, isToday: Bool) {
        let next = MoonPhases.quarter(after: day.start)
        phase = next.time < day.end ? next.quarter.phase : next.quarter.phaseBefore

        let light = MoonPhases.light(at: isToday ? now : calendar.noon(of: day.start))
        illumination = Int((light.illumination * 100).rounded())
        phaseAngle = light.angle
        isUpsideDown = place.map { $0.latitude < 0 } ?? false

        // In full minutes, as the user sees it. A Full Moon at 00:00 is also after the start of the day.
        let start = isToday ? now : day.start - 1
        let fullMoons = sequence(first: MoonPhases.time(of: .fullMoon, after: start - 60)) {
            MoonPhases.time(of: .fullMoon, after: $0 + 24 * 3600)
        }
        nextFullMoon = fullMoons.lazy.map(calendar.nearestMinute).first { $0 > start }!

        riseAndSet = place.map { RiseAndSet(calculator: MoonCalculator(place: $0), calendar: calendar, day: day) }
    }
}

private extension SkyReport.Moon.RiseAndSet {
    init(calculator: MoonCalculator, calendar: Calendar, day: DateInterval) {
        // All events of the day, and the ones after it until there is a Moonrise and a Moonset.
        var events: [HorizonCrossing] = []
        // The search starts one day earlier, so that it goes through a highest or lowest point before the day starts.
        for crossing in calculator.horizonCrossings(from: day.start - 24 * 3600) {
            // In full minutes, as the user sees them.
            let event = HorizonCrossing(isRise: crossing.isRise, time: calendar.nearestMinute(to: crossing.time))
            if event.time >= day.start { events.append(event) }
            if event.time >= day.end, events.contains(where: { $0.isRise }), events.contains(where: { !$0.isRise }) { break }
        }

        // North of about 61° or south of it, a day can have two Moonrises or two Moonsets. The Moon is up
        // between the first Moonrise and the last Moonset.
        func event(isRise: Bool) -> SkyReport.Moon.Event {
            let times = events.filter { $0.isRise == isRise }.map(\.time)
            let timesOnThisDay = times.filter { $0 < day.end }
            guard let time = isRise ? timesOnThisDay.first : timesOnThisDay.last else { return .notOnThisDay(next: times[0]) }
            return .onThisDay(time)
        }
        switch (event(isRise: true), event(isRise: false)) {
        case (.notOnThisDay(let nextMoonrise), .notOnThisDay(let nextMoonset)):
            self = nextMoonset < nextMoonrise ? .staysUp(nextMoonset: nextMoonset) : .staysDown(nextMoonrise: nextMoonrise)
        case (let moonrise, let moonset):
            self = .risesOrSets(moonrise: moonrise, moonset: moonset)
        }
    }
}

private extension MoonQuarter {
    var phase: SkyReport.Moon.Phase {
        switch self {
        case .newMoon: .newMoon
        case .firstQuarter: .firstQuarter
        case .fullMoon: .fullMoon
        case .lastQuarter: .lastQuarter
        }
    }

    /// The name of the days before this moment.
    var phaseBefore: SkyReport.Moon.Phase {
        switch self {
        case .newMoon: .waningCrescent
        case .firstQuarter: .waxingCrescent
        case .fullMoon: .waxingGibbous
        case .lastQuarter: .waningGibbous
        }
    }
}
