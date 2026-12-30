import CoreLocation
import SkyReports

/// A Place in the list of the user. The app and the widgets read the same list, and only the app changes it.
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

    /// A tap on a widget opens the app with this link. iOS gives it to the app of the widget without a registered
    /// scheme, so other apps cannot use it.
    var link: URL { URL(string: "yalda://place/\(id)")! }

    static func id(in link: URL) -> ID { link.lastPathComponent }
}

extension [SavedPlace] {
    /// The storage of the App Group. Its name comes from `Config/Yalda.xcconfig`.
    private static var defaults: UserDefaults {
        let group = Bundle.main.object(forInfoDictionaryKey: "AppGroup") as! String
        return UserDefaults(suiteName: group)!
    }
    private static let key = "places"
    /// A list with only Current Location, when a widget found a newer position than the app. It is not in the list of
    /// the app, because two processes that write one list can remove a Place that the other one added.
    private static let foundByWidgetKey = "current-location-found-by-widget"

    /// Reads the list from the phone, with the last known position of Current Location.
    static func load() -> [SavedPlace] {
        let found = load(foundByWidgetKey).first
        return load(key).map { $0.isCurrentLocation ? found ?? $0 : $0 }
    }

    /// A damaged Place does not remove the other ones.
    private static func load(_ key: String) -> [SavedPlace] {
        guard let data = defaults.data(forKey: key) else { return [] }
        let rows = try? JSONDecoder().decode([Row].self, from: data)
        return rows?.compactMap(\.place) ?? []
    }

    /// Only the app calls this.
    func save() {
        save(Self.key)
        Self.defaults.removeObject(forKey: Self.foundByWidgetKey)
    }

    /// Only a widget calls this.
    static func saveFoundByWidget(_ currentLocation: SavedPlace) {
        // The user can delete Current Location while the widget waits for the position.
        guard load(key).contains(where: \.isCurrentLocation) else { return }
        [currentLocation].save(foundByWidgetKey)
    }

    private func save(_ key: String) {
        // A list of strings and numbers always has a JSON form.
        Self.defaults.set(try! JSONEncoder().encode(self), forKey: key)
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
    /// Current Location at a new position.
    ///
    /// - Parameter known: The last known one. At the same position, its name and time zone are correct, also without
    ///   internet. At a new position there is no name, and the time zone is the one of the phone. It is correct,
    ///   because the phone is there now.
    init(currentLocationAt position: CLLocation, known: Place?) {
        if let known, known.name != nil, known.isNear(position) {
            self = known
        } else {
            self.init(name: nil, at: position, timeZone: .current)
        }
    }

    init(name: String?, at position: CLLocation, timeZone: TimeZone) {
        self.init(
            name: name, latitude: position.coordinate.latitude, longitude: position.coordinate.longitude,
            timeZone: timeZone
        )
    }

    var position: CLLocation { CLLocation(latitude: latitude, longitude: longitude) }

    /// Whether it is less than 1 km away. The times there are usually only some seconds different.
    func isNear(_ position: CLLocation) -> Bool { self.position.distance(from: position) < 1_000 }
}
