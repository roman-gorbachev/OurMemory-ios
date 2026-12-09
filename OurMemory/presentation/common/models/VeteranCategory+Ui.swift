import SwiftUI

extension VeteranCategory {
    var titleKey: LocalizedStringKey {
        switch self {
        case .war:
            return "heroUSSR"
        case .art:
            return "art"
        case .scienceEducation:
            return "science_education"
        case .honoredIndustryWorkers:
            return "honored_industry_workers"
        case .publicStatesmen:
            return "public_statesmen"
        case .honoredCultureWorker:
            return "honored_culture_worker"
        case .partisansUnderground:
            return "partisans_underground"
        case .militaryPersonnel:
            return "military_personnel"
        case .homeFrontWorkers:
            return "home_front_workers"
        }
    }
}
