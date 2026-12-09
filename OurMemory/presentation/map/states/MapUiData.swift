import Foundation

struct MapUiData: Hashable {
    var markers: [MapMarker] = []
    var selectedBurial: BurialDetailsUi?
    var categories = VeteranCategory.all
    var tours: [TourSummaryUi] = []
}
