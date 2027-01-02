internal import AstronomyEngine
import Foundation

extension SkyReport {
    /// The next Solstice, Yalda Night and eclipses. The next Full Moon is in `Moon`, because it is quick to find.
    public struct ComingUp: Equatable, Sendable {
        public let solstice: Solstice
        /// The date of the evening. It can be the day of the report, and it is the same at each Place.
        public let yaldaNight: CalendarDate
        public let solarEclipse: Eclipse
        public let lunarEclipse: Eclipse
    }

    public struct Solstice: Equatable, Sendable {
        public let time: Date
        public let effect: Effect

        public enum Effect: Sendable {
            /// The Daylight of the year at the Place.
            case longestDaylight, shortestDaylight
            /// With no Place. Also for a Place where the Solstices do not give the longest and the shortest Daylight,
            /// because the Sun stays up or down for weeks, or because the Place is close to the equator.
            case sunFarthestNorth, sunFarthestSouth
        }
    }

    /// A Visible Eclipse at the Place, or an eclipse anywhere on Earth when there is no Place.
    public struct Eclipse: Equatable, Sendable {
        /// What a person at the Place sees. A total eclipse is only partial in many Places, and also when
        /// the total phase is below the horizon. With no Place, it is the type where most is covered.
        public let kind: Kind
        /// When the person can see that a part is covered. With no Place, when a person on Earth can.
        public let period: DateInterval
        /// The moment in `period` when most is covered. When the maximum of the eclipse is below the horizon,
        /// this is the moment when the Sun or the Moon rises or sets.
        public let maximum: Date
        /// How much of the area of the Sun or the Moon is covered at `maximum`, in full percent. Only a total
        /// eclipse has 100, and a very small one has 0. `nil` for a Solar Eclipse when there is no Place, because
        /// it is different at each Place.
        public let coverage: Int?
        /// Whether the eclipse starts below the horizon, so that `period` starts at the rise.
        public let startsAtRise: Bool
        /// Whether the eclipse goes on below the horizon, so that `period` ends at the set.
        public let endsAtSet: Bool

        public enum Kind: Sendable {
            case partial, annular, total
        }
    }

    /// The first events after the present moment. On a day that is not Today, they are the first ones after
    /// the start of that day.
    public func comingUp() -> ComingUp {
        let calendar = Calendar(gregorianIn: timeZone)
        return ComingUp(
            solstice: Solstice(after: start, place: place, calendar: calendar),
            yaldaNight: date.nextYaldaNight,
            solarEclipse: .first(
                of: EclipseCourse.solar(from: start, at: place), after: start, body: place.map(SunCalculator.init),
                calendar: calendar
            ),
            lunarEclipse: .first(
                of: EclipseCourse.lunar(from: start), after: start, body: place.map(MoonCalculator.init), calendar: calendar
            )
        )
    }
}

private extension CalendarDate {
    /// The first Yalda Night on this date or after it. It is the day before 1 Dey, the first day of the tenth month of
    /// the Persian calendar, and not the longest night at the Place, which can be a different one.
    var nextYaldaNight: CalendarDate {
        var calendar = Calendar(identifier: .persian)
        // One time zone for all Places, because this is a date and not a moment.
        calendar.timeZone = .gmt
        let firstOfDey = calendar.nextDate(
            after: noon(in: .gmt), matching: DateComponents(month: 10, day: 1, hour: 12), matchingPolicy: .nextTime
        )!
        return CalendarDate(of: firstOfDey - 24 * 3600, in: .gmt)
    }
}

private extension SkyReport.Solstice {
    init(after start: Date, place: Place?, calendar: Calendar) {
        let year = calendar.component(.year, from: start)
        let solstices = [year, year + 1].flatMap { year in
            let seasons = Astronomy_Seasons(Int32(year))
            require(seasons.status)
            return [(seasons.jun_solstice, true), (seasons.dec_solstice, false)]
        }
        // In full minutes, as the user sees it.
        let next = solstices.lazy.map { (time: calendar.nearestMinute(to: $0.date), isInJune: $1) }.first { $0.time > start }!
        time = next.time
        if let place, Self.hasLongestAndShortestDaylight(place, on: calendar.day(of: next.time)) {
            effect = next.isInJune == (place.latitude > 0) ? .longestDaylight : .shortestDaylight
        } else {
            effect = next.isInJune ? .sunFarthestNorth : .sunFarthestSouth
        }
    }

    private static func hasLongestAndShortestDaylight(_ place: Place, on solstice: DateInterval) -> Bool {
        // Less than about 80 km from the equator, the shortest Daylight is days or months away from the Solstice.
        // Other small changes in the Daylight are there larger than the effect of the latitude.
        guard abs(place.latitude) > 0.7 else { return false }
        let timesAboveHorizon = SunCalculator(place: place).timesAboveHorizon(in: solstice)
        return !timesAboveHorizon.isEmpty && timesAboveHorizon != [solstice]
    }
}

private extension SkyReport.Eclipse {
    /// - Parameter body: The Sun or the Moon at the Place. `nil` when there is no Place.
    static func first(
        of eclipses: some Sequence<EclipseCourse>, after start: Date, body: (some BodyCalculator)?, calendar: Calendar
    ) -> Self {
        for eclipse in eclipses {
            if let next = Self(eclipse, after: start, body: body, calendar: calendar) { return next }
        }
        fatalError("There is always a next eclipse")
    }

    /// `nil` when the visible part is over, or when all of the eclipse is below the horizon.
    init?(_ eclipse: EclipseCourse, after start: Date, body: (some BodyCalculator)?, calendar: Calendar) {
        // Near the poles, a very short day or night can divide the visible part in two. The second one then
        // comes up when the first one is over.
        let visibleParts = body?.timesAboveHorizon(in: eclipse.period) ?? [eclipse.period]
        guard let part = visibleParts.first(where: { calendar.nearestMinute(to: $0.end) > start }) else { return nil }

        let maximum = min(max(eclipse.maximum, part.start), part.end)
        let view = eclipse.view(maximum)
        kind = view.kind
        coverage = view.coverage.map { view.kind == .total ? 100 : min(99, Int(($0 * 100).rounded())) }
        // In full minutes, as the user sees them.
        period = DateInterval(start: calendar.nearestMinute(to: part.start), end: calendar.nearestMinute(to: part.end))
        self.maximum = calendar.nearestMinute(to: maximum)
        startsAtRise = part.start > eclipse.period.start
        endsAtSet = part.end < eclipse.period.end
    }
}
