# #179 — action toast alignment verification

Baseline: [b143397](https://github.com/nimbra-mail/ios/commit/b143397672909dc2823306ec4357edef39fc4a13). Fix: [215c3dc](https://github.com/jab098/nimbra-ios/commit/215c3dcf416b9fd4439ff09a41d5c0d3d923114f).

Native iOS/iPadOS 27.3 (24C64) simulators. The UI harness launches two of the app's bundled example conversations with the real Done, Snooze, Trash and Undo actions. Screenshots and recordings contain bundled sample mail. The UI harness and sample build signing live outside the contribution.

- The production unit suite passed **626 tests in 64 suites** on the final commit, including seven geometry tests.
- **19 targeted UI scenarios** passed, including the original device matrix, additional iPad widths, accessibility text sizes, rotation, Reduce Motion and related action toasts.
- Manual acceptance on a physical iPhone Duo passed with isolated sample build 1791, as confirmed by the tester.
- All eleven default-size configurations were measured within 1 pt of the target center. See [center measurements](centres.md).

## Reproduce

Open the inbox containing two bundled conversations. Open one and tap Done, observe the toast while mail remains, then mark the last Done and observe Inbox Zero. Tap Undo to restore the last conversation. This tests the production actions with sample data.

### Before and after

The recordings show the actual action sequence, from the first conversation through remaining mail, Inbox Zero and Undo. The paired stills were captured by XCTest. Videos are trimmed from the native recordings to the tested action sequence.

| Configuration | Remaining mail | Inbox Zero | Recording |
| --- | --- | --- | --- |
| Duo unfolded landscape | [Before](before/duo-landscape-remaining-mail-toast.png) · [After](after/duo-landscape-remaining-mail-toast.png) | [Before](before/duo-landscape-inbox-zero-toast.png) · [After](after/duo-landscape-inbox-zero-toast.png) | [Before](videos/duo-landscape-before.mp4) · [After](videos/duo-landscape-after.mp4) |
| Duo unfolded portrait | [Before](before/duo-portrait-remaining-mail-toast.png) · [After](after/duo-portrait-remaining-mail-toast.png) | [Before](before/duo-portrait-inbox-zero-toast.png) · [After](after/duo-portrait-inbox-zero-toast.png) | [Before](videos/duo-portrait-before.mp4) · [After](videos/duo-portrait-after.mp4) |
| Duo cover portrait | [Before](before/duo-cover-remaining-mail-toast.png) · [After](after/duo-cover-remaining-mail-toast.png) | [Before](before/duo-cover-inbox-zero-toast.png) · [After](after/duo-cover-inbox-zero-toast.png) | [Before](videos/duo-cover-before.mp4) · [After](videos/duo-cover-after.mp4) |
| iPad Pro 11-inch landscape, sidebar hidden | [Before](before/ipad-11-landscape-remaining-mail-toast.png) · [After](after/ipad-11-landscape-remaining-mail-toast.png) | [Before](before/ipad-11-landscape-inbox-zero-toast.png) · [After](after/ipad-11-landscape-inbox-zero-toast.png) | [Before](videos/ipad-11-landscape-before.mp4) · [After](videos/ipad-11-landscape-after.mp4) |
| iPad Pro 11-inch landscape, sidebar docked | [Before](before/ipad-11-landscape-docked-remaining-mail-toast.png) · [After](after/ipad-11-landscape-docked-remaining-mail-toast.png) | [Before](before/ipad-11-landscape-docked-inbox-zero-toast.png) · [After](after/ipad-11-landscape-docked-inbox-zero-toast.png) | [Before](videos/ipad-11-landscape-docked-before.mp4) · [After](videos/ipad-11-landscape-docked-after.mp4) |
| iPad Pro 11-inch portrait | [Before](before/ipad-11-portrait-remaining-mail-toast.png) · [After](after/ipad-11-portrait-remaining-mail-toast.png) | [Before](before/ipad-11-portrait-inbox-zero-toast.png) · [After](after/ipad-11-portrait-inbox-zero-toast.png) | [Before](videos/ipad-11-portrait-before.mp4) · [After](videos/ipad-11-portrait-after.mp4) |
| iPhone 17e portrait | [Before](before/iphone-17e-remaining-mail-toast.png) · [After](after/iphone-17e-remaining-mail-toast.png) | [Before](before/iphone-17e-inbox-zero-toast.png) · [After](after/iphone-17e-inbox-zero-toast.png) | [Before](videos/iphone-17e-before.mp4) · [After](videos/iphone-17e-after.mp4) |
| iPhone 18 Pro Max portrait | [Before](before/iphone-pro-max-remaining-mail-toast.png) · [After](after/iphone-pro-max-remaining-mail-toast.png) | [Before](before/iphone-pro-max-inbox-zero-toast.png) · [After](after/iphone-pro-max-inbox-zero-toast.png) | [Before](videos/iphone-pro-max-before.mp4) · [After](videos/iphone-pro-max-after.mp4) |
| Duo unfolded landscape, largest Dynamic Type, light | [Before](before/duo-largest-landscape-remaining-mail-toast.png) · [After](after/duo-largest-landscape-remaining-mail-toast.png) | [Before](before/duo-largest-landscape-inbox-zero-toast.png) · [After](after/duo-largest-landscape-inbox-zero-toast.png) | [Before](videos/duo-largest-landscape-before.mp4) · [After](videos/duo-largest-landscape-after.mp4) |
| Duo unfolded portrait, largest Dynamic Type, light | [Before](before/duo-largest-portrait-remaining-mail-toast.png) · [After](after/duo-largest-portrait-remaining-mail-toast.png) | [Before](before/duo-largest-portrait-inbox-zero-toast.png) · [After](after/duo-largest-portrait-inbox-zero-toast.png) | [Before](videos/duo-largest-portrait-before.mp4) · [After](videos/duo-largest-portrait-after.mp4) |
| Duo cover, largest Dynamic Type, light | [Before](before/duo-cover-largest-remaining-mail-toast.png) · [After](after/duo-cover-largest-remaining-mail-toast.png) | [Before](before/duo-cover-largest-inbox-zero-toast.png) · [After](after/duo-cover-largest-inbox-zero-toast.png) | [Before](videos/duo-cover-largest-before.mp4) · [After](videos/duo-cover-largest-after.mp4) |

The iPhone and Duo cover are portrait-only under the current app orientation configuration.

### Additional final checks

| Configuration | Remaining mail | Inbox Zero | Recording |
| --- | --- | --- | --- |
| iPad Pro 13-inch landscape | [After](after/ipad-13-landscape-remaining-mail-toast.png) | [After](after/ipad-13-landscape-inbox-zero-toast.png) | [After](videos/ipad-13-landscape-after.mp4) |
| iPad Pro 13-inch portrait | [After](after/ipad-13-portrait-remaining-mail-toast.png) | [After](after/ipad-13-portrait-inbox-zero-toast.png) | [After](videos/ipad-13-portrait-after.mp4) |
| 890 pt landscape upstream debug frame | [After](after/mid-width-landscape-remaining-mail-toast.png) | [After](after/mid-width-landscape-inbox-zero-toast.png) | [After](videos/mid-width-landscape-after.mp4) |
| iPhone 17e largest Dynamic Type | [After](after/iphone-17e-largest-remaining-mail-toast.png) | [After](after/iphone-17e-largest-inbox-zero-toast.png) | [After](videos/iphone-17e-largest-after.mp4) |
| iPad Pro 11-inch landscape largest Dynamic Type | [After](after/ipad-11-largest-landscape-remaining-mail-toast.png) | [After](after/ipad-11-largest-landscape-inbox-zero-toast.png) | [After](videos/ipad-11-largest-landscape-after.mp4) |
| iPad Pro 13-inch landscape Reduce Motion | [After](after/ipad-13-reduce-motion-remaining-mail-toast.png) | [After](after/ipad-13-reduce-motion-inbox-zero-toast.png) | [After](videos/ipad-13-reduce-motion-after.mp4) |

- Rotation: [portrait with mail remaining](after/duo-rotation-rotated-remaining.png), [landscape at Inbox Zero](after/duo-rotation-rotated-zero.png), [after expiry](after/duo-rotation-expired-zero.png), [native framebuffer recording, including rotation](videos/duo-rotation-after.mp4). The rotation fixture alone used a 12-second lifetime to account for XCTest's orientation wait. Ordinary action tests and the shipped app retain the four-second lifetime.
- Related action toasts: [Snooze](after/duo-snooze-toast.png), [Trash](after/duo-trash-toast.png), [recording showing Undo](videos/duo-related-actions-after.mp4). The successful Trash action used the row swipe.
- The final mid-width landscape tab-bar clearance change was verified with the debug frame, native mid-width portraits and the full production suite. The unaffected regular and compact native hosts were also validated at the preceding tested revision.
- The fullscreen navigation problem is tracked separately by #176 and PR #178.

Full unit run command (Xcode 27.3 simulator runtime):
```sh
xcodegen
xcodebuild -project Nimbra.xcodeproj -scheme Nimbra \
  -destination 'platform=iOS Simulator,name=iPhone 17e' \
  CODE_SIGN_IDENTITY=- test
```
