import SwiftUI

enum ReviewFailure: Hashable {
    case closed
    case network
    case noPermission

    var messageKey: LocalizedStringKey {
        switch self {
        case .closed:
            return "submission_closed_msg"
        case .network:
            return "failed_to_save_msg"
        case .noPermission:
            return "no_permission_to_change_request_msg"
        }
    }
}
