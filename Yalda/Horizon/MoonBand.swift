import SkyReports
import SwiftUI

/// The Moon on this day at the Place: a strip of night sky, also in light mode.
struct MoonBand: View {
    let moon: SkyReport.Moon
    let sky: SkyColors

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 18))
            : AnyLayout(HStackLayout(spacing: 22))
        layout {
            MoonDisc(moon: moon, size: 132)
            VStack(alignment: .leading, spacing: 12) {
                MoonPhaseName(moon: moon, alignment: .leading, font: .title3.weight(.semibold), detailsFont: .subheadline)
                if let riseAndSet = moon.riseAndSet {
                    MoonriseAndMoonset(riseAndSet: riseAndSet)
                }
                NextTime(name: "Next Full Moon", time: moon.nextFullMoon, alignment: .leading)
            }
            // Next to the picture, a long date needs two lines. Without this, its end can be cut off.
            .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, HorizonScreen.sideMargin)
        .padding(.vertical, 28)
        .background(LinearGradient(colors: sky.moonBand.map(\.color), startPoint: .top, endPoint: .bottom))
    }
}

/// The Moon in the sky when there is no Place. It is the same for all Places, so a new user sees it at once.
struct MoonHero: View {
    let moon: SkyReport.Moon

    var body: some View {
        VStack(spacing: 14) {
            MoonDisc(moon: moon, size: 236)
            MoonPhaseName(moon: moon, alignment: .center, font: .largeTitle.weight(.medium), detailsFont: .title3)
            NextTime(name: "Next Full Moon", time: moon.nextFullMoon, alignment: .center)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, HorizonScreen.sideMargin)
    }
}

/// The picture with its light in the night sky.
private struct MoonDisc: View {
    let moon: SkyReport.Moon
    let size: CGFloat

    var body: some View {
        MoonPicture(phaseAngle: moon.phaseAngle, isUpsideDown: moon.isUpsideDown)
            .frame(width: size, height: size)
            // A New Moon gives no light.
            .shadow(color: RGB(0xDCE6FF).color.opacity(0.4 * Double(moon.illumination) / 100), radius: size / 6)
    }
}

/// The Moon Phase, with the Illumination below it.
private struct MoonPhaseName: View {
    let moon: SkyReport.Moon
    let alignment: HorizontalAlignment
    let font: Font
    let detailsFont: Font

    var body: some View {
        VStack(alignment: alignment, spacing: 1) {
            Text(moon.phase.name)
                .font(font)
                .accessibilityLabel(Text("Moon Phase, \(String(localized: moon.phase.name))"))
            Text("\(moon.illumination)% lit").font(detailsFont)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// An event that can be on a different day, so its date is before its time.
private struct NextTime: View {
    let name: LocalizedStringKey
    let time: Date
    let alignment: HorizontalAlignment

    var body: some View {
        VStack(alignment: alignment, spacing: 1) {
            Text(name).font(.subheadline)
            Text(time, format: .moonDate)
                .font(.headline)
                .accessibilityLabel(Text(time, format: .spokenMoonDate))
        }
        .accessibilityElement(children: .combine)
    }
}

/// The two times of this day, or the reason why there is none and the time of the next one.
private struct MoonriseAndMoonset: View {
    let riseAndSet: SkyReport.Moon.RiseAndSet

    var body: some View {
        switch riseAndSet {
        case .risesOrSets(let moonrise, let moonset):
            VStack(alignment: .leading, spacing: 4) {
                row("Moonrise", moonrise)
                row("Moonset", moonset)
            }
        case .staysUp(let nextMoonset):
            allDay("Moon stays up all day", next: "Next Moonset", nextMoonset)
        case .staysDown(let nextMoonrise):
            allDay("Moon stays down all day", next: "Next Moonrise", nextMoonrise)
        }
    }

    private func row(_ name: LocalizedStringKey, _ event: SkyReport.Moon.Event) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            // On a small screen or with large text, the time goes below the name.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 12) { nameAndTime(name, event) }
                VStack(alignment: .leading, spacing: 1) { nameAndTime(name, event) }
            }
            if case .notOnThisDay(let time) = event {
                Text("Next: \(time, format: .moonDate)")
                    .font(.footnote)
                    .accessibilityLabel(Text("Next: \(time, format: .spokenMoonDate)"))
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func nameAndTime(_ name: LocalizedStringKey, _ event: SkyReport.Moon.Event) -> some View {
        ZStack(alignment: .leading) {
            // Both names have the width of the longer one, so the times are in one column.
            Text("Moonrise").hidden()
            Text("Moonset").hidden()
            Text(name)
        }
        .font(.subheadline)
        switch event {
        case .onThisDay(let time):
            Text(time, format: .dateTime.hour().minute()).font(.headline).monospacedDigit()
        case .notOnThisDay:
            Text("None today").font(.headline)
        }
    }

    private func allDay(_ text: LocalizedStringKey, next name: LocalizedStringKey, _ time: Date) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(text).font(.headline)
            NextTime(name: name, time: time, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }
}

private extension FormatStyle where Self == Date.FormatStyle {
    /// Such as "Mon 6 Apr at 00:15". It is less than a month away, so it needs no year.
    static var moonDate: Self { .dateTime.weekday().day().month().hour().minute() }
    /// The same with full words, for VoiceOver.
    static var spokenMoonDate: Self { .dateTime.weekday(.wide).day().month(.wide).hour().minute() }
}

private extension SkyReport.Moon.Phase {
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
