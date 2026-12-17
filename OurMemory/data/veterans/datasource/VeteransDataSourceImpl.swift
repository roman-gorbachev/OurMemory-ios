import FirebaseDatabase
import Foundation

final class VeteransDataSourceImpl: VeteransDataSource {
    private let root: DatabaseReference

    init(root: DatabaseReference) {
        self.root = root
    }

    func allVeterans() async throws -> [Veteran] {
        let snapshot = try await root.child(DatabaseNodes.veterans).getData()
        let items = snapshot.childrenAs(Veteran.self).filter { return FirebaseKeyValidator.isValid($0.id) }
        guard !snapshot.exists() || !items.isEmpty else { throw CocoaError(.coderReadCorrupt) }
        return items
    }
}
