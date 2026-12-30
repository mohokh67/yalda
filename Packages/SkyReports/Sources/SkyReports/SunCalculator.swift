internal import AstronomyEngine
import Foundation

/// The Sun as a person at one Place sees it. This is the only file that uses Astronomy Engine.
struct SunCalculator {
    private let observer: astro_observer_t

    init(place: Place) {
        observer = Astronomy_MakeObserver(place.latitude, place.longitude, 0)
    }

    /// The moments when the top edge of the Sun crosses the horizon, in time order. There is no
    /// last one: also at the poles, the Sun rises and sets each year.
    ///
    /// Between its lowest and its highest point, the Sun crosses the horizon one time or not at all.
    /// The search of Astronomy Engine does not use these points. Near the poles, it can miss a
    /// Daylight or a night that is shorter than about 2 hours. Only less than about 50 km from a pole,
    /// this search can also miss one, because the seasons move the Sun there more than the day does.
    func horizonCrossings(from start: Date) -> some Sequence<HorizonCrossing> {
        let isHighestPointFirst = time(atHourAngle: 0, after: start) < time(atHourAngle: 12, after: start)
        return sequence(state: (start, isHighestPointFirst ? 0.0 : 12)) { state in
            while true {
                let (start, hourAngle) = state
                let end = time(atHourAngle: hourAngle, after: start)
                state = (end, 12 - hourAngle)
                let isUpAtEnd = isUp(at: end)
                if isUp(at: start) != isUpAtEnd {
                    return HorizonCrossing(
                        kind: isUpAtEnd ? .sunrise : .sunset, time: horizonCrossing(from: start, to: end)
                    )
                }
            }
        }
    }

    /// The top edge of the Sun is 16′ above its center, and near the horizon the air lifts the Sun
    /// by 34′. USNO uses the same values.
    private func isUp(at date: Date) -> Bool {
        altitude(at: date) >= -50.0 / 60
    }

    /// The Sun must be up at only one of the two times.
    private func horizonCrossing(from start: Date, to end: Date) -> Date {
        let isUpAtStart = isUp(at: start)
        var (start, end) = (start, end)
        // Daylight Change shows seconds, and it uses four of these times.
        while end.timeIntervalSince(start) > 0.1 {
            let middle = start + end.timeIntervalSince(start) / 2
            if isUp(at: middle) == isUpAtStart { start = middle } else { end = middle }
        }
        return end
    }

    /// - Parameter hourAngle: 0 for the highest point of the Sun, 12 for its lowest point.
    private func time(atHourAngle hourAngle: Double, after start: Date) -> Date {
        let result = Astronomy_SearchHourAngleEx(BODY_SUN, observer, hourAngle, astro_time_t(start), +1)
        require(result.status)
        return result.time.date
    }

    /// The height of the center of the Sun in degrees, without the effect of the air. The altitudes in `GLOSSARY.md` are of the same type.
    func altitude(at date: Date) -> Double {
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
