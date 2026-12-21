import SwiftUI

/// The difference between a toast's leading and trailing margins, measured in the
/// safe area's coordinates. Padding keeps both the capsule and its controls inside
/// the safe area while moving its centre to the reader or the Inbox zero artwork.
nonisolated struct ToastAlignment: Equatable, Sendable {
    var shift: CGFloat = 0

    var leading: CGFloat { max(0, shift) }
    var trailing: CGFloat { max(0, -shift) }

    /// The centre of the whole window, or the part beside a docked sidebar.
    static func window(leadingInset: CGFloat, trailingInset: CGFloat, coveredLeading: CGFloat = 0) -> Self {
        Self(shift: coveredLeading + trailingInset - leadingInset)
    }
}

extension EnvironmentValues {
    @Entry var toastAlignment = ToastAlignment()
    /// The top of a visible toast, in window coordinates, for Inbox zero's art and quote.
    @Entry var inboxZeroToastTop: CGFloat?
}
