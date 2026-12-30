import SwiftUI

/// The ground when there is no Place.
struct FirstStart: View {
    let findPlace: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Where is your horizon?")
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text("Add a place to see its Sunrise, Sunset and Daylight.")
            Button(action: findPlace) {
                Label("Add a place", systemImage: "plus")
                    .font(.headline)
                    .foregroundStyle(RGB(0x2A1600).color)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(RGB(0xFFC94A).color, in: .capsule)
            }
        }
        .padding(.horizontal, HorizonScreen.sideMargin)
        .padding(.top, 26)
    }
}
