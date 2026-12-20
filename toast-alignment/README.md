# Marked done toast alignment investigation

Baseline: upstream `b143397672909dc2823306ec4357edef39fc4a13`, iOS/iPadOS 27.3 (24C64). Reproduced in Debug with the upstream production views, models and SampleEngine. The isolated test app used the two existing bundled conversations "November payout" and "Component audit" as its entire sample inbox, with the same real Done/Undo action paths. The only app source adaptation in the temporary harness was selecting these sample threads at launch. No production source fix or real mail was used.

## Reproduction

1. Open the sample inbox with two conversations and select November payout.
2. Mark it Done; capture the toast while Component audit remains.
3. Select Component audit (if needed) and mark it Done; capture the toast after Inbox Zero appears.
4. Tap Undo and confirm the conversation returns.

On iPad landscape with the sidebar docked, the toolbar's actions collapse into More; the equivalent keyboard shortcut E was used. On other configurations the reader's Done button was tapped.

## Results

All 11 targeted scenarios completed the two Done actions and Undo. The screenshots establish view orientation and screen-relative alignment. At default text size, centers were derived from the toast label and Undo frames and confirmed visually. The numbers are approximate screen points.

| Device and orientation | Size (pt) | With remaining mail | At Inbox Zero |
| --- | --- | --- | --- |
| Duo unfolded landscape | 951 × 669 | Toast center x≈433.5, spanning the list/reader divider (x≈364). The reader's midpoint is x≈616. | Same x≈433.5; screen/artwork center x≈475.5. 42 pt left, reproducing the supplied screenshot. |
| Duo unfolded portrait | 669 × 951 | Center x≈334.5 above the tab bar. | Center x≈334.5. |
| Duo cover portrait | 466 × 678 | Center x≈191, 42 pt left of screen center x233. | Same offset, visibly left of the centered artwork. |
| iPad Pro 11-inch landscape, sidebar hidden | 1210 × 834 | Center x605 across the screen, toward leading side of the reader (reader midpoint x≈797.5). | Horizontally centered; toast covers part of the quote. |
| iPad Pro 11-inch landscape, sidebar docked | 1210 × 834 | Center x605, straddling the list/reader divider x713. | Center x605; visible artwork center x≈773. Quote partially covered. |
| iPad Pro 11-inch portrait | 834 × 1210 | Center x417. | Center x417. |
| iPhone 17e portrait | 390 × 844 | Center x195. | Center x195. |
| iPhone 18 Pro Max portrait | 440 × 956 | Center x220. | Center x220. |

Largest Dynamic Type (accessibility-extra-extra-extra-large), light appearance on Duo: unfolded landscape still has the same safe-area-centered offset and crosses the split divider. Unfolded portrait remains centered. Cover is still left-aligned with the usable content area and the label breaks in the middle of "Marked"; the expanded toast can obscure the daily line. Undo worked in all three cases. Ordinary iPhone and closed Duo rotation are constrained by the current portrait-only app configuration.

One initial iPad landscape UI test accidentally selected the sidebar's Done mailbox because the reader action was collapsed. The retry used the hidden sidebar; the docked test used the reader keyboard action and both passed. The failed setup remains in the local logs.

## Source observations

- `RegularSplitView.swift` attaches a shared bottom overlay to the full safe-area-constrained layout, with no alignment change when the reader disappears or a docked sidebar is visible. Duo landscape uses this layout because the window's width is 951 pt (regular starts at 900).
- `MainTabView.swift` puts the compact toast inside the tab content's bottom safe-area inset. On Duo cover, the right side system area shifts the safe-area midpoint by 42 pt. Standard iPhone safe-area widths are symmetric in portrait.
- `DuoSplitView.swift` puts the portrait toast above the tab bar spanning both columns, so the current portrait placement is centered in the tested normal navigation flow.
- `InboxZeroView.swift` ignores safe areas for artwork; on regular iPad with a docked sidebar, it centers the artwork and daily text in the remaining area. This differs from the regular toast overlay's alignment.
- The fullscreen removal/navigation issue #176 and PR #178 are adjacent, with separate reproduction and review. Open portrait navigation proposal #165 can also affect the toast host.

Proposed expected behavior: center within the reader column in landscape while the split mailbox/reader remains visible; on Inbox Zero match its visible artwork center (the whole Duo landscape display, or the iPad's area excluding a docked sidebar). Portrait uses the full screen's horizontal center in both states, including the Duo cover. Keep the toast comfortably clear of the daily quote and controls, with a legible label and accessible Undo at larger text sizes. The other removal toasts share the same hosts and should be checked during implementation.

Screenshots and recordings under this directory are captured from simulators with upstream bundled sample mail only. No physical device was driven and no TestFlight app was modified. This investigation reports existing behavior; it does not introduce or test a fix.
