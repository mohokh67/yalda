internal import AstronomyEngine
import Foundation

/// The Sun as a person at one Place sees it. This is the only file that uses Astronomy Engine.
struct SunCalculator {
    private let observer: astro_observer_t

    init(place: Place) {
        observer = Astronomy_MakeObserver(place.latitude, place.longitude, 0)
    }

    /// The moments in the period when the top edge of the Sun crosses the horizon, in time order.
    ///
    /// Between its lowest and its highest point, the Sun crosses the horizon one time or not at all.
    /// The search of Astronomy Engine does not use these points. Near the poles, it can miss a
    /// Daylight or a night that is shorter than about 2 hours.
    func sunrisesAndSunsets(in period: DateInterval) -> (sunrises: [Date], sunsets: [Date]) {
        var (sunrises, sunsets) = ([Date](), [Date]())
        let turningPoints = times(atHourAngle: 0, in: period) + times(atHourAngle: 12, in: period)
        let times = [period.start] + turningPoints.sorted() + [period.end]
        for (start, end) in zip(times, times.dropFirst()) {
            switch (isUp(at: start), isUp(at: end)) {
            case (false, true): sunrises.append(horizonCrossing(from: start, to: end))
            case (true, false): sunsets.append(horizonCrossing(from: start, to: end))
            default: break
            }
        }
        return (sunrises, sunsets)
    }

    /// The top edge of the Sun is 16′ above its center, and near the horizon the air lifts the Sun
    /// by 34′. USNO uses the same values.
    func isUp(at date: Date) -> Bool {
        altitude(at: date) >= -50.0 / 60
    }

    /// The Sun must be up at only one of the two times.
    private func horizonCrossing(from start: Date, to end: Date) -> Date {
        let isUpAtStart = isUp(at: start)
        var (start, end) = (start, end)
        while end.timeIntervalSince(start) > 0.5 {
            let middle = start + end.timeIntervalSince(start) / 2
            if isUp(at: middle) == isUpAtStart { start = middle } else { end = middle }
        }
        return end
    }

    /// - Parameter hourAngle: 0 for the highest point of the Sun, 12 for its lowest point.
    private func times(atHourAngle hourAngle: Double, in period: DateInterval) -> [Date] {
        var times: [Date] = []
        var start = period.start
        while true {
            let result = Astronomy_SearchHourAngleEx(BODY_SUN, observer, hourAngle, astro_time_t(start), +1)
            require(result.status)
            guard result.time.date < period.end else { return times }
            times.append(result.time.date)
            // Go past this time, so that the next search does not find it again.
            start = result.time.date + 3600
        }
    }

    /// The height of the center of the Sun in degrees, without the effect of the air. The altitudes in `GLOSSARY.md` are of the same type.
    func altitude(at date: Date) -> Double {
        var time = astro_time_t(date)
        let position = Astronomy_Equator(BODY_SUN, &time, observer, EQUATOR_OF_DATE, ABERRATION)
        require(position.status)
        return Astronomy_Horizon(&time, observer, position.ra, position.dec, REFRACTION_NONE).altitude
    }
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
