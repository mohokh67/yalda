import SkyReports
import SwiftUI

/// One day at the saved Place, or the first start when there is no Place.
struct MainScreen: View {
    let store: PlaceStore
    /// `nil` for Today. It is a date and not a moment, so it stays the same date when the user changes the Place.
    @State private var selectedDate: CalendarDate?
    @State private var isSearching = false
    @State private var isPickingDate = false

    var body: some View {
        // The sky changes with the Sun, and Today changes at midnight at the Place.
        TimelineView(.everyMinute) { context in
            let report = SkyReport(
                place: store.place, date: selectedDate, now: context.date, phoneTimeZone: .autoupdatingCurrent
            )
            HorizonScreen(
                place: store.place, report: report, selectedDate: $selectedDate,
                findPlace: { isSearching = true }, pickDate: { isPickingDate = true }
            )
            // The user selected the date of Today, or midnight came. The screen then changes again at the next midnight.
            .onChange(of: selectedDate != nil && report.isToday) { _, isTodaySelected in
                if isTodaySelected { selectedDate = nil }
            }
            .sheet(isPresented: $isPickingDate) {
                DatePickerScreen(report: report, selectedDate: $selectedDate)
            }
        }
        .sheet(isPresented: $isSearching) {
            PlaceSearchScreen(onSelect: store.save)
        }
    }
}
