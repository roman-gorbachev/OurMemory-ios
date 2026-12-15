import FirebaseDatabase
import Foundation

final class ContentDataSourceImpl: ContentDataSource {
    private let root: DatabaseReference
    private let burials: DatabaseReference
    private let tours: DatabaseReference

    init(root: DatabaseReference) {
        self.root = root
        burials = root.child(DatabaseNodes.burials)
        tours = root.child(DatabaseNodes.tours)
    }

    func editSession() -> EditSession? { return EditSession(root: root) }

    func saveVeteran(_ veteran: Veteran) async throws {
        guard !veteran.id.isBlank else { throw CocoaError(.coderReadCorrupt) }
        try await EditSession(root: root).save(DatabaseNodes.veterans + "/" + VeteranKeys.forId(veteran.id), veteran)
    }

    func saveVeteran(_ veteran: Veteran, editorial: VeteranEditorial) async throws {
        guard !veteran.id.isBlank else { throw CocoaError(.coderReadCorrupt) }
        try await EditSession(root: root).save(DatabaseNodes.veterans + "/" + VeteranKeys.forId(veteran.id), veteran, veteranId: veteran.id, metadata: editorial)
    }

    func deleteVeteran(veteranId: String) async throws {
        throw CocoaError(.fileWriteNoPermission)
    }

    func newVeteranId() async throws -> String {
        return try await VeteranEditorialDataSource(root: root).allocateId()
    }

    func newBurialId() -> String {
        return burials.childByAutoId().key ?? UUID().uuidString
    }

    func saveBurial(_ burial: Burial) async throws {
        guard !burial.id.isBlank else { throw CocoaError(.coderReadCorrupt) }
        try await EditSession(root: root).save(DatabaseNodes.burials + "/" + burial.id, burial)
    }

    func newTourId() -> String {
        return tours.childByAutoId().key ?? UUID().uuidString
    }

    func saveTour(_ tour: Tour) async throws {
        guard !tour.id.isBlank else { throw CocoaError(.coderReadCorrupt) }
        try await EditSession(root: root).save(DatabaseNodes.tours + "/" + tour.id, tour)
    }

    func deleteTour(tourId: String) async throws {
        throw CocoaError(.fileWriteNoPermission)
    }
}
