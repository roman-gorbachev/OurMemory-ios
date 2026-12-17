import Foundation

nonisolated enum VeteranInfoFormat {
    static func isMedia(_ value: String) -> Bool {
        let raw = value.components(separatedBy: descriptionSeparator).first?.trimmed ?? ""
        guard !raw.contains(where: { return $0.isWhitespace }),
              let url = URL(string: raw), let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http" else { return false }
        return url.host?.isEmpty == false
    }
    static let descriptionSeparator = "|"
}
