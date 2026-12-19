import Testing
@testable import Nimbra

struct MailboxNavigationTests {
    @Test func sidebarSelectionOpensTheSameMailboxInTheTabs() {
        let keys: [ListingKey] = [
            ListingKey(account: "g1", mailbox: .starred),
            ListingKey(account: "i1", mailbox: .done),
            ListingKey(account: "g1", mailbox: .label(id: "project")),
            .every(.starred), .allInboxes
        ]
        var navigation = MailboxNavigation()
        for key in keys {
            navigation.list = .listing(key)
            #expect(navigation.tab == .mailboxes)
            #expect(navigation.mailbox == key)
            #expect(navigation.list == .listing(key))
        }
    }

    @Test func theMailboxTabOpensTheSameListInTheSidebar() {
        var navigation = MailboxNavigation(tab: .mailboxes)
        let key = ListingKey(account: "g1", mailbox: .done)
        navigation.mailbox = key
        #expect(navigation.list == .listing(key))
        navigation.tab = .inbox
        #expect(navigation.list == .inbox)
        navigation.tab = .mailboxes
        #expect(navigation.list == .listing(key))
    }

    @Test func returningToInboxOrClosingAMailboxClearsTheSelection() {
        let key = ListingKey(account: "i1", mailbox: .sent)
        var navigation = MailboxNavigation(tab: .mailboxes, mailbox: key)
        navigation.list = .inbox
        #expect(navigation.tab == .inbox)
        #expect(navigation.mailbox == nil)
        navigation.list = .listing(key)
        navigation.mailbox = nil
        #expect(navigation.list == .inbox)
    }
}
