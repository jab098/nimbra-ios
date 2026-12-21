# Issue 181 — Home Screen badge after Done

Candidate: [a99d17a](https://github.com/jab098/nimbra-ios/commit/a99d17a04f854f93bfe0f4ed2fb7e35482ad0038). Baseline: [343f79a](https://github.com/nimbra-mail/ios/commit/343f79ad9a3bb2f87ff1e74f69430e26e838c00f). Both pin core v0.1.103.

All captures use isolated sample mail. Each run opens six sample conversations, marks them Done, verifies the inbox is empty, and returns to the Home Screen. The sample build uses the published reader and system badge notifier. Its sample engine models the badge as the last refreshed count, as confirmed by the real IMAP protocol probe below. No personal mailbox or credentials were used.

## Simulator comparison

All devices used iOS/iPadOS 27.3. The baseline leaves a positive badge after the inbox is empty. The candidate clears the badge in every configuration.

| Device and configuration | Before badge | After badge | Home Screen before / after | Screen recordings before / after |
| --- | ---: | ---: | --- | --- |
| iPhone 17e portrait | 6 | 0 | [Before](iphone-17e/portrait/before/05-home-after-done.png) · [After](iphone-17e/portrait/after/05-home-after-done.png) | [Before](iphone-17e/portrait/before/recording.mp4) · [After](iphone-17e/portrait/after/recording.mp4) |
| iPhone 17e landscape | 6 | 0 | [Before](iphone-17e/landscape/before/05-home-after-done.png) · [After](iphone-17e/landscape/after/05-home-after-done.png) | [Before](iphone-17e/landscape/before/recording.mp4) · [After](iphone-17e/landscape/after/recording.mp4) |
| iPhone 18 Pro Max portrait | 6 | 0 | [Before](iphone-18-pro-max/portrait/before/05-home-after-done.png) · [After](iphone-18-pro-max/portrait/after/05-home-after-done.png) | [Before](iphone-18-pro-max/portrait/before/recording.mp4) · [After](iphone-18-pro-max/portrait/after/recording.mp4) |
| iPhone 18 Pro Max landscape | 6 | 0 | [Before](iphone-18-pro-max/landscape/before/05-home-after-done.png) · [After](iphone-18-pro-max/landscape/after/05-home-after-done.png) | [Before](iphone-18-pro-max/landscape/before/recording.mp4) · [After](iphone-18-pro-max/landscape/after/recording.mp4) |
| iPad Pro 11-inch (M5) portrait | 6 | 0 | [Before](ipad/portrait/before/05-home-after-done.png) · [After](ipad/portrait/after/05-home-after-done.png) | [Before](ipad/portrait/before/recording.mp4) · [After](ipad/portrait/after/recording.mp4) |
| iPad Pro 11-inch (M5) landscape | 5 | 0 | [Before](ipad/landscape/before/05-home-after-done.png) · [After](ipad/landscape/after/05-home-after-done.png) | [Before](ipad/landscape/before/recording.mp4) · [After](ipad/landscape/after/recording.mp4) |
| iPhone Duo cover | 6 | 0 | [Before](duo-cover/before/05-home-after-done.png) · [After](duo-cover/after/05-home-after-done.png) | [Before](duo-cover/before/recording.mp4) · [After](duo-cover/after/recording.mp4) |
| iPhone Duo unfolded portrait | 6 | 0 | [Before](duo-inner/portrait/before/05-home-after-done.png) · [After](duo-inner/portrait/after/05-home-after-done.png) | [Before](duo-inner/portrait/before/recording.mp4) · [After](duo-inner/portrait/after/recording.mp4) |
| iPhone Duo unfolded landscape | 6 | 0 | [Before](duo-inner/landscape/before/05-home-after-done.png) · [After](duo-inner/landscape/after/05-home-after-done.png) | [Before](duo-inner/landscape/before/recording.mp4) · [After](duo-inner/landscape/after/recording.mp4) |

Each folder also includes inbox screenshots with six conversations and after the final Done, plus the XCTest result transcript. Standard iPhones were tested at both requested orientations; the app may retain its supported orientation. The iPad landscape run opens each conversation and uses its row’s standard right-swipe Done action because the native reader toolbar is collapsed. Selecting the first conversation automatically marks it read, which explains the initial or remaining baseline count of 5. The Duo simulator does not expose its Home Screen icons to XCTest, so its final badge values are visually verified against direct simulator display screenshots and recordings. Orientation labels describe the actual framebuffer, rather than the XCTest orientation argument.

## Automated and protocol verification

- [Failing regression on upstream](verification/red.txt) (six conversations and multi-account aggregation).
- [Full candidate suite](verification/final-suite-4.txt) — 639 tests across 64 suites passed.
- 44 targeted tests passed on each of [iPhone 17e](verification/matrix-final-17e.txt), [iPhone 18 Pro Max](verification/matrix-final-pro.txt), [iPad](verification/matrix-final-ipad.txt), [Duo cover](verification/matrix-final-duo-cover.txt) and [Duo unfolded](verification/matrix-final-duo-inner.txt).
- [Real pinned core with loopback Gmail-compatible IMAP fixture](verification/real-imap-fix-path.txt) — six read/Done operations acknowledged, server Inbox unread 0 while cached badge 6; targeted refresh produced stored unread 0 and badge 0.

The local harness [preparation script](verification/prepare-harness.sh) and XCTest [baseline](verification/BadgeIconUITests.baseline.swift) and [candidate](verification/BadgeIconUITests.fixed.swift) drivers are included for reproducibility. The harness creates separate bundle identifiers, uses the real system notifier and initializes the sample engine with six example.com messages and a last-refreshed badge. Run the preparation script with the checked-out baseline/candidate, substitute the matching driver in `NimbraUITests/BadgeIconUITests.swift`, generate the Xcode project, then run the corresponding XCTest on a simulator. Harness changes are confined to the evidence build.

A separate signed sample build 1811 is available for hands-on Duo acceptance.
