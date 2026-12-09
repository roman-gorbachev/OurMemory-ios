import SwiftUI

struct MapControls: View {
    private static let size: CGFloat = 44

    let categories: Set<VeteranCategory>
    let isSatellite: Bool
    let onCategoryToggle: (VeteranCategory) -> Void
    let onMapTypeTap: () -> Void
    let onMyLocationTap: () -> Void

    var body: some View {
        return VStack(spacing: 0) {
            CategoryFilterMenu(categories: categories, onCategoryToggle: onCategoryToggle)
                .frame(width: Self.size, height: Self.size)
            Divider()
            Button(action: onMapTypeTap) {
                Image(systemName: isSatellite ? "map" : "globe.europe.africa")
                    .frame(width: Self.size, height: Self.size)
            }
            .accessibilityLabel(isSatellite ? "scheme" : "satellite")
            Divider()
            Button(action: onMyLocationTap) {
                Image(systemName: "location")
                    .frame(width: Self.size, height: Self.size)
            }
            .accessibilityLabel("my_location")
        }
        .font(.title3)
        .foregroundStyle(Palette.primary)
        .frame(width: Self.size)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: CornerRadius.large, style: .continuous))
        .shadow(color: Palette.shadow, radius: Shadow.largeRadius, y: Shadow.offsetY)
    }
}

#Preview {
    MapControls(
        categories: VeteranCategory.all,
        isSatellite: false,
        onCategoryToggle: { _ in },
        onMapTypeTap: {},
        onMyLocationTap: {}
    )
    .padding()
    .background(Color.gray)
}
