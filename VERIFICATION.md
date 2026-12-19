# Issue #147 — selected mailbox survives rotation

[Upstream issue](https://github.com/nimbra-mail/ios/issues/147)

Upstream reproduction: `08b6b16` (1.0 development build). Fix under review: `fbdf53c` on `fix/sidebar-selection-rotation`. All simulator runs used iOS/iPadOS 27.3 and the bundled in-memory sample mail, with the published NimbraCore 0.1.83 package. The isolated harness only supplies sample data, simulator/device signing and a local UI-test target.

## Cause and fix

`AdaptiveRoot` replaces its child when width crosses a layout threshold. `RegularSplitView` previously owned its `ListChoice`, while `DuoSplitView` owned its selected tab and mailbox. Transitioning across 900 pt destroys the previous view-local state and creates the other view with its Inbox defaults. The iPad mini and 11-inch iPads cross the same boundary when rotating.

The fix keeps the active tab and exact `ListingKey` at `AdaptiveRoot`. The regular sidebar uses a binding to that selection. The Duo and compact tabs read and write the same navigation state, and the compact Mailboxes stack can restore the chosen mailbox when it is rebuilt. Account-specific mailboxes, labels, and every-account listings use their existing keys. No mailbox destination is written to disk by this change.

## Reproduction and verification

In a wide window, choose Starred or Done from the sidebar. In a mid-width window, choose Mailboxes and then the corresponding folder. Rotate the device, verify the mailbox title and contents, and rotate back. The local XCTest checks the before/after mailbox heading and records actual screenshots. UI rotation labels below refer to the app's displayed orientation, which is reversed from the physical orientation request on the unfolded Duo simulator.

| Native simulator | Portrait / landscape sizes (pt) | Upstream | Fixed |
| --- | --- | --- | --- |
| iPhone Duo (unfolded) | 669 × 951 / 951 × 669 | 3/3 reset to Inbox | 3/3 retain mailbox |
| iPad mini (A20 Pro) | 756 × 1158 / 1158 × 756 | 3/3 reset to Inbox | 3/3 retain mailbox |
| iPad Pro 11-inch (M5) | 834 × 1210 / 1210 × 834 | 3/3 reset to Inbox | 3/3 retain mailbox |
| iPad Air 11-inch (M4) | 820 × 1180 / 1180 × 820 | 3/3 reset to Inbox | 3/3 retain mailbox |
| iPad Pro 13-inch (M5) | 1032 × 1376 / 1376 × 1032 | 3/3 retain mailbox | 3/3 retain mailbox |
| iPhone 17e | 390 × 844, portrait-only app | 3/3 retain mailbox; app does not rotate | 3/3 retain mailbox; app does not rotate |
| iPhone Duo (cover) | 466 × 678, portrait-only app | 3/3 retain mailbox; app does not rotate | 3/3 retain mailbox; app does not rotate |

Each three-case run covered portrait/landscape in both directions and the other landscape or portrait direction supported by the native device. Additional verified scenarios:

- Unfolded Duo and iPad mini, dark mode: all three fixed rotation cases passed per device. Upstream reproduced the reset in five valid dark cases across the two devices.
- Unfolded Duo and iPad mini: Sent retained during a round trip through three orientations and All inboxes retained after rotating out and back.
- iPad mini at the largest system Dynamic Type size (Accessibility XXXL), dark mode: Starred remained selected after rotation. The original text size was restored after the check.
- iPhone 17e: Mailboxes tab reselection, Starred/Done navigation, Compose from Done, closing the composer back to Done and back navigation all passed on the upstream and fixed app. A coordinate tap was used when the minimized system tab bar exposed its Compose icon visually without an XCTest button.
- Unit suite: all 586 tests across 59 suites passed (including three new `MailboxNavigationTests`). No new Swift compiler warnings relative to the baseline build.

The iPhone 18 Pro simulator produced an empty application accessibility hierarchy, so no end-to-end rotation assertion on that simulator is claimed. Its screen was portrait. The project's iPhone interface-orientation setting also permits portrait only, and the iPhone 17e and Duo cover provide direct controls for that behavior. The first dark Duo capture could not reach Starred because of the scrolled sidebar; the two remaining scenarios were valid failures before the fix, and the fixed light/dark suites all passed.

## Evidence

This evidence directory contains actual selected and rotated screenshots, same-orientation comparisons (upstream on the left, fixed on the right) and short recordings covering selection and the rotation for each tested model. The [UI test driver](SidebarRotationUITests.swift) and the [test-result transcript](test-results.txt) reproduce and document the selection assertions. Original XCTest bundles and complete recordings are retained locally.

Representative comparisons:

- [Duo landscape to portrait, Starred](iphone-duo/light/starred-comparison.png)
- [Duo portrait to landscape, Done](iphone-duo/light/done-comparison.png)
- [iPad mini portrait to landscape, Starred](ipad-mini/light/starred-comparison.png)
- [iPad Pro 11-inch portrait to landscape, Starred](ipad-pro-11/light/starred-comparison.png)
- [iPad Air 11-inch portrait to landscape, Starred](ipad-air-11/light/starred-comparison.png)
- [Duo dark mode, Done](iphone-duo/dark/done-comparison.png)
- [iPad mini dark mode, Starred](ipad-mini/dark/starred-comparison.png)

## Unit test reproduction

Generate the upstream project with XcodeGen, then run the full Nimbra scheme (the local Mac has Xcode under `/Applications/Xcode.app`).

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcodegen
xcodebuild -project Nimbra.xcodeproj -scheme Nimbra \
  -destination 'platform=iOS Simulator,name=iPhone 17e' \
  CODE_SIGN_IDENTITY=- test
```

## Physical acceptance

The optimized, signed isolated `Nimbra Sample Test` build 147 was installed for Jabed's acceptance testing. It always starts with the bundled sample engine and uses a different bundle ID from Nimbra TestFlight. Device inventory after installation confirmed Nimbra Sample Test 1.0 (147) and the original Nimbra TestFlight 1.0 (6) installed side by side. No app launch or hardware UI testing was performed by the agent. Jabed tested the finished sample build on his physical iPhone Duo and confirmed the selection is retained in both orientations. He approved the pull request. The linked before-and-after images and recordings are from the native simulators.
