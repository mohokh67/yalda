import SwiftUI

/// The colors of the picture for one height of the Sun. The mode of the phone changes how bright
/// the picture is, but not the time of day in it.
struct SkyColors {
    let zenith: RGB
    let middle: RGB
    let horizon: RGB
    let ground: RGB
    let isDarkMode: Bool

    init(altitude: Double, scheme: ColorScheme) {
        isDarkMode = scheme == .dark
        let colors = (isDarkMode ? Self.dark : Self.light).colors(at: altitude)
        (zenith, middle, horizon, ground) = (colors[0], colors[1], colors[2], colors[3])
    }

    var gradient: LinearGradient {
        LinearGradient(
            stops: [
                .init(color: zenith.color, location: 0),
                .init(color: middle.color, location: 0.62),
                .init(color: horizon.color, location: 1),
            ],
            startPoint: .top, endPoint: .bottom
        )
    }

    /// At night the top of the sky is dark, also in light mode.
    var isSkyDark: Bool { zenith.mixed(with: middle, by: 0.2).needsWhiteInk }
    /// For text at the top of the sky.
    var skyInk: Color { Self.ink(isWhite: isSkyDark) }
    /// For text directly above the horizon.
    var horizonInk: Color { Self.ink(isWhite: middle.mixed(with: horizon, by: 0.85).needsWhiteInk) }
    var groundInk: Color { Self.ink(isWhite: isDarkMode) }

    private static func ink(isWhite: Bool) -> Color { isWhite ? .white : .black }

    /// The columns are zenith, middle, horizon and ground. The rows are close together where the
    /// text color changes between white and black, so that the contrast is low only for a short time.
    private static let light = ColorTable([
        (-18, [0x1B2850, 0x2B3B6B, 0x4B5C8C, 0xEEF0F6]),
        (-12, [0x1C2C5C, 0x34467D, 0x62659A, 0xF0F0F6]),
        (-9, [0x1F326B, 0x414F8C, 0x84739C, 0xF3F0F3]),
        (-8, [0x20346F, 0x475393, 0xC48C8E, 0xF4F0F2]),
        (-6, [0x22387A, 0x55609E, 0xE8A080, 0xF6F0F0]),
        (-3, [0x35508F, 0x7470AC, 0xF6B48A, 0xF7F1EF]),
        (-1, [0x3F619F, 0x9C8DB6, 0xF9B97C, 0xF8F2ED]),
        (0.5, [0x7CA0D4, 0xC3B2C8, 0xFABD7A, 0xF8F3EC]),
        (6, [0x7FB2E2, 0xB5D3EA, 0xFBE3B8, 0xF7F5EE]),
        (20, [0x74B6EE, 0xA6D3F5, 0xE4F3FB, 0xF3F7F8]),
    ])
    private static let dark = ColorTable([
        (-18, [0x03050D, 0x070C1B, 0x0E1730, 0x07090F]),
        (-12, [0x060B1D, 0x0D1532, 0x2A2C4E, 0x090A12]),
        (-6, [0x0A1536, 0x232A58, 0x8A4A38, 0x0E0C13]),
        (-3, [0x14244E, 0x43406F, 0x9C5A3A, 0x100D14]),
        (0, [0x1C3766, 0x5E4C68, 0xA3622F, 0x120F12]),
        (6, [0x1F4A80, 0x3A668F, 0x84704E, 0x0F1215]),
        (20, [0x143F70, 0x225C93, 0x3873A3, 0x0B1117]),
    ])
}

/// Colors for some heights of the Sun, in degrees. It mixes the colors for the heights between them.
struct ColorTable {
    private let rows: [(altitude: Double, colors: [RGB])]

    init(_ rows: [(altitude: Double, colors: [UInt32])]) {
        self.rows = rows.map { ($0.altitude, $0.colors.map(RGB.init)) }
    }

    func colors(at altitude: Double) -> [RGB] {
        guard let above = rows.first(where: { $0.altitude >= altitude }) else { return rows[rows.count - 1].colors }
        guard let below = rows.last(where: { $0.altitude < altitude }) else { return above.colors }
        let part = (altitude - below.altitude) / (above.altitude - below.altitude)
        return zip(below.colors, above.colors).map { $0.mixed(with: $1, by: part) }
    }

    /// For a table with one color in each row.
    func color(at altitude: Double) -> Color {
        colors(at: altitude)[0].color
    }
}

struct RGB {
    /// Red, green and blue from 0 to 1.
    private let values: SIMD3<Double>

    init(_ hex: UInt32) {
        values = SIMD3(Double(hex >> 16 & 0xFF), Double(hex >> 8 & 0xFF), Double(hex & 0xFF)) / 255
    }

    private init(_ values: SIMD3<Double>) {
        self.values = values
    }

    var color: Color { Color(red: values.x, green: values.y, blue: values.z) }

    func mixed(with other: RGB, by part: Double) -> RGB {
        RGB(values + (other.values - values) * part)
    }

    static let white = RGB(0xFFFFFF)
    static let black = RGB(0x000000)

    /// Whether white text has more contrast on this color than black text. The better one of the two
    /// always has 4.58:1 or more, and WCAG AA needs 4.5:1. A lighter black is not sufficient.
    var needsWhiteInk: Bool { contrast(with: .white) > contrast(with: .black) }

    /// The contrast ratio of WCAG 2, from 1 to 21.
    private func contrast(with other: RGB) -> Double {
        let (a, b) = (luminance, other.luminance)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    private var luminance: Double {
        func linear(_ value: Double) -> Double {
            value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(values.x) + 0.7152 * linear(values.y) + 0.0722 * linear(values.z)
    }
}
