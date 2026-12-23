import SwiftUI

struct QuestCheckpointSheet: View {
    let stop: QuestStop
    let mode: QuestCheckMode
    let useBelarusian: Bool
    let wrongOptionIndex: Int?
    let onAnswer: (Int) -> Void

    var body: some View {
        let name = useBelarusian ? stop.titleBe : stop.titleRu
        let story = useBelarusian ? stop.storyBe : stop.storyRu
        let question = useBelarusian ? stop.questionBe : stop.questionRu
        let options = useBelarusian ? stop.optionsBe : stop.optionsRu
        return NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.m) {
                    Text(verbatim: L10n.format("game_route_checkpoint_reward", mode.points))
                        .appStyle(.caption, weight: .bold)
                        .foregroundStyle(Palette.primary)
                    Text(verbatim: name)
                        .appStyle(.title3, weight: .bold)
                    Text(verbatim: story)
                        .appStyle(.body)
                        .foregroundStyle(Palette.onSurfaceVariant)
                    Text(verbatim: question)
                        .appStyle(.headline, weight: .semibold)
                    VStack(spacing: Spacing.s) {
                        ForEach(Array(options.enumerated()), id: \.offset) { index, option in
                            let isWrong = wrongOptionIndex == index
                            Button {
                                onAnswer(index)
                            } label: {
                                Text(verbatim: option)
                                    .appStyle(.body)
                                    .foregroundStyle(isWrong ? Color.red : Palette.onSurface)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(Spacing.m)
                                    .background(Palette.surface)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14)
                                            .stroke(isWrong ? Color.red : Palette.outline, lineWidth: isWrong ? 2 : 1)
                                    )
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if wrongOptionIndex != nil {
                        Text("game_route_wrong_answer")
                            .appStyle(.caption)
                            .foregroundStyle(.red)
                    }
                }
                .padding(Spacing.l)
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
