import AstronomyEngine
import Foundation

private let secondsPerDay = 86_400.0
/// 2000-01-01 12:00 UTC, the zero point of `astro_time_t.ut`.
private let j2000 = Date(timeIntervalSince1970: 946_728_000)

extension astro_time_t {
    init(_ date: Date) {
        self = Astronomy_TimeFromDays(date.timeIntervalSince(j2000) / secondsPerDay)
    }

    var date: Date {
        j2000.addingTimeInterval(ut * secondsPerDay)
    }
}

extension TestCases.Place {
    var observer: astro_observer_t {
        Astronomy_MakeObserver(latitude, longitude, 0)
    }
}

/// All events that `search` finds in the period. `search` gets a start time and a limit in days.
func events(
    in period: DateInterval,
    search: (astro_time_t, Double) -> astro_search_result_t
) -> [Date] {
    var found: [Date] = []
    var start = period.start
    while start < period.end {
        let result = search(astro_time_t(start), period.end.timeIntervalSince(start) / secondsPerDay)
        guard result.status == ASTRO_SUCCESS else { break }
        found.append(result.time.date)
        // Go past this event, so that the next search does not find it again.
        start = result.time.date.addingTimeInterval(60)
    }
    return found
}
