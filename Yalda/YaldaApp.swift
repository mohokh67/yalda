import SwiftUI

@main
struct YaldaApp: App {
    @State private var store: PlaceStore
    @State private var currentLocation: CurrentLocation

    init() {
        let store = PlaceStore()
        _store = State(initialValue: store)
        _currentLocation = State(initialValue: CurrentLocation(store: store))
    }

    var body: some Scene {
        WindowGroup {
            MainScreen(store: store, currentLocation: currentLocation)
        }
    }
}
