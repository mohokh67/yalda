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
    mutating func add(reference: [Double], calculated: [Double], label: String, decidesResult: Bool) {
        let details = "\(event), \(label): reference \(reference), calculated \(calculated)"
        guard reference.count == calculated.count else {
            results.append(Result(difference: nil, label: label, decidesResult: decidesResult, details: details))
            return
        }
        for (expected, actual) in zip(reference, calculated) {
            results.append(Result(
                difference: abs(expected - actual), label: label, decidesResult: decidesResult, details: details
            ))
        }
    }

    mutating func add(reference: [Date], calculated: [Date], label: String, decidesResult: Bool) {
        add(
            reference: reference.map(\.timeIntervalSince1970),
            calculated: calculated.map(\.timeIntervalSince1970),
            label: label,
            decidesResult: decidesResult
        )
    }

    /// For an event that occurs one time or not at all.
    mutating func add(reference: Date?, calculated: Date?, label: String, decidesResult: Bool) {
        add(
            reference: [reference].compactMap(\.self),
            calculated: [calculated].compactMap(\.self),
            label: label,
            decidesResult: decidesResult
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
        guard let worst = results.max(by: { ($0.difference ?? .infinity) < ($1.difference ?? .infinity) }) else {
            return "not applicable"
        }
        guard let difference = worst.difference else {
            return "different number of events (\(worst.label))"
        }
        return "\(String(format: "%.1f", difference)) \(unit) (\(worst.label); \(results.count) compared)"
    }
}
