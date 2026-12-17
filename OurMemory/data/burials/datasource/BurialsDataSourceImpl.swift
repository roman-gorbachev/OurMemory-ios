import FirebaseDatabase
import Foundation

final class BurialsDataSourceImpl: BurialsDataSource {
    private let root: DatabaseReference

    init(root: DatabaseReference) {
        self.root = root
    }

    func allBurials() async throws -> [Burial] {
        let snapshot = try await root.child(DatabaseNodes.burials).getData()
        let items = snapshot.childrenAs(Burial.self).filter { return FirebaseKeyValidator.isValid($0.id) }
        guard !snapshot.exists() || !items.isEmpty else { throw CocoaError(.coderReadCorrupt) }
        return items
    }
}
