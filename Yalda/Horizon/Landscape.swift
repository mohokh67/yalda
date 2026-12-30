import SwiftUI

/// The sky and the ground behind the content. The content sets the position of the horizon.
struct Landscape: View {
    let sky: SkyColors
    /// The height of the arc above the horizon.
    let rise: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            sky.zenith.color.frame(height: 2000)
            sky.gradient().frame(height: rise / (1 - SkyColors.middleLocation))
            VStack(spacing: 0) {
                sky.groundInk.opacity(0.55).frame(height: 1)
                LinearGradient(
                    colors: [sky.groundInk.opacity(sky.isDarkMode ? 0.10 : 0.07), .clear], startPoint: .top, endPoint: .bottom
                )
                .frame(height: 96)
                sky.ground.color.frame(height: 2000)
            }
            .background(sky.ground.color)
            .alignmentGuide(.horizon) { $0[.top] }
        }
    }
}

extension VerticalAlignment {
    private enum Horizon: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat { context[.bottom] }
    }

    static let horizon = VerticalAlignment(Horizon.self)
}
