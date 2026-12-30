import SkyReports
import SwiftUI

/// Selects a date from 1900 to 2100. The main screen behind it shows the data of this date at once.
struct DatePickerScreen: View {
    /// The report that the main screen shows.
    let report: SkyReport
    @Binding var selectedDate: CalendarDate?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                DatePicker("Date", selection: day, in: report.selectableDates, displayedComponents: .date)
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
        // The dates are the ones at the Place. The date on the phone can be different.
        .environment(\.timeZone, report.timeZone)
        .environment(\.calendar, .current(in: report.timeZone))
        .presentationDetents([.medium, .large])
    }

    private var day: Binding<Date> {
        Binding {
            report.day.start
        } set: {
            selectedDate = CalendarDate(of: $0, in: report.timeZone)
        }
    }
}
