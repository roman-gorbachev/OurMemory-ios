import FirebaseAuth
import FirebaseDatabase
import Foundation
import Observation

@Observable
final class EditSession {
    private static let attempts = 3
    private static let languages: Set<String> = ["ru", "be", "en", "zh"]
    private typealias Fields = [String: Any]
    private let owner: String?
    private let currentUid: () -> String?
    private var unsafeCollections = Set<String>()

    func verifyOwner() throws {
        try Task.checkCancellation()
        guard !departed, let owner, owner == currentUid() else {
            throw CocoaError(.fileWriteNoPermission)
        }
    }

    private let root: DatabaseReference
    private var path: String?
    private var version = 0
    private var original: Fields = [:]
    private var initial: Fields = [:]
    private var departed = false
    private var choice: CheckedContinuation<Bool?, Never>?
    private(set) var conflict: (original: String, local: String, remote: String)?

    init(root: DatabaseReference, currentUid: @escaping () -> String? = { return Auth.auth().currentUser?.uid }) {
        self.currentUid = currentUid
        owner = currentUid()
        self.root = root
    }

    func close() {
        departed = true
        choose(nil)
    }

    func resume() {
        departed = false
    }

    func choose(_ local: Bool?) {
        let request = choice
        choice = nil
        conflict = nil
        request?.resume(returning: local)
    }

    private func fields(_ raw: Any, metadata: VeteranEditorial?) throws -> Fields {
        guard var record = raw as? Fields else { throw CocoaError(.coderReadCorrupt) }
        if let metadata {
            if !metadata.comment.isBlank { record["comment"] = metadata.comment }
            record["links"] = try Database.Encoder().encode(metadata.links.filter { return Self.languages.contains($0.key) })
        }
        var result: Fields = [:]
        func flatten(_ input: Fields, prefix: String) {
            for (name, value) in input {
                let key = prefix + name
                if let children = value as? Fields, name != "veteransInfo", name != "stops" {
                    flatten(children, prefix: key + "/")
                } else if !(value is NSNull) && (value as? [Any])?.isEmpty != true {
                    result[key] = value
                }
            }
        }
        flatten(record, prefix: "")
        return result
    }

    private func revision(_ key: String) async throws -> Int {
        let data = try await root.child("EditVersions/" + key).getData()
        return try EditVersion.parse(data.value)
    }

    private func read(_ key: String, veteranId: String?) async throws -> (Int, DataSnapshot, VeteranEditorial?) {
        for _ in 0..<Self.attempts {
            let before = try await revision(key)
            let snapshot = try await root.child(key).getData()
            guard snapshot.exists() else { throw CocoaError(.fileNoSuchFile) }
            var metadata: VeteranEditorial?
            if let veteranId { metadata = try await VeteranEditorialDataSource(root: root).load(veteranId) }
            if try await revision(key) == before { return (before, snapshot, metadata) }
        }
        throw CocoaError(.fileWriteUnknown)
    }

    func open<T: Decodable>(_ key: String, type: T.Type, veteranId: String? = nil) async throws -> (T, VeteranEditorial?) {
        guard key.components(separatedBy: "/").allSatisfy(FirebaseKeyValidator.isValid) else { throw CocoaError(.coderReadCorrupt) }
        try verifyOwner()
        let (before, data, metadata) = try await read(key, veteranId: veteranId)
        let id = veteranId ?? key.components(separatedBy: "/").last
        guard let value = data.value, data.childSnapshot(forPath: "id").value as? String == id else {
            throw CocoaError(.coderReadCorrupt)
        }
        original = try fields(value, metadata: metadata)
        unsafeCollections = Set(original.keys.filter { field in
            if field == "stops" {
                guard let stops = original[field] as? [Fields] else { return true }
                return stops.contains { return !StopSources.canEdit($0, languages: Self.languages) }
            }
            return field.hasSuffix("veteransInfo") && !(original[field] is [String])
        })
        path = key
        version = before
        return (try data.data(as: type), metadata)
    }

    func baseline<T: Encodable>(_ model: T, metadata: VeteranEditorial? = nil) throws {
        initial = try fields(Database.Encoder().encode(model), metadata: metadata)
    }

    private func group(_ key: String) -> String {
        let parts = key.components(separatedBy: "/")
        switch parts.last ?? "" {
        case "latitude", "longitude": return "coordinates"
        case "category", "secondaryCategory": return "categories"
        case "baseInfo", "allInfo", "veteransInfo": return "links/" + (parts.first == "translations" ? parts[1] : "ru")
        default: return key
        }
    }

    private func equal(_ left: Any?, _ right: Any?) -> Bool {
        return NSDictionary(dictionary: ["value": left ?? NSNull()]).isEqual(to: ["value": right ?? NSNull()])
    }

    private func merge(_ draft: Fields, _ latest: Fields) async throws -> Fields {
        let dirty = Set(draft.keys).union(initial.keys).filter { return !equal(draft[$0], initial[$0]) }
        guard unsafeCollections.isDisjoint(with: dirty) else { throw CocoaError(.coderReadCorrupt) }
        var local = original
        for key in dirty { local[key] = draft[key] }
        if dirty.contains("rewards") {
            let known = Set(Reward.allCases.map { return String($0.rawValue) })
            let unknown = (latest["rewards"] as? String ?? "").components(separatedBy: ",").filter {
                return !$0.isBlank && !known.contains($0.trimmingCharacters(in: .whitespaces))
            }
            local["rewards"] = ([(draft["rewards"] as? String ?? "")] + unknown).filter { return !$0.isEmpty }.joined(separator: ",")
        }
        var result: Fields = [:]
        let all = Set(original.keys).union(local.keys).union(latest.keys)
        for name in Set(dirty.map { return group($0) }).sorted() {
            let keys = all.filter { return group($0) == name }.sorted()
            if keys.allSatisfy({ return equal(local[$0], latest[$0]) }) { continue }
            if keys.contains(where: { return !equal(original[$0], latest[$0]) }) {
                func describe(_ values: Fields) -> String {
                    return keys.map { return "\($0): \(values[$0] ?? "-")" }.joined(separator: "\n")
                }
                try verifyOwner()
                let useLocal: Bool? = await withTaskCancellationHandler {
                    return await withCheckedContinuation { continuation in
                        choice = continuation
                        conflict = (describe(original), describe(local), describe(latest))
                    }
                } onCancel: {
                    Task { @MainActor [weak self] in self?.choose(nil) }
                }
                guard let useLocal else { throw CancellationError() }
                if !useLocal { continue }
            }
            for key in keys where !equal(local[key], latest[key]) {
                if key.hasSuffix("veteransInfo"), let existing = latest[key], !(existing is [String]) {
                    throw CocoaError(.coderReadCorrupt)
                }
                result[key] = local[key] ?? NSNull()
            }
        }
        return result
    }

    private func preserveStops(_ draft: inout Fields, indices: [Int?], from snapshot: Fields) throws {
        guard !equal(draft["stops"], initial["stops"]), !indices.isEmpty else { return }
        guard let raw = snapshot["stops"] as? [Fields], var stops = draft["stops"] as? [Fields] else {
            if indices.contains(where: { return $0 != nil }) { throw CocoaError(.coderReadCorrupt) }
            return
        }
        for (index, source) in indices.enumerated() {
            guard let source else { continue }
            guard raw.indices.contains(source), stops.indices.contains(index) else { throw CocoaError(.coderReadCorrupt) }
            let prior = raw[source]
            var texts = prior["translations"] as? Fields ?? [:]
            let edited = stops[index]["translations"] as? Fields ?? [:]
            for language in Self.languages where language != "ru" {
                var fields = texts[language] as? Fields ?? [:]
                fields.removeValue(forKey: "text")
                fields.removeValue(forKey: "audioUrl")
                fields.merge(edited[language] as? Fields ?? [:]) { _, new in return new }
                if fields.isEmpty { texts.removeValue(forKey: language) } else { texts[language] = fields }
            }
            stops[index] = prior.merging(stops[index]) { _, new in return new }
            stops[index]["translations"] = texts
        }
        draft["stops"] = stops
    }

    func save<T: Encodable>(
        _ key: String,
        _ model: T,
        veteranId: String? = nil,
        metadata: VeteranEditorial? = nil,
        stopIndices: [Int?] = []
    ) async throws {
        guard key.components(separatedBy: "/").allSatisfy(FirebaseKeyValidator.isValid), path == nil || path == key else {
            throw CocoaError(.fileWriteUnknown)
        }
        try verifyOwner()
        let encoded = try Database.Encoder().encode(model)
        guard let id = (encoded as? Fields)?["id"] as? String, FirebaseKeyValidator.isValid(id),
              key.components(separatedBy: "/").last == (key.hasPrefix("Veterans/") ? VeteranKeys.forId(id) : id) else {
            throw CocoaError(.coderReadCorrupt)
        }
        let versionPath = "EditVersions/" + key
        if path == nil {
            let existing = try await root.child(key).getData()
            guard !existing.exists(), try await revision(key) == 0 else { throw CocoaError(.fileWriteFileExists) }
            var creation: Fields = [key: encoded, versionPath: 1]
            if let veteranId, let metadata {
                creation[VeteranEditorialDataSource.notePath(veteranId) + "/comment"] = metadata.comment.isBlank ? NSNull() : metadata.comment
                let links = try Database.Encoder().encode(metadata.links)
                creation[VeteranEditorialDataSource.linksPath(veteranId)] = metadata.links.isEmpty ? NSNull() : links
            }
            try verifyOwner()
            try await root.updateChildValues(creation)
            return
        }
        let source = try fields(encoded, metadata: metadata)
        var draft = source
        try preserveStops(&draft, indices: stopIndices, from: original)
        for _ in 0..<Self.attempts {
            let (before, snapshot, editorial) = try await read(key, veteranId: veteranId)
            guard let value = snapshot.value else { throw CocoaError(.fileNoSuchFile) }
            guard before >= version, snapshot.childSnapshot(forPath: "id").value as? String == original["id"] as? String else {
                throw CocoaError(.fileWriteUnknown)
            }
            let latest = try fields(value, metadata: editorial)
            var changes = try await merge(draft, latest)
            if changes["stops"] != nil, !equal(original["stops"], latest["stops"]) {
                guard let beforeStops = original["stops"] as? [Fields],
                      let afterStops = latest["stops"] as? [Fields] else { throw CocoaError(.coderReadCorrupt) }
                guard afterStops.allSatisfy({ return StopSources.canEdit($0, languages: Self.languages) }) else {
                    throw CocoaError(.coderReadCorrupt)
                }
                let indices = try StopSources.rebase(
                    beforeStops.map { return $0["burialId"] as? String ?? "" },
                    afterStops.map { return $0["burialId"] as? String ?? "" },
                    stopIndices
                )
                var rebased = source
                try preserveStops(&rebased, indices: indices, from: latest)
                changes["stops"] = equal(rebased["stops"], latest["stops"]) ? nil : rebased["stops"]
            }
            try verifyOwner()
            if changes.isEmpty { return }
            var update: Fields = [versionPath: before + 1]
            for (field, entry) in changes {
                if let veteranId, field == "comment" {
                    update[VeteranEditorialDataSource.notePath(veteranId) + "/comment"] = entry
                } else if let veteranId, field.hasPrefix("links/") {
                    update[VeteranEditorialDataSource.linksPath(veteranId) + String(field.dropFirst("links".count))] = entry
                } else {
                    update[key + "/" + field] = entry
                }
            }
            do {
                try await root.updateChildValues(update)
                return
            } catch {
                try Task.checkCancellation()
                if try await revision(key) == before { throw error }
            }
        }
        throw CocoaError(.fileWriteUnknown)
    }

    func delete(_ key: String, veteranId: String? = nil) async throws {
        guard key == path, try await revision(key) == version else { throw CocoaError(.fileWriteUnknown) }
        var updates: Fields = [key: NSNull(), "EditVersions/" + key: version + 1]
        if let veteranId {
            updates[VeteranEditorialDataSource.notePath(veteranId)] = NSNull()
            updates[VeteranEditorialDataSource.linksPath(veteranId)] = NSNull()
        }
        try verifyOwner()
        try await root.updateChildValues(updates)
    }
}
