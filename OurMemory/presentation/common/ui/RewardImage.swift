import NukeUI
import SwiftUI

struct RewardImage: View {
    let reward: Reward

    var body: some View {
        if let url = reward.imageURL {
            LazyImage(url: url) { state in
                if let image = state.image {
                    image.resizable().scaledToFit()
                } else {
                    placeholder
                }
            }
        } else {
            placeholder
        }
    }

    private var placeholder: some View {
        return Image(reward.imageName).resizable().scaledToFit()
    }
}
