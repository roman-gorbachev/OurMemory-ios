import Foundation

protocol ContentEditorRepository: AnyObject {
    func editSession() -> EditSession?
    func saveVeteran(_ veteran: Veteran, editorial: VeteranEditorial) async throws
    func saveVeteran(_ veteran: Veteran) async throws
    func deleteVeteran(veteranId: String) async throws
    func newVeteranId() async throws -> String
    func newBurialId() -> String
    func saveBurial(_ burial: Burial) async throws
    func newTourId() -> String
    func saveTour(_ tour: Tour) async throws
    func deleteTour(tourId: String) async throws
}


extension ContentEditorRepository {
    func editSession() -> EditSession? { return nil }
    func saveVeteran(_ veteran: Veteran, editorial: VeteranEditorial) async throws {
        try await saveVeteran(veteran)
    }
}
