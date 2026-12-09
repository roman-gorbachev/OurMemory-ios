import Foundation

struct VeteranEditorUiData: Hashable {
    let veterans: [Veteran]
    let form: VeteranForm
    let burials: [BurialUi]
    let isNew: Bool
    let status: EditorStatus
    let currentUid: String

    var canSave: Bool {
        return form.isValid && !status.isBusy
    }
}
