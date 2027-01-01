import SwiftUI
import WidgetKit

/// The Moon as a person at the Place sees it. The code draws it, so it is sharp at each size.
struct MoonPicture: View {
    /// 0° at New Moon, 90° at First Quarter, 180° at Full Moon and 270° at Last Quarter.
    let phaseAngle: Double
    let isUpsideDown: Bool

    /// Always `fullColor` in the app.
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        if renderingMode == .accented {
            // On a tinted or clear Home Screen, iOS gives all colors the same white. So the dark side must be transparent.
            picture.luminanceToAlpha()
        } else {
            picture
        }
    }

    private var picture: some View {
        Canvas { context, size in
            let radius = min(size.width, size.height) / 2
            // The center is at 0, 0, and north is up.
            context.translateBy(x: size.width / 2, y: size.height / 2)
            if isUpsideDown { context.rotate(by: .degrees(180)) }
            let disc = Path(ellipseIn: CGRect(x: -radius, y: -radius, width: 2 * radius, height: 2 * radius))
            context.clip(to: disc)

            if renderingMode == .vibrant {
                // On a light wallpaper, the Lock Screen makes bright colors dark, and dark colors almost disappear. The dark
                // side would then look lit, and a New Moon would look full. So it has only an edge.
                context.stroke(disc, with: .color(.gray), lineWidth: 2)
            } else {
                // The dark side is not black: the Earth gives it a little light.
                context.fill(disc, with: .color(RGB(0x2A3350).color))
                context.drawLayer { darkSide in
                    darkSide.opacity = 0.13
                    drawSurface(in: &darkSide, disc: disc, radius: radius)
                }
            }
            context.drawLayer { lightSide in
                lightSide.clipToLayer { mask in
                    mask.addFilter(.blur(radius: radius * 0.012))
                    mask.fill(litPart(radius: radius), with: .color(.white))
                }
                drawSurface(in: &lightSide, disc: disc, radius: radius)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        // The Moon Phase next to the picture, or the label of the widget, says the same in words.
        .accessibilityHidden(true)
    }

    /// Between the edge of the Moon and the line where the light ends. That line is half of an ellipse.
    private func litPart(radius: CGFloat) -> Path {
        // Before the Full Moon, the right side has light.
        let side: CGFloat = phaseAngle <= 180 ? 1 : -1
        let width = cos(phaseAngle * .pi / 180)
        let steps = 60
        let edge = (0...steps).map { step in
            let angle = Double.pi * (Double(step) / Double(steps) - 0.5)
            return CGPoint(x: side * cos(angle) * radius, y: sin(angle) * radius)
        }
        return Path { path in
            path.addLines(edge + edge.reversed().map { CGPoint(x: $0.x * width, y: $0.y) })
            path.closeSubpath()
        }
    }

    private func drawSurface(in context: inout GraphicsContext, disc: Path, radius: CGFloat) {
        context.fill(
            disc,
            with: .radialGradient(
                Gradient(colors: [RGB(0xFBF7EC).color, RGB(0xEDE7D8).color, RGB(0xC9C3B6).color]),
                center: .zero, startRadius: 0, endRadius: radius * 1.05
            ))
        context.addFilter(.blur(radius: radius * 0.04))
        context.fill(path(of: Self.plains, radius: radius), with: .color(RGB(0x8F8C8A).color.opacity(0.6)))
        context.fill(path(of: Self.craters, radius: radius), with: .color(.white.opacity(0.85)))
    }

    /// One path, so that the color is not darker where two areas are on top of each other.
    private func path(of areas: [Area], radius: CGFloat) -> Path {
        Path { path in
            for area in areas { path.addPath(area.path(radius: radius)) }
        }
    }

    /// A round area on the Moon. All values are degrees on its surface.
    private struct Area {
        /// North and east are positive. East is on the right.
        let latitude, longitude: Double
        let radius: Double

        /// As seen from the Earth. Near the edge of the Moon, the circle becomes a narrow ellipse.
        func path(radius moonRadius: CGFloat) -> Path {
            let (latitude, longitude, size) = (latitude * .pi / 180, longitude * .pi / 180, radius * .pi / 180)
            let (x, y) = (cos(latitude) * sin(longitude), -sin(latitude))
            let half = CGSize(width: sin(size) * cos(latitude) * cos(longitude), height: sin(size))
            let ellipse = CGRect(x: -half.width, y: -half.height, width: 2 * half.width, height: 2 * half.height)
            return Path(ellipseIn: ellipse).applying(
                CGAffineTransform(scaleX: moonRadius, y: moonRadius)
                    .translatedBy(x: x * cos(size), y: y * cos(size))
                    .rotated(by: atan2(y, x))
            )
        }
    }

    /// The dark plains that a person can see without a telescope.
    private static let plains = [
        Area(latitude: 34, longitude: -15, radius: 18), // Mare Imbrium
        Area(latitude: 27, longitude: 18, radius: 11), // Mare Serenitatis
        Area(latitude: 8, longitude: 31, radius: 13), // Mare Tranquillitatis
        Area(latitude: 16, longitude: 59, radius: 9), // Mare Crisium
        Area(latitude: -8, longitude: 52, radius: 12), // Mare Fecunditatis
        Area(latitude: -15, longitude: 35, radius: 6), // Mare Nectaris
        Area(latitude: 13, longitude: 4, radius: 5), // Mare Vaporum
        Area(latitude: 58, longitude: -30, radius: 5), // Mare Frigoris, from west to east
        Area(latitude: 60, longitude: -8, radius: 5),
        Area(latitude: 58, longitude: 14, radius: 5),
        Area(latitude: 23, longitude: -54, radius: 17), // Oceanus Procellarum, from north to south
        Area(latitude: 3, longitude: -45, radius: 15),
        Area(latitude: -10, longitude: -23, radius: 8), // Mare Cognitum
        Area(latitude: -21, longitude: -17, radius: 11), // Mare Nubium
        Area(latitude: -24, longitude: -39, radius: 7), // Mare Humorum
    ]

    /// The bright craters.
    private static let craters = [
        Area(latitude: -43, longitude: -11, radius: 4), // Tycho
        Area(latitude: 10, longitude: -20, radius: 3), // Copernicus
        Area(latitude: 8, longitude: -38, radius: 2), // Kepler
        Area(latitude: 24, longitude: -47, radius: 2), // Aristarchus
    ]
}

/// A Moon in small, on the ground or in the sky of the present moment.
struct SmallMoonPicture: View {
    let phaseAngle: Double
    let isUpsideDown: Bool

    var body: some View {
        MoonPicture(phaseAngle: phaseAngle, isUpsideDown: isUpsideDown)
            // In light mode, the ground and the sky in Daylight are almost as bright as the Moon.
            .overlay { Circle().strokeBorder(.primary.opacity(0.25), lineWidth: 0.5) }
    }
}
