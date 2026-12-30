import CoreLocation

/// Asks the phone one time where it is.
@MainActor final class PositionRequest: NSObject {
    /// `nil` when the user did not let widgets use the position. A widget cannot ask for this permission.
    static func position() async -> CLLocation? {
        await PositionRequest().find()
    }

    private let manager = CLLocationManager()
    private var answer: CheckedContinuation<CLLocation?, Never>?

    private func find() async -> CLLocation? {
        guard manager.isAuthorizedForWidgetUpdates else { return nil }
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        manager.delegate = self
        return await withCheckedContinuation {
            answer = $0
            manager.requestLocation()
        }
    }

    private func finish(_ position: CLLocation?) {
        // After a position, Core Location can also send an error for the same request.
        answer?.resume(returning: position)
        answer = nil
    }
}

extension PositionRequest: @MainActor CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        finish(locations.last)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        // The last position that the phone knows. It can be newer than the one that the app saved.
        finish(manager.location)
    }
}
