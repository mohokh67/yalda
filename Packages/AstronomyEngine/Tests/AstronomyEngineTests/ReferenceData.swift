import Foundation
import Testing

/// The Places and days that the tests check. See `Reference/test-cases.json`.
struct TestCases: Decodable {
    struct Place: Decodable {
        let name: String
        let latitude: Double
        let longitude: Double
        let timeZone: String
        /// `false` for Tromsø: its differences are reported, but they do not decide the result.
        let decidesResult: Bool
    }

    let places: [Place]
}

/// Reads the saved reference values. The tests never use the network.
enum Reference {
    static let places: [TestCases.Place] = {
        do {
            return try json("test-cases.json", as: TestCases.self).places
        } catch {
            fatalError("Cannot read test-cases.json: \(error)")
        }
    }()

    static func place(named name: String) throws -> TestCases.Place {
        try #require(places.first { $0.name == name })
    }

    static func json<Value: Decodable>(_ file: String, as type: Value.Type) throws -> Value {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(type, from: data(file))
    }

    static func text(_ file: String) throws -> String {
        String(decoding: try data(file), as: UTF8.self)
    }

    private static func data(_ file: String) throws -> Data {
        let folder = try #require(Bundle.module.resourceURL)
        return try Data(contentsOf: folder.appending(path: "Reference/\(file)"))
    }
}
