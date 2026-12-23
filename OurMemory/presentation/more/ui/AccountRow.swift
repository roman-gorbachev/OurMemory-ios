import SwiftUI

struct AccountRow: View {
    private static let avatarSize: CGFloat = 56

    let account: VisitorAccount?
    let signInStatus: SignInStatus
    let deletionStatus: AccountDeletionStatus
    let onSignIn: () -> Void
    let onSignOut: () -> Void
    let onDeleteAccount: () -> Void

    var body: some View {
        if let account {
            let isDeleting = deletionStatus == .inProgress
            VStack(alignment: .leading, spacing: Spacing.m) {
                HStack(spacing: Spacing.l) {
                    PortraitImage(url: account.photoUrl)
                        .frame(width: Self.avatarSize, height: Self.avatarSize)
                        .clipShape(Circle())
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text(verbatim: account.name.isBlank ? account.email : account.name)
                            .appStyle(.title3, weight: .semibold)
                            .lineLimit(1)
                        Text(verbatim: account.email)
                            .appStyle(.subheadline)
                            .foregroundStyle(Palette.onSurfaceVariant)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Button("sign_out", action: onSignOut)
                        .buttonStyle(.borderless)
                        .disabled(isDeleting)
                }
                Button(isDeleting ? "deleting_account" : "delete_account", role: .destructive, action: onDeleteAccount)
                    .buttonStyle(.borderless)
                    .disabled(isDeleting)
                if deletionStatus == .failed {
                    Text("delete_account_failed_msg")
                        .appStyle(.footnote)
                        .foregroundStyle(Palette.error)
                }
            }
        } else {
            VStack(alignment: .leading, spacing: Spacing.l) {
                Label {
                    Text("keep_your_memory_safe")
                        .appStyle(.headline)
                } icon: {
                    Image(systemName: "icloud.fill")
                        .foregroundStyle(Palette.primary)
                }
                Button(action: onSignIn) {
                    HStack {
                        if signInStatus == .inProgress {
                            ProgressView()
                        } else {
                            Image(systemName: "person.crop.circle.badge.checkmark")
                        }
                        Text("sign_in_with_google")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .disabled(signInStatus == .inProgress)
                if signInStatus == .failed {
                    Text("could_not_sign_in_msg")
                        .appStyle(.footnote)
                        .foregroundStyle(Palette.error)
                }
            }
            .padding(.vertical, Spacing.xs)
        }
    }
}
