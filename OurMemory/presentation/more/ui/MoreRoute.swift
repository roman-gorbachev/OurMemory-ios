import SwiftUI

struct MoreRoute: View {
    @State private var viewModel: MoreViewModel
    @State private var isScannerPresented = false
    let onWriteToUs: () -> Void
    let onMyRequests: () -> Void
    let onFavorites: () -> Void
    let onVeteranOpen: (String) -> Void
    let onAdmin: () -> Void
    let makeScanViewModel: () -> VeteranScanViewModel

    init(
        viewModel: MoreViewModel,
        makeScanViewModel: @escaping () -> VeteranScanViewModel,
        onWriteToUs: @escaping () -> Void,
        onMyRequests: @escaping () -> Void,
        onFavorites: @escaping () -> Void,
        onVeteranOpen: @escaping (String) -> Void,
        onAdmin: @escaping () -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.makeScanViewModel = makeScanViewModel
        self.onWriteToUs = onWriteToUs
        self.onMyRequests = onMyRequests
        self.onFavorites = onFavorites
        self.onVeteranOpen = onVeteranOpen
        self.onAdmin = onAdmin
    }

    @State private var importing = false
    @State private var selected = Set<String>()

    var body: some View {
        return MoreScreen(
            data: viewModel.moreUiData,
            onAction: viewModel.onAction,
            onGoogleSignIn: {
                viewModel.onAction(.googleSignInStarted)
                Task { viewModel.onAction(await GoogleSignInLauncher.signIn()) }
            },
            onWriteToUs: onWriteToUs,
            onMyRequests: onMyRequests,
            onFavorites: onFavorites,
            onScanQr: { isScannerPresented = true },
            onAdmin: onAdmin
        )
        .navigationTitle("more")
        .alert("guest_switch", isPresented: $viewModel.confirmLogin) {
            Button("cancel", role: .cancel) { Task { await viewModel.confirm(false) } }
            Button("continue_login") { Task { await viewModel.confirm(true) } }
        }
        .alert("exit_failed", isPresented: $viewModel.exitFailed) {}
        .alert("sync_failed", isPresented: $viewModel.importFailed) {}
        .toolbar {
            if viewModel.moreUiData.account != nil {
                Button("import_favorites") {
                    selected.removeAll()
                    viewModel.prepareImport()
                    importing = true
                }
            }
        }
        .onChange(of: viewModel.moreUiData.account?.uid) { _, _ in
            importing = false
            selected.removeAll()
        }
        .sheet(isPresented: $importing) {
            NavigationStack {
                List(viewModel.options.sorted(), id: \.self, selection: $selected) { id in
                    Text(verbatim: viewModel.names[id] ?? id)
                }
                .environment(\.editMode, .constant(.active))
                .task { await viewModel.loadNames() }
                .navigationTitle("import_favorites")
                .toolbar {
                    Button("import_favorites") {
                        importing = false
                        let ids = selected
                        Task { await viewModel.importSelected(ids) }
                    }.disabled(selected.isEmpty)
                }
            }
        }
        .veteranScanner(isPresented: $isScannerPresented, makeViewModel: makeScanViewModel, onVeteranScanned: onVeteranOpen)
    }
}
