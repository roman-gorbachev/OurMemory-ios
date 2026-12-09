import SwiftUI

struct CategoryFilterMenu: View {
    let categories: Set<VeteranCategory>
    let onCategoryToggle: (VeteranCategory) -> Void

    var body: some View {
        return Menu {
            ForEach(VeteranCategory.allCases, id: \.self) { category in
                Toggle(isOn: Binding(
                    get: { return categories.contains(category) },
                    set: { _ in onCategoryToggle(category) }
                )) {
                    Text(category.titleKey)
                }
            }
        } label: {
            Image(systemName: categories == VeteranCategory.all ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
        }
    }
}
