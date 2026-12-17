import Foundation

nonisolated extension KeyedDecodingContainer {
    func lenientString(forKey key: Key) -> String {
        if let value = try? decodeIfPresent(String.self, forKey: key) {
            return value
        }
        if let value = try? decodeIfPresent(Int64.self, forKey: key) {
            return String(value)
        }
        if let value = try? decodeIfPresent(Double.self, forKey: key) {
            return String(value)
        }
        return ""
    }

    func lenientDouble(forKey key: Key) -> Double {
        if let value = try? decodeIfPresent(Double.self, forKey: key) {
            return value
        }
        if let text = try? decodeIfPresent(String.self, forKey: key), let value = Double(text) {
            return value
        }
        return 0.0
    }

    func lenientInt64(forKey key: Key) -> Int64 {
        if let value = try? decodeIfPresent(Int64.self, forKey: key) {
            return value
        }
        if let value = try? decodeIfPresent(Double.self, forKey: key) {
            return Int64(exactly: value) ?? 0
        }
        return 0
    }

    func translations<Value: Decodable>(forKey key: Key) -> [String: Value] {
        let entries = try? decode([String: LossyElement<Value>].self, forKey: key)
        return entries?.compactMapValues(\.value) ?? [:]
    }

    func lenientStrings(forKey key: Key) -> [String] {
        if let values = try? decode([LossyElement<String>].self, forKey: key) {
            return values.compactMap(\.value)
        }
        let values: [String: String] = translations(forKey: key)
        return values.sorted { return $0.key.localizedStandardCompare($1.key) == .orderedAscending }
            .map { return $0.value }
    }
}
