import Combine
import FirebaseDatabase
import Foundation

final class VeteranEditorialDataSource: VeteranAliasSource {
    private static let notes = "VeteranAdminNotes"
    private static let biographyLinks = "VeteranBiographyLinks"
    private static let maxId: Int64 = 9_007_199_254_740_991
    private let root: DatabaseReference

    init(root: DatabaseReference) {
        self.root = root
    }

    static func notePath(_ id: String) -> String {
        return "\(notes)/\(VeteranKeys.forId(id))"
    }

    static func linksPath(_ id: String) -> String {
        return "\(biographyLinks)/\(VeteranKeys.forId(id))"
    }

    private lazy var aliasCache = CachedLoader<[String: String]> { [root] in
        return try await root.child("VeteranIdAliases").getData().value as? [String: String] ?? [:]
    }

    func canonicalId(_ id: String) async throws -> String {
        guard FirebaseKeyValidator.isValid(id) else { throw CocoaError(.coderReadCorrupt) }
        guard Int(id) == nil else { return id }
        let result = try await root.child("VeteranIdAliases").child(id).getData().value as? String ?? id
        guard FirebaseKeyValidator.isValid(result) else { throw CocoaError(.coderReadCorrupt) }
        return result
    }

    func aliases() async throws -> [String: String] {
        return try await aliasCache.value()
    }

    func links(_ id: String) async throws -> [String: [BiographyLink]] {
        let snapshot = try await root.child(Self.linksPath(id)).getData()
        var links: [String: [BiographyLink]] = [:]
        for language in snapshot.childSnapshots {
            links[language.key] = language.childrenAs(BiographyLink.self)
        }
        return links
    }

    func load(_ id: String) async throws -> VeteranEditorial {
        async let snapshot = root.child(Self.notePath(id)).child("comment").getData()
        async let savedLinks = links(id)
        let (note, entries) = try await (snapshot, savedLinks)
        return VeteranEditorial(comment: note.value as? String ?? "", links: entries)
    }

    func colors() -> AnyPublisher<[String: String], Error> {
        return root.child(Self.notes).valuePublisher().map { snapshot in
            return Self.decodeColors(snapshot)
        }.eraseToAnyPublisher()
    }

    private static func decodeColors(_ snapshot: DataSnapshot) -> [String: String] {
        var result: [String: String] = [:]
        for note in snapshot.childSnapshots {
            result[String(note.key.dropFirst("veteran".count))] = note.childSnapshot(forPath: "color").value as? String
        }
        return result
    }

    func setColor(_ id: String, color: String?) async throws {
        try await root.child(Self.notePath(id)).child("color").setValue(color)
    }

    func allocateId() async throws -> String {
        let reference = root.child("VeteranIdSequence")
        let maximum = Self.maxId
        guard let seed = try await reference.getData().value as? NSNumber else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<String, Error>) in
            reference.runTransactionBlock({ current in
                let number = (current.value as? NSNumber ?? seed).int64Value
                guard number >= 0, number < maximum else { return TransactionResult.abort() }
                current.value = number + 1
                return TransactionResult.success(withValue: current)
            }, andCompletionBlock: { error, committed, snapshot in
                if let error {
                    continuation.resume(throwing: error)
                } else if committed, let id = snapshot?.value as? NSNumber {
                    continuation.resume(returning: id.stringValue)
                } else {
                    continuation.resume(throwing: CocoaError(.fileWriteUnknown))
                }
            }, withLocalEvents: false)
        }
    }
}
