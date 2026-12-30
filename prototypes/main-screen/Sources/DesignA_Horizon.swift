// PROTOTYPE, throwaway. Issue #3.
// Design A, "Horizon": a picture. Sky above, ground below, and one Sun arc that goes through the horizon.
// The sky color comes from the height of the Sun at the present moment. The mode changes the exposure, not the hour.

import SwiftUI

// MARK: Color of the sky

private struct Sky {
    let zenith, middle, horizon, ground: RGB

    static func at(altitude: Double, dark: Bool) -> Sky {
        let keys: [(Double, Sky)] = dark ? darkKeys : lightKeys
        if altitude <= keys[0].0 { return keys[0].1 }
        for (low, high) in zip(keys, keys.dropFirst()) where altitude <= high.0 {
            let t = (altitude - low.0) / (high.0 - low.0)
            return Sky(
                zenith: low.1.zenith.mixed(with: high.1.zenith, t),
                middle: low.1.middle.mixed(with: high.1.middle, t),
                horizon: low.1.horizon.mixed(with: high.1.horizon, t),
                ground: low.1.ground.mixed(with: high.1.ground, t)
            )
        }
        return keys.last!.1
    }

    private static func key(_ z: UInt32, _ m: UInt32, _ h: UInt32, _ g: UInt32) -> Sky {
        Sky(zenith: RGB(z), middle: RGB(m), horizon: RGB(h), ground: RGB(g))
    }
    // Night, end of Nautical Twilight, end of Civil Twilight, bright Twilight, Sunrise, end of Golden Hour, day.
    private static let lightKeys: [(Double, Sky)] = [
        (-18, key(0x1B2850, 0x2B3B6B, 0x4B5C8C, 0xEEF0F6)),
        (-12, key(0x1C2C5C, 0x34467D, 0x7C7BA6, 0xF0F0F6)),
        (-6, key(0x22387A, 0x55609E, 0xE59A78, 0xF6F0F0)),
        (-3, key(0x35508F, 0x7470AC, 0xF4AF84, 0xF7F1EF)),
        (0, key(0x5B7FB8, 0xB9A5BC, 0xF9B873, 0xF8F3EC)),
        (6, key(0x7FB2E2, 0xB5D3EA, 0xFBE3B8, 0xF7F5EE)),
        (20, key(0x74B6EE, 0xA6D3F5, 0xE4F3FB, 0xF3F7F8)),
    ]
    private static let darkKeys: [(Double, Sky)] = [
        (-18, key(0x03050D, 0x070C1B, 0x0E1730, 0x07090F)),
        (-12, key(0x060B1D, 0x0D1532, 0x2A2C4E, 0x090A12)),
        (-6, key(0x0A1536, 0x232A58, 0x9A5340, 0x0E0C13)),
        (-3, key(0x14244E, 0x43406F, 0xB06A45, 0x100D14)),
        (0, key(0x1C3766, 0x6B5572, 0xC47A3E, 0x120F12)),
        (6, key(0x1F4A80, 0x3F6E9C, 0xB79A6C, 0x0F1215)),
        (20, key(0x143F70, 0x225C93, 0x3873A3, 0x0B1117)),
    ]

    var gradient: LinearGradient {
        LinearGradient(
            stops: [.init(color: zenith.color, location: 0), .init(color: middle.color, location: 0.62), .init(color: horizon.color, location: 1)],
            startPoint: .top, endPoint: .bottom
        )
    }
    static func ink(on background: RGB) -> Color { background.luminance > 0.24 ? Color(0x0B1E36) : .white }
    var ink: Color { Sky.ink(on: zenith.mixed(with: middle, 0.6)) }
    var horizonInk: Color { Sky.ink(on: middle.mixed(with: horizon, 0.7)) }
    var isDark: Bool { zenith.luminance < 0.24 }
}

private enum Phase: CaseIterable {
    case daylight, golden, blue, nautical, astronomical, night

    static func at(altitude: Double) -> Phase {
        switch altitude {
        case 6...: .daylight
        case -4..<6: .golden
        case -6 ..< -4: .blue
        case -12 ..< -6: .nautical
        case -18 ..< -12: .astronomical
        default: .night
        }
    }
    func color(dark: Bool) -> Color {
        switch self {
        case .daylight: Color(0xFFE05A)
        case .golden: Color(0xFFA51F)
        case .blue: dark ? Color(0x5B8CFF) : Color(0x2F62E8)
        case .nautical: dark ? Color(0x6F78C8) : Color(0x5A63B4)
        case .astronomical: dark ? Color(0x5A609C) : Color(0x3E4680)
        case .night: dark ? Color(0x4A5172) : Color(0x1F2747)
        }
    }
}

// MARK: The Sun arc

private struct SunArc: View {
    let sun: SunData
    /// Points above and below the horizon.
    let rise: CGFloat
    let depth: CGFloat
    var lineWidth: CGFloat = 5
    var sunSize: CGFloat = 26
    var showsDepthLines = false
    let sky: Sky
    @Environment(\.colorScheme) private var scheme
    /// Space above the arc for the glow of the Sun.
    static let headroom: CGFloat = 30

    /// Not a straight scale: Twilight needs more room than deep night.
    private func y(_ altitude: Double) -> CGFloat {
        altitude >= 0 ? rise - (rise - sunSize / 2) * tanh(altitude / 24) / tanh(38.0 / 24) : rise + depth * tanh(-altitude / 20)
    }

    var body: some View {
        Canvas { context, size in
            context.translateBy(x: 0, y: SunArc.headroom)
            let dark = scheme == .dark
            func point(_ minute: Double) -> CGPoint {
                CGPoint(x: minute / 1440 * size.width, y: y(sun.altitude(at: minute)))
            }
            if showsDepthLines {
                for altitude in [-6.0, -12, -18] {
                    var line = Path()
                    line.move(to: CGPoint(x: 0, y: y(altitude)))
                    line.addLine(to: CGPoint(x: size.width, y: y(altitude)))
                    context.stroke(line, with: .color((dark ? Color.white : Color(0x0B1E36)).opacity(0.13)), lineWidth: 1)
                }
            }
            var whole = Path()
            for minute in stride(from: 0.0, through: 1440, by: 4) {
                if minute == 0 { whole.move(to: point(minute)) } else { whole.addLine(to: point(minute)) }
            }
            let casing = StrokeStyle(lineWidth: lineWidth + 2.5, lineJoin: .round)
            context.stroke(whole, with: .color(dark ? .black.opacity(0.45) : Color(0x0B1E36).opacity(0.30)), style: casing)
            for minute in stride(from: 0.0, to: 1440, by: 2) {
                var part = Path()
                part.move(to: point(minute - 0.6))
                part.addLine(to: point(minute + 2.6))
                let phase = Phase.at(altitude: sun.altitude(at: minute + 1))
                context.stroke(part, with: .color(phase.color(dark: dark)), lineWidth: lineWidth)
            }

            let center = point(Double(sun.now))
            let disc = CGRect(x: center.x - sunSize / 2, y: center.y - sunSize / 2, width: sunSize, height: sunSize)
            let up = sun.altitudeNow > -0.8
            if up {
                let glow = disc.insetBy(dx: -sunSize, dy: -sunSize)
                context.fill(Path(ellipseIn: glow), with: .radialGradient(
                    Gradient(colors: [Color(0xFFF2B8).opacity(0.75), Color(0xFFF2B8).opacity(0)]),
                    center: center, startRadius: sunSize * 0.3, endRadius: sunSize * 1.5
                ))
            }
            context.fill(Path(ellipseIn: disc), with: .color(up ? Color(0xFFD84A) : Color(0xE8702A)))
            context.stroke(Path(ellipseIn: disc), with: .color(.white), lineWidth: up ? 3 : 2)
        }
        .frame(height: rise + depth + SunArc.headroom)
        .padding(.top, -SunArc.headroom)
        .accessibilityHidden(true)
    }
}

// MARK: Main screen

struct HorizonMain: View {
    let report: Report
    @Environment(\.colorScheme) private var scheme
    @ScaledMetric(relativeTo: .largeTitle) private var heroSize = 86.0

    private var dark: Bool { scheme == .dark }
    private var sky: Sky { Sky.at(altitude: report.sun?.altitudeNow ?? -40, dark: dark) }
    private var ink: Color { dark ? Color(0xF2F4F8) : Color(0x0B1E36) }
    private var quiet: Color { dark ? Color(0xA9B2C3) : Color(0x4C5C72) }

    var body: some View {
        PageScroll {
            VStack(spacing: 0) {
                if let sun = report.sun { sunHero(sun) } else { moonHero }
                VStack(alignment: .leading, spacing: 34) {
                    if let sun = report.sun {
                        goldenAndBlue(sun)
                        twilight(sun)
                    } else {
                        addPlace
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 26)
                .padding(.bottom, 34)
                if let sun = report.sun {
                    moonBand(sun)
                    week(sun).padding(.horizontal, 22).padding(.vertical, 34)
                }
                comingUp.padding(.horizontal, 22).padding(.bottom, 110)
            }
            .foregroundStyle(ink)
        } cover: { offset in
            cover(offset)
        }
        .background(sky.ground.color)
    }

    private func cover(_ offset: CGFloat) -> some View {
        let onGround = offset > 440
        return Color.clear
            .frame(height: 0)
            .background(onGround ? sky.ground.color : sky.zenith.color.opacity(offset > 8 ? 1 : 0), ignoresSafeAreaEdges: .top)
            .preference(key: StatusBarOnDark.self, value: onGround ? dark : sky.isDark)
    }

    // MARK: Sky

    private func topBar(_ title: String, dots: Bool) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.title2.weight(.semibold))
                Text("\(report.weekday) \(report.day)").font(.subheadline)
            }
            Spacer()
            HStack(spacing: 18) {
                Image(systemName: "calendar").accessibilityLabel("Pick a date")
                Image(systemName: "list.bullet").accessibilityLabel("Places")
            }
            .font(.body.weight(.medium))
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .glassEffect(.regular, in: .capsule)
            .environment(\.colorScheme, sky.isDark ? .dark : .light)
        }
        .overlay(alignment: .bottomLeading) {
            if dots {
                HStack(spacing: 6) {
                    ForEach(Report.places, id: \.self) { place in
                        Circle().frame(width: 6, height: 6).opacity(place == report.sun?.place ? 1 : 0.4)
                    }
                }
                .offset(y: 14)
            }
        }
    }

    private func sunHero(_ sun: SunData) -> some View {
        let rise: CGFloat = 150, depth: CGFloat = 96
        return VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                topBar(sun.place, dots: true)
                Spacer(minLength: 28)
                nextEvent(sun)
                Spacer(minLength: 12)
            }
            .padding(.horizontal, 22)
            .padding(.top, 66)
            .frame(height: 366)
            SunArc(sun: sun, rise: rise, depth: depth, showsDepthLines: true, sky: sky)
                .overlay(alignment: .top) { arcLabels(sun, rise: rise, depth: depth) }
        }
        .foregroundStyle(sky.ink)
        .background(alignment: .top) {
            VStack(spacing: 0) {
                sky.gradient.frame(height: 366 + rise)
                Rectangle().fill(ink.opacity(0.55)).frame(height: 1)
                LinearGradient(colors: [ink.opacity(dark ? 0.10 : 0.07), ink.opacity(0)], startPoint: .top, endPoint: .bottom)
            }
        }
    }

    @ViewBuilder private func nextEvent(_ sun: SunData) -> some View {
        if sun.isPolarNight {
            VStack(alignment: .leading, spacing: 10) {
                Text("Sun stays down all day").font(.system(.largeTitle, weight: .medium)).fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Next Sunrise \(Report.nextSunriseInPolarNight.day) \(Report.nextSunriseInPolarNight.year)").font(.headline)
                    Text(Report.nextSunriseInPolarNight.countdown).font(.subheadline)
                }
                if let note = sun.zoneNote { Label(note, systemImage: "clock").font(.footnote) }
            }
        } else {
            let tomorrow = sun.sunriseTomorrow
            VStack(alignment: .leading, spacing: 0) {
                Text(tomorrow == nil ? "Sunset" : "Sunrise tomorrow").font(.title3.weight(.semibold))
                Text((tomorrow ?? sun.sunset!).clock)
                    .font(.system(size: heroSize, weight: .light)).monospacedDigit().tracking(-3)
                    .padding(.vertical, -8)
                    .offset(x: -5)
                Text(sun.countdown).font(.title3)
            }
        }
    }

    private func arcLabels(_ sun: SunData, rise: CGFloat, depth: CGFloat) -> some View {
        ZStack(alignment: .top) {
            Color.clear
            if let sunrise = sun.sunrise, let sunset = sun.sunset {
                HStack(alignment: .bottom) {
                    eventLabel("Sunrise", sunrise, isNext: false)
                    Spacer()
                    if let daylight = sun.daylight, let change = sun.daylightChange {
                        VStack(spacing: 1) {
                            Text(daylight).font(.headline)
                            Text("Daylight").font(.caption)
                            Text(change).font(.caption)
                        }
                        .padding(.bottom, 4)
                    }
                    Spacer()
                    eventLabel("Sunset", sunset, isNext: sun.sunriseTomorrow == nil)
                }
                .foregroundStyle(sky.horizonInk)
                .padding(.horizontal, 14)
                .frame(height: rise - 6, alignment: .bottom)
            }
            VStack(alignment: sun.isPolarNight ? .leading : .center, spacing: 0) {
                depthLabel("Civil", height: 0.291 * depth)
                depthLabel("Nautical", height: 0.246 * depth)
                depthLabel("Astronomical", height: 0.179 * depth)
                depthLabel("Night", height: 0.22 * depth)
            }
            .padding(.leading, sun.isPolarNight ? 12 : 0)
            .frame(maxWidth: .infinity, alignment: sun.isPolarNight ? .leading : .center)
            .padding(.top, rise + 1)
        }
    }

    private func depthLabel(_ text: String, height: CGFloat) -> some View {
        Text(text).font(.caption2).foregroundStyle(quiet).frame(height: height)
    }

    private func eventLabel(_ name: String, _ minute: Minute, isNext: Bool) -> some View {
        VStack(spacing: 1) {
            Text(name).font(.caption.weight(isNext ? .semibold : .regular))
            Text(minute.clock).font(.headline).monospacedDigit()
        }
        .foregroundStyle(isNext ? Color(0x2A1600) : sky.horizonInk)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(isNext ? Color(0xFFC94A) : .clear, in: .rect(cornerRadius: 12, style: .continuous))
    }

    private var moonHero: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                topBar("The Moon today", dots: false)
                Spacer(minLength: 16)
                PictureMoon(angle: report.moon.angle)
                    .frame(width: 236, height: 236)
                    .shadow(color: Color(0xDCE6FF).opacity(0.35), radius: 40)
                    .frame(maxWidth: .infinity)
                Spacer(minLength: 16)
                VStack(spacing: 2) {
                    Text(report.moon.phase).font(.system(.largeTitle, weight: .medium))
                    Text("\(report.moon.illumination)% lit").font(.title3)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 22)
            .padding(.top, 66)
            .padding(.bottom, 26)
            .frame(height: 484)
            .background(sky.gradient)
            Rectangle().fill(ink.opacity(0.55)).frame(height: 1)
        }
        .foregroundStyle(sky.ink)
    }

    // MARK: Ground

    private var addPlace: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Where is your horizon?").font(.title2.weight(.semibold))
            Text("Add a place to see its Sunrise, Sunset, Daylight and Golden Hour.").font(.body).foregroundStyle(quiet)
            Label("Add a place", systemImage: "plus")
                .font(.headline)
                .foregroundStyle(Color(0x2A1600))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(Color(0xFFC94A), in: .capsule)
        }
    }

    private func title(_ text: String) -> some View { Text(text).font(.title3.weight(.semibold)) }

    private func goldenAndBlue(_ sun: SunData) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            title("Golden Hour and Blue Hour")
            if sun.isPolarNight {
                glow(parts: [(.blue, 57), (.golden, 151), (.blue, 57)])
                HStack(alignment: .top) {
                    light(.blue, "Blue Hour", sun.blue[0], sun.now)
                    Spacer()
                    light(.golden, "Golden Hour", sun.golden[0], sun.now)
                    Spacer()
                    light(.blue, "Blue Hour", sun.blue[1], sun.now)
                }
            } else {
                HStack(alignment: .top, spacing: 22) {
                    VStack(alignment: .leading, spacing: 10) {
                        glow(parts: [(.blue, 13), (.golden, 65)])
                        light(.blue, "Blue Hour", sun.blue[0], sun.now)
                        light(.golden, "Golden Hour", sun.golden[0], sun.now)
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        glow(parts: [(.golden, 64), (.blue, 13)])
                        light(.golden, "Golden Hour", sun.golden[1], sun.now)
                        light(.blue, "Blue Hour", sun.blue[1], sun.now)
                    }
                }
            }
        }
    }

    /// A bar that is as long as the light is, with the color of that light.
    private func glow(parts: [(Phase, CGFloat)]) -> some View {
        GeometryReader { geo in
            let total = parts.reduce(0) { $0 + $1.1 }
            HStack(spacing: 2) {
                ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                    Rectangle().fill(part.0.color(dark: dark)).frame(width: (geo.size.width - 4) * part.1 / total)
                }
            }
        }
        .frame(height: 12)
        .clipShape(.capsule)
        .accessibilityHidden(true)
    }

    private func light(_ phase: Phase, _ name: String, _ period: Period, _ now: Minute) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 6) {
                Circle().fill(phase.color(dark: dark)).frame(width: 8, height: 8)
                Text(name).font(.footnote).foregroundStyle(quiet)
            }
            Text(period.text).font(.headline).monospacedDigit()
            if period.contains(now) { Text("now").font(.footnote.weight(.semibold)) }
        }
        .fixedSize()
    }

    private func twilight(_ sun: SunData) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            title("Twilight")
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 11) {
                GridRow {
                    Text("").gridColumnAlignment(.leading)
                    Text("Starts").gridColumnAlignment(.trailing)
                    Text("Ends").gridColumnAlignment(.trailing)
                }
                .font(.footnote).foregroundStyle(quiet)
                twilightRow(.blue, "Civil", sun.civil)
                twilightRow(.nautical, "Nautical", sun.nautical)
                twilightRow(.astronomical, "Astronomical", sun.astronomical)
            }
            Text("The sky is fully dark after \(sun.astronomical.end.clock).").font(.footnote).foregroundStyle(quiet)
        }
    }

    private func twilightRow(_ phase: Phase, _ name: String, _ period: Period) -> some View {
        GridRow {
            HStack(spacing: 8) {
                Circle().fill(phase.color(dark: dark)).frame(width: 8, height: 8)
                Text(name).font(.body)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(period.start.clock).font(.headline).monospacedDigit()
            Text(period.end.clock).font(.headline).monospacedDigit().frame(width: 74, alignment: .trailing)
        }
    }

    /// The second piece of sky on the page.
    private func moonBand(_ sun: SunData) -> some View {
        HStack(spacing: 22) {
            PictureMoon(angle: report.moon.angle).frame(width: 132, height: 132)
                .shadow(color: Color(0xDCE6FF).opacity(0.3), radius: 22)
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(report.moon.phase).font(.title3.weight(.semibold))
                    Text("\(report.moon.illumination)% lit").font(.subheadline)
                }
                VStack(alignment: .leading, spacing: 4) {
                    moonTime("Moonrise", sun.moonrise)
                    moonTime("Moonset", sun.moonset)
                }
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 22)
        .padding(.vertical, 28)
        .background(LinearGradient(
            colors: dark ? [Color(0x0A1024), Color(0x141D3C)] : [Color(0x16204A), Color(0x34457C)],
            startPoint: .top, endPoint: .bottom
        ))
    }

    private func moonTime(_ name: String, _ minute: Minute?) -> some View {
        HStack(spacing: 8) {
            if let minute {
                Text(name).font(.subheadline).frame(width: 78, alignment: .leading)
                Text(minute.clock).font(.headline).monospacedDigit()
            } else {
                Text("No \(name) today").font(.subheadline)
            }
        }
    }

    private func week(_ sun: SunData) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            title("Next 7 days")
            if sun.isPolarNight {
                Text("The Sun stays down on all 7 days. The bars show Civil Twilight.").font(.footnote).foregroundStyle(quiet)
            }
            VStack(spacing: 9) {
                ForEach(Array(sun.week.enumerated()), id: \.element.id) { index, day in
                    weekRow(day, isToday: index == 0)
                }
            }
        }
    }

    private func weekRow(_ day: WeekDay, isToday: Bool) -> some View {
        let period = day.sunrise.map { Period(start: $0, end: day.sunset!) } ?? day.civil
        let isUp = day.sunrise != nil
        return HStack(spacing: 10) {
            Text(isToday ? "Today" : day.weekday).font(isToday ? .subheadline.weight(.bold) : .subheadline).frame(width: 48, alignment: .leading)
            Text(period.start.clock).font(.subheadline.weight(.medium)).monospacedDigit()
            GeometryReader { geo in
                // The bar goes from 04:00 to 20:30.
                let scale = geo.size.width / 990
                Capsule().fill(ink.opacity(0.09))
                Capsule()
                    .fill(isUp
                        ? LinearGradient(colors: [Color(0xFFB03A), Color(0xFFE59A), Color(0xFFE59A), Color(0xFFB03A)], startPoint: .leading, endPoint: .trailing)
                        : LinearGradient(colors: [Color(0x7E93E8), Color(0xF3B68E), Color(0x7E93E8)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: CGFloat(period.end - period.start) * scale)
                    .overlay {
                        if let daylight = day.daylight {
                            Text(daylight).font(.caption2.weight(.semibold)).foregroundStyle(Color(0x2A1600)).fixedSize()
                        }
                    }
                    .offset(x: CGFloat(period.start - 240) * scale)
            }
            .frame(height: 20)
            Text(period.end.clock).font(.subheadline.weight(.medium)).monospacedDigit()
            PictureMoon(angle: day.moon.angle).frame(width: 22, height: 22)
                .overlay(Circle().strokeBorder(ink.opacity(0.25), lineWidth: 0.5))
        }
    }

    private var comingUp: some View {
        VStack(alignment: .leading, spacing: 16) {
            title(report.sun == nil ? "Coming up worldwide" : "Coming up").frame(maxWidth: .infinity, alignment: .leading)
            event("Full Moon", report.fullMoon) { PictureMoon(angle: 180) }
            event("Solstice", report.solstice) {
                Circle().fill(Color(0xFFC94A)).padding(8).background(Circle().fill(Color(0xFFC94A).opacity(0.3)))
            }
            event("Solar Eclipse", report.solarEclipse) {
                Circle().fill(Color(0xFFC94A)).overlay(Circle().fill(dark ? Color(0x2A3040) : Color(0x1B2540)).offset(x: 11, y: -8)).clipShape(.circle)
            }
            event("Lunar Eclipse", report.lunarEclipse) {
                PictureMoon(angle: 180).overlay(Circle().fill(Color(0x7A2412).opacity(0.75)).offset(x: 20, y: 14)).clipShape(.circle)
            }
        }
    }

    private func event(_ name: String, _ item: Upcoming, @ViewBuilder picture: () -> some View) -> some View {
        HStack(alignment: .top, spacing: 14) {
            picture().frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.headline)
                Text([item.day, item.year].compactMap(\.self).joined(separator: " ") + ", " + item.time).font(.subheadline)
                if !item.detail.isEmpty { Text(item.detail).font(.footnote).foregroundStyle(quiet) }
            }
        }
    }
}

// MARK: Widgets

private struct HorizonWidget: View {
    let report: Report
    let wide: Bool
    @Environment(\.colorScheme) private var scheme

    private var dark: Bool { scheme == .dark }
    private var sky: Sky { Sky.at(altitude: report.sun?.altitudeNow ?? -40, dark: dark) }
    private var ink: Color { dark ? Color(0xF2F4F8) : Color(0x0B1E36) }
    private var quiet: Color { dark ? Color(0xA9B2C3) : Color(0x4C5C72) }

    var body: some View {
        if let sun = report.sun { place(sun) } else { noPlace }
    }

    private func place(_ sun: SunData) -> some View {
        let ground: CGFloat = wide ? 58 : 44
        let rise: CGFloat = wide ? 48 : 36
        // How much of the arc below the horizon stays visible.
        let visibleDepth: CGFloat = sun.isPolarNight ? ground : 1
        return VStack(spacing: 0) {
            Color.clear.frame(height: 158 - ground)
            Group { if wide { wideGround(sun) } else { smallGround(sun) } }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(alignment: .bottom) {
            // The ground hides the arc, because the times are there. On a Polar Night the arc is only below the horizon, so it stays.
            SunArc(sun: sun, rise: rise, depth: ground + 14, lineWidth: 3.5, sunSize: 15, sky: sky)
                .frame(height: rise + ground, alignment: .top)
                .mask(alignment: .top) { Rectangle().frame(height: rise + visibleDepth + 30).offset(y: -30) }
                .padding(.leading, wide ? (sun.isPolarNight ? 0 : 106) : (sun.isPolarNight ? 62 : 0))
        }
        .overlay(alignment: .topLeading) { headline(sun).foregroundStyle(sky.ink).padding(.horizontal, 14).padding(.top, 12) }
        .overlay(alignment: .topTrailing) {
            if wide {
                HStack(spacing: 8) {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(report.moon.phase).font(.caption.weight(.semibold))
                        Text("\(report.moon.illumination)% lit").font(.caption)
                    }
                    PictureMoon(angle: report.moon.angle).frame(width: 34, height: 34)
                }
                .foregroundStyle(sky.ink)
                .padding(12)
            }
        }
        .background {
            VStack(spacing: 0) {
                sky.gradient
                Rectangle().fill(ink.opacity(0.5)).frame(height: 1)
                sky.ground.color.frame(height: ground)
            }
        }
    }

    @ViewBuilder private func headline(_ sun: SunData) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(sun.place).font(.caption)
            if sun.isPolarNight {
                Text("Sun stays down all day").font(.subheadline.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: wide ? 170 : nil, alignment: .leading)
            } else {
                Text(sun.sunriseTomorrow == nil ? "Sunset" : "Sunrise tomorrow").font(.caption.weight(.semibold))
                Text((sun.sunriseTomorrow ?? sun.sunset!).clock).font(.system(.largeTitle, weight: .light)).monospacedDigit().tracking(-1)
                    .padding(.top, -3)
            }
        }
    }

    private func smallGround(_ sun: SunData) -> some View {
        HStack {
            if sun.isPolarNight {
                value("Next Sunrise", Report.nextSunriseInPolarNight.short)
                Spacer(minLength: 0)
            } else {
                value("Sunrise", sun.sunrise!.clock)
                Spacer(minLength: 0)
                value("Daylight", "12 h 1 m")
                Spacer(minLength: 0)
                value("Sunset", sun.sunset!.clock)
            }
        }
        .padding(.horizontal, 11)
    }

    private func wideGround(_ sun: SunData) -> some View {
        VStack(spacing: 3) {
            if sun.isPolarNight {
                HStack {
                    value("Next Sunrise", Report.nextSunriseInPolarNight.short)
                    Spacer(minLength: 0)
                    value("Golden Hour", sun.golden[0].text)
                }
            } else {
                HStack {
                    value("Sunrise", sun.sunrise!.clock)
                    Spacer(minLength: 0)
                    value("Daylight", sun.daylight!)
                    Spacer(minLength: 0)
                    value("Sunset", sun.sunset!.clock)
                }
                HStack(spacing: 5) {
                    Circle().fill(Phase.golden.color(dark: dark)).frame(width: 7, height: 7)
                    Text("Golden Hour").foregroundStyle(quiet)
                    Text("\(sun.golden[0].text) and \(sun.golden[1].text)").fontWeight(.semibold).monospacedDigit().foregroundStyle(ink)
                }
                .font(.caption2)
            }
        }
        .padding(.horizontal, 14)
    }

    private func value(_ name: String, _ text: String) -> some View {
        VStack(spacing: 0) {
            Text(name).font(.caption2).foregroundStyle(quiet)
            Text(text).font((wide ? Font.footnote : .caption2).weight(.semibold)).monospacedDigit().foregroundStyle(ink)
        }
        .fixedSize()
    }

    private var noPlace: some View {
        let layout = wide ? AnyLayout(HStackLayout(spacing: 16)) : AnyLayout(VStackLayout(spacing: 6))
        return VStack(spacing: 0) {
            layout {
                PictureMoon(angle: report.moon.angle).frame(width: wide ? 88 : 62, height: wide ? 88 : 62)
                VStack(alignment: wide ? .leading : .center, spacing: 1) {
                    Text(report.moon.phase).font(wide ? .title3.weight(.semibold) : .footnote.weight(.semibold))
                    Text("\(report.moon.illumination)% lit").font(wide ? .subheadline : .caption2)
                    if wide { Text("Full Moon \(report.fullMoon.day), \(report.fullMoon.time)").font(.caption) }
                }
                if wide { Spacer(minLength: 0) }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(sky.gradient)
            Label(wide ? "Add a place to see Sunrise and Sunset" : "Add a place", systemImage: "plus")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color(0x2A1600))
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background(Color(0xFFC94A))
        }
    }
}

struct HorizonSmall: View {
    let report: Report
    var body: some View { HorizonWidget(report: report, wide: false) }
}

struct HorizonMedium: View {
    let report: Report
    var body: some View { HorizonWidget(report: report, wide: true) }
}
