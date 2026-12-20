/// The mailbox and reader shown by the signed-in window, shared by its adaptive layouts.
nonisolated struct MailboxNavigation {
    enum MailboxPage: Hashable, Sendable {
        case mailbox(ListingKey)
        case thread(MailThread.ID)
    }

    var tab: AppTab = .inbox
    var inboxPath: [MailThread.ID] = []
    var mailboxPath: [MailboxPage] = []

    init(tab: AppTab = .inbox, mailbox: ListingKey? = nil, inboxThread: MailThread.ID? = nil) {
        self.tab = tab
        self.mailbox = mailbox
        self.inboxThread = inboxThread
    }

    /// The mailbox opened from Mailboxes, also while the Inbox tab is shown.
    var mailbox: ListingKey? {
        get {
            guard case .mailbox(let key) = mailboxPath.first else { return nil }
            return key
        }
        set {
            if newValue != mailbox { mailboxPath = newValue.map { [.mailbox($0)] } ?? [] }
        }
    }

    /// The conversation stack in the mailbox shown beside Mailboxes on the Duo.
    var mailboxThreadPath: [MailThread.ID] {
        get {
            mailboxPath.compactMap { page in
                guard case .thread(let id) = page else { return nil }
                return id
            }
        }
        set {
            guard let mailbox else { return }
            mailboxPath = [.mailbox(mailbox)] + newValue.map(MailboxPage.thread)
        }
    }

    var inboxThread: MailThread.ID? {
        get { inboxPath.last }
        set { inboxPath = newValue.map { [$0] } ?? [] }
    }

    /// The thread picked in the regular split layout, and the corresponding stack's reader.
    var readerThread: MailThread.ID? {
        get {
            switch tab {
            case .inbox: inboxThread
            case .mailboxes: mailboxThreadPath.last
            }
        }
        set {
            switch list {
            case .inbox:
                if tab == .inbox || newValue != nil {
                    tab = .inbox
                    inboxThread = newValue
                }
            case .listing:
                mailboxThreadPath = newValue.map { [$0] } ?? []
            }
        }
    }

    /// The sidebar's list, and the corresponding tab and mailbox at narrower widths.
    var list: ListChoice {
        get {
            if tab == .mailboxes, let mailbox { return .listing(mailbox) }
            return .inbox
        }
        set {
            let changed = list != newValue
            switch newValue {
            case .inbox:
                tab = .inbox
                mailbox = nil
            case .listing(let key):
                tab = .mailboxes
                mailbox = key
            }
            if changed { readerThread = nil }
        }
    }
}
