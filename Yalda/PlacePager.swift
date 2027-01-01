import SwiftUI

/// The pages of all Places next to each other. A swipe changes the Place on the screen.
struct PlacePager<Page: View>: View {
    let store: PlaceStore
    let page: (SavedPlace) -> Page

    @State private var isMoving = false
    /// The Place where the last swipe stopped.
    @State private var centerID: SavedPlace.ID?

    init(store: PlaceStore, @ViewBuilder page: @escaping (SavedPlace) -> Page) {
        (self.store, self.page) = (store, page)
        _centerID = State(initialValue: store.selectedID)
    }

    var body: some View {
        let center = store.places.firstIndex { $0.id == centerID }
        GeometryReader { proxy in
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(store.places.enumerated(), id: \.element.id) { index, place in
                        // A page needs many Sky Reports. So it is ready before the swipe starts, and not only while it moves.
                        PageSlot(isReady: center.map { abs($0 - index) <= 1 } ?? false) { page(place) }
                            .safeAreaPadding(.leading, proxy.safeAreaInsets.leading)
                            .safeAreaPadding(.trailing, proxy.safeAreaInsets.trailing)
                            .containerRelativeFrame(.horizontal)
                            // VoiceOver reads only the page on the screen. The page dots change the page.
                            .accessibilityHidden(!store.isOnScreen(place))
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollIndicators(.hidden)
            .scrollPosition(id: placeOnScreen)
            .onScrollPhaseChange { isMoving = $1 != .idle }
            // After a change of the order, the scroll view stays at the page with the same number, so it needs a new start
            // at the Place on the screen.
            .id(store.places.map(\.id))
            // After the `id`, because a new Place changes both the list and the Place on the screen.
            .onChange(of: isMoving ? nil : store.selectedID) { _, stoppedAt in
                if let stoppedAt { centerID = stoppedAt }
            }
            // The status bar of iPhone Duo is at the side. A page goes below it, or the next page shows there.
            .ignoresSafeArea(.container, edges: .horizontal)
        }
    }

    private var placeOnScreen: Binding<SavedPlace.ID?> {
        Binding {
            store.selectedID
        } set: {
            if let id = $0 { store.select(id) }
        }
    }
}

/// Empty until the page is ready or visible.
private struct PageSlot<Page: View>: View {
    let isReady: Bool
    @ViewBuilder let page: Page

    @State private var isVisible = false

    var body: some View {
        ZStack {
            if isReady || isVisible { page } else { Color.clear }
        }
        .onScrollVisibilityChange(threshold: 0.01) { isVisible = $0 }
    }
}
