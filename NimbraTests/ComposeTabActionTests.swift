import Testing
import UIKit
@testable import Nimbra

@MainActor
struct ComposeTabActionTests {
    @Test func composeKeepsTheSelectedMailboxAndForwardsRealTabSelections() {
        let inbox = UITab(title: "Inbox", image: nil, identifier: "inbox") { _ in UIViewController() }
        let mailbox = UITab(title: "Mailbox", image: nil, identifier: "mailbox") { _ in UIViewController() }
        let compose = UISearchTab { _ in UIViewController() }
        let tabs = UITabBarController(tabs: [inbox, mailbox, compose])
        tabs.selectedTab = inbox

        let original = SelectionDelegate()
        tabs.delegate = original
        let action = ComposeTabAction.Delegate()
        var composeCount = 0
        action.compose = { composeCount += 1 }
        action.attach(to: tabs)
        action.attach(to: tabs)

        #expect(tabs.delegate?.tabBarController?(tabs, shouldSelectTab: compose) == false)
        #expect(composeCount == 1)
        #expect(tabs.selectedTab === inbox)
        #expect(original.selected.isEmpty)

        #expect(tabs.delegate?.tabBarController?(tabs, shouldSelectTab: mailbox) == true)
        #expect(original.selected == [mailbox])
        #expect(composeCount == 1)

        action.detach()
        #expect(tabs.delegate === original)
    }

    private final class SelectionDelegate: NSObject, UITabBarControllerDelegate {
        var selected: [UITab] = []

        func tabBarController(_ tabBarController: UITabBarController, shouldSelectTab tab: UITab) -> Bool {
            selected.append(tab)
            return true
        }
    }
}
