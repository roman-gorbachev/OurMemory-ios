import FirebaseDatabase
import Foundation

final class ContentDataSourceImpl: ContentDataSource {
    private let root: DatabaseReference
    private let veterans: DatabaseReference
    private let burials: DatabaseReference
    private let tours: DatabaseReference

    init(root: DatabaseReference) {
        self.root = root
        veterans = root.child(DatabaseNodes.veterans)
        burials = root.child(DatabaseNodes.burials)
        tours = root.child(DatabaseNodes.tours)
    }

    func editSession() -> EditSession? { return EditSession(root: root) }

    func saveVeteran(_ veteran: Veteran) async throws {
        try await veterans.child(VeteranKeys.forId(veteran.id)).setValue(Database.Encoder().encode(veteran))
    }

    func saveVeteran(_ veteran: Veteran, editorial: VeteranEditorial) async throws {
        let encoder = Database.Encoder()
        let links = try encoder.encode(editorial.links)
        try await root.updateChildValues([
            "\(DatabaseNodes.veterans)/\(VeteranKeys.forId(veteran.id))": try encoder.encode(veteran),
            "\(VeteranEditorialDataSource.notePath(veteran.id))/comment": editorial.comment.isBlank ? NSNull() : editorial.comment,
            VeteranEditorialDataSource.linksPath(veteran.id): editorial.links.isEmpty ? NSNull() : links
        ])
    }

    func deleteVeteran(veteranId: String) async throws {
        try await root.updateChildValues([
            "\(DatabaseNodes.veterans)/\(VeteranKeys.forId(veteranId))": NSNull(),
            VeteranEditorialDataSource.notePath(veteranId): NSNull(),
            VeteranEditorialDataSource.linksPath(veteranId): NSNull()
        ])
    }

    func newVeteranId() async throws -> String {
        return try await VeteranEditorialDataSource(root: root).allocateId()
    }

    func newBurialId() -> String {
        return burials.childByAutoId().key ?? UUID().uuidString
    }

    func saveBurial(_ burial: Burial) async throws {
        try await burials.child(burial.id).setValue(Database.Encoder().encode(burial))
    }

    func newTourId() -> String {
        return tours.childByAutoId().key ?? UUID().uuidString
    }

    func saveTour(_ tour: Tour) async throws {
        try await tours.child(tour.id).setValue(Database.Encoder().encode(tour))
    }

    func deleteTour(tourId: String) async throws {
        try await tours.child(tourId).removeValue()
    }
}
