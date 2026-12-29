import AstronomyEngine
import Foundation
import Testing

let secondsPerDay = 86_400.0
/// 2000-01-01 12:00 UTC, the zero point of `astro_time_t.ut`.
private let j2000 = Date(timeIntervalSince1970: 946_728_000)

extension Date {
    /// For example `utc: "2026-06-21", "04:43:00"`.
    init(utc day: String, _ time: String = "00:00:00") throws {
        try self.init("\(day)T\(time)Z", strategy: .iso8601)
    }
}

extension astro_time_t {
    init(_ date: Date) {
        self = Astronomy_TimeFromDays(date.timeIntervalSince(j2000) / secondsPerDay)
    }

    var date: Date {
        j2000.addingTimeInterval(ut * secondsPerDay)
    }
}

extension astro_search_result_t {
    /// The time of the event, or `nil` if there is no event in the period. All other errors throw.
    var eventDate: Date? {
        get throws {
            if status == ASTRO_SEARCH_FAILURE { return nil }
            try #require(status == ASTRO_SUCCESS)
            return time.date
        }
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
) throws -> [Date] {
    var found: [Date] = []
    var start = period.start
    while start < period.end {
        let limitDays = period.end.timeIntervalSince(start) / secondsPerDay
        guard let event = try search(astro_time_t(start), limitDays).eventDate else { break }
        found.append(event)
        // Go past this event, so that the next search does not find it again.
        start = event.addingTimeInterval(60)
    }
    return found
}
