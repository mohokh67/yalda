import SkyReports
import SwiftUI

/// The Places of the user next to each other, one page for each. With no Place, it is the first start.
///
/// The Place on the screen is in `PlaceStore`, and the date is here. A new layout of a page does not change them.
struct MainScreen: View {
    let store: PlaceStore
    let finder: CurrentLocationFinder
    /// `nil` for Today. It is a date and not a moment, so it stays the same date when the user changes the Place.
    @State private var selectedDate: CalendarDate?
    @State private var isShowingPlaces = false
    @State private var isPickingDate = false
    @State private var isShowingAbout = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        // The sky changes with the Sun, and Today changes at midnight at the Place.
        TimelineView(.everyMinute) { context in
            if store.places.isEmpty {
                page(for: nil, now: context.date)
            } else {
                PlacePager(store: store) { page(for: $0, now: context.date) }
            }
        }
        .sheet(isPresented: $isShowingPlaces) {
            PlacesScreen(store: store, finder: finder)
        }
        .sheet(isPresented: $isShowingAbout) {
            AboutScreen()
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active { finder.update() }
        }
        // A tap on a widget. It shows the same day at the same Place, also when a sheet is open.
        .onOpenURL { link in
            store.select(SavedPlace.id(in: link))
            (selectedDate, isShowingPlaces, isPickingDate, isShowingAbout) = (nil, false, false, false)
        }
        // After the user deletes the last Place, the app is as at the first start.
        .onChange(of: store.places.isEmpty) { _, isEmpty in
            if isEmpty { selectedDate = nil }
        }
    }

    private func page(for place: SavedPlace?, now: Date) -> some View {
        PlacePage(
            store: store, place: place, isLastKnown: place?.isCurrentLocation == true && finder.problem != nil,
            now: now, selectedDate: $selectedDate, isPickingDate: $isPickingDate, showPlaces: { isShowingPlaces = true },
            showAbout: { isShowingAbout = true }
        )
    }
}

/// One day at one Place, or the first start when there is no Place.
private struct PlacePage: View {
    let store: PlaceStore
    let place: SavedPlace?
    let isLastKnown: Bool
    let now: Date
    @Binding var selectedDate: CalendarDate?
    @Binding var isPickingDate: Bool
    let showPlaces: () -> Void
    let showAbout: () -> Void

    var body: some View {
        let report = SkyReport(
            place: place?.place, date: selectedDate, now: now, phoneTimeZone: .autoupdatingCurrent
        )
        let today = CalendarDate(of: now, in: report.timeZone)
        HorizonScreen(
            store: store, place: place, isLastKnown: isLastKnown, report: report, selectedDate: $selectedDate,
            showPlaces: showPlaces, pickDate: { isPickingDate = true }, showAbout: showAbout
        )
        // The user selected the date of Today, or midnight came. The screen then changes again at the next midnight.
        // A swipe to a Place where this date is Today does not change the selection.
        .onChange(of: selectedDate != nil && report.isToday) { _, isTodaySelected in
            if isTodaySelected, store.isOnScreen(place) { selectedDate = nil }
        }
        // After such a swipe, midnight must still show the new day.
        .onChange(of: today) { oldToday, _ in
            if selectedDate == oldToday, store.isOnScreen(place) { selectedDate = nil }
        }
        // Only the page on the screen opens it, and not the pages next to it.
        .sheet(
            isPresented: Binding {
                isPickingDate && store.isOnScreen(place)
            } set: {
                isPickingDate = $0
            }
        ) {
            DatePickerScreen(report: report, selectedDate: $selectedDate)
        }
    }
}
