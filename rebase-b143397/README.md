# Issue 158 rebase verification

Upstream `b143397`, rebased head `0b4edb0`. The app-wide Search presenter landed as #166 (`e3b1edf`). The original two issue-specific patches were replayed on upstream with no patch changes.

Verification used the existing bundled sample engine and iOS 27.3 native simulators with Xcode 27.3. The simulator UI harness adds the `EmptySampleInbox` launch argument to remove only the sample Inbox items while retaining the separately filed sample mail. It does not modify the shipping views or search implementation. The full Swift Testing suite passed (620 tests in 63 suites).

Nine native UI tests passed:

- Closed Duo: dark/light empty and populated Inbox, search of Sent mail from Inbox Zero, More menu, row selection, reader return and Sent toolbar (5 tests).
- Unfolded Duo: landscape and portrait, dark/light, empty/populated Inbox, Search presentation and Sent results from Inbox Zero, More menu (2 tests, eight combinations).
- Ordinary iPhone: populated and empty Inbox and Search (1 test).
- iPad Pro 11-inch: portrait Inbox header Search and landscape sidebar Search (1 test).

All screenshots in this directory come from successful results. The recordings capture the closed and unfolded Inbox controls and Search from the same rebased app. The original before/after media and earlier physical acceptance are in the parent evidence directory. The rebase was verified on simulators.

An initial run was interrupted by the host process limit. On restart the native Duo simulators defaulted to the folded state, so unfolded checks were rerun after selecting the Open posture. A supplementary iPad run initially used a Duo-specific sidebar assertion, which is inapplicable to iPad portrait; the iPad test now exercises its existing portrait header and landscape sidebar. The ordinary phone was retried on an iPhone 17e after an AX initialization timeout.

Reproduce using XcodeGen, the pinned engine and the iOS 27.3 simulator. The UI test source is in `tests`. To run the full unit suite, use `xcodebuild -project Nimbra.xcodeproj -scheme Nimbra -destination 'platform=iOS Simulator,id=<UDID>' CODE_SIGN_IDENTITY=- test`. Add the local UI test target and sample-only empty-inbox fixture for the UI checks.
