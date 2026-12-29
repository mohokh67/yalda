import Foundation
import Testing

/// One saved answer of the USNO service "Complete Sun and Moon Data for One Day".
struct USNODay: Decodable {
    struct Response: Decodable { let properties: Properties }
    struct Properties: Decodable { let data: SkyData }

    struct SkyData: Decodable {
        /// Hours east of Greenwich. USNO uses one offset for the full day.
        let tz: Double
        /// Percent of the Moon that is lit at noon, for example "45%".
        let fracillum: String
        let sundata: [Phenomenon]
        let moondata: [Phenomenon]
    }

    struct Phenomenon: Decodable {
        let phen: String
        /// Local time, rounded to the minute. `nil` for a note such as "Object continuously above the Horizon".
        let time: String?
    }

    let place: String
    let date: String
    let response: Response

    var data: SkyData { response.properties.data }

    /// The 24 hours that USNO searched.
    var period: DateInterval {
        get throws { DateInterval(start: try instant("00:00"), duration: 86_400) }
    }

    var illumination: Double {
        get throws { try #require(Double(data.fracillum.dropLast())) }
    }

    func times(of phenomenon: String, in list: KeyPath<SkyData, [Phenomenon]>) throws -> [Date] {
        try data[keyPath: list].filter { $0.phen == phenomenon }.map { try instant(#require($0.time)) }
    }

    private func instant(_ time: String) throws -> Date {
        try Date("\(date)T\(time):00Z", strategy: .iso8601).addingTimeInterval(-data.tz * 3600)
    }
}

func compareWithUSNO(
    _ event: String,
    phenomenon: String,
    in list: KeyPath<USNODay.SkyData, [USNODay.Phenomenon]>,
    sourceLocation: SourceLocation = #_sourceLocation,
    calculate: (TestCases.Place, DateInterval) -> [Date]
) throws {
    var comparison = Comparison(event: event)
    for day in try Reference.json("usno-days.json", as: [USNODay].self) {
        let place = try Reference.place(named: day.place)
        comparison.add(
            reference: try day.times(of: phenomenon, in: list),
            calculated: calculate(place, try day.period),
            label: "\(day.place) \(day.date)",
            decidesResult: place.decidesResult
        )
    }
    comparison.check(sourceLocation: sourceLocation)
}
