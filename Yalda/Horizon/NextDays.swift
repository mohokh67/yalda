import SkyReports
import SwiftUI

/// Today and the days after it, so that the user can compare them. A tap on a day shows all its data.
struct NextDays: View {
    let place: Place
    /// 12:00 on Today, and not the present moment.
    let noon: Date
    /// Whether the list has 30 days, and not 7.
    @Binding var isLong: Bool
    @Binding var selectedDate: CalendarDate?

    var body: some View {
        let days = SkyReport.nextDays(isLong ? 30 : 7, place: place, now: noon, phoneTimeZone: .autoupdatingCurrent)
        VStack(alignment: .leading, spacing: 8) {
            Text(isLong ? "Next 30 days" : "Next 7 days")
                .font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            // All rows have the same layout, so that the user can compare them.
            ViewThatFits(in: .horizontal) {
                rows(days, in: WeekColumns(days, hasDate: isLong))
                rows(days, in: nil)
            }
            Button(isLong ? "Show 7 days" : "Show 30 days", systemImage: isLong ? "chevron.up" : "chevron.down") {
                isLong.toggle()
            }
            .font(.subheadline.weight(.medium))
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .frame(maxWidth: .infinity)
        }
    }

    private func rows(_ days: [SkyReport], in columns: WeekColumns?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(days, id: \.day.start) { report in
                let row = WeekRow(report: report, columns: columns, hasDate: isLong)
                    .frame(minHeight: 44)
                    .contentShape(.rect)
                if report.isToday {
                    row
                } else {
                    Button {
                        selectedDate = report.date
                    } label: {
                        row
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
