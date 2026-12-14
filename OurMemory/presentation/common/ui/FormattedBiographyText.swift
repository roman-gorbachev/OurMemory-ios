import SwiftUI
import UIKit

struct FormattedBiographyText: UIViewRepresentable {
    private static let indentMultiplier: CGFloat = 2
    private static let unlimitedLines = 0

    let text: String
    let links: [BiographyLink]
    let maxLines: Int?
    let onVeteranOpen: ((String) -> Void)?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func makeCoordinator() -> Coordinator {
        return Coordinator()
    }

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.isEditable = false
        view.isSelectable = true
        view.isScrollEnabled = false
        view.backgroundColor = .clear
        view.textContainerInset = .zero
        view.textContainer.lineFragmentPadding = .zero
        view.delegate = context.coordinator
        view.linkTextAttributes = [
            .foregroundColor: UIColor(Palette.primary),
            .underlineStyle: NSUnderlineStyle.single.rawValue
        ]
        return view
    }

    func updateUIView(_ view: UITextView, context: Context) {
        context.coordinator.onVeteranOpen = onVeteranOpen
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize))
        let font = UIFont.preferredFont(forTextStyle: .body, compatibleWith: traits)
        view.textContainer.maximumNumberOfLines = maxLines ?? Self.unlimitedLines
        view.textContainer.lineBreakMode = maxLines == nil ? .byWordWrapping : .byTruncatingTail
        let content = attributedText(font: font)
        if !content.isEqual(to: view.attributedText) {
            view.attributedText = content
        }
        view.invalidateIntrinsicContentSize()
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UITextView, context: Context) -> CGSize? {
        guard let width = proposal.width, width.isFinite, width > 0 else { return nil }
        let size = uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        return CGSize(width: width, height: ceil(size.height))
    }

    func attributedText(font: UIFont) -> NSAttributedString {
        let style = NSMutableParagraphStyle()
        style.alignment = .justified
        style.firstLineHeadIndent = font.pointSize * Self.indentMultiplier
        let result = NSMutableAttributedString(string: text, attributes: [
            .font: font,
            .foregroundColor: UIColor(Palette.onSurface),
            .paragraphStyle: style
        ])
        var offset = 0
        for link in links.sorted(by: { return $0.start < $1.start }) {
            guard link.start >= offset, link.valid(in: text),
                  let url = VeteranLink.url(forVeteranId: link.targetId) else { continue }
            let range = NSRange(location: link.start, length: link.end - link.start)
            result.addAttribute(.link, value: url, range: range)
            offset = link.end
        }
        return result
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var onVeteranOpen: ((String) -> Void)?

        func textView(_ textView: UITextView, primaryActionFor textItem: UITextItem, defaultAction: UIAction) -> UIAction? {
            guard case .link(let url) = textItem.content,
                  let id = VeteranLink.parseVeteranId(url.absoluteString), let onVeteranOpen else { return defaultAction }
            return UIAction { _ in onVeteranOpen(id) }
        }
    }
}
