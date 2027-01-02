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

/// The fruit of Yalda Night, cut open so that its seeds are visible.
struct PomegranatePicture: View {
    var body: some View {
        Canvas { context, size in
            // All positions are parts of the size.
            context.scaleBy(x: size.width, y: size.height)
            func circle(x: Double, y: Double, radius: Double) -> Path {
                Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius))
            }
            let crown = Path {
                $0.addLines([
                    CGPoint(x: 0.4, y: 0.24), CGPoint(x: 0.31, y: 0.02), CGPoint(x: 0.43, y: 0.1), CGPoint(x: 0.5, y: 0),
                    CGPoint(x: 0.57, y: 0.1), CGPoint(x: 0.69, y: 0.02), CGPoint(x: 0.6, y: 0.24),
                ])
            }
            let red = GraphicsContext.Shading.color(RGB(0xC4283C).color)
            context.fill(crown, with: red)
            context.fill(circle(x: 0.5, y: 0.58, radius: 0.42), with: red)
            context.fill(circle(x: 0.5, y: 0.58, radius: 0.3), with: .color(RGB(0xFBE6CC).color))
            context.fill(circle(x: 0.5, y: 0.58, radius: 0.08), with: red)
            for seed in 0..<6 {
                let angle = Double(seed) * .pi / 3
                context.fill(circle(x: 0.5 + 0.185 * cos(angle), y: 0.58 + 0.185 * sin(angle), radius: 0.08), with: red)
            }
        }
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
