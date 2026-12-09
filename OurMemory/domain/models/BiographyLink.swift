import Foundation

struct BiographyLink: Codable, Equatable, Hashable {
    let field: String
    let text: String
    let start: Int
    let end: Int
    let targetId: String

    func valid(in source: String) -> Bool {
        return source == text && start >= 0 && end > start && end <= source.utf16.count
            && Range(NSRange(location: start, length: end - start), in: source) != nil
    }

    func afterEdit(_ next: String) -> BiographyLink? {
        let oldUnits = Array(text.utf16)
        let newUnits = Array(next.utf16)
        let prefix = zip(oldUnits, newUnits).prefix { return $0 == $1 }.count
        let suffix = zip(oldUnits.dropFirst(prefix).reversed(), newUnits.dropFirst(prefix).reversed())
            .prefix { return $0 == $1 }.count
        if end <= prefix {
            return BiographyLink(field: field, text: next, start: start, end: end, targetId: targetId)
        }
        guard start >= oldUnits.count - suffix else { return nil }
        let shift = newUnits.count - oldUnits.count
        return BiographyLink(field: field, text: next, start: start + shift, end: end + shift, targetId: targetId)
    }
}
