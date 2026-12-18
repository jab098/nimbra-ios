import Foundation
import NimbraCore

/// What this device knows about an account's first sync and its kept inbox listings.
/// Only account ids, categories and flags are kept in defaults, and removed with the account.
nonisolated struct FirstSyncStore: @unchecked Sendable {
    // UserDefaults is thread-safe; nil keeps nothing (the sample mail, previews).
    private let defaults: UserDefaults?

    init(defaults: UserDefaults? = .standard) {
        self.defaults = defaults
    }

    /// Keeps nothing: for the sample mail, so a demo never marks a real account.
    static let nowhere = FirstSyncStore(defaults: nil)

    func hasLoaded(_ account: Account.ID) -> Bool {
        defaults?.bool(forKey: Self.key(account)) ?? false
    }

    func markLoaded(_ account: Account.ID) {
        defaults?.set(true, forKey: Self.key(account))
    }

    private enum ListingEvidence: String {
        case cached, merged, unknown
    }

    /// Whether a local listing can be shown, even if empty. Nil for an older
    /// installation or an unlisted category; false after clearing kept mail.
    func hasKeptListing(_ key: ListingKey) -> Bool? {
        evidence(for: key).map { $0 != .unknown }
    }

    func markKeptListing(_ key: ListingKey) {
        if let name = Self.keptKey(key) { defaults?.set(ListingEvidence.cached.rawValue, forKey: name) }
    }

    /// The engine's merged query does not store an account's rows. Its successful empty
    /// result has no rows to keep; a later populated result invalidates that evidence.
    /// A separately cached listing is still the device's own.
    func noteMergedListing(_ key: ListingKey, empty: Bool) {
        guard let name = Self.keptKey(key), evidence(for: key) != .cached else { return }
        defaults?.set((empty ? ListingEvidence.merged : ListingEvidence.unknown).rawValue, forKey: name)
    }

    private func evidence(for key: ListingKey) -> ListingEvidence? {
        guard let name = Self.keptKey(key), let value = defaults?.string(forKey: name) else { return nil }
        return ListingEvidence(rawValue: value)
    }

    func clearKeptListings(_ account: Account.ID) {
        for mailbox in [.inbox] + SplitCategory.allCases.map(\.mailbox) {
            if let name = Self.keptKey(ListingKey(account: account, mailbox: mailbox)) {
                defaults?.set(ListingEvidence.unknown.rawValue, forKey: name)
            }
        }
    }

    func forget(_ account: Account.ID) {
        defaults?.removeObject(forKey: Self.key(account))
        for mailbox in [.inbox] + SplitCategory.allCases.map(\.mailbox) {
            if let name = Self.keptKey(ListingKey(account: account, mailbox: mailbox)) {
                defaults?.removeObject(forKey: name)
            }
        }
    }

    private static func keptKey(_ key: ListingKey) -> String? {
        guard !key.isEveryAccount else { return nil }
        let label = key.mailbox == .inbox ? "INBOX" : SplitCategory.allCases.first { $0.mailbox == key.mailbox }?.labelID
        return label.map { "keptListing.\(key.account).\($0)" }
    }

    static func key(_ account: Account.ID) -> String {
        "loadedOnce.\(account)"
    }
}
