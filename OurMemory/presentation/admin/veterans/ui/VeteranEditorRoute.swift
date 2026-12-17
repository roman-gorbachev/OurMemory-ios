import SwiftUI

struct VeteranEditorRoute: View {
    @State private var viewModel: VeteranEditorViewModel
    let onClose: () -> Void

    init(viewModel: VeteranEditorViewModel, onClose: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onClose = onClose
    }

    var body: some View {
        return content
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .task { await viewModel.load() }
            .sheet(isPresented: Binding(
                get: { return viewModel.edits?.conflict != nil },
                set: { showing in if !showing { viewModel.edits?.choose(nil) } }
            )) {
                if let edits = viewModel.edits { EditConflictView(session: edits) }
            }
            .onAppear { viewModel.edits?.resume() }
            .onDisappear { viewModel.edits?.close() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.veteranEditorUiState {
        case .loading:
            LoadingView()
        case .error:
            ErrorView()
        case .editing(let data):
            VeteranEditorForm(data: data, onAction: viewModel.onAction)
                .disabled(data.status.isSaving)
                .toolbar {
                    EditorToolbar(status: data.status, canSave: data.canSave) { viewModel.onAction(.save) }
                }
                .editorFailureAlert(data.status.failure, uid: data.currentUid) { viewModel.onAction(.failureDismissed) }
                .onChange(of: data.status.isClosed) { _, isClosed in
                    if isClosed {
                        onClose()
                    }
                }
        }
    }

    private var title: String {
        guard case .editing(let data) = viewModel.veteranEditorUiState else {
            return ""
        }
        return data.isNew ? L10n.string("new_veteran") : data.form.name
    }
}
