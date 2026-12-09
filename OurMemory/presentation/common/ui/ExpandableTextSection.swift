import SwiftUI

struct ExpandableTextSection: View {
    private static let collapsedMaxLines = 6

    let title: LocalizedStringKey
    let paragraphs: [String]
    var links: [String: [BiographyLink]] = [:]
    var onVeteranOpen: ((String) -> Void)?
    @State private var isExpanded = false

    var body: some View {
        let visible = isExpanded ? paragraphs : Array(paragraphs.prefix(1))
        return VStack(alignment: .leading, spacing: 0) {
            SectionTitle(text: title)
            VStack(alignment: .leading, spacing: Spacing.l) {
                ForEach(Array(visible.enumerated()), id: \.offset) { _, paragraph in
                    Text(linkedText(paragraph))
                        .appStyle(.body)
                        .foregroundStyle(Palette.onSurface)
                        .lineLimit(isExpanded ? nil : Self.collapsedMaxLines)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .environment(\.openURL, OpenURLAction { url in
                            guard let id = VeteranLink.parseVeteranId(url.absoluteString), let onVeteranOpen else { return .systemAction }
                            onVeteranOpen(id)
                            return .handled
                        })
                }
                Button(isExpanded ? "rollup" : "expand") {
                    withAnimation(.snappy) {
                        isExpanded.toggle()
                    }
                }
                .appStyle(.subheadline, weight: .semibold)
            }
            .cardBackground()
        }
    }
    private func linkedText(_ paragraph: String) -> AttributedString {
        var result = AttributedString()
        var offset = paragraph.startIndex
        for link in links[paragraph, default: []].sorted(by: { return $0.start < $1.start }) {
            guard link.valid(in: paragraph),
                  let range = Range(NSRange(location: link.start, length: link.end - link.start), in: paragraph),
                  range.lowerBound >= offset,
                  let url = VeteranLink.url(forVeteranId: link.targetId) else { continue }
            result += AttributedString(String(paragraph[offset..<range.lowerBound]))
            var linked = AttributedString(String(paragraph[range]))
            linked.link = url
            result += linked
            offset = range.upperBound
        }
        result += AttributedString(String(paragraph[offset...]))
        return result
    }

}

#Preview {
    ExpandableTextSection(title: "biography", paragraphs: ["Первый абзац", "Второй абзац"])
        .background(Palette.groupedBackground)
}
