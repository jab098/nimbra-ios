import Foundation

/// Where the inbox was left: the account or All inboxes and the split inbox category, kept
/// across launches as the Mac opens where it was. Not secret, so in the app's defaults.
/// A notification's thread opens over it; search is never kept.
nonisolated struct PlaceStore: @unchecked Sendable {
    // UserDefaults is thread-safe; nil keeps nothing (the sample mail, previews).
    private let defaults: UserDefaults?

    init(defaults: UserDefaults? = .standard) {
        self.defaults = defaults
    }

    /// Keeps nothing: for the sample mail, so a demo never moves the real place.
    static let nowhere = PlaceStore(defaults: nil)

    nonisolated struct Place: Equatable, Sendable {
        var account: Account.ID
        var split: SplitCategory?
        /// Nil before a choice was made, or for a place kept by an earlier version.
        var allInboxes: Bool? = nil
    }

    private enum Key {
        static let account = "Place.Account"
        static let split = "Place.Split"
        static let allInboxes = "Place.AllInboxes"
    }

    var place: Place? {
        get {
            guard let account = defaults?.string(forKey: Key.account) else { return nil }
            let split = defaults?.string(forKey: Key.split).flatMap { id in SplitCategory.allCases.first { $0.labelID == id } }
            let allInboxes = defaults?.object(forKey: Key.allInboxes) as? Bool
            return Place(account: account, split: split, allInboxes: allInboxes)
        }
        nonmutating set {
            defaults?.set(newValue?.account, forKey: Key.account)
            defaults?.set(newValue?.split?.labelID, forKey: Key.split)
            defaults?.set(newValue?.allInboxes, forKey: Key.allInboxes)
        }
    }
}

extension AppModel {
    /// Keeps the inbox shown, once the launch has put back the last place.
    func keepPlace() {
        guard isPlaceRestored else { return }
        placeStore.place = accountID.map { PlaceStore.Place(account: $0, split: split, allInboxes: allInboxesSelected) }
    }

    /// The account kept from the last run, before the accounts are listed: shown when it is
    /// still on this device (`reloadAccounts` keeps it), else the default.
    func restoreAccount() -> PlaceStore.Place? {
        let place = placeStore.place
        if let place, !isPlaceRestored { accountID = place.account }
        return place
    }

    /// The inbox and its category, once the accounts and their mailboxes are known.
    func restoreSplit(_ place: PlaceStore.Place?) {
        if let place, accountID != nil {
            allInboxesSelected = place.allInboxes == true && accounts.count < 2 ? false : place.allInboxes
            if (showsEveryAccount || place.account == accountID), inboxHasSplit { split = place.split }
        }
        isPlaceRestored = true
        keepPlace()
    }

    /// A choice of inbox from Mailboxes, the sidebar or the account menu.
    func selectInboxScope(_ allInboxes: Bool, wholeInbox: Bool = false) {
        let previous = inboxKey
        allInboxesSelected = allInboxes
        if wholeInbox { split = nil }
        keepPlace()
        guard phase == .signedIn, inboxKey != previous else { return }
        Task { await showInbox() }
    }
}
