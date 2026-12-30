internal import AstronomyEngine
import Foundation

/// The Sun as a person at one Place sees it. This is the only file that uses Astronomy Engine.
struct SunCalculator {
    private let observer: astro_observer_t

    init(place: Place) {
        observer = Astronomy_MakeObserver(place.latitude, place.longitude, 0)
    }

    /// The height of the center of the Sun, in degrees, when its top edge is on the horizon. The top
    /// edge is 16′ above the center, and near the horizon the air lifts the Sun by 34′. USNO uses the
    /// same values.
    static let altitudeAtSunrise = -50.0 / 60

    /// The moments when the top edge of the Sun crosses the horizon, in time order. There is no
    /// last one: also at the poles, the Sun rises and sets each year.
    func horizonCrossings(from start: Date) -> some Sequence<HorizonCrossing> {
        halfDays(from: start).lazy.compactMap { half in
            crossing(of: Self.altitudeAtSunrise, in: half).map {
                HorizonCrossing(kind: half.end.altitude >= Self.altitudeAtSunrise ? .sunrise : .sunset, time: $0)
            }
        }
    }

    /// The time from `start` to the lowest or the highest point of the Sun, then from each of these
    /// points to the next one. There is no last one.
    ///
    /// In a half day, the Sun crosses each height one time or not at all. The search of Astronomy
    /// Engine does not use these points. Near the poles, it can miss two crossings that are less than
    /// about 2 hours apart. Only less than about 50 km from a pole, this search can also miss them,
    /// because the seasons move the Sun there more than the day does.
    func halfDays(from start: Date) -> some Sequence<HalfDay> {
        let isMorning = time(atHourAngle: 0, after: start) < time(atHourAngle: 12, after: start)
        return sequence(state: (position(at: start), isMorning)) { state in
            let (start, isMorning) = state
            let end = position(at: time(atHourAngle: isMorning ? 0 : 12, after: start.time))
            state = (end, !isMorning)
            return HalfDay(isMorning: isMorning, start: start, end: end)
        }
    }

    /// The part of the half day when the center of the Sun is at one of these heights.
    func interval(in heights: Range<Double>, of half: HalfDay) -> DateInterval? {
        /// The limit that the Sun crosses near this end of the half day.
        func edge(at point: SkyReport.SunPosition) -> Date? {
            if heights.contains(point.altitude) { return point.time }
            return crossing(of: point.altitude < heights.lowerBound ? heights.lowerBound : heights.upperBound, in: half)
        }
        guard let start = edge(at: half.start), let end = edge(at: half.end) else { return nil }
        return DateInterval(start: start, end: end)
    }

    /// The moment when the center of the Sun crosses this height. `nil` when it stays on one side of it.
    private func crossing(of altitude: Double, in half: HalfDay) -> Date? {
        let isAboveAtStart = half.start.altitude >= altitude
        guard isAboveAtStart != (half.end.altitude >= altitude) else { return nil }
        var (start, end) = (half.start.time, half.end.time)
        // Daylight Change shows seconds, and it uses four of these times.
        while end.timeIntervalSince(start) > 0.1 {
            let middle = start + end.timeIntervalSince(start) / 2
            if (self.altitude(at: middle) >= altitude) == isAboveAtStart { start = middle } else { end = middle }
        }
        return end
    }

    /// - Parameter hourAngle: 0 for the highest point of the Sun, 12 for its lowest point.
    private func time(atHourAngle hourAngle: Double, after start: Date) -> Date {
        let result = Astronomy_SearchHourAngleEx(BODY_SUN, observer, hourAngle, astro_time_t(start), +1)
        require(result.status)
        return result.time.date
    }

    func position(at date: Date) -> SkyReport.SunPosition {
        SkyReport.SunPosition(time: date, altitude: altitude(at: date))
    }

    /// The height of the center of the Sun in degrees, without the effect of the air. The altitudes in `GLOSSARY.md` are of the same type.
    private func altitude(at date: Date) -> Double {
        var time = astro_time_t(date)
        let position = Astronomy_Equator(BODY_SUN, &time, observer, EQUATOR_OF_DATE, ABERRATION)
        require(position.status)
        return Astronomy_Horizon(&time, observer, position.ra, position.dec, REFRACTION_NONE).altitude
    }
}

struct HorizonCrossing {
    let kind: SkyReport.NextEvent.Kind
    let time: Date
}

/// A morning or an evening: the time between a lowest and a highest point of the Sun. The first one of a search can start later.
struct HalfDay {
    let isMorning: Bool
    let start: SkyReport.SunPosition
    let end: SkyReport.SunPosition
}

private let secondsPerDay = 86_400.0

/// All other errors mean that the input is not a point on Earth, or that the library has a fault.
private func require(_ status: astro_status_t) {
    precondition(status == ASTRO_SUCCESS, "Astronomy Engine failed with status \(status)")
}

private extension astro_time_t {
    /// 2000-01-01 12:00 UTC, the zero point of `ut`.
    static let j2000 = Date(timeIntervalSince1970: 946_728_000)

    init(_ date: Date) {
        self = Astronomy_TimeFromDays(date.timeIntervalSince(Self.j2000) / secondsPerDay)
    }

    var date: Date {
        Self.j2000.addingTimeInterval(ut * secondsPerDay)
    }
}
