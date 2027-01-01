import SwiftUI

/// One dot for each Place, and an arrow for Current Location. The control of iOS also works with VoiceOver and with
/// a list that is too long for the screen.
struct PageDots: UIViewRepresentable {
    let store: PlaceStore
    /// The Place of the page that has these dots.
    let place: SavedPlace
    let ink: Color

    func makeUIView(context: Context) -> UIPageControl {
        let dots = UIPageControl()
        dots.addAction(
            UIAction { [store] action in
                guard let dots = action.sender as? UIPageControl, store.places.indices.contains(dots.currentPage) else { return }
                withAnimation { store.select(store.places[dots.currentPage].id) }
            }, for: .valueChanged)
        return dots
    }

    func updateUIView(_ dots: UIPageControl, context: Context) {
        dots.numberOfPages = store.places.count
        dots.currentPage = store.places.firstIndex { $0.id == place.id } ?? 0
        for (index, place) in store.places.enumerated() {
            dots.setIndicatorImage(place.isCurrentLocation ? UIImage(systemName: "location.fill") : nil, forPage: index)
        }
        dots.currentPageIndicatorTintColor = UIColor(ink)
        dots.pageIndicatorTintColor = UIColor(ink.opacity(0.4))
    }
}
