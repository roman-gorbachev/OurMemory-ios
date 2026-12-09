import Foundation

nonisolated enum VeteranCategory: String, CaseIterable, Hashable, Sendable {
    case war = "War"
    case art = "Art"

    case scienceEducation = "ScienceEducation"
    case honoredIndustryWorkers = "HonoredIndustryWorkers"
    case publicStatesmen = "PublicStatesmen"
    case honoredCultureWorker = "HonoredCultureWorker"
    case partisansUnderground = "PartisansUnderground"
    case militaryPersonnel = "MilitaryPersonnel"
    case homeFrontWorkers = "HomeFrontWorkers"

    static let all = Set(allCases)

    static func matches(_ value: String, selected: Set<Self>, secondaryCategory: String? = nil) -> Bool {
        return selected == all || selected.contains { return $0.rawValue == value || $0.rawValue == secondaryCategory }
    }
}
