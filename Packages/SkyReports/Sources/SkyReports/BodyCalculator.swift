import Foundation

/// The Sun or the Moon as a person at one Place sees it.
protocol BodyCalculator {
    /// The altitude at a rise and at a set.
    static var altitudeAtHorizon: Double { get }

    /// The height in degrees, of the center or of the top edge. It is negative below the horizon.
    func altitude(at date: Date) -> Double

    /// The next moment when the altitude is the highest or the lowest one of the day. It can be `start`
    /// itself when that moment was only a short time before.
    func turningPoint(isHighest: Bool, after start: Date) -> Date
}

extension BodyCalculator {
    /// The moments when the top edge crosses the horizon, in time order. There is no last one: also at
    /// the poles, the Sun rises and sets each year, and the Moon each month. Start one day early, as for
    /// `halfDays`.
    func horizonCrossings(from start: Date) -> some Sequence<HorizonCrossing> {
        halfDays(from: start).lazy.compactMap { half in
            crossing(of: Self.altitudeAtHorizon, in: half).map {
                HorizonCrossing(isRise: half.end.altitude >= Self.altitudeAtHorizon, time: $0)
            }
        }
    }

    /// The parts of this period when the top edge is above the horizon, in time order.
    func timesAboveHorizon(in period: DateInterval) -> [DateInterval] {
        // The search starts one day early, because its first half day can miss events.
        let crossings = halfDays(from: period.start - 24 * 3600)
            .prefix { $0.start.time < period.end }
            .compactMap { crossing(of: Self.altitudeAtHorizon, in: $0) }
            .filter(period.contains)
        let limits = [period.start] + crossings + [period.end]
        return zip(limits, limits.dropFirst()).map(DateInterval.init).filter {
            altitude(at: $0.start + $0.duration / 2) >= Self.altitudeAtHorizon
        }
    }

    /// The time from `start` to the lowest or the highest point, then from each of these points to the
    /// next one. There is no last one.
    ///
    /// In a half day, the Sun or the Moon crosses each height one time or not at all. The search of
    /// Astronomy Engine does not use these points. Near the poles, it can miss two crossings that are
    /// less than about 2 hours apart.
    ///
    /// Start one day before the time that you need. The first half day can go across a highest or a lowest
    /// point of the Moon, and then it can miss two crossings.
    func halfDays(from start: Date) -> some Sequence<HalfDay> {
        let isRising = turningPoint(isHighest: true, after: start) < turningPoint(isHighest: false, after: start)
        return sequence(state: (HalfDay.Point(start, altitude(at: start)), isRising)) { state in
            let (start, isRising) = state
            let time = turningPoint(isHighest: isRising, after: start.time)
            let end = HalfDay.Point(time, altitude(at: time))
            state = (end, !isRising)
            return HalfDay(isRising: isRising, start: start, end: end)
        }
    }

    /// The moment when the Sun or the Moon crosses this altitude. `nil` when it stays on one side of it.
    func crossing(of altitude: Double, in half: HalfDay) -> Date? {
        let isAboveAtStart = half.start.altitude >= altitude
        guard isAboveAtStart != (half.end.altitude >= altitude) else { return nil }
        // Daylight Change shows seconds, and it uses four of these times.
        return firstMoment(from: half.start.time, to: half.end.time, precision: 0.1) {
            (self.altitude(at: $0) >= altitude) != isAboveAtStart
        }
    }
}

/// The time between a lowest and a highest point of the Sun or the Moon. The first one of a search can start later.
struct HalfDay {
    typealias Point = (time: Date, altitude: Double)

    /// For the Sun, this is a morning.
    let isRising: Bool
    let start: Point
    let end: Point
}

/// A rise or a set of the Sun or the Moon.
struct HorizonCrossing {
    let isRise: Bool
    let time: Date
}

/// - Parameters:
///   - precision: In seconds.
///   - isReached: `false` before the moment, and `true` after it.
func firstMoment(from start: Date, to end: Date, precision: TimeInterval, isReached: (Date) -> Bool) -> Date {
    var (start, end) = (start, end)
    while end.timeIntervalSince(start) > precision {
        let middle = start + end.timeIntervalSince(start) / 2
        if isReached(middle) { end = middle } else { start = middle }
    }
    return end
}
