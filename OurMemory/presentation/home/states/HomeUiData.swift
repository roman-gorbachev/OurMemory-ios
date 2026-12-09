import Foundation

struct HomeUiData: Hashable {
    var veterans: [VeteranItemUi] = []
    var search = ""
    var categories = VeteranCategory.all
    var anniversaries: [AnniversaryUi] = []
}
