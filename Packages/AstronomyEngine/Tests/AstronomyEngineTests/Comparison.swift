import Foundation
import Testing

/// Compares the reference values with the calculated values for one type of event.
struct Comparison {
    /// The limit of issue #2 for the difference of a time, in seconds.
    static let timeLimit = 120.0

    let event: String
    let limit: Double
    let unit: String

    private var results: [Result] = []

    init(event: String, limit: Double = timeLimit, unit: String = "s") {
        self.event = event
        self.limit = limit
        self.unit = unit
    }

    private struct Result {
        /// `nil` when the two sources do not agree on how many events there are.
        let difference: Double?
        let label: String
        let decidesResult: Bool
        let details: String
    }

    /// A day can have no event, one event or more than one, so both sides are lists.
    ///
    /// - Parameter place: `nil` for an event that is the same for all Places.
    mutating func add(reference: [Double], calculated: [Double], place: TestCases.Place?, date: String) {
        let label = [place?.name, date].compactMap(\.self).joined(separator: " ")
        let decidesResult = place?.decidesResult ?? true
        let details = "\(event), \(label): reference \(reference), calculated \(calculated)"
        guard reference.count == calculated.count else {
            results.append(Result(difference: nil, label: label, decidesResult: decidesResult, details: details))
            return
        }
        for (expected, actual) in zip(reference, calculated) {
            results.append(
                Result(
                    difference: abs(expected - actual), label: label, decidesResult: decidesResult, details: details
                ))
        }
    }

    mutating func add(reference: [Date], calculated: [Date], place: TestCases.Place?, date: String) {
        add(
            reference: reference.map(\.timeIntervalSince1970),
            calculated: calculated.map(\.timeIntervalSince1970),
            place: place,
            date: date
        )
    }

    /// For an event that occurs one time or not at all.
    mutating func add(reference: Date?, calculated: Date?, place: TestCases.Place?, date: String) {
        add(
            reference: [reference].compactMap(\.self),
            calculated: [calculated].compactMap(\.self),
            place: place,
            date: date
        )
    }

    /// Prints the largest differences, and fails the test for each result over the limit.
    func check(sourceLocation: SourceLocation = #_sourceLocation) {
        let deciding = results.filter(\.decidesResult)
        let reportOnly = results.filter { !$0.decidesResult }
        print("DIFFERENCE | \(event) | \(largest(of: deciding)) | \(largest(of: reportOnly)) |")

        #expect(!deciding.isEmpty, "\(event): nothing was compared", sourceLocation: sourceLocation)
        for result in deciding {
            #expect(
                (result.difference ?? .infinity) <= limit,
                "\(result.details)",
                sourceLocation: sourceLocation
            )
        }
    }

    private func largest(of results: [Result]) -> String {
        if results.isEmpty { return "not applicable" }

        var parts: [String] = []
        let measured = results.compactMap { result in result.difference.map { (difference: $0, label: result.label) } }
        if let worst = measured.max(by: { $0.difference < $1.difference }) {
            let value = String(format: "%.1f", worst.difference)
            parts.append("\(value) \(unit) (\(worst.label); \(measured.count) compared)")
        }
        let mismatches = results.filter { $0.difference == nil }.map(\.label)
        if !mismatches.isEmpty {
            parts.append("different number of events: \(mismatches.joined(separator: ", "))")
        }
        return parts.joined(separator: "; ")
    }
}
