import SkyReports
import SwiftUI

/// Today and the 6 days after it, so that the user can compare them. A tap on a day shows all its data.
struct Week: View {
    let place: Place
    /// 12:00 on Today, and not the present moment.
    let noon: Date
    @Binding var selectedDate: CalendarDate?

    var body: some View {
        let week = SkyReport.week(place: place, now: noon, phoneTimeZone: .autoupdatingCurrent)
        VStack(alignment: .leading, spacing: 8) {
            Text("Next 7 days")
                .font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            // All rows have the same layout, so that the user can compare them.
            ViewThatFits(in: .horizontal) {
                rows(week, alignedWith: week)
                rows(week, alignedWith: nil)
            }
        }
    }

    private func rows(_ week: [SkyReport], alignedWith others: [SkyReport]?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(week, id: \.day.start) { report in
                let row = WeekRow(report: report, alignedWith: others)
                    .frame(minHeight: 44)
                    .contentShape(.rect)
                if report.isToday {
                    row
                } else {
                    Button { selectedDate = report.date } label: { row }
                        .buttonStyle(.plain)
                }
            }
        }
    }
}
