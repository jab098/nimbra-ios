import Foundation
import NimbraCore
import Testing
@testable import Nimbra

@MainActor
struct IMAPBackgroundRefreshTests {
    @Test func aSlowAccountDoesNotPreventAnotherAccountNotifyingWithinTheBudget() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        let notifier = app.notifier as! FakeNotifier
        notifier.status = .allowed
        await app.start()
        await app.loadNotificationSettings()
        await app.checkForNewMail(canAsk: false)
        let row = Fixture.row("new", unread: true)
        let slowRow = Fixture.row("slow", unread: true)
        engine.state.withLock { state in
            state.checkDelayByAccount["g1"] = 1.0
            state.changes["g1"] = SyncResult(cursor: "slow", changedThreads: [slowRow.id], newUnreadInbox: [slowRow.id], named: [slowRow], moreNew: 0, notify: true, expired: false)
            state.changes["i1"] = SyncResult(cursor: "new", changedThreads: [row.id], newUnreadInbox: [row.id], named: [row], moreNew: 0, notify: true, expired: false)
        }
        #expect(await app.runBackgroundRefresh(budget: .milliseconds(300)) == false)
        #expect(notifier.shown.map(\.id).contains("acct:i1:new"))
        #expect(app.notificationStore.cursor("i1") == "new")
        #expect(await eventually { !app.isCheckingMail })
        #expect(app.notificationStore.cursor("g1") == "slow")
        #expect(notifier.shown.map(\.id).contains("acct:g1:slow"))
        engine.state.withLock { $0.checkDelayByAccount = [:] }
        await app.checkForNewMail(canAsk: false)
        #expect(engine.calls.contains("check g1 slow"))
        #expect(engine.calls.contains("check i1 new"))
        #expect(notifier.shown.map(\.id).count == 2)
    }

    @Test func theCursorRemainsAtThePreviousCheckIfTheNotificationCannotBePosted() async {
        let engine = FakeEngine(accounts: [Fixture.imap])
        let app = Fixture.app(engine)
        let notifier = app.notifier as! FakeNotifier
        notifier.status = .allowed
        await app.start()
        await app.loadNotificationSettings()
        await app.checkForNewMail(canAsk: false)
        let row = Fixture.row("new", unread: true)
        let result = SyncResult(cursor: "next", changedThreads: [row.id], newUnreadInbox: [row.id], named: [row], moreNew: 0, notify: true, expired: false)
        engine.state.withLock { $0.changes["i1"] = result }
        notifier.onPost = { _ in #expect(app.notificationStore.cursor("i1") == "c-i1") }
        notifier.refusedPosts = 1
        await app.checkForNewMail(canAsk: false)
        #expect(app.notificationStore.cursor("i1") == "c-i1")
        #expect(notifier.shown.isEmpty)
        // The fake consumes the staged result; an actual change feed can return it again.
        engine.state.withLock { $0.changes["i1"] = result }
        await app.checkForNewMail(canAsk: false)
        #expect(app.notificationStore.cursor("i1") == "next")
        #expect(notifier.shown.map(\.id) == ["acct:i1:new"])
        notifier.onPost = nil
    }

    @Test(arguments: ["first", "second"])
    func aRefusedPostDoesNotStopOrRepeatTheOtherNotifications(refused: String) async {
        let engine = FakeEngine(accounts: [Fixture.imap])
        let app = Fixture.app(engine)
        let notifier = app.notifier as! FakeNotifier
        notifier.status = .allowed
        await app.start()
        await app.loadNotificationSettings()
        await app.checkForNewMail(canAsk: false)
        let rows = ["first", "second", "third"].map { Fixture.row($0, unread: true) }
        let ids = rows.map(\.id)
        let result = SyncResult(cursor: "next", changedThreads: ids, newUnreadInbox: ids, named: rows, moreNew: 0, notify: true, expired: false)
        engine.state.withLock { $0.changes["i1"] = result }
        let refusedID = "acct:i1:\(refused)"
        notifier.onPost = { note in
            if note.id == refusedID { notifier.refusedPosts = 1 }
        }
        await app.checkForNewMail(canAsk: false)
        let accepted = ids.filter { $0 != refused }.map { "acct:i1:\($0)" }
        #expect(notifier.shown.map(\.id) == accepted)
        #expect(app.notificationStore.cursor("i1") == "c-i1")
        // Dismissing the accepted alerts and reopening the store must not repeat them.
        notifier.delivered.removeAll()
        app.notificationStore = NotificationStore(defaults: app.deviceDefaults)
        notifier.onPost = nil
        engine.state.withLock { $0.changes["i1"] = result }
        await app.checkForNewMail(canAsk: false)
        #expect(notifier.shown.map(\.id) == accepted + [refusedID])
        #expect(app.notificationStore.cursor("i1") == "next")
        #expect(app.notificationStore.postedMail("i1", since: "c-i1").isEmpty)
    }

    @Test func newMailInAnAlreadyNotifiedThreadCanStillNotifyDuringARetry() async {
        let engine = FakeEngine(accounts: [Fixture.imap])
        let app = Fixture.app(engine)
        let notifier = app.notifier as! FakeNotifier
        notifier.status = .allowed
        await app.start()
        await app.loadNotificationSettings()
        await app.checkForNewMail(canAsk: false)
        let old = Fixture.row("a", unread: true, at: 1_800_000_000)
        let second = Fixture.row("b", unread: true)
        engine.state.withLock {
            $0.changes["i1"] = SyncResult(cursor: "next", changedThreads: ["a", "b"], newUnreadInbox: ["a", "b"], named: [old, second], moreNew: 0, notify: true, expired: false)
        }
        notifier.refusedPosts = 1
        // Refuse the first note, accepting the second.
        await app.checkForNewMail(canAsk: false)
        #expect(notifier.shown.map(\.id) == ["acct:i1:b"])
        // Another message reaches b while the cursor is still held back.
        let reply = Fixture.row("b", unread: true, at: 1_800_000_001)
        engine.state.withLock {
            $0.changes["i1"] = SyncResult(cursor: "later", changedThreads: ["a", "b"], newUnreadInbox: ["a", "b"], named: [old, reply], moreNew: 0, notify: true, expired: false)
        }
        await app.checkForNewMail(canAsk: false)
        #expect(notifier.shown.map(\.id) == ["acct:i1:b", "acct:i1:a", "acct:i1:b"])
        #expect(app.notificationStore.cursor("i1") == "later")
    }

    @Test(arguments: [false, true])
    func anAcceptedSummaryIsRetriedOnlyIfItsMailChanges(changed: Bool) async {
        let engine = FakeEngine(accounts: [Fixture.imap])
        let app = Fixture.app(engine)
        let notifier = app.notifier as! FakeNotifier
        notifier.status = .allowed
        await app.start()
        await app.loadNotificationSettings()
        await app.checkForNewMail(canAsk: false)
        let row = Fixture.row("named", unread: true)
        let result = SyncResult(cursor: "next", changedThreads: [row.id, "extra"], newUnreadInbox: [row.id, "extra"], named: [row], moreNew: 1, notify: true, expired: false)
        engine.state.withLock { $0.changes["i1"] = result }
        notifier.refusedPosts = 1
        await app.checkForNewMail(canAsk: false)
        #expect(notifier.shown.map(\.id) == ["acct:i1:more"])
        #expect(app.notificationStore.cursor("i1") == "c-i1")

        let retried = changed
            ? SyncResult(cursor: "later", changedThreads: [row.id, "other"], newUnreadInbox: [row.id, "other"], named: [row], moreNew: 1, notify: true, expired: false)
            : result
        engine.state.withLock { $0.changes["i1"] = retried }
        await app.checkForNewMail(canAsk: false)
        let expected = ["acct:i1:more", "acct:i1:named"] + (changed ? ["acct:i1:more"] : [])
        #expect(notifier.shown.map(\.id) == expected)
        #expect(app.notificationStore.cursor("i1") == retried.cursor)
    }

    @Test func aRefusedNotificationStillRefreshesTheAllFoldersBadge() async {
        let engine = FakeEngine(accounts: [Fixture.imap])
        let app = Fixture.app(engine)
        let notifier = app.notifier as! FakeNotifier
        notifier.status = .allowed
        await app.start()
        await app.loadNotificationSettings()
        await app.checkForNewMail(canAsk: false)
        let row = Fixture.row("new", unread: true)
        engine.state.withLock { state in
            state.preferences.badgeAllFolders = true
            state.badge = 2
            state.elsewhere["i1"] = 5
            state.changes["i1"] = SyncResult(cursor: "next", changedThreads: [row.id], newUnreadInbox: [row.id], named: [row], moreNew: 0, notify: true, expired: false)
        }
        notifier.refusedPosts = 1
        await app.checkForNewMail(canAsk: false)
        await app.updateBadge()
        #expect(app.notificationStore.cursor("i1") == "c-i1")
        #expect(notifier.shown.isEmpty)
        #expect(notifier.badge == 7)
    }

    @Test(.timeLimit(.minutes(1)))
    func anExpiredFeedCommitsItsCursorBeforeRefreshingTheInbox() async {
        let engine = FakeEngine(accounts: [Fixture.imap])
        let app = Fixture.app(engine)
        await app.start()
        await app.checkForNewMail(canAsk: false)
        let gate = DispatchSemaphore(value: 0)
        let (started, starting) = AsyncStream.makeStream(of: String.self)
        engine.state.withLock { state in
            state.changes["i1"] = SyncResult(cursor: "next", changedThreads: [], newUnreadInbox: [], named: [], moreNew: 0, notify: true, expired: true)
            state.refreshGate = gate
            state.refreshStarted = starting
        }
        let checking = Task { await app.checkForNewMail(canAsk: false) }
        for await _ in started { break }
        #expect(app.notificationStore.cursor("i1") == "next")
        gate.signal()
        await checking.value
    }
}
