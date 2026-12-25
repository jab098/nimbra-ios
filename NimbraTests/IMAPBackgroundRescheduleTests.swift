import Foundation
import NimbraCore
import Testing
@testable import Nimbra

@MainActor
struct IMAPBackgroundRescheduleTests {
    @Test func theNextRefreshIsScheduledBeforeNetworkWorkCanBeInterrupted() async {
        let engine = FakeEngine(accounts: [Fixture.imap])
        let app = Fixture.app(engine)
        let scheduler = app.refreshScheduler as! FakeRefreshScheduler
        engine.state.withLock { $0.checkDelay = 0.5 }
        let background = Task { await app.runBackgroundRefresh(budget: .seconds(2)) }
        #expect(await eventually { engine.calls.contains("check i1 -") })
        #expect(!scheduler.asked.isEmpty)
        #expect(await background.value)
    }
    @Test func aRefusedEarlyRefreshIsRequestedAgainBeforeNetworkWork() async {
        let engine = FakeEngine(accounts: [Fixture.imap])
        let app = Fixture.app(engine)
        let scheduler = app.refreshScheduler as! FakeRefreshScheduler
        scheduler.failuresRemaining = 1
        engine.state.withLock { $0.checkDelay = 0.5 }
        let running = Task { await app.runBackgroundRefresh(budget: .seconds(2)) }
        #expect(await eventually { engine.calls.contains("check i1 -") })
        #expect(scheduler.asked.count == 2)
        #expect(await running.value)
        #expect(scheduler.failuresRemaining == 0)
    }
}
