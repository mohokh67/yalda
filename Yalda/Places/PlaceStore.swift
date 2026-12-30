import Foundation
import Observation
import SkyReports

/// The saved Place. It stays on the phone.
@Observable
final class PlaceStore {
    private(set) var place: Place?
    private let defaults: UserDefaults

    private static let key = "place"

    /// - Parameter defaults: An app group makes the same storage available to widgets.
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        place = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(Place.self, from: $0) }
    }

    func save(_ place: Place) throws {
        defaults.set(try JSONEncoder().encode(place), forKey: Self.key)
        self.place = place
    }
}
