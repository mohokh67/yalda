// PROTOTYPE, throwaway. Issue #3.
// Question: what must the main screen and the Today widget look like?
// Three designs on one screen. The bar at the bottom switches design, case, mode and screen.
// Launch arguments: -design A|B|C  -case day|evening|polar|noplace  -mode light|dark
//                   -screen main|widgets  -page 0|1|2  -bar on|off

import SwiftUI

@main
struct PrototypeApp: App {
    var body: some Scene {
        WindowGroup { PrototypeRoot() }
    }
}

enum Design: String, CaseIterable, Identifiable {
    case horizon = "A", almanac = "B", layers = "C"
    var id: Self { self }
    var title: String {
        switch self {
        case .horizon: "Horizon"
        case .almanac: "Almanac"
        case .layers: "Layers"
        }
    }
}

enum ScreenKind: String { case main, widgets }

struct PrototypeRoot: View {
    @State private var design = Self.argument("design").flatMap(Design.init) ?? .horizon
    @State private var sample = Self.argument("case").flatMap(SampleCase.init) ?? .day
    @State private var isDark = Self.argument("mode") == "dark"
    @State private var screen = Self.argument("screen").flatMap(ScreenKind.init) ?? .main
    @State private var statusBarOnDark: Bool?
    private let showsBar = Self.argument("bar") != "off"

    static func argument(_ name: String) -> String? { UserDefaults.standard.string(forKey: name) }

    var body: some View {
        let report = Report.sample(sample)
        Group {
            switch screen {
            case .main: mainScreen(report)
            case .widgets: WidgetStage(design: design, report: report)
            }
        }
        .id("\(design.rawValue)\(sample.rawValue)\(screen.rawValue)")
        .environment(\.colorScheme, isDark ? .dark : .light)
        .overlay(alignment: .bottom) {
            if showsBar {
                SwitcherBar(design: $design, sample: $sample, isDark: $isDark, screen: $screen)
            }
        }
        .onPreferenceChange(StatusBarOnDark.self) { statusBarOnDark = $0 }
        // Only for the color of the status bar. The designs read the colorScheme that is set above.
        .preferredColorScheme((statusBarOnDark ?? isDark) ? .dark : .light)
    }

    @ViewBuilder private func mainScreen(_ report: Report) -> some View {
        switch design {
        case .horizon: HorizonMain(report: report)
        case .almanac: AlmanacMain(report: report)
        case .layers: LayersMain(report: report)
        }
    }
}

/// A design sets this when the area below the status bar is dark or light, independent of the mode.
struct StatusBarOnDark: PreferenceKey {
    static let defaultValue: Bool? = nil
    static func reduce(value: inout Bool?, nextValue: () -> Bool?) { value = nextValue() ?? value }
}

/// Vertical scroll that can start at a page, for scripted screenshots. It also covers the status bar after a scroll.
struct PageScroll<Content: View, Cover: View>: View {
    /// Tells the design whether the content is behind the status bar.
    var coverAfter: CGFloat = 8
    @ViewBuilder let content: Content
    @ViewBuilder let cover: (_ offset: CGFloat) -> Cover
    @State private var position = ScrollPosition(edge: .top)
    @State private var offset: CGFloat = 0
    @State private var didJump = false
    private let page = CGFloat(UserDefaults.standard.integer(forKey: "page"))

    var body: some View {
        ScrollView { content.frame(maxWidth: .infinity) }
            .scrollIndicators(.hidden)
            .scrollPosition($position)
            .ignoresSafeArea(edges: .top)
            .onScrollGeometryChange(for: CGSize.self) {
                CGSize(width: $0.contentSize.height, height: $0.containerSize.height)
            } action: { _, size in
                guard page > 0, !didJump, size.width > size.height else { return }
                didJump = true
                position.scrollTo(y: min(page * (size.height - 110), size.width - size.height))
            }
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, y in offset = y }
            .overlay(alignment: .top) { cover(offset) }
    }
}

struct SwitcherBar: View {
    @Binding var design: Design
    @Binding var sample: SampleCase
    @Binding var isDark: Bool
    @Binding var screen: ScreenKind

    var body: some View {
        HStack(spacing: 14) {
            Button { step(-1) } label: { Image(systemName: "chevron.left") }
                .accessibilityLabel("Previous design")
            Text("\(design.rawValue) \(design.title)").frame(minWidth: 74)
            Button { step(1) } label: { Image(systemName: "chevron.right") }
                .accessibilityLabel("Next design")
            Divider().frame(height: 18).overlay(.white.opacity(0.4))
            Menu {
                Picker("Case", selection: $sample) {
                    ForEach(SampleCase.allCases) { Text($0.title).tag($0) }
                }
            } label: { Text(sample.title).frame(minWidth: 84) }
            Button { screen = screen == .main ? .widgets : .main } label: {
                Image(systemName: screen == .main ? "square.grid.2x2" : "iphone")
            }
            .accessibilityLabel(screen == .main ? "Show the widgets" : "Show the main screen")
            Button { isDark.toggle() } label: { Image(systemName: isDark ? "sun.max" : "moon") }
                .accessibilityLabel(isDark ? "Light mode" : "Dark mode")
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(.white)
        .tint(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.black, in: .capsule)
        .overlay(Capsule().strokeBorder(.white.opacity(0.5)))
        .shadow(radius: 8)
        .dynamicTypeSize(.large)
    }

    private func step(_ delta: Int) {
        let all = Design.allCases
        let index = all.firstIndex(of: design)! + delta
        design = all[(index + all.count) % all.count]
    }
}
