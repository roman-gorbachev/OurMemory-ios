import AVFoundation
import SwiftUI
import UIKit
import WebKit

struct GameWebView: UIViewRepresentable {
    let reloadNonce: Int
    let backgroundColor: UIColor
    let resolvePortraitUrl: (String) async -> String?
    let onWebViewCreated: (WKWebView) -> Void
    let onIncomingMessage: (String) -> Void
    let onRenderTerminated: () -> Void

    func makeCoordinator() -> Coordinator {
        return Coordinator(
            onIncomingMessage: onIncomingMessage,
            onRenderTerminated: onRenderTerminated
        )
    }

    func makeUIView(context: Context) -> WKWebView {
        let controller = WKUserContentController()
        let proxy = WeakScriptMessageProxy(target: context.coordinator)
        controller.add(proxy, name: GameBridgeProtocol.bridgeName)

        let configuration = WKWebViewConfiguration()
        configuration.userContentController = controller
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.allowsInlineMediaPlayback = true
        configuration.setURLSchemeHandler(
            GameSchemeHandler(resolvePortraitUrl: resolvePortraitUrl),
            forURLScheme: GameBridgeProtocol.allowedScheme
        )

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = backgroundColor
        webView.scrollView.backgroundColor = backgroundColor
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.bounces = false
        context.coordinator.loadedNonce = reloadNonce
        onWebViewCreated(webView)
        if let entryUrl = URL(string: GameBridgeProtocol.gameEntryUrlString) {
            webView.load(URLRequest(url: entryUrl))
        }
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.onIncomingMessage = onIncomingMessage
        context.coordinator.onRenderTerminated = onRenderTerminated
        webView.backgroundColor = backgroundColor
        webView.scrollView.backgroundColor = backgroundColor
        if context.coordinator.loadedNonce != reloadNonce {
            context.coordinator.loadedNonce = reloadNonce
            if let entryUrl = URL(string: GameBridgeProtocol.gameEntryUrlString) {
                webView.load(URLRequest(url: entryUrl))
            }
        }
    }

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.stopLoading()
        webView.navigationDelegate = nil
        webView.configuration.userContentController.removeScriptMessageHandler(forName: GameBridgeProtocol.bridgeName)
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        var onIncomingMessage: (String) -> Void
        var onRenderTerminated: () -> Void
        var loadedNonce = 0

        init(
            onIncomingMessage: @escaping (String) -> Void,
            onRenderTerminated: @escaping () -> Void
        ) {
            self.onIncomingMessage = onIncomingMessage
            self.onRenderTerminated = onRenderTerminated
        }

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard message.name == GameBridgeProtocol.bridgeName,
                  GameBridgeProtocol.isAllowedOrigin(
                    scheme: message.frameInfo.securityOrigin.protocol,
                    host: message.frameInfo.securityOrigin.host,
                    isMainFrame: message.frameInfo.isMainFrame
                  ),
                  let raw = message.body as? String else {
                return
            }
            onIncomingMessage(raw)
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            let allowed = GameBridgeProtocol.isAllowedNavigationUrl(navigationAction.request.url)
            decisionHandler(allowed ? .allow : .cancel)
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            onRenderTerminated()
        }
    }
}
