import SkyReports
import SwiftUI

/// The pictures in the list of coming events. They show the type of an eclipse, but not how much is covered.
struct SunPicture: View {
    var body: some View {
        Circle()
            .fill(RGB.accent.color)
            .padding(8)
            .background(RGB.accent.color.opacity(0.3), in: .circle)
    }
}

struct FullMoonPicture: View {
    let isUpsideDown: Bool

    var body: some View {
        SmallMoonPicture(phaseAngle: 180, isUpsideDown: isUpsideDown)
    }
}

/// A Moon that is not in the night sky.
struct SmallMoonPicture: View {
    let phaseAngle: Double
    let isUpsideDown: Bool

    var body: some View {
        MoonPicture(phaseAngle: phaseAngle, isUpsideDown: isUpsideDown)
            // In light mode, the ground is almost as bright as the Moon.
            .overlay { Circle().strokeBorder(.primary.opacity(0.25), lineWidth: 0.5) }
    }
}

struct SolarEclipsePicture: View {
    let kind: SkyReport.Eclipse.Kind

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size.width
            let moon = Circle().fill(RGB(0x232C42).color)
            switch kind {
            case .partial:
                Circle().fill(RGB.accent.color)
                    .overlay { moon.offset(x: size * 0.28, y: size * -0.2) }
                    .clipShape(.circle)
            case .annular:
                // A ring of the Sun stays visible.
                Circle().fill(RGB.accent.color)
                    .overlay { moon.padding(size * 0.12) }
            case .total:
                // Only the glow around the Sun stays visible.
                Circle().fill(RGB.accent.color.opacity(0.3))
                    .overlay { moon.padding(size * 0.2) }
            }
        }
    }
}

struct LunarEclipsePicture: View {
    let kind: SkyReport.Eclipse.Kind
    let isUpsideDown: Bool

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size.width
            let offset = kind == .total ? 0 : size
            FullMoonPicture(isUpsideDown: isUpsideDown)
                // The light that goes through the air of the Earth makes the shadow red.
                .overlay { Circle().fill(RGB(0x7A2412).color.opacity(0.75)).offset(x: offset * 0.5, y: offset * 0.35) }
                .clipShape(.circle)
        }
    }
}
