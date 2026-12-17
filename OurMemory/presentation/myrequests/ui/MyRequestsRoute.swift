import SwiftUI

struct MyRequestsRoute: View {
    @State private var viewModel: MyRequestsViewModel
    @Environment(\.scenePhase) private var scenePhase

    init(viewModel: MyRequestsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        return content
            .navigationTitle("my_requests")
            .task { await viewModel.loadNames() }
            .onAppear { viewModel.setActive(scenePhase == .active) }
            .onDisappear { viewModel.setActive(false) }
            .onChange(of: scenePhase) { _, phase in viewModel.setActive(phase == .active) }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.myRequestsUiState {
        case .loading:
            LoadingView()
        case .error:
            VStack {
                ErrorView()
                Button("requests_retry") { viewModel.retry() }
            }
        case .success(let items):
            List(items) { item in
                MyRequestCard(item: item)
            }
            .listStyle(.insetGrouped)
            .overlay {
                if items.isEmpty {
                    ContentUnavailableView("my_requests", systemImage: "tray", description: Text("no_requests_yet_msg"))
                }
            }
        }
    }
}
