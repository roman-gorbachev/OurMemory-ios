import Foundation

enum SubmissionReviewUserAction {
    case textChanged(String)
    case replyChanged(String)
    case photoToggled(Int)
    case retryPhotos
    case approve
    case reject
    case analyze
    case applySuggestedText
    case applySuggestedReply
}
