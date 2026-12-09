import SwiftUI

struct AdminVeteransRoute: View {
    private static let marks: [(String, LocalizedStringKey, Color)] = [
        ("green", "veteran_color_green", .green), ("red", "veteran_color_red", .red),
        ("blue", "veteran_color_blue", .blue), ("yellow", "veteran_color_yellow", .yellow)
    ]

    private static let portraitSize: CGFloat = 40

    @State private var viewModel: AdminVeteransViewModel
    let onOpen: (AdminDestination) -> Void

    init(viewModel: AdminVeteransViewModel, onOpen: @escaping (AdminDestination) -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onOpen = onOpen
    }

    var body: some View {
        return content
            .navigationTitle("veterans")
            .searchable(text: $viewModel.search, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("search_by_name"))
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        onOpen(.veteranEditor(veteranId: ""))
                    } label: {
                        Label("add_veteran", systemImage: "plus")
                    }
                }
            }
            .onAppear { Task { await viewModel.load() } }
            .alert("veteran_color_error", isPresented: $viewModel.colorError) {
                Button("cancel", role: .cancel) {}
            }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.adminVeteransUiState {
        case .loading:
            LoadingView()
        case .error:
            ErrorView()
        case .success(let items):
            List {
                Section {
                    GuideLinkRow(title: "how_to_add_a_veteran") { onOpen(.guide(section: .veteran)) }
                }
                Section {
                    ForEach(items) { item in
                        HStack {
                            DisclosureButton {
                                onOpen(.veteranEditor(veteranId: item.id))
                            } label: {
                                HStack(spacing: Spacing.l) {
                                    PortraitImage(url: item.portrait)
                                        .frame(width: Self.portraitSize, height: Self.portraitSize)
                                        .clipShape(Circle())
                                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                                        Text(verbatim: item.name).appStyle(.headline)
                                        Text(verbatim: item.years)
                                            .appStyle(.subheadline)
                                            .foregroundStyle(Palette.onSurfaceVariant)
                                    }
                                }
                            }
                            Menu {
                                Button("veteran_color_none") { Task { await viewModel.setColor(item.id, color: nil) } }
                                ForEach(Self.marks.indices, id: \.self) { index in
                                    let (key, title, _) = Self.marks[index]
                                    Button(title) { Task { await viewModel.setColor(item.id, color: key) } }
                                }
                            } label: {
                                let mark = Self.marks.first { return $0.0 == item.color }
                                Image(systemName: mark == nil ? "circle" : "circle.fill")
                                    .foregroundStyle(mark?.2 ?? Palette.onSurfaceVariant)
                                    .accessibilityLabel(Text(mark?.1 ?? "veteran_color_none"))
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }
}
