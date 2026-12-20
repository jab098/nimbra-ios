# Issue 152 rebase verification

Upstream `b143397`, rebased head `ffddf74`. The conflict was between the declaration of upstream's Reduce Motion environment value and the Duo reader toolbar environment value. Both are retained. The original issue-specific patch otherwise remains the same.

Verification used the app's bundled sample mail on iOS 27.3 with Xcode 27.3. The full Swift Testing suite passed (619 tests in 63 suites), along with 11 native UI checks in the separate simulator-only harness.

- Unfolded Duo landscape, dark and light, split and fullscreen, scroll and return, rotation, next thread and Starred, Done/Snooze/Undo, Reply/Reply all/Forward, long-message attachment clearance and maximum Dynamic Type (8 tests).
- Folded Duo and ordinary iPhone (2 tests): existing compact action capsule.
- iPad Pro 11-inch (1 test): existing top actions.

The `screenshots` directory is from the successful XCUI runs. `videos/landscape-reader.mp4` records the rebased landscape split/fullscreen interaction. The original before/after media and earlier physical acceptance are in the parent evidence directory. The rebase was verified on simulators. The initial attempt was interrupted by the Mac's process limit, and the simulator defaults after restart were folded. Fresh successful results were captured after restoring the required postures; the ordinary phone AX initialization retry used an iPhone 17e.

Reproduce using XcodeGen, the pinned engine, and Xcode's iOS 27.3 simulator. The UI test source is in `tests`. Run `xcodebuild -project Nimbra.xcodeproj -scheme Nimbra -destination 'platform=iOS Simulator,id=<UDID>' CODE_SIGN_IDENTITY=- test` for the unit suite; add the local test target for UI runs with the appropriate simulator posture.
