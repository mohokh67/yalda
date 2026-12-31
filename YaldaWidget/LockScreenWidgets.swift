import SkyReports
import SwiftUI
import WidgetKit

// The widgets of the Lock Screen. iOS shows them in one color, which it selects from the wallpaper, and it does not
// change the size of their text.

/// The Next Event with its time. It has only the wide size, because a smaller one has no room for the Place and the time
/// difference. The user could then read the time as a time of the phone.
struct NextEventWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "NextEvent", intent: PlaceSelection.self, provider: SkyReportTimeline()) { entry in
            NextEventWidgetView(entry: entry)
                .containerBackground(for: .widget) {}
                .widgetURL(entry.place?.link)
        }
        .configurationDisplayName("Next Event")
        .description("The next Sunrise or Sunset for one place.")
        .supportedFamilies([.accessoryRectangular])
    }
}

struct NextEventWidgetView: View {
    let entry: SkyReportEntry

    var body: some View {
        Group {
            if let place = entry.place, let sun = entry.report.sun {
                VStack(alignment: .leading, spacing: 0) {
                    PlaceName(place: place, report: entry.report).font(.caption)
                    Group {
                        NextEventText(sun: sun, timeFont: .title.weight(.medium))
                        if sun.allDay != nil { AllDayEnd(sun: sun, isInOneLine: true).font(.caption) }
                    }
                    // For a Polar Night and Midnight Sun, because their texts are long. The time has its own value.
                    .minimumScaleFactor(0.7)
                }
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                MoonWithText(moon: entry.report.moon, note: "Add a place")
            }
        }
        // `Text` shows times in the time zone of the environment.
        .environment(\.timeZone, entry.report.timeZone)
    }
}

/// The Moon now. With a Place, the picture is as a person there sees it.
struct MoonPhaseWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "MoonPhase", intent: PlaceSelection.self, provider: SkyReportTimeline()) { entry in
            MoonPhaseWidgetView(moon: entry.report.moon)
                .containerBackground(for: .widget) {}
                .widgetURL(entry.place?.link)
        }
        .configurationDisplayName("Moon Phase")
        .description("Moon Phase and Illumination. It works without a place too.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular])
    }
}

struct MoonPhaseWidgetView: View {
    let moon: SkyReport.Moon

    @Environment(\.widgetFamily) private var family

    var body: some View {
        if family == .accessoryCircular {
            VStack(spacing: 0) {
                MoonPicture(phaseAngle: moon.phaseAngle, isUpsideDown: moon.isUpsideDown)
                Text("\(moon.illumination)%").font(.caption.weight(.semibold))
            }
            .accessibilityRepresentation {
                MoonPhaseName(moon: moon, alignment: .center, font: .headline, detailsFont: .caption)
            }
        } else {
            MoonWithText(moon: moon)
        }
    }
}

/// The Moon in the wide size, with the Moon Phase next to it.
private struct MoonWithText: View {
    let moon: SkyReport.Moon
    /// In the place of the Illumination.
    var note: LocalizedStringKey?

    var body: some View {
        HStack(spacing: 8) {
            MoonPicture(phaseAngle: moon.phaseAngle, isUpsideDown: moon.isUpsideDown).frame(maxWidth: 50)
            VStack(alignment: .leading, spacing: 0) {
                MoonPhaseName(
                    moon: moon, alignment: .leading, font: .headline, detailsFont: .caption, hasIllumination: note == nil
                )
                if let note { Text(note).font(.caption) }
            }
            // The name of a Moon Phase can need two lines.
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
