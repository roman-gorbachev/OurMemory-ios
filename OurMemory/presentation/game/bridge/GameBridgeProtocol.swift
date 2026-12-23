import Foundation

nonisolated enum GameBridgeProtocol {
    static let protocolVersion = 1
    static let bridgeName = "OurMemoryHost"
    static let allowedScheme = "ourmemory-game"
    static let allowedHost = "app"
    static let gamePathPrefix = "/game/"
    static let gameEntryUrlString = "ourmemory-game://app/game/index.html"
    static let bundleFolderName = "GameWeb"

    static let typeWebReady = "web:ready"
    static let typeWebSaveProgress = "web:saveProgress"
    static let typeWebRouteChanged = "web:routeChanged"
    static let typeWebClose = "web:close"
    static let typeWebHaptic = "web:haptic"
    static let typeWebRequestHeroes = "web:requestHeroes"
    static let typeWebOpenVeteran = "web:openVeteran"
    static let typeWebOpenMemoryRoute = "web:openMemoryRoute"
    static let typeWebOpenLeaderboard = "web:openLeaderboard"
    static let typeHostInit = "host:init"
    static let typeHostConfigChanged = "host:configChanged"
    static let typeHostProgressUpdated = "host:progressUpdated"
    static let typeHostSaveProgressResult = "host:saveProgressResult"
    static let typeHostHeroesData = "host:heroesData"
    static let typeHostLifecycle = "host:lifecycle"

    static let codeUnsupportedVersion = "UNSUPPORTED_VERSION"
    static let codeInvalidPayload = "INVALID_PAYLOAD"
    static let codeStorageError = "STORAGE_ERROR"

    static let hapticSelection = "selection"
    static let hapticSuccess = "success"
    static let hapticError = "error"

    private static let minFontScale = 0.85
    private static let maxFontScale = 1.6
    private static let fieldProtocolVersion = "protocolVersion"
    private static let fieldId = "id"
    private static let fieldType = "type"
    private static let fieldPayload = "payload"
    private static let fieldProgress = "progress"
    private static let fieldCanPopNative = "canPopNative"
    private static let fieldKind = "kind"
    private static let fieldVeteranIds = "veteranIds"
    private static let fieldVeteranId = "veteranId"
    private static let fieldHeroes = "heroes"
    private static let fieldTheme = "theme"
    private static let fieldFontScale = "fontScale"
    private static let fieldLocale = "locale"
    private static let fieldSafeArea = "safeArea"
    private static let fieldReducedMotion = "reducedMotion"
    private static let fieldFeatures = "features"
    private static let fieldOk = "ok"
    private static let fieldError = "error"
    private static let fieldState = "state"
    private static let themeDark = "dark"
    private static let themeLight = "light"
    private static let stateForeground = "foreground"
    private static let stateBackground = "background"

    static func isAllowedOrigin(scheme: String, host: String, isMainFrame: Bool) -> Bool {
        return isMainFrame && scheme == allowedScheme && host == allowedHost
    }

    static func isAllowedNavigationUrl(_ url: URL?) -> Bool {
        guard let url else {
            return false
        }
        return url.scheme == allowedScheme && url.host == allowedHost && url.path.hasPrefix(gamePathPrefix)
    }

    static func parseIncoming(_ raw: String) -> ParsedGameBridgeMessage {
        guard let data = raw.data(using: .utf8),
              let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            return .invalid(
                error: GameBridgeError(code: codeInvalidPayload, message: "Malformed JSON envelope", retryable: false),
                requestId: nil
            )
        }
        let requestId = object[fieldId] as? String
        guard let version = object[fieldProtocolVersion] as? Int, version == protocolVersion else {
            return .invalid(
                error: GameBridgeError(
                    code: codeUnsupportedVersion,
                    message: "Unsupported bridge protocol version",
                    retryable: false
                ),
                requestId: requestId
            )
        }
        guard let type = object[fieldType] as? String, !type.isEmpty else {
            return .invalid(
                error: GameBridgeError(code: codeInvalidPayload, message: "Missing message type", retryable: false),
                requestId: requestId
            )
        }
        let payloadData: Data?
        if let payloadObject = object[fieldPayload] {
            payloadData = try? JSONSerialization.data(withJSONObject: payloadObject)
        } else {
            payloadData = nil
        }
        return .valid(
            GameBridgeEnvelope(
                protocolVersion: version,
                id: requestId,
                type: type,
                payloadData: payloadData
            )
        )
    }

    static func parseSaveProgress(_ envelope: GameBridgeEnvelope) -> GameProgress? {
        guard let data = envelope.payloadData,
              let wrapper = try? JSONDecoder().decode(SaveProgressPayloadDto.self, from: data) else {
            return nil
        }
        return GameProgressMerger.merge(GameProgress(), wrapper.progress.toDomainModel())
    }

    static func parseCanPopNative(_ envelope: GameBridgeEnvelope) -> Bool {
        guard let data = envelope.payloadData,
              let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let canPop = object[fieldCanPopNative] as? Bool else {
            return false
        }
        return canPop
    }

    static func parseHapticKind(_ envelope: GameBridgeEnvelope) -> String? {
        guard let data = envelope.payloadData,
              let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            return nil
        }
        return object[fieldKind] as? String
    }

    static func parseRequestedVeteranIds(_ envelope: GameBridgeEnvelope) -> [String] {
        guard let data = envelope.payloadData,
              let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let list = object[fieldVeteranIds] as? [String] else {
            return []
        }
        return list.filter { return !$0.isEmpty }
    }

    static func parseOpenVeteranId(_ envelope: GameBridgeEnvelope) -> String? {
        guard let data = envelope.payloadData,
              let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let id = object[fieldVeteranId] as? String,
              !id.isEmpty else {
            return nil
        }
        return id
    }

    static func encodeHostInit(config: GameHostConfig, progress: GameProgress, requestId: String?) -> String? {
        let payload: [String: Any] = [
            fieldTheme: config.isDarkTheme ? themeDark : themeLight,
            fieldFontScale: clampedFontScale(config.fontScale),
            fieldLocale: normalizeLocale(config.locale),
            fieldSafeArea: encodeSafeArea(config.safeArea),
            fieldReducedMotion: config.reducedMotion,
            fieldFeatures: [
                "heroEnabled": true,
                "routeEnabled": true,
                "leaderboardEnabled": true,
                "letterEnabled": true
            ],
            fieldProgress: encodeProgressDictionary(progress)
        ]
        return encodeEnvelope(type: typeHostInit, payload: payload, id: requestId)
    }

    static func encodeConfigChanged(config: GameHostConfig) -> String? {
        let payload: [String: Any] = [
            fieldTheme: config.isDarkTheme ? themeDark : themeLight,
            fieldFontScale: clampedFontScale(config.fontScale),
            fieldLocale: normalizeLocale(config.locale),
            fieldSafeArea: encodeSafeArea(config.safeArea),
            fieldReducedMotion: config.reducedMotion
        ]
        return encodeEnvelope(type: typeHostConfigChanged, payload: payload, id: nil)
    }

    static func encodeSaveProgressSuccess(progress: GameProgress, requestId: String?) -> String? {
        let payload: [String: Any] = [
            fieldOk: true,
            fieldProgress: encodeProgressDictionary(progress)
        ]
        return encodeEnvelope(type: typeHostSaveProgressResult, payload: payload, id: requestId)
    }

    static func encodeSaveProgressError(error: GameBridgeError, requestId: String?) -> String? {
        let payload: [String: Any] = [
            fieldOk: false,
            fieldError: [
                "code": error.code,
                "message": error.message,
                "retryable": error.retryable
            ]
        ]
        return encodeEnvelope(type: typeHostSaveProgressResult, payload: payload, id: requestId)
    }

    static func encodeLifecycle(isForeground: Bool) -> String? {
        let payload: [String: Any] = [
            fieldState: isForeground ? stateForeground : stateBackground
        ]
        return encodeEnvelope(type: typeHostLifecycle, payload: payload, id: nil)
    }

    static func encodeProgressUpdated(progress: GameProgress) -> String? {
        let payload: [String: Any] = [
            fieldProgress: encodeProgressDictionary(progress)
        ]
        return encodeEnvelope(type: typeHostProgressUpdated, payload: payload, id: nil)
    }

    static func encodeHeroesData(heroes: [GameHeroDto], requestId: String?) -> String? {
        let payload: [String: Any] = [
            fieldHeroes: heroes.map { return $0.toDictionary() }
        ]
        return encodeEnvelope(type: typeHostHeroesData, payload: payload, id: requestId)
    }

    static func buildReceiveJsCall(envelopeJson: String) -> String {
        guard let encoded = try? JSONSerialization.data(withJSONObject: [envelopeJson]),
              let arrayString = String(data: encoded, encoding: .utf8),
              arrayString.count >= 2 else {
            return ""
        }
        let quoted = String(arrayString.dropFirst().dropLast())
        return "window.__ourMemoryReceive && window.__ourMemoryReceive(\(quoted));"
    }

    private static func encodeEnvelope(type: String, payload: [String: Any], id: String?) -> String? {
        var envelope: [String: Any] = [
            fieldProtocolVersion: protocolVersion,
            fieldType: type,
            fieldPayload: payload
        ]
        if let id {
            envelope[fieldId] = id
        }
        guard let data = try? JSONSerialization.data(withJSONObject: envelope) else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    private static func encodeSafeArea(_ insets: GameSafeArea) -> [String: Int] {
        return [
            "top": insets.top,
            "bottom": insets.bottom,
            "left": insets.left,
            "right": insets.right
        ]
    }

    private static func encodeProgressDictionary(_ progress: GameProgress) -> [String: Any] {
        return [
            "awardScores": progress.awardScores,
            "timelineScores": progress.timelineScores,
            "radioScores": progress.radioScores,
            "heroScores": progress.heroScores,
            "routeStopScores": progress.routeStopScores,
            "letterScores": progress.letterScores,
            "completedDailies": progress.completedDailies,
            "totalScore": progress.totalScore
        ]
    }

    private static func clampedFontScale(_ scale: Double) -> Double {
        return min(maxFontScale, max(minFontScale, scale))
    }

    private static func normalizeLocale(_ raw: String) -> String {
        let lower = raw.lowercased()
        if lower.hasPrefix("be") {
            return "be"
        }
        if lower.hasPrefix("en") {
            return "en"
        }
        if lower.hasPrefix("zh") {
            return "zh"
        }
        return "ru"
    }

    private struct SaveProgressPayloadDto: Decodable {
        let progress: GameProgressPartialDto
    }

    private struct GameProgressPartialDto: Decodable {
        let awardScores: [String: Int]?
        let timelineScores: [String: Int]?
        let radioScores: [String: Int]?
        let heroScores: [String: Int]?
        let routeStopScores: [String: Int]?
        let letterScores: [String: Int]?
        let completedDailies: [String]?

        func toDomainModel() -> GameProgress {
            return GameProgress(
                awardScores: awardScores ?? [:],
                timelineScores: timelineScores ?? [:],
                radioScores: radioScores ?? [:],
                heroScores: heroScores ?? [:],
                routeStopScores: routeStopScores ?? [:],
                letterScores: letterScores ?? [:],
                completedDailies: completedDailies ?? [],
                totalScore: 0
            )
        }
    }
}
