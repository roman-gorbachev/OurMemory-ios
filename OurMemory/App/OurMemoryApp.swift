import GoogleSignIn
import SwiftUI
#if !EMULATOR
import YandexMapsMobile
#endif

@main
struct OurMemoryApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                if let container = appDelegate.container {
                    RootView(container: container)
                } else {
                    ConfigurationErrorView()
                }
            }
            .onOpenURL { url in
                if !GIDSignIn.sharedInstance.handle(url) {
                    _ = DeepLinkCenter.shared.handle(url)
                }
            }
            .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
                if let url = activity.webpageURL {
                    _ = DeepLinkCenter.shared.handle(url)
                }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            #if !EMULATOR
            guard ProcessInfo.processInfo.environment["OURMEMORY_UNIT_TESTS"] != "1" else { return }
            switch phase {
            case .active:
                YMKMapKit.sharedInstance().onStart()
            case .background:
                YMKMapKit.sharedInstance().onStop()
            default:
                break
            }
            #endif
        }
    }
}
