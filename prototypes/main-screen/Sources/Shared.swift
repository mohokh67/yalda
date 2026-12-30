// PROTOTYPE, throwaway. Issue #3. Small parts that all designs use. Layout is not shared on purpose.

import SwiftUI

struct RGB {
    var r, g, b: Double
    init(_ hex: UInt32) {
        r = Double(hex >> 16 & 0xFF) / 255
        g = Double(hex >> 8 & 0xFF) / 255
        b = Double(hex & 0xFF) / 255
    }
    var color: Color { Color(red: r, green: g, blue: b) }
    func mixed(with other: RGB, _ t: Double) -> RGB {
        var m = self
        m.r += (other.r - r) * t
        m.g += (other.g - g) * t
        m.b += (other.b - b) * t
        return m
    }
    var luminance: Double {
        func linear(_ c: Double) -> Double { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
    }
}

extension Color {
    init(_ hex: UInt32) { self = RGB(hex).color }
}

/// The lit part of the Moon as a person north of the equator sees it.
struct MoonLitShape: Shape {
    let angle: Double
    func path(in rect: CGRect) -> Path {
        let radius = min(rect.width, rect.height) / 2
        let side: Double = angle <= 180 ? 1 : -1
        let terminator = cos(angle * .pi / 180)
        var path = Path()
        let steps = 60
        for i in 0...steps {
            let t = -Double.pi / 2 + Double.pi * Double(i) / Double(steps)
            let p = CGPoint(x: rect.midX + side * cos(t) * radius, y: rect.midY + sin(t) * radius)
            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        for i in 0...steps {
            let t = Double.pi / 2 - Double.pi * Double(i) / Double(steps)
            path.addLine(to: CGPoint(x: rect.midX + side * terminator * cos(t) * radius, y: rect.midY + sin(t) * radius))
        }
        path.closeSubpath()
        return path
    }
}

/// A Moon with dark plains, for design A.
struct PictureMoon: View {
    let angle: Double
    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            ZStack {
                Circle().fill(Color(0x2A3350))
                surface(size).opacity(0.13)
                surface(size).mask { MoonLitShape(angle: angle).blur(radius: size * 0.012) }
            }
            .clipShape(.circle)
            .frame(width: size, height: size)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func surface(_ size: CGFloat) -> some View {
        Canvas { context, canvas in
            let r = canvas.width / 2
            context.fill(
                Path(ellipseIn: CGRect(origin: .zero, size: canvas)),
                with: .radialGradient(
                    Gradient(colors: [Color(0xFBF7EC), Color(0xEDE7D8), Color(0xC9C3B6)]),
                    center: CGPoint(x: r * 1.1, y: r * 0.9), startRadius: 0, endRadius: r * 1.15
                )
            )
            var plains = context
            plains.addFilter(.blur(radius: size * 0.022))
            // x, y, width, height in units of the radius. North is up.
            let spots: [(Double, Double, Double, Double)] = [
                (-0.32, -0.46, 0.52, 0.46), (0.22, -0.42, 0.32, 0.30), (0.40, -0.10, 0.40, 0.32), (0.74, -0.30, 0.15, 0.20),
                (0.66, 0.12, 0.22, 0.30), (0.48, 0.26, 0.18, 0.18), (-0.62, -0.10, 0.44, 0.62), (-0.20, 0.32, 0.36, 0.28),
                (-0.54, 0.40, 0.20, 0.20), (0.0, -0.78, 0.70, 0.09), (-0.05, 0.02, 0.20, 0.14),
            ]
            for (x, y, w, h) in spots {
                let rect = CGRect(x: r + (x - w / 2) * r, y: r + (y - h / 2) * r, width: w * r, height: h * r)
                plains.fill(Path(ellipseIn: rect), with: .color(Color(0x8F8C8A).opacity(0.62)))
            }
            for (x, y, w) in [(-0.10, 0.66, 0.09), (-0.33, -0.16, 0.07), (0.20, 0.52, 0.05), (-0.62, -0.38, 0.05)] {
                let rect = CGRect(x: r + (x - w / 2) * r, y: r + (y - w / 2) * r, width: w * r, height: w * r)
                plains.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.9)))
            }
        }
    }
}

/// A picture of a Home Screen, with the two widgets at their real size.
/// 158 x 158 and 338 x 158 points are the sizes on a 393-point iPhone. Larger iPhones give more room, not less.
struct WidgetStage: View {
    let design: Design
    let report: Report
    @Environment(\.colorScheme) private var scheme

    private let small = CGSize(width: 158, height: 158)
    private let medium = CGSize(width: 338, height: 158)

    var body: some View {
        VStack(spacing: 24) {
            HStack(alignment: .top, spacing: 22) {
                labelled { frame(small) { smallWidget } }
                VStack(spacing: 20) {
                    iconRow(2)
                    iconRow(2)
                }
                .frame(width: small.width)
            }
            labelled { frame(medium) { mediumWidget } }
            iconRow(4)
            iconRow(4)
            Spacer()
        }
        .frame(width: medium.width)
        .padding(.top, 30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { wallpaper.ignoresSafeArea() }
        .preference(key: StatusBarOnDark.self, value: true)
    }

    @ViewBuilder private var smallWidget: some View {
        switch design {
        case .horizon: HorizonSmall(report: report)
        case .almanac: AlmanacSmall(report: report)
        case .layers: LayersSmall(report: report)
        }
    }

    @ViewBuilder private var mediumWidget: some View {
        switch design {
        case .horizon: HorizonMedium(report: report)
        case .almanac: AlmanacMedium(report: report)
        case .layers: LayersMedium(report: report)
        }
    }

    private func frame(_ size: CGSize, @ViewBuilder content: () -> some View) -> some View {
        content().frame(width: size.width, height: size.height).clipShape(.rect(cornerRadius: 26, style: .continuous))
    }

    private func labelled(@ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 6) {
            content()
            Text("Yalda").font(.caption).foregroundStyle(.white)
        }
    }

    private func iconRow(_ count: Int) -> some View {
        HStack(spacing: 0) {
            ForEach(0..<count, id: \.self) { index in
                if index > 0 { Spacer(minLength: 0) }
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(.white.opacity(scheme == .dark ? 0.13 : 0.32))
                    .frame(width: 60, height: 60)
            }
        }
        .padding(.horizontal, 6)
    }

    private var wallpaper: some View {
        MeshGradient(
            width: 3, height: 3,
            points: [[0, 0], [0.5, 0], [1, 0], [0, 0.45], [0.6, 0.5], [1, 0.4], [0, 1], [0.5, 1], [1, 1]],
            colors: scheme == .dark
                ? [0x14231F, 0x1B2E2B, 0x22302F, 0x1C2A2C, 0x2C3A35, 0x24282F, 0x101819, 0x1B2226, 0x15191E].map { Color($0) }
                : [0x5F8478, 0x6F958A, 0x86A59B, 0x6A8B8E, 0x98AFA1, 0x7F95A3, 0x4F6F72, 0x6A858C, 0x5E7586].map { Color($0) }
        )
    }
}
