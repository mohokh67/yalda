import CoreLocation
import MapKit
import Observation
import SkyReports

/// Finds Current Location and keeps it up to date in the list. It gets one position at a time, and only while the
/// app is open. The phone saves only the last position.
@Observable
final class CurrentLocationFinder: NSObject {
    /// Why there is no new position. The list then keeps the last known one.
    enum Problem {
        /// The user did not give permission to this app.
        case notAllowed
        /// A rule on this phone, such as in Screen Time, does not let the user give permission.
        case restricted
        /// Location Services are off for all apps.
        case servicesOff
        /// The phone does not know where it is.
        case notFound
    }

    private(set) var problem: Problem?
    /// The user selected Current Location, and there is no position yet.
    private(set) var isSearching = false

    @ObservationIgnored private let store: PlaceStore
    @ObservationIgnored private let manager = CLLocationManager()
    /// The search adds Current Location to the list, because it was not there.
    @ObservationIgnored private var isAdding = false
    /// The Place on the screen when the search started.
    @ObservationIgnored private var startID: SavedPlace.ID?
    /// Whether Core Location did not answer yet. After a good answer, it can also send a failure for the same request.
    @ObservationIgnored private var isWaiting = false

    init(store: PlaceStore) {
        self.store = store
        super.init()
        // Some kilometers change the times by seconds.
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        manager.delegate = self
    }

    /// Adds Current Location to the list and shows it, or gets a new position if it is in the list. Only this asks
    /// for permission, so call it only when the user selects Current Location.
    func select() {
        isSearching = true
        isAdding = store.currentLocation == nil
        startID = store.selectedID
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else {
            findPosition()
        }
    }

    /// Gets a new position if Current Location is in the list.
    func update() {
        if !isSearching, store.currentLocation != nil { findPosition() }
    }

    private var isAllowed: Bool { [.authorizedWhenInUse, .authorizedAlways].contains(manager.authorizationStatus) }

    private func findPosition() {
        switch manager.authorizationStatus {
        case _ where isAllowed:
            isWaiting = true
            manager.requestLocation()
        case .restricted:
            stop(.restricted)
        case .denied:
            Task { stop(await Self.areServicesOn() ? .notAllowed : .servicesOff) }
        default:
            // The user gave permission for one time only.
            stop(.notAllowed)
        }
    }

    private func stop(_ problem: Problem?) {
        (isWaiting, isSearching) = (false, false)
        self.problem = problem
    }

    /// The answer can take some time, so it must not come on the main thread.
    @concurrent private static func areServicesOn() async -> Bool {
        CLLocationManager.locationServicesEnabled()
    }

    private func found(_ position: CLLocation) {
        let isNew = isSearching && isAdding
        stop(nil)
        // At the same position, the saved name and time zone are correct, also without internet.
        let known = store.currentLocation.flatMap {
            $0.name != nil && $0.isNear(position) ? $0 : nil
        }
        // Until the name comes, the time zone is the one of the phone. It is correct, because the phone is there now.
        let place = known ?? Place(name: nil, at: position, timeZone: .current)
        // The answer can take some seconds. If the user selected a different Place in that time, that one stays.
        if isNew { store.add(SavedPlace(currentLocation: place), isShown: store.selectedID == startID) }
        store.updateCurrentLocation(place)
        if known == nil { Task { await findName(of: place) } }
    }

    /// Asks Apple for the name and the time zone. Without internet, there is no answer. The next update then tries again.
    private func findName(of place: Place) async {
        guard let item = try? await MKReverseGeocodingRequest(location: place.position)?.mapItems.first,
              let address = item.addressRepresentations,
              // On the sea, there is no city, but a name such as "North Atlantic Ocean".
              let name = [address.cityName, address.cityWithContext].compactMap({ $0 }).first(where: { !$0.isEmpty }),
              // The phone can be at a new position when the answer comes.
              store.currentLocation == place
        else { return }
        store.updateCurrentLocation(Place(name: name, at: place.position, timeZone: item.timeZone ?? place.timeZone))
    }
}

extension CurrentLocationFinder: @MainActor CLLocationManagerDelegate {
    /// Core Location also calls this at the start of the app.
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        // The question is on the screen.
        if isSearching, manager.authorizationStatus == .notDetermined { return }
        if isSearching || store.currentLocation != nil {
            findPosition()
        } else {
            // The user changed the permission or Location Services in Settings.
            problem = nil
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let position = locations.last { found(position) }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        guard isWaiting else { return }
        // When the user changes the permission during the search, `findPosition` knows the reason.
        if isAllowed { stop(.notFound) } else { findPosition() }
    }
}

private extension Place {
    init(name: String?, at position: CLLocation, timeZone: TimeZone) {
        self.init(
            name: name, latitude: position.coordinate.latitude, longitude: position.coordinate.longitude,
            timeZone: timeZone
        )
    }
}
