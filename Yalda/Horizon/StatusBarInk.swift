import SwiftUI

/// Sets the color of the text in the status bar.
///
/// Without this, iOS selects the color from the brightness below the text. But it keeps white text from a night sky
/// until the sky is very bright, so the text of a sky in the morning depends on the page before it.
struct StatusBarInk: UIViewControllerRepresentable {
    /// `nil` when iOS selects the color.
    let isWhite: Bool?

    func makeUIViewController(context: Context) -> Controller { Controller() }

    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.style =
            switch isWhite {
            case true: .lightContent
            case false: .darkContent
            case nil: .default
            }
    }

    final class Controller: UIViewController {
        var style = UIStatusBarStyle.default {
            didSet { setNeedsStatusBarAppearanceUpdate() }
        }

        override var preferredStatusBarStyle: UIStatusBarStyle { style }
    }
}
