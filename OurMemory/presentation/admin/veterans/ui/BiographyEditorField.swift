import SwiftUI

struct BiographyEditorField: View {
    private static let minimumHeight: CGFloat = 44

    let field: String
    let label: String
    let text: String
    let data: VeteranEditorUiData
    let onChange: (String) -> Void
    let onLink: (BiographyLink) -> Void

    @State private var selection = NSRange()
    @State private var requestedRange = NSRange()
    @State private var isPicking = false
    @State private var search = ""

    var body: some View {
        return VStack(alignment: .leading, spacing: Spacing.s) {
            BiographyTextView(text: text, label: label, onChange: onChange, onSelection: { selection = $0 })
                .frame(minHeight: Self.minimumHeight)
            Button("add_veteran_link") {
                requestedRange = selection
                search = ""
                isPicking = true
            }
            .buttonStyle(.borderless)
            .disabled(!canLink(selection))
            ForEach(existingLinks, id: \.self) { link in
                if let range = Range(NSRange(location: link.start, length: link.end - link.start), in: text) {
                    Button(L10n.format("remove_veteran_link", String(text[range]))) {
                        onLink(BiographyLink(field: field, text: text, start: link.start, end: link.end, targetId: ""))
                    }
                    .buttonStyle(.borderless)
                }
            }
        }
        .sheet(isPresented: $isPicking) { picker }
    }

    private var existingLinks: [BiographyLink] {
        let language = data.form.language.contentKey ?? "ru"
        return data.form.editorial.links[language, default: []].filter { return $0.field == field && $0.valid(in: text) }
    }

    private var picker: some View {
        return NavigationStack {
            List(data.veterans.filter {
                return $0.id != data.form.id && (search.isBlank || $0.name.localizedCaseInsensitiveContains(search.trimmed))
            }, id: \.id) { veteran in
                Button {
                    if canLink(requestedRange) {
                        onLink(BiographyLink(field: field, text: text, start: requestedRange.location,
                                             end: NSMaxRange(requestedRange), targetId: veteran.id))
                    }
                    isPicking = false
                } label: {
                    VStack(alignment: .leading) {
                        Text(verbatim: veteran.name)
                        Text(verbatim: "\(veteran.years) · #\(veteran.id)").foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("add_veteran_link")
            .searchable(text: $search, prompt: Text("search_by_name"))
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("cancel") { isPicking = false } } }
        }
    }

    private func canLink(_ range: NSRange) -> Bool {
        guard range.length > 0, let textRange = Range(range, in: text) else { return false }
        return !String(text[textRange]).isBlank
    }
}
