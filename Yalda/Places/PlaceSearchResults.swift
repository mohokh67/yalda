import MapKit
import SwiftUI

/// The Places that match the text in the search field.
struct PlaceSearchResults: View {
    let text: String
    let onSelect: (SavedPlace) -> Void

    @State private var search = PlaceSearch()
    @State private var selection: MKLocalSearchCompletion?
    @State private var isSelectionFailed = false

    var body: some View {
        List {
            if case .found(let suggestions) = search.status {
                ForEach(suggestions, id: \.self, content: row)
            }
        }
        .listStyle(.plain)
        .overlay { message }
        .disabled(selection != nil)
        .onChange(of: text, initial: true) { search.search(for: text) }
        .task(id: selection) { await select() }
        .alert("This place isn't available now", isPresented: $isSelectionFailed) {
        } message: {
            Text("Yalda can't get its position and time zone. Check your internet connection, then try again.")
        }
    }

    private func row(_ suggestion: MKLocalSearchCompletion) -> some View {
        Button {
            selection = suggestion
        } label: {
            PlaceLabel(name: suggestion.title, details: suggestion.subtitle.isEmpty ? nil : Text(suggestion.subtitle)) {
                if suggestion == selection { ProgressView() }
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var message: some View {
        switch search.status {
        case .found(let suggestions) where suggestions.isEmpty:
            ContentUnavailableView.search(text: text)
        case .notAvailable:
            ContentUnavailableView {
                Label("Search isn't available", systemImage: "wifi.slash")
            } description: {
                Text("Yalda needs the internet to find a place. Check your connection, then try again.")
            } actions: {
                Button("Try again") { search.search(for: text) }
            }
        case .searching:
            ProgressView()
        case .idle, .found:
            EmptyView()
        }
    }

    private func select() async {
        guard let selection else { return }
        do {
            let place = try await search.place(for: selection)
            // The user can close the screen before the answer comes.
            try Task.checkCancellation()
            onSelect(place)
        } catch {
            isSelectionFailed = !Task.isCancelled
        }
        self.selection = nil
    }
}
