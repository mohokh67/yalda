import SkyReports
import SwiftUI

/// The Next Event in large text at the top of the sky. On a Polar Night or a day with Midnight Sun,
/// it says why there is no Sunrise and no Sunset.
struct NextEventHeadline: View {
    let sun: SkyReport.Sun

    @ScaledMetric(relativeTo: .largeTitle) private var timeSize = 84

    var body: some View {
        Group {
            if let allDay = sun.allDay {
                switch allDay {
                case .polarNight(let nextSunrise):
                    sentence(allDay.text, details: Text("Next Sunrise \(nextSunrise, format: Self.date)"))
                case .midnightSun(let nextSunset):
                    sentence(allDay.text, details: Text("Next Sunset \(nextSunset, format: Self.date)"))
                }
            } else if let next = sun.nextEvent {
                // For an event that is more than one day away, the date is more important than the time.
                if next.isFarAway {
                    sentence(next.title, details: Text(next.time, format: Self.date))
                } else {
                    time(next)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func time(_ next: SkyReport.NextEvent) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(next.title)
                .font(.title3.weight(.semibold))
            Text(next.time, format: .dateTime.hour().minute())
                .font(.system(size: timeSize, weight: .light))
                .lineLimit(1)
                .minimumScaleFactor(0.3)
                .padding(.vertical, -8)
            Text("in \(Text(hoursAndMinutes: next.timeLeft))")
                .font(.title3)
                .accessibilityLabel(Text("in \(next.timeLeft.hoursAndMinutesInWords)"))
        }
    }

    private func sentence(_ text: LocalizedStringResource, details: Text) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(text)
                .font(.largeTitle.weight(.medium))
            VStack(alignment: .leading, spacing: 2) {
                details.font(.headline)
                if let days = sun.nextEvent?.daysFromToday {
                    Text(verbatim: Self.relativeDay.localizedString(from: DateComponents(day: days)))
                        .font(.subheadline)
                }
            }
        }
    }

    private static let date = Date.FormatStyle.dateTime.weekday(.wide).day().month(.wide).year()

    /// "tomorrow" or "in 29 days".
    private static let relativeDay: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.dateTimeStyle = .named
        return formatter
    }()
}
