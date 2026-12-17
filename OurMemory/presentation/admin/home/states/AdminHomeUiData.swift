import Foundation

struct AdminHomeUiData: Hashable {
    var email = ""
    var isSuperAdmin = false
    var pendingSubmissionsCount: Int?
    var newFeedbackCount: Int?
    var veteransCount: Int?
    var burialsCount: Int?
    var toursCount: Int?
}
