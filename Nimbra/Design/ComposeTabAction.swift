import SwiftUI
import UIKit

/// A Compose tab opens a sheet over the selected mailbox. Veto UIKit's selection
/// before it can replace that mailbox with the tab's empty page.
struct ComposeTabAction: UIViewControllerRepresentable {
    let compose: () -> Void

    func makeUIViewController(context: Context) -> Controller { Controller() }

    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.proxy.compose = compose
        controller.install()
    }

    static func dismantleUIViewController(_ controller: Controller, coordinator: ()) {
        controller.proxy.detach()
    }

    final class Controller: UIViewController {
        let proxy = Delegate()

        override func loadView() {
            view = UIView()
            view.isUserInteractionEnabled = false
        }

        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            install()
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            install()
        }

        func install() {
            guard let window = viewIfLoaded?.window, let tabs = TabBarSlide.tabBarController(in: window) else { return }
            proxy.attach(to: tabs)
        }
    }

    /// SwiftUI still handles the real tabs and their delegate callbacks.
    final class Delegate: NSObject, UITabBarControllerDelegate {
        var compose: () -> Void = {}
        private weak var tabs: UITabBarController?
        // Objective-C delegate forwarding is queried through NSObject's nonisolated hooks.
        nonisolated(unsafe) private weak var forwarded: (any UITabBarControllerDelegate)?

        func attach(to tabs: UITabBarController) {
            guard tabs.delegate !== self else { return }
            if self.tabs !== tabs { detach() }
            self.tabs = tabs
            forwarded = tabs.delegate
            tabs.delegate = self
        }

        func detach() {
            if tabs?.delegate === self { tabs?.delegate = forwarded }
            tabs = nil
            forwarded = nil
        }

        func tabBarController(_ tabBarController: UITabBarController, shouldSelectTab tab: UITab) -> Bool {
            if tab is UISearchTab {
                compose()
                return false
            }
            return forwarded?.tabBarController?(tabBarController, shouldSelectTab: tab) ?? true
        }

        nonisolated override func responds(to selector: Selector!) -> Bool {
            super.responds(to: selector) || forwarded?.responds(to: selector) == true
        }

        nonisolated override func forwardingTarget(for selector: Selector!) -> Any? {
            forwarded?.responds(to: selector) == true ? forwarded : super.forwardingTarget(for: selector)
        }
    }
}
