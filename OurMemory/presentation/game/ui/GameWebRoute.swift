import AVFoundation
import SwiftUI
import UIKit
import WebKit

struct GameWebRoute: View {
    private static let initTimeoutNanoseconds: UInt64 = 5_000_000_000
    private static let baseFontPoints: CGFloat = 16
    private static let lightBackgroundColor = UIColor(
        red: 0xF8 / 255.0,
        green: 0xF6 / 255.0,
        blue: 0xF5 / 255.0,
        alpha: 1
    )
    private static let darkBackgroundColor = UIColor(
        red: 0x15 / 255.0,
        green: 0x12 / 255.0,
        blue: 0x12 / 255.0,
        alpha: 1
    )

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.locale) private var locale

    @State private var viewModel: GameWebViewModel
    @State private var webView: WKWebView?
    @State private var reloadNonce = 0

    let onClose: () -> Void
    let onOpenVeteran: (String) -> Void
    let onOpenMemoryRoute: () -> Void
    let onOpenLeaderboard: () -> Void

    init(
        viewModel: GameWebViewModel,
        onClose: @escaping () -> Void,
        onOpenVeteran: @escaping (String) -> Void,
        onOpenMemoryRoute: @escaping () -> Void,
        onOpenLeaderboard: @escaping () -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.onClose = onClose
        self.onOpenVeteran = onOpenVeteran
        self.onOpenMemoryRoute = onOpenMemoryRoute
        self.onOpenLeaderboard = onOpenLeaderboard
    }

    var body: some View {
        let isDark = colorScheme == .dark
        let bgUiColor = isDark ? Self.darkBackgroundColor : Self.lightBackgroundColor
        return GeometryReader { proxy in
            let config = makeHostConfig(safeArea: proxy.safeAreaInsets, isDark: isDark)
            ZStack {
                Color(uiColor: bgUiColor).ignoresSafeArea()
                if viewModel.uiState != .error {
                    GameWebView(
                        reloadNonce: reloadNonce,
                        backgroundColor: bgUiColor,
                        resolvePortraitUrl: { id in return await viewModel.resolvePortraitUrl(for: id) },
                        onWebViewCreated: { webView = $0 },
                        onIncomingMessage: { handleIncoming($0, config: config) },
                        onRenderTerminated: { viewModel.onLoadFailed() }
                    )
                    .ignoresSafeArea()
                    .opacity(viewModel.uiState == .ready ? 1 : 0)
                    .animation(.easeOut(duration: 0.2), value: viewModel.uiState)
                }
                if viewModel.uiState == .loading {
                    ProgressView()
                }
                if viewModel.uiState == .error {
                    VStack(spacing: Spacing.l) {
                        Text("game_load_error_msg")
                            .appStyle(.body)
                            .multilineTextAlignment(.center)
                        Button("retry") {
                            reloadNonce += 1
                            viewModel.onRetry()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(Spacing.xl)
                }
            }
            .onChange(of: config) { _, updated in
                guard viewModel.uiState == .ready,
                      let json = GameBridgeProtocol.encodeConfigChanged(config: updated) else {
                    return
                }
                sendToWeb(json)
            }
            .onChange(of: viewModel.latestProgress) { _, updated in
                guard viewModel.uiState == .ready,
                      let json = GameBridgeProtocol.encodeProgressUpdated(progress: updated) else {
                    return
                }
                sendToWeb(json)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .task(id: reloadNonce) {
            try? await Task.sleep(nanoseconds: Self.initTimeoutNanoseconds)
            if viewModel.uiState == .loading {
                viewModel.onLoadFailed()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            let isForeground = phase == .active
            if let json = GameBridgeProtocol.encodeLifecycle(isForeground: isForeground) {
                sendToWeb(json)
            }
        }
        .onAppear {
            configureAudioSessionForPlayback()
        }
        .onDisappear {
            if let json = GameBridgeProtocol.encodeLifecycle(isForeground: false) {
                sendToWeb(json)
            }
            deactivateAudioSession()
        }
    }

    private func makeHostConfig(safeArea: EdgeInsets, isDark: Bool) -> GameHostConfig {
        let scaled = UIFontMetrics.default.scaledValue(for: Self.baseFontPoints)
        let fontScale = Double(scaled / Self.baseFontPoints)
        let languageCode = locale.language.languageCode?.identifier ?? "ru"
        return GameHostConfig(
            isDarkTheme: isDark,
            fontScale: fontScale,
            locale: languageCode,
            safeArea: GameSafeArea(
                top: Int(safeArea.top.rounded()),
                bottom: Int(safeArea.bottom.rounded()),
                left: Int(safeArea.leading.rounded()),
                right: Int(safeArea.trailing.rounded())
            ),
            reducedMotion: reduceMotion
        )
    }

    private func handleIncoming(_ raw: String, config: GameHostConfig) {
        guard case .valid(let envelope) = GameBridgeProtocol.parseIncoming(raw) else {
            return
        }
        switch envelope.type {
        case GameBridgeProtocol.typeWebReady:
            viewModel.onWebReady(config: config, requestId: envelope.id, sendToWeb: sendToWeb)
        case GameBridgeProtocol.typeWebSaveProgress:
            guard let incoming = GameBridgeProtocol.parseSaveProgress(envelope) else {
                return
            }
            viewModel.onSaveProgress(incoming, requestId: envelope.id, sendToWeb: sendToWeb)
        case GameBridgeProtocol.typeWebRequestHeroes:
            let ids = GameBridgeProtocol.parseRequestedVeteranIds(envelope)
            viewModel.onRequestHeroes(veteranIds: ids, requestId: envelope.id, sendToWeb: sendToWeb)
        case GameBridgeProtocol.typeWebOpenVeteran:
            if let id = GameBridgeProtocol.parseOpenVeteranId(envelope) {
                onOpenVeteran(id)
            }
        case GameBridgeProtocol.typeWebOpenMemoryRoute:
            onOpenMemoryRoute()
        case GameBridgeProtocol.typeWebOpenLeaderboard:
            onOpenLeaderboard()
        case GameBridgeProtocol.typeWebRouteChanged:
            viewModel.onRouteChanged(canPopNative: GameBridgeProtocol.parseCanPopNative(envelope))
        case GameBridgeProtocol.typeWebClose:
            onClose()
        case GameBridgeProtocol.typeWebHaptic:
            triggerHaptic(GameBridgeProtocol.parseHapticKind(envelope))
        default:
            break
        }
    }

    private func sendToWeb(_ envelopeJson: String) {
        let script = GameBridgeProtocol.buildReceiveJsCall(envelopeJson: envelopeJson)
        guard !script.isEmpty else {
            return
        }
        webView?.evaluateJavaScript(script, completionHandler: nil)
    }

    private func triggerHaptic(_ kind: String?) {
        switch kind {
        case GameBridgeProtocol.hapticSuccess:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        case GameBridgeProtocol.hapticError:
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        default:
            UISelectionFeedbackGenerator().selectionChanged()
        }
    }

    private func configureAudioSessionForPlayback() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    private func deactivateAudioSession() {
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }
}
