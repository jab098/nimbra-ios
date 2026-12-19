import SwiftUI

/// Reading actions in one Liquid Glass capsule, at the tab bar's place or at the bottom
/// of the Duo's landscape reader. Delete says what it does for the selected mailbox.
struct ThreadActionBar: View {
    let done: () -> Void
    let snooze: () -> Void
    /// What Delete is called: Move to trash, or Delete forever.
    var trashTitle: LocalizedStringKey = "Move to trash"
    var trash: (() -> Void)? = nil
    let reply: () -> Void
    var replyAll: (() -> Void)? = nil
    let forward: () -> Void
    var sitsOnTabBar = true
    /// Beside a narrow list (an iPhone Duo's open portrait): 46 pt actions.
    @Environment(\.threadActionsAreCompact) private var isCompact
    @Environment(\.threadActionsMatchTabBarHeight) private var matchesTabBarHeight
    /// Kept clear of the screen's leading part (an iPhone Duo's thread alone in landscape).
    @Environment(\.threadActionsLeading) private var leading

    var body: some View {
        HStack(spacing: 0) {
            action("Done", .done, done)
            action("Snooze", .clock, snooze)
            if let trash { action(trashTitle, .trash, trash) }
            action("Reply", .reply, reply)
            if let replyAll { action("Reply all", .replyAll, replyAll) }
            action("Forward", .forward, forward)
        }
        .padding(.horizontal, Self.horizontalInset)
        .padding(.vertical, Self.verticalInset)
        .glassEffect(.regular.interactive(), in: .capsule)
        // Centred on the tab bar's pill, which sits lower than the safe area's edge; moved,
        // not padded, so the page's inset keeps the capsule's height and its last lines
        // clear it.
        .offset(y: sitsOnTabBar ? height / 2 - Self.pillCenterOverSafeArea : 0)
        .frame(maxWidth: .infinity)
        .padding(.leading, leading)
    }

    /// Each action's width.
    private static let actionWidth: CGFloat = 64
    /// Beside a narrow list (Figma: Actions · Compact).
    private static let compactWidth: CGFloat = 46
    private static let standardActionHeight: CGFloat = 48
    /// Around the actions, as the system's bottom bar had them: 330 by 56.
    private static let horizontalInset: CGFloat = 5
    private static let verticalInset: CGFloat = 4
    /// The native tab bar's 62 pt capsule, including its 4 pt vertical inset.
    private static let tabBarHeight: CGFloat = 62
    private var actionHeight: CGFloat {
        matchesTabBarHeight ? Self.tabBarHeight - 2 * Self.verticalInset : Self.standardActionHeight
    }
    private var height: CGFloat { actionHeight + 2 * Self.verticalInset }
    static var standardHeight: CGFloat { standardActionHeight + 2 * verticalInset }
    /// The tab bar pill's centre over the bottom safe area's edge (iOS 26: the 62 pt pill
    /// ends 13 pt into the home indicator's band).
    private static let pillCenterOverSafeArea: CGFloat = 18

    /// An icon only; its name is what VoiceOver says.
    private func action(_ title: LocalizedStringKey, _ icon: NimbraIcon, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            Icon(icon, size: 22)
                .foregroundStyle(Color.textPrimary)
                .frame(width: isCompact ? Self.compactWidth : Self.actionWidth, height: actionHeight)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title))
    }
}

extension EnvironmentValues {
    /// The thread is beside a narrow list (an iPhone Duo's open portrait): its actions
    /// take less room.
    @Entry var threadActionsAreCompact = false
    /// The full-width portrait reader replaces the native tab capsule at the same size.
    @Entry var threadActionsMatchTabBarHeight = false
    /// How much of the screen's leading side the actions stay clear of: they centre in
    /// what is left.
    @Entry var threadActionsLeading: CGFloat = 0
}
