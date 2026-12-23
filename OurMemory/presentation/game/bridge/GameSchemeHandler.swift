import Foundation
import Nuke
import UIKit
import WebKit

final class GameSchemeHandler: NSObject, WKURLSchemeHandler {
    private static let statusOk = 200
    private static let statusNotFound = 404
    private static let defaultIndexFile = "index.html"
    private static let httpVersion = "HTTP/1.1"
    private static let mediaVeteranPrefix = "/media/veteran/"
    private static let placeholderSide: CGFloat = 128

    private let rootDirectory: URL?
    private let resolvePortraitUrl: ((String) async -> String?)?
    private var stoppedTasks = Set<ObjectIdentifier>()
    private lazy var placeholderPngData: Data = Self.makePlaceholderPngData()

    init(
        rootDirectory: URL? = Bundle.main.url(forResource: GameBridgeProtocol.bundleFolderName, withExtension: nil),
        resolvePortraitUrl: ((String) async -> String?)? = nil
    ) {
        self.rootDirectory = rootDirectory?.standardizedFileURL
        self.resolvePortraitUrl = resolvePortraitUrl
    }

    func resolveLocalFileUrl(for requestUrl: URL) -> URL? {
        guard let rootDirectory,
              requestUrl.scheme == GameBridgeProtocol.allowedScheme,
              requestUrl.host == GameBridgeProtocol.allowedHost,
              requestUrl.path.hasPrefix(GameBridgeProtocol.gamePathPrefix) else {
            return nil
        }
        let rawRelative = String(requestUrl.path.dropFirst(GameBridgeProtocol.gamePathPrefix.count))
        let relativePath = rawRelative.isEmpty ? Self.defaultIndexFile : rawRelative
        let candidate = rootDirectory.appendingPathComponent(relativePath).standardizedFileURL
        let rootPrefix = rootDirectory.path.hasSuffix("/") ? rootDirectory.path : "\(rootDirectory.path)/"
        guard candidate.path.hasPrefix(rootPrefix) else {
            return nil
        }
        return candidate
    }

    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        guard let requestUrl = urlSchemeTask.request.url else {
            urlSchemeTask.didFailWithError(URLError(.badURL))
            return
        }
        if requestUrl.scheme == GameBridgeProtocol.allowedScheme,
           requestUrl.host == GameBridgeProtocol.allowedHost,
           requestUrl.path.hasPrefix(Self.mediaVeteranPrefix) {
            let veteranId = String(requestUrl.path.dropFirst(Self.mediaVeteranPrefix.count))
            handleVeteranPortrait(veteranId: veteranId, requestUrl: requestUrl, task: urlSchemeTask)
            return
        }
        guard let fileUrl = resolveLocalFileUrl(for: requestUrl),
              let data = try? Data(contentsOf: fileUrl) else {
            sendNotFound(requestUrl: requestUrl, task: urlSchemeTask)
            return
        }
        sendData(data, mimeType: Self.mimeType(for: fileUrl.pathExtension), requestUrl: requestUrl, task: urlSchemeTask)
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {
        stoppedTasks.insert(ObjectIdentifier(urlSchemeTask))
    }

    private func handleVeteranPortrait(veteranId: String, requestUrl: URL, task: WKURLSchemeTask) {
        let taskId = ObjectIdentifier(task)
        let resolver = resolvePortraitUrl
        let fallback = placeholderPngData
        Task { @MainActor [weak self] in
            guard let self else {
                return
            }
            var resolvedData: Data?
            if let resolver, !veteranId.isEmpty, let urlString = await resolver(veteranId),
               let url = URL(string: urlString) {
                let request = ImageRequest(url: url)
                if let cached = ImagePipeline.shared.cache.cachedData(for: request) {
                    resolvedData = cached
                } else if let fetched = try? await ImagePipeline.shared.data(for: request).0 {
                    resolvedData = fetched
                }
            }
            guard !self.stoppedTasks.contains(taskId) else {
                self.stoppedTasks.remove(taskId)
                return
            }
            if let resolvedData, !resolvedData.isEmpty {
                self.sendData(resolvedData, mimeType: "image/jpeg", requestUrl: requestUrl, task: task)
            } else {
                self.sendData(fallback, mimeType: "image/png", requestUrl: requestUrl, task: task)
            }
        }
    }

    private func sendData(_ data: Data, mimeType: String, requestUrl: URL, task: WKURLSchemeTask) {
        let headers: [String: String] = [
            "Content-Type": mimeType,
            "Content-Length": "\(data.count)",
            "Cache-Control": "no-store"
        ]
        if let response = HTTPURLResponse(
            url: requestUrl,
            statusCode: Self.statusOk,
            httpVersion: Self.httpVersion,
            headerFields: headers
        ) {
            task.didReceive(response)
            task.didReceive(data)
        }
        task.didFinish()
    }

    private func sendNotFound(requestUrl: URL, task: WKURLSchemeTask) {
        let notFound = HTTPURLResponse(
            url: requestUrl,
            statusCode: Self.statusNotFound,
            httpVersion: Self.httpVersion,
            headerFields: ["Content-Type": "text/plain"]
        )
        if let notFound {
            task.didReceive(notFound)
        }
        task.didFinish()
    }

    private static func makePlaceholderPngData() -> Data {
        let size = CGSize(width: placeholderSide, height: placeholderSide)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { context in
            UIColor.secondarySystemFill.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            if let symbol = UIImage(systemName: "person.fill")?.withTintColor(.secondaryLabel, renderingMode: .alwaysOriginal) {
                let inset: CGFloat = 28
                symbol.draw(in: CGRect(x: inset, y: inset, width: size.width - inset * 2, height: size.height - inset * 2))
            }
        }
        return image.pngData() ?? Data()
    }

    static func mimeType(for fileExtension: String) -> String {
        switch fileExtension.lowercased() {
        case "html":
            return "text/html; charset=utf-8"
        case "js":
            return "application/javascript; charset=utf-8"
        case "css":
            return "text/css; charset=utf-8"
        case "json":
            return "application/json; charset=utf-8"
        case "woff2":
            return "font/woff2"
        case "webp":
            return "image/webp"
        case "png":
            return "image/png"
        case "svg":
            return "image/svg+xml"
        default:
            return "application/octet-stream"
        }
    }
}
