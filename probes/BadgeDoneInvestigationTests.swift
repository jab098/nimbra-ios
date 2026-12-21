import Foundation
import NimbraCore
import Testing
@testable import Nimbra

@MainActor
struct BadgeDoneInvestigationTests {
    private let key = ListingKey(account: "i1", mailbox: .inbox)

    private func setup() async -> (AppModel, FakeEngine, FakeNotifier, TestClock) {
        let engine = FakeEngine(accounts: [Fixture.imap])
        let rows = (1...6).map { Fixture.row("\($0)", unread: true) }
        engine.state.withLock {
            $0.cached[key] = rows
            $0.badge = 6
            $0.markReadAfterMs = 0
        }
        let clock = TestClock()
        let app = Fixture.app(engine)
        app.clock = clock.clock
        let notifier = app.notifier as! FakeNotifier
        notifier.status = .allowed
        await app.start()
        await app.loadNotificationSettings()
        await app.updateBadge()
        return (app, engine, notifier, clock)
    }

    @Test func acknowledgedDoneLeavesBadgeUntilRefresh() async {
        let (app, engine, notifier, _) = await setup()
        #expect(app.inboxThreads.count == 6)
        #expect(notifier.badge == 6)
        for thread in app.inboxThreads {
            await app.open(thread.id)
            #expect(app.thread(thread.id)?.isUnread == false)
            #expect(await app.markDoneFromThread(thread.id) != nil)
        }
        #expect(app.inboxThreads.isEmpty)
        await app.enteredBackground()
        #expect(notifier.badge == 6)
        print("TRACE badge: 6 visible -> 0 visible; background badge = \(notifier.badge ?? -1)")
        engine.state.withLock { $0.cached[key] = []; $0.badge = 0 }
        await app.refreshAll()
        #expect(notifier.badge == 0)
        print("TRACE badge: after refresh = \(notifier.badge ?? -1)")
    }

    @Test func acknowledgedReaderDoneCanReappearWhenProviderStillListsTwo() async {
        let (app, engine, notifier, clock) = await setup()
        let rows = Array(app.inboxThreads)
        for thread in rows {
            await app.open(thread.id)
            #expect(app.thread(thread.id)?.isUnread == false)
            #expect(await app.markDoneFromThread(thread.id) != nil)
            #expect(app.toast?.text == "Marked done")
        }
        #expect(app.inboxThreads.isEmpty)
        await app.enteredBackground()
        #expect(notifier.badge == 6)
        let remaining = rows.suffix(2).map { Fixture.row($0.id.thread, unread: true) }
        engine.state.withLock { $0.cached[key] = remaining; $0.badge = 2 }
        await app.refreshAll()
        #expect(app.inboxThreads.isEmpty)
        #expect(notifier.badge == 2)
        clock.advance(by: .seconds(119))
        await app.refreshAll()
        #expect(app.inboxThreads.isEmpty)
        clock.advance(by: .seconds(2))
        await app.refreshAll()
        #expect(Set(app.inboxThreads.map(\.id.thread)) == Set(remaining.map(\.id)))
        let allUnread = app.inboxThreads.allSatisfy { $0.isUnread }
        #expect(allUnread)
        print("TRACE reader Done accepted six times, badge 6 -> 2, visible 0 -> \(app.inboxThreads.count) after 121s")
        for thread in app.inboxThreads { #expect(await app.markDoneFromThread(thread.id) != nil) }
        #expect(app.inboxThreads.isEmpty)
        #expect(notifier.badge == 2)
        engine.state.withLock { $0.cached[key] = []; $0.badge = 0 }
        await app.refreshAll()
        #expect(notifier.badge == 0)
        print("TRACE repeat Done, badge 2 -> 0 after refresh")
    }

    @Test func aLateOriginalDoneCanCompleteWhileTheReturnedRowIsOpen() async throws {
        let (app, engine, _, clock) = await setup()
        let rows = Array(app.inboxThreads)
        for thread in rows.dropLast() {
            await app.open(thread.id)
            #expect(await app.markDoneFromThread(thread.id) != nil)
        }
        app.dismissToast()
        let id = try #require(rows.last?.id)
        await app.open(id)
        let gate = DispatchSemaphore(value: 0)
        defer { gate.signal() }
        engine.state.withLock {
            $0.doneGate = gate
            $0.cached[key] = [Fixture.row(id.thread, unread: true)]
            $0.badge = 1
        }
        let originalDone = Task { await app.markDoneFromThread(id) }
        try #require(await eventually { engine.calls.contains("apply \(id.thread) done") })
        #expect(app.inboxThreads.isEmpty)
        await app.enteredBackground()
        clock.advance(by: .seconds(121))
        await app.refreshAll()
        #expect(app.inboxThreads.map(\.id) == [id])
        // Reopen the returned conversation only; issue no new Done action.
        await app.open(id)
        #expect(app.thread(id) != nil)
        #expect(app.toast == nil)
        let doneCalls = engine.calls.filter { $0 == "apply \(id.thread) done" }.count
        #expect(doneCalls == 1)
        engine.state.withLock { $0.cached[key] = []; $0.badge = 0; $0.doneGate = nil }
        gate.signal()
        #expect(await originalDone.value != nil)
        #expect(app.toast?.text == "Marked done")
        await app.refreshAll()
        #expect(app.inboxThreads.isEmpty)
        #expect(app.thread(id) != nil)
        #expect(engine.calls.filter { $0 == "apply \(id.thread) done" }.count == 1)
        print("TRACE late original Done: reopened stale row, no new Done call, original completion published toast, refreshed inbox empty while reader remains open")
    }

    @Test func queuedOrStaleDoneThreadsReappearAfterSuppressionExpires() async {
        let (app, engine, notifier, clock) = await setup()
        let rows = Array(app.inboxThreads)
        #expect(rows.count == 6)
        for thread in rows.prefix(4) {
            await app.open(thread.id)
            #expect(app.thread(thread.id)?.isUnread == false)
            #expect(await app.markDoneFromThread(thread.id) != nil)
        }
        engine.state.withLock { $0.outcome = .queued }
        for thread in rows.suffix(2) {
            await app.open(thread.id)
            #expect(app.thread(thread.id)?.isUnread == false)
            #expect(await app.markDoneFromThread(thread.id) != nil)
        }
        #expect(app.inboxThreads.isEmpty)
        await app.enteredBackground()
        #expect(notifier.badge == 6)
        let remaining = rows.suffix(2).map { Fixture.row($0.id.thread, unread: true) }
        engine.state.withLock { $0.cached[key] = remaining; $0.badge = 2 }
        await app.refreshAll()
        #expect(app.inboxThreads.isEmpty)
        #expect(notifier.badge == 2)
        print("TRACE two pending: visible = \(app.inboxThreads.count), badge = \(notifier.badge ?? -1)")
        clock.advance(by: .seconds(121))
        await app.refreshAll()
        #expect(Set(app.inboxThreads.map(\.id.thread)) == Set(remaining.map(\.id)))
        let allUnread = app.inboxThreads.allSatisfy { $0.isUnread }
        #expect(allUnread)
        #expect(notifier.badge == 2)
        print("TRACE after 121 seconds: visible = \(app.inboxThreads.count), badge = \(notifier.badge ?? -1)")
    }
}
