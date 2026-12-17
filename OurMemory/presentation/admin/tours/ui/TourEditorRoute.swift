import SwiftUI

struct TourEditorRoute: View {
    @State private var viewModel: TourEditorViewModel
    let onClose: () -> Void

    init(viewModel: TourEditorViewModel, onClose: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onClose = onClose
    }

    var body: some View {
        return content
            .navigationTitle(isNew ? "new_tour" : "tour")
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

    private var isNew: Bool {
        if case .editing(let data) = viewModel.tourEditorUiState {
            return data.isNew
        }
        return false
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.tourEditorUiState {
        case .loading:
            LoadingView()
        case .error:
            ErrorView()
        case .editing(let data):
            TourEditorScreen(data: data, onAction: viewModel.onAction)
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
}
