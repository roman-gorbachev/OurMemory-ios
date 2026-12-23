import SwiftUI

struct MemoryRouteRoute: View {
    @Environment(\.locale) private var locale
    @State private var viewModel: MemoryRouteViewModel
    let onOpenVeteran: (String) -> Void

    init(viewModel: MemoryRouteViewModel, onOpenVeteran: @escaping (String) -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onOpenVeteran = onOpenVeteran
    }

    var body: some View {
        let useBe = (locale.language.languageCode?.identifier ?? "").lowercased().hasPrefix("be")
        return MemoryRouteScreen(
            routes: viewModel.routes,
            selectedRouteIndex: viewModel.selectedRouteIndex,
            selectedStopIndex: viewModel.selectedStopIndex,
            stopScores: viewModel.stopScores,
            qrMismatch: viewModel.qrMismatch,
            useBelarusian: useBe,
            onSelectRoute: viewModel.selectRoute,
            onSelectStop: viewModel.selectStop,
            onScanQr: viewModel.openQrScanner,
            onRemoteComplete: viewModel.openRemoteCheckpoint,
            onOpenVeteran: onOpenVeteran
        )
        .sheet(isPresented: $viewModel.showQrScanner) {
            NavigationStack {
                VeteranScannerView(
                    onQrScanned: { viewModel.onQrScanned($0) },
                    onTextRecognized: { _ in }
                )
                .ignoresSafeArea()
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("cancel") { viewModel.showQrScanner = false }
                    }
                }
            }
        }
        .sheet(
            item: Binding(
                get: { return viewModel.activeCheckpoint },
                set: { updated in
                    if updated == nil {
                        viewModel.dismissCheckpoint()
                    }
                }
            )
        ) { stop in
            if let mode = viewModel.checkpointMode {
                QuestCheckpointSheet(
                    stop: stop,
                    mode: mode,
                    useBelarusian: useBe,
                    wrongOptionIndex: viewModel.wrongOptionIndex,
                    onAnswer: viewModel.answerCheckpoint
                )
                .presentationDetents([.medium, .large])
            }
        }
        .toolbar(.hidden, for: .tabBar)
    }
}
