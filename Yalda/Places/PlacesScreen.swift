import SkyReports
import SwiftUI

/// The list of Places. The user can search for a new one, select one for the main screen, change the order and delete.
struct PlacesScreen: View {
    let store: PlaceStore
    let finder: CurrentLocationFinder

    @State private var text = ""
    @State private var isSearchFieldActive: Bool
    @Environment(\.dismiss) private var dismiss

    init(store: PlaceStore, finder: CurrentLocationFinder) {
        (self.store, self.finder) = (store, finder)
        // A new user can type at once.
        _isSearchFieldActive = State(initialValue: store.places.isEmpty)
    }

    var body: some View {
        NavigationStack {
            Group {
                if text.isEmpty {
                    list
                } else {
                    PlaceSearchResults(text: text) {
                        store.add($0)
                        dismiss()
                    }
                }
            }
            .navigationTitle("Places")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !store.places.isEmpty {
                    ToolbarItem(placement: .topBarLeading) { EditButton() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .searchable(text: $text, isPresented: $isSearchFieldActive, prompt: "City, postcode or address")
        .autocorrectionDisabled()
        .onChange(of: store.currentLocation == nil) { _, isMissing in
            if !isMissing { dismiss() }
        }
    }

    private var list: some View {
        List {
            ForEach(store.places) { place in
                PlaceRow(place: place) {
                    store.select(place.id)
                    if place.isCurrentLocation { finder.select() }
                    dismiss()
                }
            }
            .onMove(perform: store.move)
            .onDelete(perform: store.delete)
            CurrentLocationSection(isInList: store.currentLocation != nil, finder: finder)
        }
    }
}

private struct PlaceRow: View {
    let place: SavedPlace
    let select: () -> Void

    @Environment(\.editMode) private var editMode
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Button {
            if editMode?.wrappedValue.isEditing != true { select() }
        } label: {
            PlaceLabel(name: place.name, details: details) {
                // The text below the name says the same, so very large text gets the room.
                if place.isCurrentLocation, !textSize.isAccessibilitySize {
                    Image(systemName: "location.fill")
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var details: Text? {
        if place.isCurrentLocation { return place.place.name.map { _ in Text("Current Location") } }
        return place.region.map { Text($0) }
    }
}

/// The name of a Place and where it is, for a row that the user can tap.
struct PlaceLabel<Accessory: View>: View {
    let name: String
    let details: Text?
    @ViewBuilder let accessory: Accessory

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(name)
                if let details {
                    details
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            accessory
        }
        .contentShape(.rect)
    }
}

/// The button for Current Location when it is not in the list, and the reason when the phone gives no position.
private struct CurrentLocationSection: View {
    let isInList: Bool
    let finder: CurrentLocationFinder

    @Environment(\.openURL) private var openURL

    var body: some View {
        if !isInList || finder.problem != nil {
            Section {
                if !isInList {
                    searchButton { Label("Use Current Location", systemImage: "location") }
                }
                if let problem = finder.problem { explanation(problem) }
            }
        }
    }

    private func searchButton(@ViewBuilder label: () -> some View) -> some View {
        Button(action: finder.select) {
            HStack {
                label()
                Spacer()
                if finder.isSearching { ProgressView() }
            }
        }
    }

    @ViewBuilder private func explanation(_ problem: CurrentLocationFinder.Problem) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if isInList { Text("Current Location shows the last known position.") }
            switch problem {
            case .notAllowed:
                Text(
                    "Yalda doesn't have permission to use your location. You can change this in Settings > Privacy & Security > Location Services. Everything else works without it."
                )
            case .servicesOff:
                Text(
                    "Location Services are off on this iPhone. To turn them on, open the Settings app and go to Privacy & Security > Location Services. Everything else works without them."
                )
            case .restricted:
                Text(
                    "This iPhone doesn't let apps use its location. Screen Time or a profile of an organization can be the reason."
                )
            case .notFound:
                Text("Your iPhone can't find its position now.")
            }
        }
        .font(.subheadline)
        switch problem {
        case .notAllowed:
            Button("Open Settings") { openURL(URL(string: UIApplication.openSettingsURLString)!) }
        // If it is not in the list, the button above does the same.
        case .notFound where isInList:
            searchButton { Text("Try again") }
        // iOS has a link to the page of this app, but the switch for Location Services is not there.
        case .servicesOff, .restricted, .notFound:
            EmptyView()
        }
    }
}
