import SwiftUI

struct GameLeaderboardScreen: View {
    let entries: [LeaderboardEntry]
    let currentUid: String?
    let currentScore: Int
    let currentLevel: Int
    @Binding var nicknameInput: String
    let nicknameError: LeaderboardNicknameError?
    let isBanned: Bool
    let isPublishing: Bool
    let publishSuccess: Bool
    let publishFailed: Bool
    let reportSent: Bool
    let loading: Bool
    let onNicknameChanged: (String) -> Void
    let onPublish: () -> Void
    let onReport: (LeaderboardEntry) -> Void

    var body: some View {
        return List {
            Section {
                playerCard
            }
            if reportSent {
                Section {
                    Text("game_leaderboard_report_sent")
                        .appStyle(.caption)
                        .foregroundStyle(Palette.primary)
                }
            }
            Section {
                if loading {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                } else if entries.isEmpty {
                    Text("game_leaderboard_empty")
                        .appStyle(.body)
                        .foregroundStyle(Palette.onSurfaceVariant)
                } else {
                    ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                        leaderboardRow(rank: index + 1, entry: entry)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("game_leaderboard_title")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var playerCard: some View {
        return VStack(alignment: .leading, spacing: Spacing.s) {
            Text(verbatim: L10n.format("game_leaderboard_your_score", currentScore, currentLevel))
                .appStyle(.subheadline, weight: .bold)
            if currentUid == nil {
                Text("game_leaderboard_sign_in_required")
                    .appStyle(.caption)
                    .foregroundStyle(Palette.onSurfaceVariant)
            } else if isBanned {
                Text("game_leaderboard_banned")
                    .appStyle(.caption)
                    .foregroundStyle(.red)
            } else {
                TextField("game_leaderboard_nickname_label", text: Binding(
                    get: { return nicknameInput },
                    set: { onNicknameChanged($0) }
                ))
                .textFieldStyle(.roundedBorder)
                if let errorKey = nicknameErrorKey {
                    Text(LocalizedStringKey(errorKey))
                        .appStyle(.caption)
                        .foregroundStyle(.red)
                }
                Button("game_leaderboard_publish", action: onPublish)
                    .buttonStyle(.borderedProminent)
                    .disabled(isPublishing)
                if publishSuccess {
                    Text("game_leaderboard_published")
                        .appStyle(.caption)
                        .foregroundStyle(Palette.primary)
                }
                if publishFailed {
                    Text("game_leaderboard_publish_error")
                        .appStyle(.caption)
                        .foregroundStyle(.red)
                }
            }
        }
        .padding(.vertical, Spacing.xs)
    }

    private var nicknameErrorKey: String? {
        switch nicknameError {
        case .tooShortOrLong:
            return "game_leaderboard_nickname_length_error"
        case .invalidCharacters:
            return "game_leaderboard_nickname_chars_error"
        case .offensive:
            return "game_leaderboard_nickname_offensive_error"
        case nil:
            return nil
        }
    }

    private func leaderboardRow(rank: Int, entry: LeaderboardEntry) -> some View {
        let isSelf = entry.uid == currentUid
        return HStack(spacing: Spacing.m) {
            Text(verbatim: "#\(rank)")
                .appStyle(.headline, weight: .bold)
                .foregroundStyle(Palette.primary)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: entry.displayName)
                    .appStyle(.body, weight: .semibold)
                Text(verbatim: L10n.format("game_leaderboard_level_badge", entry.level))
                    .appStyle(.caption)
                    .foregroundStyle(Palette.onSurfaceVariant)
            }
            Spacer()
            Text(verbatim: "\(entry.score)")
                .appStyle(.headline, weight: .bold)
            if currentUid != nil && !isSelf {
                Button("game_leaderboard_report_action") {
                    onReport(entry)
                }
                .buttonStyle(.borderless)
                .appStyle(.caption)
            }
        }
        .listRowBackground(isSelf ? Palette.primaryContainer : Palette.surface)
    }
}
