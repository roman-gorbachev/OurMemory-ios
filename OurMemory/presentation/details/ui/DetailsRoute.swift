import SwiftUI

struct DetailsRoute: View {
    @State private var viewModel: DetailsViewModel
    let onShowOnMap: (String) -> Void
    let onAddToHistory: (String) -> Void
    let onReportError: (String) -> Void
    let onVeteranOpen: (String) -> Void

    init(
        viewModel: DetailsViewModel,
        onShowOnMap: @escaping (String) -> Void,
        onAddToHistory: @escaping (String) -> Void,
        onReportError: @escaping (String) -> Void,
        onVeteranOpen: @escaping (String) -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.onShowOnMap = onShowOnMap
        self.onAddToHistory = onAddToHistory
        self.onReportError = onReportError
        self.onVeteranOpen = onVeteranOpen
    }

    var body: some View {
        return content
            .background(Palette.groupedBackground.ignoresSafeArea())
            .alert("sync_failed", isPresented: $viewModel.syncFailed) {}
            .task { await viewModel.load() }
            .task(id: isLoaded) {
                guard isLoaded, viewModel.shouldAskNotifications else {
                    return
                }
                _ = await ReminderNotifications.requestAuthorization()
                viewModel.onAction(.notificationsAsked)
            }
    }

    private var isLoaded: Bool {
        if case .success = viewModel.detailsUiState {
            return true
        }
        return false
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.detailsUiState {
        case .loading:
            LoadingView()
        case .error:
            ErrorView()
        case .success(let data):
            DetailsScreen(
                data: data,
                playbackState: viewModel.playbackState,
                candleState: viewModel.candleState,
                isFavorite: viewModel.isFavorite,
                onAction: viewModel.onAction,
                onShowOnMap: onShowOnMap,
                onAddToHistory: { onAddToHistory(data.veteranId) },
                onReportError: { onReportError(data.veteranId) },
                onVeteranOpen: onVeteranOpen
            )
        }
    }
}
