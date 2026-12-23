import SwiftUI

struct GameLeaderboardRoute: View {
    @State private var viewModel: GameLeaderboardViewModel

    init(viewModel: GameLeaderboardViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        return GameLeaderboardScreen(
            entries: viewModel.entries,
            currentUid: viewModel.currentUid,
            currentScore: viewModel.currentScore,
            currentLevel: viewModel.currentLevel,
            nicknameInput: $viewModel.nicknameInput,
            nicknameError: viewModel.nicknameError,
            isBanned: viewModel.isBanned,
            isPublishing: viewModel.isPublishing,
            publishSuccess: viewModel.publishSuccess,
            publishFailed: viewModel.publishFailed,
            reportSent: viewModel.reportSent,
            loading: viewModel.loading,
            onNicknameChanged: viewModel.onNicknameChanged,
            onPublish: viewModel.publishCurrentScore,
            onReport: viewModel.requestReport
        )
        .alert(
            "game_leaderboard_report_title",
            isPresented: Binding(
                get: { return viewModel.reportingEntry != nil },
                set: { shown in
                    if !shown {
                        viewModel.reportingEntry = nil
                    }
                }
            ),
            presenting: viewModel.reportingEntry
        ) { _ in
            Button("game_leaderboard_report_confirm", role: .destructive) {
                viewModel.confirmReport()
            }
            Button("cancel", role: .cancel) {
                viewModel.reportingEntry = nil
            }
        } message: { target in
            Text(verbatim: L10n.format("game_leaderboard_report_msg", target.displayName))
        }
        .toolbar(.hidden, for: .tabBar)
    }
}
