import Foundation

enum EditVersion {
    private static let limit = 9_007_199_254_740_991

    static func parse(_ value: Any?) throws -> Int {
        guard let value, !(value is NSNull) else { return 0 }
        guard let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID(),
              let version = Int(exactly: number.doubleValue), (0..<limit).contains(version) else {
            throw CocoaError(.coderReadCorrupt)
        }
        return version
    }
}
