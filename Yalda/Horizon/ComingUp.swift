import SkyReports
import SwiftUI

/// The next Full Moon, Solstice, Yalda Night and eclipses. With no Place, the Full Moon is already below the large Moon.
struct ComingUp: View {
    let report: SkyReport
    let sky: SkyColors

    var body: some View {
        let hasPlace = report.sun != nil
        let next = report.comingUp()
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 2) {
                Text(hasPlace ? "Coming up" : "Coming up worldwide")
                    .font(.title3.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                if !report.isToday {
                    Text("From \(report.day.start, format: .dateTime.day().month(.wide).year())").font(.footnote)
                }
                if !hasPlace {
                    Text("You can see an eclipse from only a part of the Earth.").font(.footnote)
                }
            }
            if hasPlace {
                ComingEvent(name: "Full Moon") {
                    FullMoonPicture(isUpsideDown: report.moon.isUpsideDown)
                } details: {
                    DayAndTime(time: report.moon.nextFullMoon)
                }
            }
            ComingEvent(name: "Solstice") {
                SunPicture()
            } details: {
                DayAndTime(time: next.solstice.time)
                Text(next.solstice.effect.text).font(.footnote)
            }
            ComingEvent(name: "Yalda Night") {
                PomegranatePicture()
            } details: {
                // Noon is on this date in each time zone.
                Text(next.yaldaNight.noon(in: report.timeZone), format: .dateTime.day().month(.wide).year())
                Text("Persians celebrate the longest night of the year").font(.footnote)
            }
            ComingEvent(name: "Solar Eclipse") {
                SolarEclipsePicture(kind: next.solarEclipse.kind)
            } details: {
                EclipseDetails(eclipse: next.solarEclipse, isSolar: true)
            }
            ComingEvent(name: "Lunar Eclipse") {
                LunarEclipsePicture(kind: next.lunarEclipse.kind, isUpsideDown: report.moon.isUpsideDown)
            } details: {
                EclipseDetails(eclipse: next.lunarEclipse, isSolar: false)
            }
        }
        .foregroundStyle(sky.groundInk)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, HorizonScreen.sideMargin)
    }
}

/// A small picture, the name of the event, and its date and details.
private struct ComingEvent<Picture: View, Details: View>: View {
    let name: LocalizedStringKey
    @ViewBuilder let picture: Picture
    @ViewBuilder let details: Details

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        // Very large text needs the full width.
        let layout =
            textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 14))
        layout {
            picture
                .frame(width: 40, height: 40)
                // The text next to the picture says the same.
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.headline)
                details.font(.subheadline)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// When a person can see the eclipse and what they see, and why it starts late or ends early.
private struct EclipseDetails: View {
    let eclipse: SkyReport.Eclipse
    let isSolar: Bool

    @Environment(\.timeZone) private var timeZone

    var body: some View {
        let period = DatedPeriodText(eclipse.period, in: timeZone)
        Text(period.visible).accessibilityLabel(period.spoken)
        Group {
            kindAndCoverage
            if eclipse.startsAtRise {
                Text(isSolar ? "The Sun rises during the eclipse" : "The Moon rises during the eclipse")
            }
            if eclipse.endsAtSet {
                Text(isSolar ? "The Sun sets during the eclipse" : "The Moon sets during the eclipse")
            }
        }
        .font(.footnote)
    }

    private var kindAndCoverage: Text {
        let kind = String(localized: eclipse.kind.name)
        guard let coverage = eclipse.coverage else { return Text(verbatim: kind) }
        let part = coverage == 0 ? String(localized: "less than 1%") : String(localized: "\(coverage)%")
        let time = Text(eclipse.maximum, format: .dateTime.hour().minute())
        return isSolar
            ? Text("\(kind), \(part) of the Sun covered at \(time)")
            : Text("\(kind), \(part) of the Moon covered at \(time)")
    }
}

private extension SkyReport.Eclipse.Kind {
    var name: LocalizedStringResource {
        switch self {
        case .partial: "Partial"
        case .annular: "Annular"
        case .total: "Total"
        }
    }
}

private extension SkyReport.Solstice.Effect {
    var text: LocalizedStringKey {
        switch self {
        case .longestDaylight: "Longest Daylight of the year"
        case .shortestDaylight: "Shortest Daylight of the year"
        case .sunFarthestNorth: "The Sun is farthest north"
        case .sunFarthestSouth: "The Sun is farthest south"
        }
    }
}
