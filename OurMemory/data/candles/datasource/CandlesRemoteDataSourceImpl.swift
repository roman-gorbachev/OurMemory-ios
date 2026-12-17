import Combine
import FirebaseDatabase
import Foundation

final class CandlesRemoteDataSourceImpl: CandlesRemoteDataSource {
    private let root: DatabaseReference

    init(root: DatabaseReference) {
        self.root = root
    }

    func candlesPublisher(veteranId: String) -> AnyPublisher<Int64, Error> {
        return root.child(DatabaseNodes.candles).child(veteranId)
            .valuePublisher()
            .map { return Self.candleCount(from: $0.value) }
            .eraseToAnyPublisher()
    }

    func lightCandle(veteranId: String) async throws {
        let reference = root.child(DatabaseNodes.candles).child(veteranId)
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            reference.runTransactionBlock({ currentData in
                if let raw = currentData.value, !(raw is NSNull) {
                    guard let number = raw as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID(),
                          Int64(exactly: number.doubleValue) != nil else { return TransactionResult.abort() }
                }
                let count = Self.candleCount(from: currentData.value)
                guard count >= 0, count < Int64.max else { return TransactionResult.abort() }
                currentData.value = count + 1
                return TransactionResult.success(withValue: currentData)
            }, andCompletionBlock: { error, committed, _ in
                if let error {
                    continuation.resume(throwing: error)
                } else if committed {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: CancellationError())
                }
            }, withLocalEvents: false)
        }
    }

    nonisolated private static func candleCount(from value: Any?) -> Int64 {
        if let number = value as? NSNumber {
            return number.int64Value
        }
        if let text = value as? String {
            return Int64(text) ?? 0
        }
        return 0
    }
}
