import SwiftUI

struct TourRoute: View {
    @State private var viewModel: TourViewModel

    init(viewModel: TourViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        return content
            .navigationBarTitleDisplayMode(.inline)
            .alert("legacy_progress", isPresented: $viewModel.offerMigration) {
                Button("transfer_progress") { viewModel.migrate(true) }
                Button("cancel", role: .cancel) { viewModel.migrate(false) }
            }
            .task { await viewModel.load() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.tourUiState {
        case .loading:
            LoadingView()
        case .error:
            ErrorView()
        case .success(let data):
            TourScreen(data: data, playbackState: viewModel.playbackState, onAction: viewModel.onAction)
        }
    }
}
