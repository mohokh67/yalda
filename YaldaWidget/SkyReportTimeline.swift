import SkyReports
import WidgetKit

/// What a widget shows from one moment until the date of the next entry.
struct SkyReportEntry: TimelineEntry {
    let date: Date
    /// `nil` when the user has no Place.
    let place: SavedPlace?
    let report: SkyReport

    init(place: SavedPlace?, date: Date) {
        (self.place, self.date) = (place, date)
        report = SkyReport(place: place?.place, day: date, now: date, phoneTimeZone: .autoupdatingCurrent)
    }
}

/// Prepares the entries of a widget on the phone, so that it stays correct without internet and without the app.
struct SkyReportTimeline: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> SkyReportEntry {
        SkyReportEntry(place: PlaceSelection().savedPlace(), date: .now)
    }

    func snapshot(for selection: PlaceSelection, in context: Context) -> SkyReportEntry {
        SkyReportEntry(place: selection.savedPlace(), date: .now)
    }

    func timeline(for selection: PlaceSelection, in context: Context) async -> Timeline<SkyReportEntry> {
        var place = selection.savedPlace()
        if let known = place, known.isCurrentLocation, let position = await PositionRequest.position() {
            let found = SavedPlace(currentLocation: Place(currentLocationAt: position, known: known.place))
            // The next time, the phone can give no position. This is then the last known one.
            [SavedPlace].saveFoundByWidget(found)
            place = found
        }
        return Self.timeline(for: place, from: .now)
    }

    /// The entries for 7 days. iOS gets new ones at the first change, some hours later. If it is late, or if it does
    /// not run the widget for some days, the other entries keep the widget correct.
    static func timeline(for place: SavedPlace?, from now: Date) -> Timeline<SkyReportEntry> {
        let entries = sequence(first: SkyReportEntry(place: place, date: now)) { entry in
            entry.report.outOfDateAt.map { SkyReportEntry(place: place, date: $0) }
        }
        let week = Array(entries.prefix { $0.date < now + 7 * 24 * 3600 })
        return Timeline(entries: week, policy: week.first?.report.outOfDateAt.map { .after($0) } ?? .atEnd)
    }
}
