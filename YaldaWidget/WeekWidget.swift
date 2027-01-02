import SkyReports
import SwiftUI
import WidgetKit

/// Sunrise, Daylight, Sunset and the Moon of Today and the 6 days after it, as in the list of the main screen.
struct WeekWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "Week", intent: PlaceSelection.self, provider: WeekTimeline()) { entry in
            WeekWidgetView(entry: entry)
                .normalLines()
                .containerBackground(for: .widget) { WeekWidgetBackground(today: entry.today) }
                .widgetURL(entry.today.place?.link)
        }
        .configurationDisplayName("Week")
        .description("Sunrise, Daylight, Sunset and the Moon Phase for the next 7 days.")
        .supportedFamilies([.systemLarge])
        // The horizon goes from one edge to the other.
        .contentMarginsDisabled()
    }
}

struct WeekEntry: TimelineEntry {
    let today: SkyReportEntry
    /// The reports of Today and the 6 days after it.
    let week: [SkyReport]

    var date: Date { today.date }
}

/// The entries of `SkyReportTimeline` that change this widget, with the reports of the week.
struct WeekTimeline: AppIntentTimelineProvider {
    private let reports = SkyReportTimeline()

    func placeholder(in context: Context) -> WeekEntry { entry(for: reports.placeholder(in: context)) }

    func snapshot(for selection: PlaceSelection, in context: Context) -> WeekEntry {
        entry(for: reports.snapshot(for: selection, in: context))
    }

    func timeline(for selection: PlaceSelection, in context: Context) async -> Timeline<WeekEntry> {
        let timeline = await reports.timeline(for: selection, in: context)
        var entries: [WeekEntry] = []
        for today in timeline.entries {
            // The week changes only with the day.
            if let last = entries.last, last.today.report.day == today.report.day {
                if looksTheSame(last.today, today) { continue }
                entries.append(WeekEntry(today: today, week: last.week))
            } else {
                entries.append(entry(for: today))
            }
        }
        return Timeline(entries: entries, policy: timeline.policy)
    }

    /// Compares two entries of the same Place and the same day. Most entries are only for a new Illumination, which this
    /// widget shows only when there is no Place. iOS draws all entries at once and stops a widget after 30 seconds.
    private func looksTheSame(_ one: SkyReportEntry, _ other: SkyReportEntry) -> Bool {
        one.place != nil && one.report.sun?.nextEvent?.time == other.report.sun?.nextEvent?.time
            && one.report.timeDifference == other.report.timeDifference
    }

    private func entry(for today: SkyReportEntry) -> WeekEntry {
        let report = today.report
        // Noon, and not the present moment, so that the Moon of each row is the one at noon.
        let week = SkyReport.nextDays(
            7, place: today.place?.place, now: report.date.noon(in: report.timeZone), phoneTimeZone: .autoupdatingCurrent
        )
        return WeekEntry(today: today, week: week)
    }
}

struct WeekWidgetView: View {
    let entry: WeekEntry

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.showsWidgetContainerBackground) private var hasBackground

    static let skyHeight: CGFloat = 44

    var body: some View {
        let sky = SkyColors(entry.today, scheme: scheme)
        let (skyInk, groundInk) = sky.inks(hasBackground: hasBackground)
        if let place = entry.today.place {
            let columns = WeekColumns(entry.week)
            VStack(spacing: 0) {
                PlaceName(place: place, report: entry.today.report)
                    .font(.subheadline.weight(.semibold))
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .frame(height: Self.skyHeight)
                    .foregroundStyle(skyInk)
                    .horizonLine(groundInk)
                FittingText {
                    VStack(spacing: 0) {
                        ForEach(entry.week, id: \.day.start) {
                            WeekRow(report: $0, columns: columns, hasBar: !textSize.isTooLargeForPicture)
                                .frame(maxHeight: .infinity)
                        }
                    }
                }
                // Larger text never fits, and it takes time to find that out.
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .padding(.horizontal, textSize.isTooLargeForPicture ? 12 : 16)
                .padding(.top, 6)
                .padding(.bottom, 12)
                .foregroundStyle(groundInk)
            }
        } else {
            NoPlace(moon: entry.today.report.moon, hasBackground: hasBackground)
                .environment(\.timeZone, entry.today.report.timeZone)
        }
    }
}

/// A strip of sky above the ground.
struct WeekWidgetBackground: View {
    let today: SkyReportEntry

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let sky = SkyColors(today, scheme: scheme)
        if today.place == nil {
            NoPlace.Background(sky: sky)
        } else {
            VStack(spacing: 0) {
                sky.gradient(middleLocation: 0.85).frame(height: WeekWidgetView.skyHeight)
                sky.ground.color
            }
        }
    }
}
