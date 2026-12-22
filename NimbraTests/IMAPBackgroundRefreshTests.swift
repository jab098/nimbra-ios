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
}
