import Observation
import SkyReports
import SwiftUI
import WidgetKit

/// The list of Places, and which one is on the screen. The list stays on the phone.
@Observable
final class PlaceStore {
    private(set) var places: [SavedPlace] {
        didSet {
            // Each update of Current Location sets the list, also at the same position. Compare with the phone and not
            // with the old value, because a widget can have found a different position after that.
            guard places != .load() else { return }
            places.save()
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
    /// The Place on the main screen. It is `nil` only when the list is empty. After a restart, it is the first Place.
    private(set) var selectedID: SavedPlace.ID?

    init() {
        places = .load()
        selectedID = places.first?.id
    }

    var currentLocation: Place? { places.first(where: \.isCurrentLocation)?.place }

    func select(_ id: SavedPlace.ID) {
        if places.contains(where: { $0.id == id }) { selectedID = id }
    }

    /// Whether this is the page that the user sees, and not a page next to it. With no Place, there is only one page.
    func isOnScreen(_ place: SavedPlace?) -> Bool { place?.id == selectedID }

    /// Adds a Place at the end of the list. The list does not get a second row for the same Place.
    func add(_ new: SavedPlace, isShown: Bool = true) {
        let index = places.firstIndex { $0.isSame(as: new) }
        if index == nil { places.append(new) }
        // The first Place of a list is always on the screen.
        if isShown || selectedID == nil { selectedID = places[index ?? places.count - 1].id }
    }

    /// Changes the position of Current Location, if it is in the list.
    func updateCurrentLocation(_ place: Place) {
        guard let index = places.firstIndex(where: \.isCurrentLocation) else { return }
        places[index] = SavedPlace(currentLocation: place)
    }

    func move(from offsets: IndexSet, to offset: Int) {
        places.move(fromOffsets: offsets, toOffset: offset)
    }

    func delete(at offsets: IndexSet) {
        let index = places.firstIndex { $0.id == selectedID } ?? 0
        places.remove(atOffsets: offsets)
        if !places.contains(where: { $0.id == selectedID }) {
            // The Place that was below it in the list, or else the last one.
            selectedID = places.isEmpty ? nil : places[min(index, places.count - 1)].id
        }
    }
}

private extension SavedPlace {
    /// Two searches for one Place can give positions that are a little different. Two Places far from each other can
    /// have the same name.
    func isSame(as other: SavedPlace) -> Bool {
        if isCurrentLocation || other.isCurrentLocation { return id == other.id }
        return name == other.name && place.isNear(other.place.position)
    }
}
