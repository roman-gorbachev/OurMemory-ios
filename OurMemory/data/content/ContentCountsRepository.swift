import Combine
import FirebaseAppCheck
import FirebaseDatabase
import Foundation

final class ContentCountsRepository {
    private let root: DatabaseReference
    private let counter: SharedContentCounter

    init(root: DatabaseReference) {
        self.root = root
        counter = SharedContentCounter { node in
            let reference = root.child(node)
            #if EMULATOR
            return Int(try await reference.getData().childrenCount)
            #else
            return try await ShallowCount.fetch(
                reference.url,
                token: { return try await AppCheck.appCheck().token(forcingRefresh: false).token },
                send: { return try await URLSession.shared.data(for: $0) }
            )
            #endif
        }
    }

    func count(_ node: String) async throws -> Int {
        return try await counter.count(node)
    }

    func queue(_ node: String, status: String) -> AnyPublisher<Int?, Never> {
        return root.child(node).queryOrdered(byChild: "status").queryEqual(toValue: status)
            .valuePublisher().map { return Optional(Int($0.childrenCount)) }.retry(1)
            .replaceError(with: nil).eraseToAnyPublisher()
    }
}
