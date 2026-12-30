import SkyReports
import SwiftUI

extension SkyReport.NextEvent {
    /// Whether the user needs its date, because it is more than one day away.
    var isFarAway: Bool { daysFromToday > 1 }

    var title: LocalizedStringResource {
        switch (kind, daysFromToday) {
        case (.sunrise, 0): "Sunrise"
        case (.sunset, 0): "Sunset"
        case (.sunrise, 1): "Sunrise tomorrow"
        case (.sunset, 1): "Sunset tomorrow"
        case (.sunrise, _): "Next Sunrise"
        case (.sunset, _): "Next Sunset"
        }
    }
}

extension SkyReport.AllDay {
    var text: LocalizedStringResource {
        switch self {
        case .polarNight: "Sun stays down all day"
        case .midnightSun: "Sun stays up all day"
        }
    }
}

extension SkyReport.Moon.Phase {
    var name: LocalizedStringResource {
        switch self {
        case .newMoon: "New Moon"
        case .waxingCrescent: "Waxing Crescent"
        case .firstQuarter: "First Quarter"
        case .waxingGibbous: "Waxing Gibbous"
        case .fullMoon: "Full Moon"
        case .waningGibbous: "Waning Gibbous"
        case .lastQuarter: "Last Quarter"
        case .waningCrescent: "Waning Crescent"
        }
    }
}

extension SkyReport {
    /// Such as "Tokyo time, 9 hours ahead of your iPhone". `nil` when the clocks show the same time.
    func timeDifferenceText(at place: SavedPlace) -> Text? {
        guard timeDifference != 0 else { return nil }
        let length = abs(timeDifference).hoursAndMinutesInWords
        return timeDifference > 0
            ? Text("\(place.name) time, \(length) ahead of your iPhone")
            : Text("\(place.name) time, \(length) behind your iPhone")
    }
}

/// The Moon Phase, with the Illumination below it.
struct MoonPhaseName: View {
    let moon: SkyReport.Moon
    let alignment: HorizontalAlignment
    let font: Font
    let detailsFont: Font
    var hasIllumination = true

    var body: some View {
        VStack(alignment: alignment, spacing: 1) {
            Text(moon.phase.name)
                .font(font)
                .accessibilityLabel(Text("Moon Phase, \(String(localized: moon.phase.name))"))
            if hasIllumination {
                Text("\(moon.illumination)% lit").font(detailsFont)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
