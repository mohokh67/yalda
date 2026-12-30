import SkyReports
import SwiftUI

/// Today at the saved Place, or the first start when there is no Place.
struct MainScreen: View {
    let store: PlaceStore
    @State private var isSearching = false

    var body: some View {
        // The sky changes with the Sun, and Today changes at midnight at the Place.
        TimelineView(.everyMinute) { context in
            HorizonScreen(
                place: store.place,
                report: SkyReport(
                    place: store.place, day: context.date, now: context.date, phoneTimeZone: .autoupdatingCurrent
                ),
                findPlace: { isSearching = true }
            )
        }
        .sheet(isPresented: $isSearching) {
            PlaceSearchScreen(onSelect: store.save)
        }
    }
}
