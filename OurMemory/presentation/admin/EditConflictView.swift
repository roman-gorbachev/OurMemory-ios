import SwiftUI

struct EditConflictView: View {
    let session: EditSession

    var body: some View {
        return ScrollView {
            if let values = session.conflict {
                VStack(alignment: .leading) {
                    Text("edit_conflict").font(.headline)
                    Text("edit_original").bold()
                    Text(verbatim: values.original)
                    Text("edit_local").bold()
                    Text(verbatim: values.local)
                    Text("edit_remote").bold()
                    Text(verbatim: values.remote)
                    Button("edit_local") { session.choose(true) }
                    Button("edit_remote") { session.choose(false) }
                    Button("edit_back") { session.choose(nil) }
                }
                .buttonStyle(.bordered)
                .padding()
            }
        }
        .interactiveDismissDisabled()
    }
}
