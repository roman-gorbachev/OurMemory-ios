import SwiftUI

struct GameNavigationDestinations: ViewModifier {
    let container: AppDIContainer
    let router: MainRouter

    func body(content: Content) -> some View {
        return content.navigationDestination(for: GameDestination.self) { destination in
            switch destination {
            case .hub:
                GameWebRoute(
                    viewModel: container.buildGameWebViewModel(),
                    onClose: router.pop,
                    onOpenVeteran: router.openVeteran,
                    onOpenMemoryRoute: { router.push(GameDestination.memoryRoute) },
                    onOpenLeaderboard: { router.push(GameDestination.leaderboard) }
                )
            case .memoryRoute:
                MemoryRouteRoute(
                    viewModel: container.buildMemoryRouteViewModel(),
                    onOpenVeteran: router.openVeteran
                )
            case .leaderboard:
                GameLeaderboardRoute(viewModel: container.buildGameLeaderboardViewModel())
            }
        }
    }
}
