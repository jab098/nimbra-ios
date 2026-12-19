/// The mailbox shown by the signed-in window, shared by its adaptive layouts.
nonisolated struct MailboxNavigation {
    var tab: AppTab = .inbox
    /// The mailbox opened from Mailboxes, also while the Inbox tab is shown.
    var mailbox: ListingKey?

    /// The sidebar's list, and the corresponding tab and mailbox at narrower widths.
    var list: ListChoice {
        get {
            if tab == .mailboxes, let mailbox { return .listing(mailbox) }
            return .inbox
        }
        set {
            switch newValue {
            case .inbox:
                tab = .inbox
                mailbox = nil
            case .listing(let key):
                tab = .mailboxes
                mailbox = key
            }
        }
    }
}
