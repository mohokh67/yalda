import SkyReports
import SwiftUI

/// Selects a date from 1900 to 2100. The main screen behind it shows the data of this date at once.
struct DatePickerScreen: View {
    /// The report that the main screen shows.
    let report: SkyReport
    @Binding var selectedDate: CalendarDate?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        // The dates are the ones at the Place. The date on the phone can be different.
        let timeZone = report.timeZone.withoutClockChanges(at: .now)
        let dates = CalendarDate.selectable
        NavigationStack {
            ScrollView {
                DatePicker(
                    "Date", selection: noon(in: timeZone),
                    in: dates.lowerBound.noon(in: timeZone)...dates.upperBound.noon(in: timeZone),
                    displayedComponents: .date
                )
                    .datePickerStyle(.graphical)
                    .padding(.horizontal)
            }
            .navigationTitle("Pick a date")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) { dismiss() }
                }
            }
        }
        .environment(\.timeZone, timeZone)
        .environment(\.calendar, .current(in: timeZone))
        .presentationDetents([.medium, .large])
    }

    /// The picker needs a moment for each date.
    private func noon(in timeZone: TimeZone) -> Binding<Date> {
        Binding {
            report.date.noon(in: timeZone)
        } set: {
            selectedDate = CalendarDate(of: $0, in: timeZone)
        }
    }
}
