import SwiftUI

@main
struct YaldaApp: App {
    @State private var store: PlaceStore
    @State private var finder: CurrentLocationFinder

    init() {
        let store = PlaceStore()
        _store = State(initialValue: store)
        _finder = State(initialValue: CurrentLocationFinder(store: store))
    }

    var body: some Scene {
        WindowGroup {
            MainScreen(store: store, finder: finder)
        }
    }
}
