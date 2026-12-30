import CoreLocation

/// Asks the phone one time where it is.
@MainActor final class PositionRequest: NSObject {
    /// `nil` when the phone gives no position, or when the user did not let widgets use it. A widget cannot ask for
    /// this permission.
    static func position() async -> CLLocation? {
        await PositionRequest().find()
    }

    private let manager = CLLocationManager()
    private var answer: CheckedContinuation<CLLocation?, Never>?

    private func find() async -> CLLocation? {
        guard manager.isAuthorizedForWidgetUpdates else { return nil }
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        manager.delegate = self
        // iOS can give no answer when the user did not see the widget for some time. It must then show the known Place.
        let timeLimit = Task {
            try await Task.sleep(for: .seconds(10))
            finish(nil)
        }
        defer { timeLimit.cancel() }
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
        finish(nil)
    }
}
