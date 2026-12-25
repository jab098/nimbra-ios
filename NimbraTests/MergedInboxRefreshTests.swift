import Foundation
import NimbraCore
import Testing
@testable import Nimbra

@MainActor
struct MergedInboxRefreshTests {
    @Test func anIMAPBackgroundCheckUpdatesTheMergedInbox() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        let notifier = app.notifier as! FakeNotifier
        notifier.status = .allowed
        await app.start()
        await app.showAllInboxes()
        await app.checkForNewMail(canAsk: false)
        let choice = ListChoice.listing(.allInboxes)
        #expect(app.isInboxZero(choice))
        var row = Fixture.row("arrival", unread: true)
        row.accountId = "i1"
        engine.state.withLock { state in
            state.allInboxes = [row]
            state.fresh[ListingKey(account: "i1", mailbox: .inbox)] = ThreadPage(threads: [row], nextPage: nil)
            state.remote["i1"] = [row.id: row]
            state.counts["i1"] = [LabelCount(labelId: "INBOX", unread: 1, total: 1)]
            state.changes["i1"] = SyncResult(cursor: "next", changedThreads: [row.id], newUnreadInbox: [row.id], named: [row], moreNew: 0, notify: true, expired: false)
        }
        #expect(await app.runBackgroundRefresh(budget: .seconds(5)))
        #expect(notifier.shown.map(\.id).contains("acct:i1:arrival"))
        #expect(!app.isInboxZero(choice))
        #expect(app.inboxUnread("i1") == 1)
        await app.selectAccount("i1")
        #expect(app.inboxThreads.map(\.id.thread) == ["arrival"])
        await app.refreshAll()
        #expect(!app.isInboxZero(choice))
    }

    @Test func aSlowMergedRefreshShowsFreshIndividualMailImmediately() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.start()
        await app.showAllInboxes()
        let choice = ListChoice.listing(.allInboxes)
        #expect(app.isInboxZero(choice))
        let gate = DispatchSemaphore(value: 0)
        var row = Fixture.row("arrival", unread: true)
        row.accountId = "i1"
        engine.state.withLock { state in
            state.allInboxes = [row]
            state.fresh[ListingKey(account: "i1", mailbox: .inbox)] = ThreadPage(threads: [row], nextPage: nil)
            state.counts["i1"] = [LabelCount(labelId: "INBOX", unread: 1, total: 1)]
            state.everyGate = gate
        }
        let refreshing = Task { await app.refreshAll() }
        #expect(await eventually { app.allInboxesListing?.isRefreshing == true })
        #expect(app.inboxUnread("i1") == 1)
        #expect(!app.isInboxZero(choice))
        await app.selectAccount("i1")
        #expect(app.inboxThreads.map(\.id.thread) == ["arrival"])
        // The refresh already underway is allowed to finish.
        engine.state.withLock { $0.everyGate = nil }
        gate.signal()
        await refreshing.value
        #expect(!app.isInboxZero(choice))
    }

    @Test func anOlderMergedResponseCannotOverwriteANewerIndividualInbox() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.start()
        await app.showAllInboxes()
        let key = ListingKey(account: "i1", mailbox: .inbox)
        let gate = DispatchSemaphore(value: 0)
        var stale = Fixture.row("stale", unread: true)
        stale.accountId = "i1"
        var another = Fixture.row("another", unread: true)
        another.accountId = "i1"
        engine.state.withLock { state in
            state.everyGate = gate
            state.allInboxes = [stale, another]
        }
        let merging = Task { await app.refreshAllInboxes() }
        #expect(await eventually { app.allInboxesListing?.isRefreshing == true })
        var row = Fixture.row("new", unread: true)
        row.accountId = "i1"
        engine.state.withLock { state in
            state.fresh[key] = ThreadPage(threads: [row], nextPage: nil)
            state.counts["i1"] = [LabelCount(labelId: "INBOX", unread: 1, total: 1)]
        }
        await app.refresh(key)
        #expect(app.allInboxesListing?.threads.map(\.id.thread) == ["new"])
        engine.state.withLock { $0.everyGate = nil }
        gate.signal()
        await merging.value
        #expect(app.allInboxesListing?.threads.map(\.id.thread) == ["new"])
        #expect(app.inboxUnread("i1") == 1)
    }

    @Test func individualRefreshUpdatesOnlyItsAccountAndKeepsAlreadyListedOlderRows() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.start()
        func row(_ id: String, account: String, at: Int64) -> NimbraCore.ThreadRow {
            var row = Fixture.row(id, at: at)
            row.accountId = account
            return row
        }
        let old = row("old", account: "i1", at: 1_800_000_001)
        let gone = row("gone", account: "i1", at: 1_800_000_005)
        let other = row("other", account: "g1", at: 1_800_000_002)
        let newest = row("new", account: "i1", at: 1_800_000_004)
        let key = ListingKey(account: "i1", mailbox: .inbox)
        engine.state.withLock { $0.allInboxes = [gone, other, old] }
        await app.showAllInboxes()
        engine.state.withLock { $0.fresh[key] = ThreadPage(threads: [newest], nextPage: "more") }
        await app.refresh(key)
        #expect(app.allInboxesListing?.threads.map(\.id.thread) == ["new", "other", "old"])
        engine.state.withLock { $0.fresh[key] = ThreadPage(threads: [], nextPage: nil) }
        await app.refresh(key)
        #expect(app.allInboxesListing?.threads.map(\.id.thread) == ["other"])
    }
    @Test func anOlderIndividualResponseCannotOverwriteAFresherMergedResponse() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.start()
        await app.showAllInboxes()
        let key = ListingKey(account: "i1", mailbox: .inbox)
        let gate = DispatchSemaphore(value: 0)
        var stale = Fixture.row("stale", unread: true)
        stale.accountId = "i1"
        var newer = Fixture.row("newer", unread: true)
        newer.accountId = "i1"
        engine.state.withLock { state in
            state.fresh[key] = ThreadPage(threads: [stale], nextPage: nil)
            state.counts["i1"] = [LabelCount(labelId: "INBOX", unread: 3, total: 3)]
            state.countsGate = gate
        }
        let before = engine.calls.count
        let refreshing = Task { await app.refresh(key) }
        #expect(await eventually { engine.calls.dropFirst(before).contains("counts i1") })
        engine.state.withLock { $0.allInboxes = [newer] }
        await app.refreshAllInboxes()
        #expect(app.allInboxesListing?.threads.map(\.id.thread) == ["newer"])
        engine.state.withLock { $0.countsGate = nil }
        gate.signal()
        await refreshing.value
        #expect(app.allInboxesListing?.threads.map(\.id.thread) == ["newer"])
        #expect(app.inboxUnread("i1") == 1)
    }

    @Test func anOlderExpandedPageStillAddsRowsBeyondTheNewerIndividualPage() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.start()
        let oldRows = (1...45).map { index in
            var row = Fixture.row("old-\(index)", at: 1_800_000_000 - Int64(index))
            row.accountId = "i1"
            return row
        }
        engine.state.withLock { $0.allInboxes = Array(oldRows.prefix(30)) }
        await app.showAllInboxes()
        let gate = DispatchSemaphore(value: 0)
        engine.state.withLock { state in
            state.allInboxes = oldRows
            state.everyGate = gate
        }
        let paging = Task { await app.loadMoreAllInboxes() }
        #expect(await eventually { app.allInboxesListing?.isRefreshing == true })
        let key = ListingKey(account: "i1", mailbox: .inbox)
        var new = Fixture.row("new", at: 1_800_000_001)
        new.accountId = "i1"
        engine.state.withLock { $0.fresh[key] = ThreadPage(threads: [new] + oldRows.prefix(29), nextPage: "more") }
        await app.refresh(key)
        engine.state.withLock { $0.everyGate = nil }
        gate.signal()
        await paging.value
        #expect(app.allInboxesListing?.threads.map(\.id.thread) == ["new"] + oldRows.map(\.id))
    }

    @Test func aMergedRefreshKeepsCachedRowsBeyondTheFirstPage() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.start()
        let rows = (1...45).map { index in
            var row = Fixture.row("kept-\(index)", at: 1_800_000_000 - Int64(index))
            row.accountId = "i1"
            return row
        }
        engine.state.withLock {
            $0.allInboxes = rows
            $0.allInboxesPageRows = Array(rows.prefix(30))
        }
        await app.showAllInboxes()
        #expect(app.allInboxesListing?.threads.map(\.id.thread) == rows.map(\.id))
        #expect(app.allInboxesListing?.nextPage != nil)
    }

    @Test func aMergedRefreshDoesNotKeepCachedRowsThatDoNotMeetTheFreshPage() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.start()
        var older = Fixture.row("older", at: 1_700_000_000)
        older.accountId = "i1"
        engine.state.withLock { $0.allInboxes = [older] }
        await app.showAllInboxes()
        let fresh = (1...30).map { index in
            var row = Fixture.row("fresh-\(index)", at: 1_800_000_000 - Int64(index))
            row.accountId = "i1"
            return row
        }
        engine.state.withLock { $0.allInboxesPageRows = fresh }
        await app.refreshAllInboxes()
        #expect(app.allInboxesListing?.threads.map(\.id.thread) == fresh.map(\.id))
    }

    @Test func cachedRowsBeyondTheFirstPageFollowTheDevicesCopy() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.start()
        var rows = (1...45).map { index in
            var row = Fixture.row("kept-\(index)", unread: true, at: 1_800_000_000 - Int64(index))
            row.accountId = "i1"
            return row
        }
        engine.state.withLock {
            $0.allInboxes = rows
            $0.allInboxesPageRows = Array(rows.prefix(30))
        }
        await app.showAllInboxes()
        // On another device, one is read and one is archived, both past the first page.
        rows[39].unread = false
        rows.remove(at: 34)
        engine.state.withLock { [rows] in $0.allInboxes = rows }
        await app.refreshAllInboxes()
        let listed = app.allInboxesListing?.threads ?? []
        #expect(listed.map(\.id.thread) == rows.map(\.id))
        #expect(listed.first { $0.id.thread == "kept-40" }?.isUnread == false)
    }

    @Test func aThreadThatLeftComesBackWithAReplyWhenItsAccountHasMorePages() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.start()
        let rows = (1...45).map { index in
            var row = Fixture.row("kept-\(index)", at: 1_800_000_000 - Int64(index))
            row.accountId = "i1"
            return row
        }
        engine.state.withLock {
            $0.allInboxes = rows
            $0.allInboxesPageRows = Array(rows.prefix(30))
        }
        await app.showAllInboxes()
        app.noteLeft(MailThread.ID(account: "i1", thread: "kept-1"), from: [.allInboxes])
        // The server's list agrees that it left.
        let left = Array(rows.dropFirst())
        engine.state.withLock {
            $0.allInboxes = left
            $0.allInboxesPageRows = Array(left.prefix(30))
        }
        await app.refreshAllInboxes()
        #expect(app.allInboxesListing?.threads.map(\.id.thread) == left.map(\.id))
        // A reply brings it back.
        var reply = Fixture.row("kept-1", unread: true, at: 1_800_000_001)
        reply.accountId = "i1"
        engine.state.withLock { [reply] in
            $0.allInboxes = [reply] + left
            $0.allInboxesPageRows = [reply] + left.prefix(29)
        }
        await app.refreshAllInboxes()
        #expect(app.allInboxesListing?.threads.first?.id.thread == "kept-1")
    }

    @Test func anAccountRemovedDuringAMergedRequestDoesNotReappear() async {
        let engine = FakeEngine(accounts: [Fixture.gmail, Fixture.imap])
        let app = Fixture.app(engine)
        await app.start()
        var row = Fixture.row("removed", unread: true)
        row.accountId = "i1"
        engine.state.withLock { $0.allInboxes = [row] }
        await app.showAllInboxes()
        let gate = DispatchSemaphore(value: 0)
        engine.state.withLock { $0.everyGate = gate }
        let merging = Task { await app.refreshAllInboxes() }
        #expect(await eventually { app.allInboxesListing?.isRefreshing == true })
        engine.state.withLock { $0.accounts = [Fixture.gmail] }
        await app.reloadAccounts()
        engine.state.withLock { $0.everyGate = nil }
        gate.signal()
        await merging.value
        #expect(app.allInboxesListing?.threads.isEmpty == true)
        #expect(app.accounts.map(\.id) == ["g1"])
    }
}
