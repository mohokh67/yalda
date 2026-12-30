// PROTOTYPE, throwaway. Issue #3.
// Design B, "Almanac": a printed page. Type and thin rules only, no picture of the day.
// The page is a mirror: morning on the left, evening on the right, names on the center line.
// The rows go away from noon, so they get darker from top to bottom. One color, pomegranate, only for the present and the Next Event.

import SwiftUI

private struct Ink {
    let paper, text, quiet, rule, pomegranate: Color
    init(_ scheme: ColorScheme) {
        if scheme == .dark {
            paper = Color(0x0C0B0D)
            text = Color(0xF0ECEA)
            quiet = Color(0xA19BA0)
            rule = Color(0x4A464B)
            pomegranate = Color(0xFF7189)
        } else {
            paper = Color(0xFCFCFD)
            text = Color(0x17151A)
            quiet = Color(0x68636C)
            rule = Color(0xB9B5BC)
            pomegranate = Color(0xB3123C)
        }
    }
}

/// A Moon as in an old engraving: the dark part is lines, the lit part is paper.
private struct EngravedMoon: View {
    let angle: Double
    var spacing: CGFloat = 3.2
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let ink = Ink(scheme)
        // In dark mode the lit part is the light ink, so that it stays the bright part.
        Canvas { context, size in
            let circle = Path(ellipseIn: CGRect(origin: .zero, size: size).insetBy(dx: 0.75, dy: 0.75))
            context.fill(circle, with: .color(ink.paper))
            var lines = context
            lines.clip(to: circle)
            var y: CGFloat = spacing / 2
            while y < size.height {
                var line = Path()
                line.move(to: CGPoint(x: 0, y: y))
                line.addLine(to: CGPoint(x: size.width, y: y))
                lines.stroke(line, with: .color(ink.text), lineWidth: scheme == .dark ? spacing * 0.22 : spacing * 0.5)
                y += spacing
            }
            let lit = MoonLitShape(angle: angle).path(in: CGRect(origin: .zero, size: size).insetBy(dx: 0.75, dy: 0.75))
            context.fill(lit, with: .color(scheme == .dark ? ink.text : ink.paper))
            context.stroke(circle, with: .color(ink.text), lineWidth: 1)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

struct AlmanacMain: View {
    let report: Report
    @Environment(\.colorScheme) private var scheme
    @ScaledMetric(relativeTo: .largeTitle) private var bigSize = 58.0

    private var ink: Ink { Ink(scheme) }

    var body: some View {
        PageScroll {
            VStack(spacing: 0) {
                masthead
                headline.padding(.vertical, 22)
                if let sun = report.sun {
                    if sun.isPolarNight { polarTable(sun) } else { dayTable(sun) }
                    twilightRows(sun)
                    moon(sun).padding(.top, 40)
                    week(sun).padding(.top, 40)
                } else {
                    addPlace
                }
                comingUp.padding(.top, 40)
            }
            .padding(.horizontal, 22)
            .padding(.top, 66)
            .padding(.bottom, 110)
            .foregroundStyle(ink.text)
        } cover: { _ in
            Color.clear.frame(height: 0).background(ink.paper, ignoresSafeAreaEdges: .top)
        }
        .fontDesign(.serif)
        .background(ink.paper)
    }

    // MARK: Head of the page

    private var masthead: some View {
        VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 18) {
                if let current = report.sun?.place {
                    ForEach(Report.places, id: \.self) { place in
                        Text(place)
                            .font(place == current ? .title2.weight(.bold) : .title3)
                            .foregroundStyle(place == current ? ink.text : ink.quiet)
                    }
                } else {
                    Text("No Place").font(.title2.weight(.bold))
                }
                Spacer()
                Image(systemName: "line.3.horizontal").font(.title3).accessibilityLabel("Places")
            }
            VStack(spacing: 2) {
                Rectangle().fill(ink.text).frame(height: 3)
                Rectangle().fill(ink.text).frame(height: 0.7)
            }
            HStack {
                Image(systemName: "chevron.left").accessibilityLabel("Day before")
                Spacer()
                Text("\(report.weekday) \(report.day) \(report.year)")
                Spacer()
                Image(systemName: "chevron.right").accessibilityLabel("Day after")
            }
            .font(.callout)
            Rectangle().fill(ink.rule).frame(height: 0.7)
        }
    }

    private var headline: some View {
        VStack(spacing: 8) {
            Group {
                if let sun = report.sun {
                    if sun.isPolarNight {
                        Text("Sun stays down all day.\nNext Sunrise is\n\(accent(Report.nextSunriseInPolarNight.day)).")
                    } else if let tomorrow = sun.sunriseTomorrow {
                        Text("Sunrise tomorrow at \(accent(tomorrow.clock)), \(sun.countdownLong).")
                    } else {
                        Text("Sunset \(accent(sun.countdownLong)).")
                    }
                } else {
                    Text("\(report.moon.phase), \(accent("\(report.moon.illumination)% lit")).")
                }
            }
            .font(.title.weight(.medium))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            if let note = report.sun?.zoneNote {
                Text(note).font(.footnote.italic()).foregroundStyle(ink.quiet)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func accent(_ text: String) -> Text { Text(text).foregroundStyle(ink.pomegranate) }

    // MARK: The mirror

    private func dayTable(_ sun: SunData) -> some View {
        let isNext = sun.sunriseTomorrow == nil
        return VStack(spacing: 0) {
            thickRule
            HStack(alignment: .firstTextBaseline) {
                bigTime("Sunrise", sun.sunrise!, color: ink.quiet, alignment: .leading)
                Spacer()
                bigTime("Sunset", sun.sunset!, color: isNext ? ink.pomegranate : ink.quiet, alignment: .trailing)
            }
            .padding(.top, 10)
            VStack(spacing: 1) {
                Text("\(sun.daylight!) of Daylight").font(.title3)
                Text("3 min 58 s longer than yesterday").font(.footnote.italic()).foregroundStyle(ink.quiet)
            }
            .padding(.bottom, 14)
            thickRule
            mirror("Golden Hour", sun.golden[0].text, sun.golden[1].text, now: sun.now, sun.golden[0], sun.golden[1])
            thinRule
            mirror("Blue Hour", sun.blue[0].text, sun.blue[1].text, now: sun.now, sun.blue[0], sun.blue[1])
        }
    }

    private func bigTime(_ name: String, _ minute: Minute, color: Color, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: -6) {
            Text(name).font(.callout)
            Text(minute.clock).font(.system(size: bigSize, weight: .regular, design: .serif)).monospacedDigit().tracking(-1.5)
        }
        .foregroundStyle(color)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }

    private func polarTable(_ sun: SunData) -> some View {
        VStack(spacing: 0) {
            thickRule
            HStack {
                Text("No Sunrise").frame(maxWidth: .infinity, alignment: .leading)
                Text("No Sunset").frame(maxWidth: .infinity, alignment: .trailing)
            }
            .font(.title3).foregroundStyle(ink.quiet)
            .padding(.vertical, 14)
            thickRule
            VStack(spacing: 0) {
                Text("Golden Hour").font(.callout.italic())
                Text(sun.golden[0].text).font(.system(.largeTitle, design: .serif)).monospacedDigit()
                if sun.golden[0].contains(sun.now) { nowMark }
            }
            .padding(.vertical, 10)
            thinRule
            mirror("Blue Hour", sun.blue[0].text, sun.blue[1].text, now: sun.now, sun.blue[0], sun.blue[1])
        }
    }

    private func twilightRows(_ sun: SunData) -> some View {
        VStack(spacing: 0) {
            thickRule
            twilight("Civil Twilight", sun.civil, sun.now)
            thinRule
            twilight("Nautical Twilight", sun.nautical, sun.now)
            thinRule
            twilight("Astronomical Twilight", sun.astronomical, sun.now)
            thickRule
        }
    }

    private func twilight(_ name: String, _ period: Period, _ now: Minute) -> some View {
        HStack(alignment: .firstTextBaseline) {
            cell(period.start.clock, isPast: period.start <= now, isNow: false, alignment: .leading)
            Text(name).font(.callout.italic()).fixedSize()
            cell(period.end.clock, isPast: period.end <= now, isNow: false, alignment: .trailing)
        }
        .padding(.vertical, 9)
    }

    private func mirror(_ name: String, _ left: String, _ right: String, now: Minute, _ morning: Period, _ evening: Period) -> some View {
        HStack(alignment: .firstTextBaseline) {
            cell(left, isPast: morning.end <= now, isNow: morning.contains(now), alignment: .leading)
            Text(name).font(.callout.italic()).fixedSize()
            cell(right, isPast: evening.end <= now, isNow: evening.contains(now), alignment: .trailing)
        }
        .padding(.vertical, 9)
    }

    private func cell(_ text: String, isPast: Bool, isNow: Bool, alignment: Alignment) -> some View {
        VStack(alignment: alignment.horizontal, spacing: 0) {
            Text(text).font(.body.weight(isPast ? .regular : .semibold)).monospacedDigit()
                .foregroundStyle(isNow ? ink.pomegranate : isPast ? ink.quiet : ink.text)
                .lineLimit(1)
                .fixedSize()
            if isNow { nowMark }
        }
        .frame(maxWidth: .infinity, alignment: alignment)
    }

    private var nowMark: some View {
        Text("now").font(.footnote.italic().weight(.semibold)).foregroundStyle(ink.pomegranate)
    }

    private var thickRule: some View { Rectangle().fill(ink.text).frame(height: 1.2) }
    private var thinRule: some View { Rectangle().fill(ink.rule).frame(height: 0.7) }

    // MARK: Moon

    private func moon(_ sun: SunData) -> some View {
        VStack(spacing: 12) {
            HStack {
                moonTime("Moonrise", sun.moonrise, alignment: .leading)
                EngravedMoon(angle: report.moon.angle).frame(width: 128, height: 128)
                moonTime("Moonset", sun.moonset, alignment: .trailing)
            }
            Text("\(report.moon.phase), \(report.moon.illumination)% lit").font(.title3)
        }
    }

    private func moonTime(_ name: String, _ minute: Minute?, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            if let minute {
                Text(name).font(.callout)
                Text(minute.clock).font(.title).monospacedDigit()
            } else {
                Text("No \(name)\ntoday").font(.callout).foregroundStyle(ink.quiet)
                    .multilineTextAlignment(alignment == .leading ? .leading : .trailing)
            }
        }
        .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .center))
    }

    // MARK: Week

    private func week(_ sun: SunData) -> some View {
        VStack(spacing: 0) {
            sectionTitle("Next 7 days")
            thickRule
            HStack {
                Text("").frame(width: 66)
                Text(sun.isPolarNight ? "Civil Twilight" : "Sunrise").frame(maxWidth: .infinity, alignment: .leading)
                if !sun.isPolarNight { Text("Sunset").frame(maxWidth: .infinity, alignment: .leading) }
                Text("Daylight").frame(width: sun.isPolarNight ? 60 : 88, alignment: .leading)
                Text("Moon").frame(width: 40, alignment: .trailing)
            }
            .font(.footnote.italic()).foregroundStyle(ink.quiet)
            .padding(.vertical, 6)
            ForEach(Array(sun.week.enumerated()), id: \.element.id) { index, day in
                thinRule
                HStack {
                    Text("\(day.weekday) \(day.day)").frame(width: 66, alignment: .leading)
                    if let sunrise = day.sunrise, let sunset = day.sunset {
                        Text(sunrise.clock).frame(maxWidth: .infinity, alignment: .leading)
                        Text(sunset.clock).frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        Text(day.civil.text).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Text(day.daylight ?? "none").frame(width: sun.isPolarNight ? 60 : 88, alignment: .leading)
                    EngravedMoon(angle: day.moon.angle, spacing: 2.4).frame(width: 22, height: 22).frame(width: 40, alignment: .trailing)
                }
                .font(.callout.weight(index == 0 ? .bold : .regular)).monospacedDigit()
                .lineLimit(1)
                .padding(.vertical, 8)
            }
            thickRule
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text).font(.title3.weight(.bold)).frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 8)
    }

    // MARK: No Place

    private var addPlace: some View {
        VStack(spacing: 24) {
            EngravedMoon(angle: report.moon.angle, spacing: 4.4).frame(width: 220, height: 220)
            VStack(spacing: 14) {
                thickRule
                Text("This page has no Sunrise, Sunset or Daylight yet. They depend on where you are.")
                    .font(.body).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                Text("Add a place")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(scheme == .dark ? Color(0x22040B) : .white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(ink.pomegranate)
                thickRule
            }
        }
    }

    // MARK: Coming up

    private var comingUp: some View {
        VStack(spacing: 0) {
            sectionTitle(report.sun == nil ? "Coming up worldwide" : "Coming up")
            thickRule
            entry(report.fullMoon.day, "Full Moon", report.fullMoon, isFirst: true)
            entry(report.solstice.day, "Solstice", report.solstice, isFirst: false)
            entry(report.solarEclipse.day, "Solar Eclipse", report.solarEclipse, isFirst: false)
            entry(report.lunarEclipse.day, "Lunar Eclipse", report.lunarEclipse, isFirst: false)
            thickRule
        }
    }

    private func entry(_ day: String, _ name: String, _ item: Upcoming, isFirst: Bool) -> some View {
        VStack(spacing: 0) {
            if !isFirst { thinRule }
            HStack(alignment: .firstTextBaseline, spacing: 14) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(day)
                    if let year = item.year { Text(year).font(.footnote).foregroundStyle(ink.quiet) }
                }
                .font(.callout)
                .frame(width: 136, alignment: .leading)
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(name), \(item.time)").font(.body.weight(.semibold))
                    if !item.detail.isEmpty { Text(item.detail).font(.footnote).foregroundStyle(ink.quiet) }
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 10)
        }
    }
}

// MARK: Widgets

struct AlmanacSmall: View {
    let report: Report
    @Environment(\.colorScheme) private var scheme
    private var ink: Ink { Ink(scheme) }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(report.sun?.place ?? "Moon").font(.footnote.weight(.bold))
                Spacer()
                Text(report.dayShort).font(.caption)
            }
            Rectangle().fill(ink.text).frame(height: 1.5).padding(.top, 4)
            if let sun = report.sun {
                if sun.isPolarNight { polar } else { times(sun) }
            } else {
                noPlace
            }
        }
        .padding(14)
        .foregroundStyle(ink.text)
        .fontDesign(.serif)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ink.paper)
    }

    private func times(_ sun: SunData) -> some View {
        VStack(spacing: 0) {
            line(sun.sunriseTomorrow == nil ? "Sunrise" : "Sunrise\ntomorrow", sun.sunriseTomorrow ?? sun.sunrise!, isNext: sun.sunriseTomorrow != nil)
            Rectangle().fill(ink.rule).frame(height: 0.7)
            line("Sunset", sun.sunset!, isNext: sun.sunriseTomorrow == nil)
            Rectangle().fill(ink.rule).frame(height: 0.7)
            Text("\(sun.daylight!) of Daylight").font(.caption).padding(.top, 6)
        }
    }

    private func line(_ name: String, _ minute: Minute, isNext: Bool) -> some View {
        HStack(alignment: .center) {
            Text(name).font(.caption2.italic()).fixedSize()
            Spacer(minLength: 2)
            Text(minute.clock).font(.system(.title, design: .serif, weight: isNext ? .semibold : .regular)).monospacedDigit().tracking(-0.8).fixedSize()
        }
        .foregroundStyle(isNext ? ink.pomegranate : ink.text)
        .frame(maxHeight: .infinity)
    }

    private var polar: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Sun stays down all day").font(.title3.weight(.medium)).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Text("Next Sunrise").font(.caption.italic())
            Text(Report.nextSunriseInPolarNight.short).font(.headline).foregroundStyle(ink.pomegranate)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    private var noPlace: some View {
        VStack(spacing: 5) {
            EngravedMoon(angle: report.moon.angle, spacing: 2.6).frame(width: 52, height: 52).padding(.top, 8)
            Text("\(report.moon.phase), \(report.moon.illumination)%").font(.caption2).lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            Text("Add a place").font(.footnote.weight(.bold)).foregroundStyle(ink.pomegranate)
        }
    }
}

struct AlmanacMedium: View {
    let report: Report
    @Environment(\.colorScheme) private var scheme
    private var ink: Ink { Ink(scheme) }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(report.sun?.place ?? "Moon").font(.footnote.weight(.bold))
                Spacer()
                Text("\(report.weekday) \(report.day)").font(.caption)
            }
            Rectangle().fill(ink.text).frame(height: 1.5).padding(.top, 4)
            if let sun = report.sun {
                HStack(spacing: 6) {
                    if sun.isPolarNight { polar(sun) } else { mirror(sun) }
                }
                .frame(maxHeight: .infinity)
            } else {
                noPlace
            }
        }
        .padding(14)
        .foregroundStyle(ink.text)
        .fontDesign(.serif)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ink.paper)
    }

    @ViewBuilder private func mirror(_ sun: SunData) -> some View {
        let evening = sun.sunriseTomorrow != nil
        side(evening ? "Sunrise tomorrow" : "Sunrise", sun.sunriseTomorrow ?? sun.sunrise!, isNext: evening, golden: sun.golden[0], alignment: .leading)
        VStack(spacing: 3) {
            EngravedMoon(angle: report.moon.angle, spacing: 2.6).frame(width: 46, height: 46)
            Text(report.moon.phase).font(.system(size: 10, design: .serif)).lineLimit(1).fixedSize()
            Text(sun.daylight!).font(.caption.weight(.semibold)).padding(.top, 3)
            Text("Daylight").font(.system(size: 10, design: .serif).italic())
        }
        side("Sunset", sun.sunset!, isNext: !evening, golden: sun.golden[1], alignment: .trailing)
    }

    private func side(_ name: String, _ minute: Minute, isNext: Bool, golden: Period, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            Text(name).font(.caption.italic()).foregroundStyle(isNext ? ink.pomegranate : ink.text)
            Text(minute.clock).font(.system(.largeTitle, design: .serif, weight: isNext ? .semibold : .regular)).monospacedDigit().tracking(-1)
                .foregroundStyle(isNext ? ink.pomegranate : ink.text)
            Text("Golden Hour").font(.caption2.italic()).padding(.top, 5)
            Text(golden.text).font(.footnote.weight(.medium)).monospacedDigit()
        }
        .fixedSize()
        .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .center))
    }

    @ViewBuilder private func polar(_ sun: SunData) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Sun stays down all day").font(.title3.weight(.medium)).fixedSize(horizontal: false, vertical: true)
            Text("Next Sunrise").font(.caption.italic()).padding(.top, 7)
            Text(Report.nextSunriseInPolarNight.short).font(.headline).foregroundStyle(ink.pomegranate)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        VStack(alignment: .trailing, spacing: 0) {
            HStack(spacing: 8) {
                Text("\(report.moon.phase),\n\(report.moon.illumination)% lit").font(.caption).multilineTextAlignment(.trailing)
                EngravedMoon(angle: report.moon.angle, spacing: 2.4).frame(width: 36, height: 36)
            }
            Text("Golden Hour").font(.caption.italic()).padding(.top, 9)
            Text(sun.golden[0].text).font(.headline).monospacedDigit()
        }
        .fixedSize()
    }

    private var noPlace: some View {
        HStack(spacing: 16) {
            EngravedMoon(angle: report.moon.angle, spacing: 3).frame(width: 84, height: 84)
            VStack(alignment: .leading, spacing: 1) {
                Text("\(report.moon.phase), \(report.moon.illumination)% lit").font(.subheadline.weight(.semibold))
                Text("Full Moon \(report.fullMoon.day), \(report.fullMoon.time)").font(.caption)
                Text("Add a place").font(.subheadline.weight(.bold)).foregroundStyle(ink.pomegranate).padding(.top, 8)
                Text("to see Sunrise and Sunset").font(.caption)
            }
            .fixedSize()
            Spacer(minLength: 0)
        }
        .frame(maxHeight: .infinity)
    }
}
