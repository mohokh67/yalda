import CoreLocation
import SkyReports

/// A Place in the list of the user.
struct SavedPlace: Codable, Identifiable, Equatable {
    /// Stays the same after a restart and after a change of the order. Use it to find the Place again, because two
    /// Places can have the same name.
    let id: String
    let place: Place
    /// Where the Place is, such as "England". The user sees it below the name in the list. Current Location has none.
    let region: String?

    /// A Place from the search.
    init(_ place: Place, region: String?) {
        (id, self.place, self.region) = (UUID().uuidString, place, region)
    }

    /// Current Location, at the last known position. It is in the list one time only, so its `id` is always the same.
    init(currentLocation place: Place) {
        (id, self.place, region) = (Self.currentLocationID, place, nil)
    }

    static let currentLocationID = "current-location"

    var isCurrentLocation: Bool { id == Self.currentLocationID }

    var name: String { place.name ?? String(localized: "Current Location") }
}

extension [SavedPlace] {
    private static let defaults = UserDefaults.standard
    private static let key = "places"
    private static let unreadableKey = "places-unreadable"

    /// Reads the list from the phone. A damaged Place does not remove the other ones. The app keeps a copy of
    /// damaged data, because the next save replaces it.
    static func load() -> [SavedPlace] {
        guard let data = defaults.data(forKey: key) else { return [] }
        let rows = try? JSONDecoder().decode([Row].self, from: data)
        let places = rows?.compactMap(\.place) ?? []
        if places.count != rows?.count { defaults.set(data, forKey: unreadableKey) }
        return places
    }

    func save() {
        // A list of strings and numbers always has a JSON form.
        Self.defaults.set(try! JSONEncoder().encode(self), forKey: Self.key)
    }

    private struct Row: Decodable {
        /// `nil` when it is damaged.
        let place: SavedPlace?

        init(from decoder: any Decoder) {
            let row = try? SavedPlace(from: decoder)
            place = row.flatMap { CLLocationCoordinate2DIsValid($0.place.position.coordinate) ? $0 : nil }
        }
    }
}

extension Place {
    var position: CLLocation { CLLocation(latitude: latitude, longitude: longitude) }
}
