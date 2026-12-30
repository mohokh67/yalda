import MapKit
import Observation
import SkyReports

/// Finds a Place by city, postcode or address with MapKit. This needs internet.
@Observable
final class PlaceSearch: NSObject {
    enum Status {
        /// The user typed nothing.
        case idle
        case searching
        /// The list is empty when no Place matches the text.
        case found([MKLocalSearchCompletion])
        case notAvailable
    }

    private(set) var status = Status.idle
    @ObservationIgnored private let completer = MKLocalSearchCompleter()

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = .address
    }

    func search(for text: String) {
        let text = text.trimmingCharacters(in: .whitespaces)
        // With the same text as before, the completer does not search again, so "Try again" needs this.
        completer.queryFragment = ""
        completer.queryFragment = text
        if text.isEmpty {
            status = .idle
        } else if case .found(let suggestions) = status, !suggestions.isEmpty {
            // Keep the old suggestions until the new ones come, so that the list does not flicker.
        } else {
            status = .searching
        }
    }

    func place(for suggestion: MKLocalSearchCompletion) async throws -> SavedPlace {
        let response = try await MKLocalSearch(request: MKLocalSearch.Request(completion: suggestion)).start()
        guard let item = response.mapItems.first, let timeZone = item.timeZone else {
            throw MKError(.placemarkNotFound)
        }
        let place = Place(
            name: item.name ?? suggestion.title,
            latitude: item.location.coordinate.latitude,
            longitude: item.location.coordinate.longitude,
            timeZone: timeZone
        )
        return SavedPlace(place, region: suggestion.subtitle.isEmpty ? nil : suggestion.subtitle)
    }
}

extension PlaceSearch: MKLocalSearchCompleterDelegate {
    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        // A late answer must not replace the empty state after the user deletes the text.
        if case .idle = status { return }
        status = .found(completer.results)
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error) {
        if case .idle = status { return }
        status = .notAvailable
    }
}
