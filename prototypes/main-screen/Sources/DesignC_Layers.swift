// PROTOTYPE, throwaway. Issue #3.
// Design C, "Layers": a poster. The page is a stack of flat color fields, one for each kind of light.
// The order of the spec is also the order of the light: Daylight, Golden Hour, Blue Hour, Twilight, night with the Moon.
// So a scroll goes down from day into night. Each field shows what comes next in large type, and the rest small.
// Light mode: the field has the color of the light. Dark mode: the field is dark and the type has the color.

import SwiftUI

private struct Field {
    let light: (UInt32, UInt32)
    let dark: (UInt32, UInt32)

    static let sunUp = Field(light: (0xFFD21F, 0x1C1500), dark: (0x382C00, 0xFFDC4A))
    static let sunDown = Field(light: (0x15173D, 0xFFE27A), dark: (0x090A1C, 0xFFE27A))
    static let golden = Field(light: (0xFF8A1F, 0x261000), dark: (0x3A1B00, 0xFFA650))
    static let blue = Field(light: (0x2B55F5, 0xFFFFFF), dark: (0x0A1A54, 0xA6BCFF))
    static let civil = Field(light: (0x5443BE, 0xFFFFFF), dark: (0x1D1652, 0xBDB3FF))
    static let nautical = Field(light: (0x392C93, 0xFFFFFF), dark: (0x140F3E, 0xAEA3F7))
    static let astronomical = Field(light: (0x231B66, 0xFFFFFF), dark: (0x0D0A2C, 0xA59DE6))
    static let night = Field(light: (0x0E0C2B, 0xF5F0DF), dark: (0x040310, 0xEFE9D6))
    static let page = Field(light: (0xF4F2EE, 0x14122B), dark: (0x121118, 0xF0EEF6))
    static let fullMoon = Field(light: (0xDCD8CC, 0x14122B), dark: (0x26241F, 0xEFE9D6))
    static let solar = Field(light: (0xFF5B45, 0x240500), dark: (0x3B0F08, 0xFF9C8A))
    static let lunar = Field(light: (0x8E2A20, 0xFFFFFF), dark: (0x260B08, 0xFFA193))

    func ground(_ scheme: ColorScheme) -> Color { Color(scheme == .dark ? dark.0 : light.0) }
    func ink(_ scheme: ColorScheme) -> Color { Color(scheme == .dark ? dark.1 : light.1) }
}

private struct OnField: ViewModifier {
    let field: Field
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        content.foregroundStyle(field.ink(scheme)).background(field.ground(scheme))
    }
}

private extension View {
    func on(_ field: Field) -> some View { modifier(OnField(field: field)) }
}

private extension Font {
    /// Poster type: heavy and narrow, but it still grows with the text size of the system.
    static func poster(_ style: Font.TextStyle) -> Font { .system(style, weight: .heavy).width(.condensed) }
    static func label(_ style: Font.TextStyle) -> Font { .system(style, weight: .semibold).width(.condensed) }
}

/// Two flat colors, no shade.
private struct FlatMoon: View {
    let angle: Double
    let lit: Color
    let unlit: Color
    var body: some View {
        ZStack {
            Circle().fill(unlit)
            MoonLitShape(angle: angle).fill(lit)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

struct LayersMain: View {
    let report: Report
    @Environment(\.colorScheme) private var scheme
    @ScaledMetric(relativeTo: .largeTitle) private var giant = 196.0
    @ScaledMetric(relativeTo: .largeTitle) private var statement = 76.0

    private var top: Field {
        guard let sun = report.sun else { return .night }
        return sun.isSunUp ? .sunUp : .sunDown
    }

    var body: some View {
        PageScroll {
            VStack(spacing: 0) {
                if let sun = report.sun {
                    sunField(sun)
                    goldenField(sun)
                    blueField(sun)
                    twilightField("Civil Twilight", sun.civil, .civil)
                    twilightField("Nautical Twilight", sun.nautical, .nautical)
                    twilightField("Astronomical Twilight", sun.astronomical, .astronomical)
                    moonField(sun)
                    week(sun)
                } else {
                    moonAlone
                    addPlace
                }
                tiles
                Color.clear.frame(height: 90)
            }
        } cover: { offset in
            // The first field stays behind the status bar: yellow says that the Sun is up.
            Color.clear.frame(height: 0)
                .background(offset > 8 ? top.ground(scheme) : .clear, ignoresSafeAreaEdges: .top)
                .preference(key: StatusBarOnDark.self, value: scheme == .dark || !(report.sun?.isSunUp ?? false))
        }
        .background(Field.page.ground(scheme))
    }

    private func header(_ title: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(title).font(.poster(.title))
            if report.sun != nil { Image(systemName: "chevron.down").font(.footnote.weight(.black)).accessibilityLabel("Change Place") }
            Spacer()
            Text("\(report.weekdayShort) \(report.dayShort)").font(.poster(.title3))
            Image(systemName: "chevron.down").font(.footnote.weight(.black)).accessibilityLabel("Pick a date")
        }
    }

    // MARK: Sun

    private func sunField(_ sun: SunData) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            header(sun.place)
            if sun.isPolarNight {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: statement * -0.2) {
                        Text("Sun stays")
                        Text("down all day")
                    }
                    .font(.system(size: statement * 1.08, weight: .black).width(.compressed))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Next Sunrise").font(.label(.title3))
                        Text("\(Report.nextSunriseInPolarNight.day) \(Report.nextSunriseInPolarNight.year)").font(.poster(.title))
                        Text(Report.nextSunriseInPolarNight.countdown).font(.label(.title3))
                    }
                    if let note = sun.zoneNote { Text(note).font(.label(.footnote)) }
                }
                .padding(.top, 44)
            } else {
                let tomorrow = sun.sunriseTomorrow
                HStack(alignment: .firstTextBaseline) {
                    Text(tomorrow == nil ? "Sunset" : "Sunrise tomorrow").font(.poster(.title))
                    Spacer()
                    Text(sun.countdown).font(.label(.title3))
                }
                .padding(.top, 34)
                Text((tomorrow ?? sun.sunset!).clock)
                    .font(.system(size: giant, weight: .black).width(.compressed))
                    .monospacedDigit()
                    .tracking(-4)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .padding(.vertical, -34)
                    .frame(maxWidth: .infinity)
                HStack(alignment: .top, spacing: 0) {
                    fact("Sunrise", sun.sunrise!.clock)
                    Spacer()
                    if tomorrow != nil {
                        fact("Sunset", sun.sunset!.clock)
                        Spacer()
                    }
                    fact("Daylight", sun.daylight!)
                    Spacer()
                    fact("Since yesterday", sun.daylightChange!)
                }
                .padding(.top, 4)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 66)
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .on(top)
    }

    private func fact(_ name: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(name).font(.label(.footnote))
            Text(value).font(.poster(.title3)).monospacedDigit()
        }
    }

    // MARK: Light

    /// The first period that has not ended, else the last one.
    private func nextIndex(_ periods: [Period], _ now: Minute) -> Int { periods.firstIndex { $0.end > now } ?? periods.count - 1 }

    private func periodField(_ name: String, _ periods: [Period], _ now: Minute, field: Field, height: CGFloat) -> some View {
        let index = nextIndex(periods, now)
        let main = periods[index]
        let isNow = main.contains(now)
        let isOver = main.end <= now
        return HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text(name).font(.poster(.title2))
                    if isNow {
                        Text("Now").font(.poster(.footnote))
                            .foregroundStyle(field.ground(scheme))
                            .padding(.horizontal, 8).padding(.vertical, 2)
                            .background(field.ink(scheme), in: .capsule)
                    }
                }
                ForEach(Array(periods.enumerated()), id: \.offset) { other, period in
                    if other != index {
                        Text("\(other == 0 ? "Morning" : "Later") \(period.text)").font(.label(.subheadline)).monospacedDigit()
                    }
                }
                if periods.count == 1 { Text("One period, around noon").font(.label(.subheadline)) }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 0) {
                Text(main.text).font(.poster(.title)).monospacedDigit()
                if isOver { Text("ended").font(.label(.subheadline)) }
            }
        }
        .padding(.horizontal, 18)
        .frame(minHeight: height)
        .on(field)
    }

    private func goldenField(_ sun: SunData) -> some View { periodField("Golden Hour", sun.golden, sun.now, field: .golden, height: 92) }
    private func blueField(_ sun: SunData) -> some View { periodField("Blue Hour", sun.blue, sun.now, field: .blue, height: 78) }

    private func twilightField(_ name: String, _ period: Period, _ field: Field) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(name).font(.poster(.headline))
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("from").font(.label(.footnote))
                Text(period.start.clock).font(.poster(.title3)).monospacedDigit()
            }
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("to").font(.label(.footnote))
                Text(period.end.clock).font(.poster(.title3)).monospacedDigit()
            }
        }
        .padding(.horizontal, 18)
        .frame(minHeight: 54)
        .on(field)
    }

    // MARK: Moon

    private var litMoon: Color { Field.night.ink(scheme) }
    private var unlitMoon: Color { scheme == .dark ? Color(0x1B1930) : Color(0x2B2852) }

    private func moonField(_ sun: SunData) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: -9) {
                ForEach(report.moon.phase.split(separator: " "), id: \.self) { Text($0) }
            }
            .font(.system(.largeTitle, weight: .black).width(.compressed))
            .scaleEffect(1.35, anchor: .topLeading)
            .padding(.bottom, 26)
            Text("\(report.moon.illumination)% lit").font(.poster(.title2))
            VStack(alignment: .leading, spacing: 2) {
                moonTime("Moonrise", sun.moonrise)
                moonTime("Moonset", sun.moonset)
            }
        }
        .padding(18)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 264, alignment: .leading)
        .background(alignment: .trailing) {
            FlatMoon(angle: report.moon.angle, lit: litMoon, unlit: unlitMoon).frame(width: 300, height: 300).offset(x: 92)
        }
        .on(.night)
        .clipped()
    }

    private func moonTime(_ name: String, _ minute: Minute?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            if let minute {
                Text(name).font(.label(.body))
                Text(minute.clock).font(.poster(.title3)).monospacedDigit()
            } else {
                Text("No \(name) today").font(.label(.body))
            }
        }
    }

    private var moonAlone: some View {
        VStack(alignment: .leading, spacing: 0) {
            header("Moon")
            Spacer()
            VStack(alignment: .leading, spacing: statement * -0.2) {
                ForEach(report.moon.phase.split(separator: " "), id: \.self) { Text($0) }
            }
            .font(.system(size: statement, weight: .black).width(.compressed))
            Text("\(report.moon.illumination)% lit").font(.poster(.title))
        }
        .padding(18)
        .padding(.top, 48)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 520)
        .background(alignment: .topTrailing) {
            FlatMoon(angle: report.moon.angle, lit: litMoon, unlit: unlitMoon).frame(width: 396, height: 396).offset(x: 190, y: 108)
        }
        .on(.night)
        .clipped()
    }

    private var addPlace: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Add a place").font(.system(size: statement * 0.8, weight: .black).width(.compressed)).lineLimit(1).minimumScaleFactor(0.5)
                Text("to see Sunrise, Sunset, Daylight and Golden Hour").font(.label(.body))
            }
            Spacer()
            Image(systemName: "plus").font(.system(.largeTitle, weight: .black))
        }
        .padding(18)
        .on(.sunUp)
    }

    // MARK: Week

    private func week(_ sun: SunData) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Next 7 days").font(.poster(.title2))
                Text(sun.isPolarNight
                    ? "No Sunrise on these days. The times show Civil Twilight."
                    : "Each column is one day, from midnight at the top to midnight at the bottom.")
                    .font(.label(.footnote))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 18)
            HStack(spacing: 2) {
                ForEach(Array(sun.week.enumerated()), id: \.element.id) { index, day in
                    column(day, sun: sun, isToday: index == 0)
                }
            }
        }
        .padding(.vertical, 22)
        .on(.page)
    }

    private func column(_ day: WeekDay, sun: SunData, isToday: Bool) -> some View {
        let height: CGFloat = 264
        // Nautical and Astronomical Twilight move by less than 2 points in 7 days, so today is correct for all columns.
        let nightToAstronomical = sun.astronomical.start, nautical = sun.nautical.start
        let bright = day.sunrise.map { Period(start: $0, end: day.sunset!) } ?? day.golden!
        let edges: [(Minute, Field)] = [
            (0, .night), (nightToAstronomical, .astronomical), (nautical, .nautical), (day.civil.start, .civil),
            (bright.start, day.sunrise == nil ? .golden : .sunUp), (bright.end, .civil), (day.civil.end, .nautical),
            (sun.nautical.end, .astronomical), (sun.astronomical.end, .night),
        ]
        return VStack(spacing: 8) {
            Text(isToday ? "Today" : "\(day.weekday) \(day.day)").font(isToday ? .poster(.subheadline) : .label(.subheadline))
            VStack(spacing: 0) {
                ForEach(Array(edges.enumerated()), id: \.offset) { index, edge in
                    let end = index + 1 < edges.count ? edges[index + 1].0 : 1440
                    edge.1.ground(scheme).frame(height: height * CGFloat(end - edge.0) / 1440)
                }
            }
            .overlay(alignment: .top) {
                FlatMoon(angle: day.moon.angle, lit: litMoon, unlit: unlitMoon).frame(width: 24, height: 24).padding(.top, 9)
            }
            .overlay(alignment: .top) { columnTimes(day, bright: bright, height: height) }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder private func columnTimes(_ day: WeekDay, bright: Period, height: CGFloat) -> some View {
        let y = { (minute: Minute) in height * CGFloat(minute) / 1440 }
        if let daylight = day.daylight {
            VStack {
                Text(bright.start.clock)
                Spacer()
                Text(daylight.replacingOccurrences(of: " min", with: " m")).font(.label(.caption))
                Spacer()
                Text(bright.end.clock)
            }
            .font(.poster(.callout)).monospacedDigit()
            .foregroundStyle(Field.sunUp.ink(scheme))
            .padding(.vertical, 3)
            .frame(height: y(bright.end - bright.start))
            .offset(y: y(bright.start))
        } else {
            ZStack(alignment: .top) {
                Color.clear
                Text(day.civil.start.clock).offset(y: y(day.civil.start) - 22)
                Text(day.civil.end.clock).offset(y: y(day.civil.end) + 2)
            }
            .font(.poster(.callout)).monospacedDigit()
            .foregroundStyle(.white)
        }
    }

    // MARK: Coming up

    private var tiles: some View {
        VStack(spacing: 0) {
            if report.sun == nil {
                Text("Coming up worldwide").font(.poster(.title2)).padding(18).frame(maxWidth: .infinity, alignment: .leading).on(.page)
            }
            HStack(spacing: 0) {
                tile("Full Moon", report.fullMoon, .fullMoon) { ink in Circle().fill(scheme == .dark ? ink : .white) }
                tile("Solstice", report.solstice, .sunUp) { ink in
                    // The Sun at the top of its path in June, at the bottom in December.
                    ZStack(alignment: .top) {
                        Circle().trim(from: 0.5, to: 1).stroke(ink, lineWidth: 4).frame(width: 52, height: 52).offset(y: 11)
                        Circle().fill(ink).frame(width: 22, height: 22)
                        Rectangle().fill(ink).frame(width: 72, height: 4).offset(y: 35)
                    }
                    .frame(width: 72, height: 52, alignment: .top)
                    .rotationEffect(report.solstice.day.contains("December") ? .degrees(180) : .zero)
                    .offset(x: 10)
                }
            }
            HStack(spacing: 0) {
                tile("Solar Eclipse", report.solarEclipse, .solar) { ink in
                    Circle().fill(ink.opacity(scheme == .dark ? 1 : 0)).overlay {
                        Circle().fill(scheme == .dark ? .clear : Color(0xFFD21F))
                        Circle().fill(Field.solar.ground(scheme)).padding(2).offset(x: 14, y: -10)
                        Circle().fill(scheme == .dark ? Color(0x1A0502) : Color(0x240500)).padding(2).offset(x: 14, y: -10)
                    }
                }
                tile("Lunar Eclipse", report.lunarEclipse, .lunar) { ink in
                    Circle().fill(ink).overlay(Circle().fill(Color(0x4A120B)).offset(x: 26, y: 18)).clipShape(.circle)
                }
            }
        }
    }

    private func tile(_ name: String, _ item: Upcoming, _ field: Field, @ViewBuilder picture: (Color) -> some View) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            picture(field.ink(scheme)).frame(width: 52, height: 52)
            Spacer(minLength: 16)
            Text(name).font(.label(.body))
            Text(item.day).font(.poster(.title2)).lineLimit(1).minimumScaleFactor(0.7)
            Text([item.year, item.time].compactMap(\.self).joined(separator: ", ")).font(.poster(.title3)).monospacedDigit()
            Text(item.detail.isEmpty ? " " : item.detail).font(.label(.footnote)).lineLimit(2, reservesSpace: true).padding(.top, 3)
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 214, alignment: .leading)
        .on(field)
    }
}

// MARK: Widgets

private struct LayersSunBlock: View {
    let sun: SunData
    let size: CGFloat
    /// The small widget is too narrow for the Place and "Sunrise tomorrow" on one line.
    var stacksHeader = false
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            (stacksHeader ? AnyLayout(VStackLayout(alignment: .leading, spacing: -2)) : AnyLayout(HStackLayout())) {
                Text(sun.place)
                if !sun.isPolarNight {
                    if !stacksHeader { Spacer(minLength: 2) }
                    Text(sun.sunriseTomorrow == nil ? "Sunset" : "Sunrise tomorrow")
                }
            }
            .font(.poster(.footnote))
            .lineLimit(1)
            if sun.isPolarNight {
                VStack(alignment: .leading, spacing: -5) {
                    Text("Sun stays")
                    Text("down all day")
                }
                .font(.system(size: size * 0.38, weight: .black).width(.compressed))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            } else {
                Text((sun.sunriseTomorrow ?? sun.sunset!).clock)
                    .font(.system(size: size, weight: .black).width(.compressed)).monospacedDigit().tracking(-1.5)
                    .lineLimit(1).minimumScaleFactor(0.5)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.vertical, -12)
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .on(sun.isSunUp ? .sunUp : .sunDown)
    }
}

private struct LayersStrip: View {
    let name: String
    let value: String
    let field: Field
    var height: CGFloat = 30
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(name).font(.label(.caption))
            Spacer(minLength: 2)
            Text(value).font(.poster(.subheadline)).monospacedDigit()
        }
        .lineLimit(1)
        .padding(.horizontal, 14)
        .frame(height: height)
        .on(field)
    }
}

struct LayersSmall: View {
    let report: Report
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: 0) {
            if let sun = report.sun {
                LayersSunBlock(sun: sun, size: sun.isPolarNight ? 84 : 70, stacksHeader: true)
                if sun.isPolarNight {
                    LayersStrip(name: "Next Sunrise", value: Report.nextSunriseInPolarNight.short, field: .golden, height: 36)
                } else {
                    LayersStrip(name: "Daylight", value: sun.daylight!, field: .sunUp, height: 28)
                    LayersStrip(name: sun.sunriseTomorrow == nil ? "Sunrise" : "Sunset", value: (sun.sunriseTomorrow == nil ? sun.sunrise! : sun.sunset!).clock, field: .golden, height: 32)
                }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Waxing\nGibbous").font(.system(.title2, weight: .black).width(.compressed))
                    Text("\(report.moon.illumination)% lit").font(.poster(.subheadline))
                    Spacer(minLength: 0)
                }
                .padding(14)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .background(alignment: .trailing) {
                    FlatMoon(angle: report.moon.angle, lit: Field.night.ink(scheme), unlit: scheme == .dark ? Color(0x1B1930) : Color(0x2B2852))
                        .frame(width: 118, height: 118).offset(x: 46, y: 6)
                }
                .on(.night)
                .clipped()
                HStack {
                    Text("Add a place")
                    Spacer()
                    Image(systemName: "plus")
                }
                .font(.poster(.subheadline)).padding(.horizontal, 14).frame(height: 38).on(.sunUp)
            }
        }
    }
}

struct LayersMedium: View {
    let report: Report
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if let sun = report.sun {
            HStack(spacing: 0) {
                VStack(spacing: 0) {
                    LayersSunBlock(sun: sun, size: 92)
                    HStack {
                        if sun.isPolarNight {
                            fact("Next Sunrise", Report.nextSunriseInPolarNight.short)
                            Spacer(minLength: 0)
                        } else {
                            if sun.sunriseTomorrow == nil { fact("Sunrise", sun.sunrise!.clock) } else { fact("Sunset", sun.sunset!.clock) }
                            Spacer(minLength: 0)
                            fact("Daylight", sun.daylight!)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 12)
                    .frame(maxWidth: .infinity)
                    .on(sun.isSunUp ? .sunUp : .sunDown)
                }
                .frame(width: 182)
                VStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Golden Hour").font(.poster(.footnote))
                        ForEach(sun.golden, id: \.self) { Text($0.text).font(.poster(.title3)).monospacedDigit() }
                    }
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .on(.golden)
                    moonBlock.frame(height: 74)
                }
            }
        } else {
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(report.moon.phase).font(.system(.title, weight: .black).width(.compressed))
                        Text("\(report.moon.illumination)% lit").font(.poster(.title3))
                        Text("Full Moon \(report.fullMoon.day), \(report.fullMoon.time)").font(.label(.caption)).padding(.top, 4)
                    }
                    Spacer()
                }
                .padding(.horizontal, 14)
                .frame(maxHeight: .infinity)
                .background(alignment: .trailing) { moon(150).offset(x: 24, y: 8) }
                .on(.night)
                .clipped()
                HStack {
                    Text("Add a place").font(.poster(.title3))
                    Text("to see Sunrise and Sunset").font(.label(.caption))
                    Spacer()
                    Image(systemName: "plus").font(.poster(.title3))
                }
                .padding(.horizontal, 14).frame(height: 44).on(.sunUp)
            }
        }
    }

    private func fact(_ name: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(name).font(.label(.caption))
            Text(value).font(.poster(.callout)).monospacedDigit()
        }
        .fixedSize()
    }

    private func moon(_ size: CGFloat) -> some View {
        FlatMoon(angle: report.moon.angle, lit: Field.night.ink(scheme), unlit: scheme == .dark ? Color(0x1B1930) : Color(0x2B2852))
            .frame(width: size, height: size)
    }

    private var moonBlock: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(report.moon.phase).font(.poster(.footnote))
            Text("\(report.moon.illumination)% lit").font(.poster(.title3))
        }
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(alignment: .trailing) { moon(84).offset(x: 26) }
        .on(.night)
        .clipped()
    }
}
