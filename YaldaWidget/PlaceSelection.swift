import AppIntents

/// The Place that the user selects for one widget.
struct PlaceSelection: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Place"

    /// `nil` when the list was empty at that time, or when the user deleted the Place later.
    @Parameter(title: "Place")
    var place: PlaceOption?

    /// The selected Place, or else the first one. `nil` when the list is empty.
    func savedPlace() -> SavedPlace? {
        let places = [SavedPlace].load()
        return places.first { $0.id == place?.id } ?? places.first
    }
}

/// A row in the list of Places when the user edits a widget.
struct PlaceOption: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Place"
    static let defaultQuery = PlaceQuery()

    let id: SavedPlace.ID
    private let name: String
    private let details: String?

    init(_ place: SavedPlace) {
        (id, name) = (place.id, place.name)
        // Its name is a city, so this says that the Place moves with the phone.
        details = place.isCurrentLocation && place.place.name != nil ? String(localized: "Current Location") : place.region
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: details.map { "\($0)" })
    }
}

struct PlaceQuery: EntityQuery {
    func suggestedEntities() -> [PlaceOption] { [SavedPlace].load().map(PlaceOption.init) }

    func entities(for ids: [PlaceOption.ID]) -> [PlaceOption] { suggestedEntities().filter { ids.contains($0.id) } }

    /// For a new widget.
    func defaultResult() -> PlaceOption? { suggestedEntities().first }
}
