import UIKit
import XCTest
@testable import OurMemory

final class BiographyFormattingTests: XCTestCase {
    @MainActor
    func testIndentAndLinkAfterBlankLine() throws {
        let text = "Минск\n\nДругой ветеран — Иванов\nАрхив"
        let range = (text as NSString).range(of: "Иванов")
        let link = BiographyLink(field: "allInfo", text: text, start: range.location, end: NSMaxRange(range), targetId: "42")
        let view = FormattedBiographyText(text: text, links: [link], maxLines: nil, onVeteranOpen: nil)
        let font = UIFont.preferredFont(forTextStyle: .body)
        let result = view.attributedText(font: font)

        XCTAssertEqual(result.string, text)
        let style = try XCTUnwrap(result.attribute(.paragraphStyle, at: link.start, effectiveRange: nil) as? NSParagraphStyle)
        XCTAssertEqual(style.alignment, .justified)
        XCTAssertEqual(style.firstLineHeadIndent, font.pointSize * 2)
        XCTAssertEqual(style.headIndent, .zero)
        var actualRange = NSRange()
        let url = result.attribute(.link, at: link.start, effectiveRange: &actualRange) as? URL
        XCTAssertEqual(url, VeteranLink.url(forVeteranId: link.targetId))
        XCTAssertEqual(actualRange, range)
    }
}
