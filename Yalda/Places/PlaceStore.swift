import Foundation
import Observation
import SkyReports

/// The saved Place. It stays on the phone.
@Observable
final class PlaceStore {
    private(set) var place: Place?

    private static let key = "place"

    init() {
        place = UserDefaults.standard.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(Place.self, from: $0) }
    }

    func save(_ place: Place) throws {
        UserDefaults.standard.set(try JSONEncoder().encode(place), forKey: Self.key)
        self.place = place
    }
}
