import MapKit
import SkyReports
import SwiftUI

struct PlaceSearchScreen: View {
    let onSelect: (Place) throws -> Void

    @State private var search = PlaceSearch()
    @State private var text = ""
    @State private var isSearchFieldActive = true
    @State private var selection: MKLocalSearchCompletion?
    @State private var isSelectionFailed = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if case .found(let suggestions) = search.status {
                    ForEach(suggestions, id: \.self, content: row)
                }
            }
            .listStyle(.plain)
            .overlay { message }
            .disabled(selection != nil)
            .navigationTitle("Add a place")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) { dismiss() }
                }
            }
        }
        .searchable(text: $text, isPresented: $isSearchFieldActive, prompt: "City, postcode or address")
        .autocorrectionDisabled()
        .onChange(of: text) { search.search(for: text) }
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
            HStack {
                VStack(alignment: .leading) {
                    Text(suggestion.title)
                    if !suggestion.subtitle.isEmpty {
                        Text(suggestion.subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if suggestion == selection { ProgressView() }
            }
            .contentShape(.rect)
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
            try onSelect(place)
            dismiss()
        } catch {
            isSelectionFailed = !Task.isCancelled
        }
        self.selection = nil
    }
}
