import Combine
import FirebaseDatabase
import Foundation

final class FavoritesRemoteDataSourceImpl: FavoritesRemoteDataSource {
    private let root: DatabaseReference

    private let editorial: VeteranAliasSource

    init(root: DatabaseReference, editorial: VeteranAliasSource) {
        self.editorial = editorial
        self.root = root
    }

    func favoritesPublisher(uid: String) -> AnyPublisher<Set<String>, Error> {
        return favorites(uid: uid)
            .valuePublisher()
            .map { snapshot in return Set(snapshot.childSnapshots.map { return $0.key }) }
            .eraseToAnyPublisher()
    }

    func set(uid: String, veteranId: String, isFavorite: Bool) async throws {
        guard FirebaseKeyValidator.isValid(veteranId) else { throw CocoaError(.coderReadCorrupt) }
        let reference = favorites(uid: uid).child(veteranId)
        if isFavorite {
            try await reference.setValue(true)
        } else {
            try await reference.removeValue()
        }
    }

    func addAll(uid: String, veteranIds: Set<String>) async throws {
        guard !veteranIds.isEmpty else {
            return
        }
        let aliases = veteranIds.allSatisfy { return Int($0) != nil }
            ? [:] : try await editorial.aliases()
        let canonical = Set(veteranIds.map { return aliases[$0] ?? $0 })
        guard canonical.allSatisfy(FirebaseKeyValidator.isValid) else { throw CocoaError(.coderReadCorrupt) }
        let values = Dictionary(uniqueKeysWithValues: canonical.map { return ($0, true) })
        try await favorites(uid: uid).updateChildValues(values)
    }

    private func favorites(uid: String) -> DatabaseReference {
        return root.child(DatabaseNodes.users).child(uid).child(DatabaseNodes.favorites)
    }
}
