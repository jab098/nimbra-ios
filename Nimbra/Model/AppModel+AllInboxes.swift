import Foundation
import NimbraCore

nonisolated extension ListingKey {
    /// Every account's `mailbox` merged, newest first (All inboxes is the inbox's). No
    /// account has an empty id, so the key never names one; actions on its rows reach it
    /// like any listing.
    static func every(_ mailbox: Mailbox) -> ListingKey {
        ListingKey(account: "", mailbox: mailbox)
    }

    /// All inboxes: every account's inbox merged, newest first.
    static let allInboxes = every(.inbox)

    /// A list of every account's mailbox (All inboxes, or Starred, Sent… of every account).
    var isEveryAccount: Bool { account.isEmpty }
}

/// All inboxes (11 · All inboxes) and every account's other mailboxes (06 · Mailboxes ·
/// Every account): what the device keeps of each account's mailbox at once, then each
/// account's newest threads fetched side by side, a page more as the list is scrolled.
extension AppModel {
    /// One page of each account's mailbox.
    static let allInboxesPage: UInt32 = 30

    /// The mailboxes Mailboxes lists for every account at once, as the Mac's sidebar does
    /// under All inboxes.
    static let everyAccountMailboxes: [Mailbox] = [.starred, .important, .snoozed, .reminders, .drafts, .sent, .spam, .trash]

    var allInboxesListing: Listing? { listings[.allInboxes] }

    /// Unread threads in every inbox.
    var allInboxesUnread: Int {
        accounts.reduce(0) { $0 + inboxUnread($1.id) }
    }

    /// What an every-account mailbox's row counts: each account's count added up.
    func everyCount(_ mailbox: Mailbox) -> Int {
        accounts.reduce(0) { $0 + count(mailbox, in: $1.id) }
    }

    /// The every-account mailboxes Mailboxes lists: Important only while some account has
    /// it (Gmail's own).
    var everyAccountMailboxes: [Mailbox] {
        let hasImportant = accounts.contains { $0.kind == .gmail }
        return Self.everyAccountMailboxes.filter { $0 != .important || hasImportant }
    }

    /// The account a row of All inboxes is from, for its tag.
    func account(_ id: Account.ID) -> Account? {
        accounts.first { $0.id == id }
    }

    /// All inboxes, from the device at once, then up to date.
    func showAllInboxes() async {
        await showEvery(.inbox)
    }

    /// Every account's `mailbox`, from the device at once, then up to date.
    func showEvery(_ mailbox: Mailbox) async {
        if mailbox == .snoozed || mailbox == .reminders {
            for account in accounts { await loadSnoozes(account.id) }
        }
        await refreshEvery(mailbox)
    }

    /// Every account's mailbox as kept on the device. Disk.
    private func loadCachedEvery(_ mailbox: Mailbox, refreshID: UUID) async {
        let key = ListingKey.every(mailbox)
        let names = labelNamesByAccount
        let participants = inboxAccounts(for: mailbox)
        let known = Set(participants.filter { hasKeptInbox(ListingKey(account: $0.id, mailbox: mailbox)) }.map(\.id))
        let ids = participants.map(\.id)
        guard let (rows, verified) = await engine(work: { engine -> ([NimbraCore.ThreadRow], Set<Account.ID>) in
            let rows = try mailbox == .inbox ? engine.cachedAllInboxes() : engine.cachedEveryMailbox(mailbox: mailbox)
            let withRows = Set(rows.compactMap(\.accountId))
            // The merged cache omits accounts whose store could not be opened.
            let verified = Set(ids.filter { account in
                withRows.contains(account) || (known.contains(account) && (try? engine.cachedThreads(accountId: account, mailbox: mailbox))?.isEmpty == true)
            })
            return (rows, verified)
        }) else { return }
        guard var listing = listings[key], listing.refreshID == refreshID else { return }
        listing.threads = keepingOutLeft(rows.map { Self.thread($0, names: names) }, in: key, fresh: false)
        listing.hasReadCache = true
        listing.knownAccounts = verified
        listing.hasKnownContents = !ids.isEmpty && verified.isSuperset(of: ids)
        listings[key] = listing
        askAttachmentFlags(key)
    }

    /// While the foreground refresh asks the accounts side by side, the merged inbox
    /// already has what the device kept.
    func prepareCachedEvery(_ key: ListingKey) async {
        guard listings[key]?.needsCache != false, let refreshID = beginListingRefresh(key) else { return }
        defer { endListingRefresh(key, id: refreshID) }
        await loadCachedEvery(key.mailbox, refreshID: refreshID)
    }

    func refreshAllInboxes() async {
        await refreshEvery(.inbox)
    }

    /// Every account's newest threads of `mailbox`, as far as the list was scrolled. An
    /// account that cannot be reached keeps its last inbox rows; all failing is the error.
    /// Network.
    func refreshEvery(_ mailbox: Mailbox) async {
        let key = ListingKey.every(mailbox)
        guard let refreshID = beginListingRefresh(key) else { return }
        defer { endListingRefresh(key, id: refreshID) }
        if listings[key]?.needsCache == true { await loadCachedEvery(mailbox, refreshID: refreshID) }
        guard listings[key]?.refreshID == refreshID else { return }
        let perAccount = everyPerAccount[mailbox] ?? Self.allInboxesPage
        guard let page = await engine(work: {
            try mailbox == .inbox ? $0.allInboxes(perAccount: perAccount) : $0.everyMailbox(mailbox: mailbox, perAccount: perAccount)
        }) else { return }
        guard var listing = listings[key], listing.refreshID == refreshID else { return }
        if page.failedAccounts == 0 { isOffline = false }
        // MARK: First sync
        if mailbox == .inbox { finishFirstSyncs(page) }
        let names = labelNamesByAccount
        let isInbox = if case .split = mailbox { true } else { mailbox == .inbox }
        var threads = page.threads.map { Self.thread($0, names: names) }
        if isInbox {
            let ids = Set(inboxAccounts(for: mailbox).map(\.id))
            let withRows = Set(threads.map(\.id.account))
            // A count is returned for every successful account, even when it has no rows.
            let reached = page.failedAccounts == 0 ? ids : Set(page.unread.map(\.labelId)).union(withRows)
            for account in reached {
                firstSyncStore.noteMergedListing(ListingKey(account: account, mailbox: mailbox), empty: !withRows.contains(account))
            }
            listing.knownAccounts.formUnion(reached)
            listing.hasKnownContents = !ids.isEmpty && listing.knownAccounts.isSuperset(of: ids)
            if page.failedAccounts > 0 {
                threads += listing.threads.filter { !reached.contains($0.id.account) }
                threads.sort { $0.date > $1.date }
            }
        }
        // Only a whole page says what left is gone.
        listing.threads = keepingOutLeft(threads, in: key, fresh: page.failedAccounts == 0)
        // A full page from some account means it may have more.
        let byAccount = Dictionary(grouping: page.threads, by: { $0.accountId ?? "" })
        listing.nextPage = byAccount.values.contains { $0.count >= Int(perAccount) } ? String(perAccount) : nil
        listing.hasReadCache = true
        if !isInbox || page.failedAccounts == 0 { listing.isFresh = true }
        listings[key] = listing
        askAttachmentFlags(key)
        // `labelId` is the account here: each account's count of the mailbox.
        if mailbox == .inbox {
            for count in page.unread {
                unread[count.labelId, default: [:]]["INBOX"] = Int(count.unread)
            }
        }
    }

    func loadMoreAllInboxes() async {
        await loadMoreEvery(.inbox)
    }

    /// The next page of every account's `mailbox`. Network.
    func loadMoreEvery(_ mailbox: Mailbox) async {
        let key = ListingKey.every(mailbox)
        guard let listing = listings[key], listing.nextPage != nil, !listing.isLoadingMore else { return }
        listings[key]?.isLoadingMore = true
        defer { listings[key]?.isLoadingMore = false }
        everyPerAccount[mailbox, default: Self.allInboxesPage] += Self.allInboxesPage
        await refreshEvery(mailbox)
    }

    /// Gmail's own mailboxes omit accounts with their own servers.
    private func inboxAccounts(for mailbox: Mailbox) -> [Account] {
        if case .split = mailbox { return accounts.filter { $0.kind == .gmail } }
        if mailbox == .important { return accounts.filter { $0.kind == .gmail } }
        return accounts
    }

    /// Each account's label names, by account.
    private var labelNamesByAccount: [Account.ID: [String: String]] {
        Dictionary(uniqueKeysWithValues: accounts.map { ($0.id, labelNames($0.id)) })
    }

    /// A merged row, in its own account, with that account's label names.
    private static func thread(_ row: NimbraCore.ThreadRow, names: [Account.ID: [String: String]]) -> MailThread {
        let account = row.accountId ?? ""
        return MailThread(row: row, account: account, labelNames: names[account] ?? [:])
    }
}
