import SwiftUI

struct RewardSheet: View {
    private static let imageSize: CGFloat = 180

    let item: RewardCount

    var body: some View {
        return VStack(spacing: Spacing.xl) {
            RewardImage(reward: item.reward)
                .frame(width: Self.imageSize, height: Self.imageSize)
            Text(item.reward.nameKey)
                .appStyle(.title2, weight: .bold)
                .multilineTextAlignment(.center)
            if item.count > 1 {
                RewardTimes(count: item.count)
            }
            if let source = item.reward.imageSource {
                Link(destination: source) {
                    Text("wikimedia_commons")
                }
            }
        }
        .padding(.horizontal, Spacing.xxl)
        .padding(.vertical, Spacing.xxxl)
    }
}

#Preview {
    RewardSheet(item: RewardCount(reward: .heroUssr, count: 1))
}
