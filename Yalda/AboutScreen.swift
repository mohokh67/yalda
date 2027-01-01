import SwiftUI

/// Where the data comes from, what the app does with the information of the user, and the license of Astronomy Engine.
///
/// Each sentence about privacy must be true for the code of the app and of the widgets.
struct AboutScreen: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Sun and Moon data") {
                    Text("Yalda uses Astronomy Engine by Don Cross to calculate all Sun and Moon data on your iPhone.")
                    Text(
                        "Yalda changed one value in Astronomy Engine, the size of the Earth's shadow, so that the times of a Lunar Eclipse are closer to NASA's."
                    )
                    Link("Astronomy Engine on GitHub", destination: URL(string: "https://github.com/cosinekitty/astronomy")!)
                }
                Section("Privacy") {
                    Text("Yalda has no account, ads, analytics or tracking.")
                    Text("The list of your saved places stays on this iPhone. A backup of your iPhone can include it.")
                    Text("When you search for a place, Apple processes the text that you type and the result that you select.")
                    Text(
                        "If Current Location is in your list, Yalda sends your position to Apple to get the name and time zone of that place."
                    )
                    Link("Privacy policy", destination: URL(string: "https://koolstuff.app/products/yalda/privacy/")!)
                }
                Section("License of Astronomy Engine") {
                    ForEach(Self.licenseParagraphs, id: \.self) { Text($0) }
                        .font(.footnote)
                        .listRowSeparator(.hidden)
                }
            }
            .navigationTitle("About Yalda")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
    }

    /// From the `LICENSE` file in the package of Astronomy Engine, which Xcode copies into the app. The lines of the
    /// file are longer than the ones on the screen, so only the paragraphs keep their ends.
    private static let licenseParagraphs: [String] = {
        let file = Bundle.main.url(forResource: "LICENSE", withExtension: nil)!
        return try! String(contentsOf: file, encoding: .utf8)
            .split(separator: "\n\n")
            .map { $0.split(separator: "\n").joined(separator: " ") }
    }()
}
