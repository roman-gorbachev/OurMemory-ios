import Foundation

struct VeteranEditorial: Hashable {
    var comment = ""
    var links: [String: [BiographyLink]] = [:]

    mutating func moveLinks(language: String, field: String, from text: String, to next: String) {
        guard let current = links[language] else { return }
        links[language] = current.compactMap { link in
            return link.field == field && link.text == text ? link.afterEdit(next) : link
        }
    }

    mutating func changeLink(language: String, link: BiographyLink) {
        var current = links[language, default: []]
        current.removeAll { item in
            return item.field == link.field && item.text == link.text && item.start < link.end && link.start < item.end
        }
        if !link.targetId.isEmpty, link.valid(in: link.text) { current.append(link) }
        links[language] = current
    }

    func matching(_ veteran: Veteran) -> VeteranEditorial {
        let valid = links.reduce(into: [String: [BiographyLink]]()) { result, entry in
            let translation = veteran.translations[entry.key]
            let matching = entry.value.compactMap { link -> BiographyLink? in
                let texts: [String]
                switch link.field {
                case "baseInfo": texts = [translation?.baseInfo ?? veteran.baseInfo]
                case "allInfo": texts = [translation?.allInfo ?? veteran.allInfo]
                default: texts = translation?.veteransInfo ?? veteran.veteransInfo
                }
                guard let text = texts.first(where: { return $0 == link.text || $0 == link.text.trimmed }) else { return nil }
                return link.afterEdit(text)
            }
            if !matching.isEmpty { result[entry.key] = matching }
        }
        return VeteranEditorial(comment: comment, links: valid)
    }
}
