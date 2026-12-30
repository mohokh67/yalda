import Foundation

/// A point on Earth that the user wants data for.
public struct Place: Codable, Hashable, Sendable {
    public let name: String
    /// Degrees north of the equator.
    public let latitude: Double
    /// Degrees east of Greenwich.
    public let longitude: Double
    public let timeZone: TimeZone

    public init(name: String, latitude: Double, longitude: Double, timeZone: TimeZone) {
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
        self.timeZone = timeZone
    }
}
