import Foundation

nonisolated enum ModerationError: Error {
    case veteranNotFound(String)
    case concurrentEdits
    case alreadyReviewed
    case permissionDenied
}
