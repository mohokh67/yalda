import SwiftUI

@main
struct YaldaApp: App {
    @State private var store = PlaceStore()

    var body: some Scene {
        WindowGroup {
            MainScreen(store: store)
        }
    }
}
