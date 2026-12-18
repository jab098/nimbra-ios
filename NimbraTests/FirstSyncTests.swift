import Foundation
import NimbraCore
import Testing
@testable import Nimbra

/// The first-sync card: an account whose inbox has nothing kept and was never listed here.
@MainActor
struct FirstSyncTests {
    private static let inbox = ListingKey(account: "g1", mailbox: .inbox)

    /// An engine whose `refreshMailbox` waits for `gate`, saying when it started.
    private func held(_ engine: FakeEngine) -> (DispatchSemaphore, AsyncStream<String>) {
        let gate = DispatchSemaphore(value: 0)
        let (started, starting) = AsyncStream.makeStream(of: String.self)
        engine.state.withLock { state in
            state.refreshGate = gate
            state.refreshStarted = starting
        }
        return (gate, started)
    }

    private func firstStart(_ started: AsyncStream<String>) async {
        for await _ in started { break }
    }

    @Test(.timeLimit(.minutes(1)))
    func showsForAnAccountWithNothingKeptAndHidesAfterTheRefresh() async {
        let engine = FakeEngine(accounts: [Fixture.gmail])
        engine.state.withLock { $0.fresh[Self.inbox] = ThreadPage(threads: [Fixture.row("t1")], nextPage: nil) }
        let (gate, started) = held(engine)
        let app = Fixture.app(engine)
        await app.reloadAccounts()

        let refreshing = Task { await app.refresh(Self.inbox) }
        await firstStart(started)
        #expect(app.firstSync(for: Self.inbox) == .gmail)
        #expect(app.firstSync(for: Self.inbox)?.line == "Loading Gmail for the first time…")
        #expect(!app.firstSyncStore.hasLoaded("g1"))

        gate.signal()
        await refreshing.value
        #expect(app.firstSync(for: Self.inbox) == nil)
        #expect(app.firstSyncStore.hasLoaded("g1"))
        #expect(app.inboxThreads.map(\.id.thread) == ["t1"])
    }

    @Test(.timeLimit(.minutes(1)))
    func neverShowsWhenRowsWereKept() async {
        let engine = FakeEngine(accounts: [Fixture.gmail])
        engine.state.withLock { $0.cached[Self.inbox] = [Fixture.row("kept")] }
        let (gate, started) = held(engine)
        let app = Fixture.app(engine)
        await app.reloadAccounts()

        let refreshing = Task { await app.refresh(Self.inbox) }
        await firstStart(started)
        #expect(app.firstSync(for: Self.inbox) == nil)
        #expect(app.firstSyncing.isEmpty)
        // Someone who already uses the app counts as loaded at once.
        #expect(app.firstSyncStore.hasLoaded("g1"))
        gate.signal()
        await refreshing.value
    }

    @Test func aFailedRefreshEndsItAndTheNextOneMarksItLoaded() async {
        let engine = FakeEngine(accounts: [Fixture.gmail])
        engine.fail("refreshMailbox", with: .Offline)
        let app = Fixture.app(engine)
        await app.reloadAccounts()

        await app.refresh(Self.inbox)
        #expect(app.firstSyncing.isEmpty)
        #expect(!app.firstSyncStore.hasLoaded("g1"))
        #expect(app.isOffline)

        await app.refresh(Self.inbox)
        #expect(app.firstSyncing.isEmpty)
        #expect(app.firstSyncStore.hasLoaded("g1"))
    }

    @Test(.timeLimit(.minutes(1)))
    func theLoadedFlagSurvivesAndIsForgottenWithTheAccount() async throws {
        let defaults = try #require(UserDefaults(suiteName: "tests.\(UUID().uuidString)"))
        let store = FirstSyncStore(defaults: defaults)
        let first = Fixture.app(FakeEngine(accounts: [Fixture.gmail]))
        first.firstSyncStore = store
        await first.reloadAccounts()
        await first.refresh(Self.inbox)
        #expect(store.hasLoaded("g1"))

        // The next launch: nothing kept (cleared, say), but listed here before.
        let engine = FakeEngine(accounts: [Fixture.gmail])
        let (gate, started) = held(engine)
        let again = Fixture.app(engine)
        again.firstSyncStore = FirstSyncStore(defaults: defaults)
        await again.reloadAccounts()
        let refreshing = Task { await again.refresh(Self.inbox) }
        await firstStart(started)
        #expect(again.firstSync(for: Self.inbox) == nil)
        gate.signal()
        await refreshing.value

        engine.state.withLock { $0.refreshGate = nil }
        await again.removeAccount("g1")
        #expect(!store.hasLoaded("g1"))
        #expect(store.hasKeptListing(Self.inbox) == nil)
        #expect(defaults.object(forKey: FirstSyncStore.key("g1")) == nil)
    }

    @Test(.timeLimit(.minutes(1)))
    func allInboxesSaysYourMailWhileAnyAccountSyncs() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let imapInbox = ListingKey(account: "i1", mailbox: .inbox)
        engine.state.withLock { $0.cached[Self.inbox] = [Fixture.row("kept")] }
        let (gate, started) = held(engine)
        let app = Fixture.app(engine)
        await app.reloadAccounts()

        let refreshing = Task { await app.refresh(imapInbox) }
        await firstStart(started)
        #expect(app.firstSync(for: imapInbox) == .mail)
        #expect(app.firstSync(for: Self.inbox) == nil)
        #expect(app.firstSync(for: .allInboxes) == .mail)
        #expect(app.firstSync(for: .allInboxes)?.line == "Loading your mail for the first time…")
        gate.signal()
        await refreshing.value
        #expect(app.firstSync(for: .allInboxes) == nil)
    }

    @Test(.timeLimit(.minutes(1)))
    func allInboxesComingBackEndsItAndMarksEveryAccountLoaded() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let (gate, started) = held(engine)
        let app = Fixture.app(engine)
        await app.reloadAccounts()

        let refreshing = Task { await app.refresh(Self.inbox) }
        await firstStart(started)
        #expect(app.firstSync(for: .allInboxes) == .mail)
        engine.state.withLock { $0.refreshGate = nil }
        await app.refreshAllInboxes()
        #expect(app.firstSyncing.isEmpty)
        #expect(app.firstSyncStore.hasLoaded("g1"))
        #expect(app.firstSyncStore.hasLoaded("i1"))
        gate.signal()
        await refreshing.value
    }

    @Test(.timeLimit(.minutes(1)), arguments: [false, true])
    func aPreviouslyListedEmptyInboxShowsZeroBeforeTheServerAnswers(foreground: Bool) async {
        let engine = FakeEngine(accounts: [Fixture.gmail])
        let first = Fixture.app(engine)
        await first.start()

        let app = Fixture.app(engine)
        app.firstSyncStore = first.firstSyncStore
        engine.state.withLock { $0.fresh[Self.inbox] = ThreadPage(threads: [Fixture.row("new")], nextPage: nil) }
        let (gate, started) = held(engine)
        if foreground { await app.reloadAccounts() }

        let refreshing = Task {
            if foreground { await app.refresh(Self.inbox) }
            else { await app.start() }
        }
        await firstStart(started)
        #expect(app.inboxThreads.isEmpty)
        #expect(app.isInboxZero(.inbox))
        #expect(!app.isLoading(.inbox))
        #expect(app.inboxListing?.isFresh == false)
        gate.signal()
        await refreshing.value
        #expect(app.inboxThreads.map(\.id.thread) == ["new"])
        #expect(!app.isInboxZero(.inbox))
        #expect(app.inboxListing?.isFresh == true)
    }

    @Test(.timeLimit(.minutes(1)))
    func aForegroundRefreshShowsPreviouslyKeptThreadsUntilNewMailArrives() async {
        let engine = FakeEngine(accounts: [Fixture.gmail])
        engine.state.withLock { state in
            state.cached[Self.inbox] = [Fixture.row("one"), Fixture.row("two"), Fixture.row("three")]
            state.fresh[Self.inbox] = ThreadPage(threads: [Fixture.row("new")] + state.cached[Self.inbox]!, nextPage: nil)
        }
        let app = Fixture.app(engine)
        await app.reloadAccounts()
        let (gate, started) = held(engine)

        let refreshing = Task { await app.refresh(Self.inbox) }
        await firstStart(started)
        #expect(app.inboxThreads.map(\.id.thread) == ["one", "two", "three"])
        #expect(!app.isLoading(.inbox))
        gate.signal()
        await refreshing.value
        #expect(app.inboxThreads.map(\.id.thread) == ["new", "one", "two", "three"])
    }

    @Test(.timeLimit(.minutes(1)))
    func anUnlistedEmptyInboxStillLoadsAndAnOfflineKnownInboxStaysEmpty() async {
        let engine = FakeEngine(accounts: [Fixture.gmail])
        let (gate, started) = held(engine)
        let first = Fixture.app(engine)
        let refreshing = Task { await first.start() }
        await firstStart(started)
        #expect(first.isLoading(.inbox))
        #expect(!first.isInboxZero(.inbox))
        gate.signal()
        await refreshing.value
        #expect(first.isInboxZero(.inbox))

        engine.state.withLock { $0.refreshGate = nil }
        engine.fail("refreshMailbox", with: .Offline)
        let again = Fixture.app(engine)
        again.firstSyncStore = first.firstSyncStore
        await again.start()
        #expect(again.isOffline)
        #expect(again.isInboxZero(.inbox))
        #expect(!again.isLoading(.inbox))
    }

    @Test(.timeLimit(.minutes(1)), arguments: [false, true])
    func onlyAPreviouslyListedCategoryCanShowZeroBeforeItsRefresh(known: Bool) async {
        let engine = FakeEngine(accounts: [Fixture.gmail])
        let first = Fixture.app(engine)
        await first.start()
        if known { await first.selectSplit(.primary) }

        let app = Fixture.app(engine)
        app.firstSyncStore = first.firstSyncStore
        await app.reloadAccounts()
        app.split = .primary
        let (gate, started) = held(engine)
        let refreshing = Task { await app.showInbox() }
        await firstStart(started)
        #expect(app.isInboxZero(.inbox) == known)
        #expect(app.isLoading(.inbox) != known)
        gate.signal()
        await refreshing.value
        #expect(app.isInboxZero(.inbox))
    }

    @Test func anOlderInstallWithAKnownEmptyInboxCanShowItOffline() async {
        let engine = FakeEngine(accounts: [Fixture.gmail])
        engine.state.withLock { $0.counts["g1"] = [LabelCount(labelId: "INBOX", unread: 0, total: 0)] }
        engine.fail("refreshMailbox", with: .Offline)
        let app = Fixture.app(engine)
        app.firstSyncStore.markLoaded("g1")
        #expect(app.firstSyncStore.hasKeptListing(Self.inbox) == nil)
        await app.start()
        #expect(app.isInboxZero(.inbox))
    }

    @Test func aLegacyGmailCountOfUnreadMailDoesNotEstablishAnEmptyCache() async {
        let engine = FakeEngine(accounts: [Fixture.gmail])
        engine.state.withLock { $0.counts["g1"] = [LabelCount(labelId: "INBOX", unread: 5, total: 0)] }
        engine.fail("refreshMailbox", with: .Offline)
        let app = Fixture.app(engine)
        app.firstSyncStore.markLoaded("g1")
        await app.start()
        #expect(app.isLoading(.inbox))
        #expect(!app.isInboxZero(.inbox))
    }

    @Test(.timeLimit(.minutes(1)), arguments: [false, true])
    func aMergedInboxIsOnlyKnownEmptyWhenEveryAccountWasKept(known: Bool) async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.reloadAccounts()
        app.firstSyncStore.markKeptListing(Self.inbox)
        if known { app.firstSyncStore.markKeptListing(ListingKey(account: "i1", mailbox: .inbox)) }
        let gate = DispatchSemaphore(value: 0)
        let (started, starting) = AsyncStream.makeStream(of: Void.self)
        engine.state.withLock {
            $0.allInboxesGate = gate
            $0.allInboxesStarted = starting
        }

        let refreshing = Task { await app.refreshAllInboxes() }
        for await _ in started { break }
        let choice = ListChoice.listing(.allInboxes)
        #expect(app.isInboxZero(choice) == known)
        #expect(app.isLoading(choice) != known)
        gate.signal()
        await refreshing.value
        #expect(app.isInboxZero(choice))
    }

    @Test(.timeLimit(.minutes(1)))
    func foregroundRefreshShowsTheMergedCacheBeforeAnyAccountAnswers() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.reloadAccounts()
        app.inboxMergesAccounts = true
        app.phase = .signedIn
        for account in app.accounts {
            app.firstSyncStore.markKeptListing(ListingKey(account: account.id, mailbox: .inbox))
        }
        let (gate, started) = held(engine)
        let refreshing = Task { await app.refreshAll() }
        await firstStart(started)
        #expect(app.isInboxZero(.inbox))
        #expect(app.inboxListing?.isFresh == false)
        gate.signal()
        gate.signal()
        await refreshing.value
        #expect(app.inboxListing?.isFresh == true)
    }

    @Test func aPartialMergedRefreshKeepsMailFromTheUnreachableAccount() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.reloadAccounts()
        var kept = Fixture.row("kept")
        kept.accountId = "g1"
        engine.state.withLock {
            $0.allInboxes = [kept]
            $0.allInboxesPage = AllInboxesPage(
                threads: [], unread: [LabelCount(labelId: "i1", unread: 0, total: 0)], failedAccounts: 1
            )
        }
        await app.refreshAllInboxes()
        #expect(app.allInboxesListing?.threads.map(\.id.thread) == ["kept"])
        #expect(!app.isInboxZero(.listing(.allInboxes)))
    }

    @Test func aSecondPartialRefreshDoesNotLoseRowsThatHaveOnlyBeenFetched() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.reloadAccounts()
        var fetched = Fixture.row("fetched")
        fetched.accountId = "g1"
        engine.state.withLock {
            $0.allInboxesPage = AllInboxesPage(
                threads: [fetched], unread: [LabelCount(labelId: "g1", unread: 0, total: 0)], failedAccounts: 1
            )
        }
        await app.refreshAllInboxes()
        #expect(app.allInboxesListing?.threads.map(\.id.thread) == ["fetched"])

        engine.state.withLock {
            $0.allInboxesPage = AllInboxesPage(
                threads: [], unread: [LabelCount(labelId: "i1", unread: 0, total: 0)], failedAccounts: 1
            )
        }
        await app.refreshAllInboxes()
        #expect(app.allInboxesListing?.threads.map(\.id.thread) == ["fetched"])
    }

    @Test func successivePartialRefreshesKeepTheSuccessfulEmptyAccounts() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.reloadAccounts()
        var kept = Fixture.row("kept")
        kept.accountId = "g1"
        engine.state.withLock {
            $0.allInboxes = [kept]
            $0.allInboxesPage = AllInboxesPage(
                threads: [], unread: [LabelCount(labelId: "g1", unread: 0, total: 0)], failedAccounts: 1
            )
        }
        await app.refreshAllInboxes()
        #expect(app.firstSyncStore.hasLoaded("g1"))
        #expect(app.allInboxesListing?.threads.isEmpty == true)
        #expect(app.isLoading(.listing(.allInboxes)))

        engine.state.withLock {
            $0.allInboxesPage = AllInboxesPage(
                threads: [], unread: [LabelCount(labelId: "i1", unread: 0, total: 0)], failedAccounts: 1
            )
        }
        await app.refreshAllInboxes()
        #expect(app.allInboxesListing?.threads.isEmpty == true)
        #expect(app.isInboxZero(.listing(.allInboxes)))
    }

    @Test func anUnknownEmptyMergedInboxStillLoadsAfterAPartialRefresh() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.reloadAccounts()
        engine.state.withLock {
            $0.allInboxesPage = AllInboxesPage(
                threads: [], unread: [LabelCount(labelId: "i1", unread: 0, total: 0)], failedAccounts: 1
            )
        }
        await app.refreshAllInboxes()
        #expect(app.isLoading(.listing(.allInboxes)))
        #expect(!app.isInboxZero(.listing(.allInboxes)))
    }

    @Test(arguments: [false, true])
    func clearingKeptMailForgetsItsKnownStateWithoutChangingFirstSync(allAccounts: Bool) async {
        let engine = FakeEngine(accounts: [Fixture.gmail])
        let app = Fixture.app(engine)
        await app.start()
        #expect(app.firstSyncStore.hasKeptListing(Self.inbox) == true)

        engine.fail("refreshMailbox", with: .Offline)
        if allAccounts { await app.clearKeptMail() }
        else { #expect(await app.clearAccountMail("g1")) }
        #expect(app.firstSyncStore.hasKeptListing(Self.inbox) == false)
        #expect(app.firstSyncStore.hasLoaded("g1"))
        #expect(app.isLoading(.inbox))
        #expect(app.firstSync(for: Self.inbox) == nil)

        let again = Fixture.app(engine)
        again.firstSyncStore = app.firstSyncStore
        engine.fail("refreshMailbox", with: .Offline)
        await again.start()
        #expect(again.isLoading(.inbox))
        await again.refreshInbox()
        #expect(again.isInboxZero(.inbox))
    }

    @Test(.timeLimit(.minutes(1)))
    func clearingWaitsForAnInFlightRefreshBeforeClearingTheCache() async {
        let engine = FakeEngine(accounts: [Fixture.gmail])
        let app = Fixture.app(engine)
        await app.start()
        engine.state.withLock { $0.fresh[Self.inbox] = ThreadPage(threads: [Fixture.row("old")], nextPage: nil) }
        let (gate, started) = held(engine)
        let refreshing = Task { await app.refreshInbox() }
        await firstStart(started)
        let clearGate = DispatchSemaphore(value: 0)
        let (clearingStarted, didStartClearing) = AsyncStream.makeStream(of: Void.self)
        engine.state.withLock {
            $0.refreshGate = nil
            $0.clearGate = clearGate
            $0.clearStarted = didStartClearing
        }
        let clearing = Task { await app.clearKeptMail() }
        while !app.isClearingKeptMail { await Task.yield() }
        try? await Task.sleep(for: .milliseconds(20))
        #expect(!engine.calls.contains("clearKeptMail"))
        gate.signal()
        await refreshing.value
        for await _ in clearingStarted { break }
        engine.fail("refreshMailbox", with: .Offline)
        clearGate.signal()
        await clearing.value
        #expect(app.firstSyncStore.hasKeptListing(Self.inbox) == false)
        #expect(app.isLoading(.inbox))

        engine.fail("refreshMailbox", with: .Offline)
        await app.refreshInbox()
        #expect(app.inboxThreads.isEmpty)
        #expect(app.firstSyncStore.hasKeptListing(Self.inbox) == false)
    }

    @Test func aSuccessfullyListedEmptyMergedInboxIsKnownOnTheNextOfflineLaunch() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.reloadAccounts()
        await app.refreshAllInboxes()

        let again = Fixture.app(engine)
        again.firstSyncStore = app.firstSyncStore
        await again.reloadAccounts()
        engine.fail("allInboxes", with: .Offline)
        await again.refreshAllInboxes()
        #expect(again.isInboxZero(.listing(.allInboxes)))

        // A newly populated account has no rows kept by the engine's merged query.
        var new = Fixture.row("new")
        new.accountId = "g1"
        engine.state.withLock {
            $0.allInboxesPage = AllInboxesPage(
                threads: [new], unread: [LabelCount(labelId: "g1", unread: 1, total: 0)], failedAccounts: 0
            )
        }
        await again.refreshAllInboxes()
        let later = Fixture.app(engine)
        later.firstSyncStore = app.firstSyncStore
        await later.reloadAccounts()
        engine.fail("allInboxes", with: .Offline)
        await later.refreshAllInboxes()
        #expect(later.isLoading(.listing(.allInboxes)))
    }

    @Test(.timeLimit(.minutes(1)))
    func clearingWaitsForAListingPageBeforeClearingTheCache() async {
        let engine = FakeEngine(accounts: [Fixture.gmail])
        engine.state.withLock {
            $0.fresh[Self.inbox] = ThreadPage(threads: [Fixture.row("one")], nextPage: "p2")
            $0.more[Self.inbox] = ThreadPage(threads: [Fixture.row("two")], nextPage: nil)
        }
        let app = Fixture.app(engine)
        await app.start()
        let gate = DispatchSemaphore(value: 0)
        let (started, starting) = AsyncStream.makeStream(of: Void.self)
        engine.state.withLock { $0.moreGate = gate; $0.moreStarted = starting }
        let paging = Task { await app.loadMoreInbox() }
        for await _ in started { break }
        engine.fail("refreshMailbox", with: .Offline)
        let clearing = Task { await app.clearKeptMail() }
        while !app.isClearingKeptMail { await Task.yield() }
        try? await Task.sleep(for: .milliseconds(20))
        #expect(!engine.calls.contains("clearKeptMail"))
        gate.signal()
        await paging.value
        await clearing.value
        #expect(app.inboxThreads.isEmpty)
        #expect(app.isLoading(.inbox))
    }

    @Test func reloadingTheSameAccountsKeepsTheKnownMergedInbox() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.reloadAccounts()
        await app.showAllInboxes()
        #expect(app.isInboxZero(.listing(.allInboxes)))

        await app.reloadAccounts()
        #expect(app.isInboxZero(.listing(.allInboxes)))
    }

    @Test func clearingOneAccountReloadsTheSelectedAllInboxesOnIPad() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.start()
        app.showsEveryAccount = true
        await app.showAllInboxes()
        #expect(app.isInboxZero(.listing(.allInboxes)))

        #expect(await app.clearAccountMail("g1"))
        #expect(app.isInboxZero(.listing(.allInboxes)))
    }

    @Test func theServiceWordFollowsTheAccountsKind() {
        #expect(FirstSyncService(.gmail) == .gmail)
        #expect(FirstSyncService(.microsoft) == .outlook)
        #expect(FirstSyncService(.imap) == .mail)
        #expect(FirstSyncService(.jmap) == .mail)
        #expect(FirstSyncService.outlook.line == "Loading Outlook for the first time…")
    }
}
