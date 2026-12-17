import FirebaseDatabase
import Foundation

final class ToursDataSourceImpl: ToursDataSource {
    private let root: DatabaseReference

    init(root: DatabaseReference) {
        self.root = root
    }

    func allTours() async throws -> [Tour] {
        let snapshot = try await root.child(DatabaseNodes.tours).getData()
        let items = snapshot.childrenAs(Tour.self).filter { return FirebaseKeyValidator.isValid($0.id) }
        guard !snapshot.exists() || !items.isEmpty else { throw CocoaError(.coderReadCorrupt) }
        return items
    }
}
