# iPhone Duo Inbox Search and More (issue #158)

All screenshots and videos use the native iOS 27.3 simulators and the bundled sample mail. The comparison screenshots show before on the left (cover and portrait) or above (landscape), with after on the right or below respectively. The production changes are commits `309d302` and `547a45d`, based on the Search presentation fix in #166 (`053e8ab`).

## Tests

- `tests/xcresult-summaries.json` contains selected Xcode result bundle fields. The final stacked PR branch passed 598 tests in 62 suites. The exact Release acceptance app passed its two unfolded Search/rotation tests. The final cover, unfolded light-mode verification and standard iPhone suites passed as recorded.
- The native Duo cover baseline failed the expected placement/availability assertions. The unfolded baseline failed on the missing list actions. In the initial full unfolded run, all eight light/dark × populated/empty × landscape/portrait combinations opened Search and More. XCTest reported four stale orientation assertions and four false `isHittable` assertions. The corrected driver uses the captured viewport and actual sheet/menu presentation. Both corrected light-mode suites passed. The Release sample also passed after rotating the empty Inbox between the two orientations.
- An earlier supplementary test found a synthetic tap on the custom selection Cancel and account picker did not activate. Direct taps worked in Device Hub. The Reduce Motion test and focused largest-cover-text test passed. At largest text, the regular landscape Inbox title has pre-existing clipping, shown in the included baseline screenshot. Opening both controls succeeds at maximum text in the two unfolded orientations.

Run the upstream unit suite with:

```sh
xcodegen
xcodebuild -project Nimbra.xcodeproj -scheme Nimbra \
  -destination 'platform=iOS Simulator,id=<simulator-udid>' \
  -parallel-testing-enabled NO CODE_SIGN_IDENTITY=- test
```

The supplied UI drivers are review evidence for a local XcodeGen UI-testing target on the real app. For the cover/regression driver, the sample engine's `-EmptySampleInbox YES` launch fixture removes the Inbox items while retaining the built-in Sent mail. Run the cover cases and `testUnfoldedPortraitLightActions`, `testUnfoldedLandscapeLightActions`, `testOrdinaryPhone`, and largest-text/Reduce Motion cases on the corresponding native simulators. The Release acceptance fixture has an empty work Inbox with existing Sent mail and one personal sample Inbox thread. The local `AcceptanceUITests` driver checks `testEmptyUnfoldedRotation` and `testLandscapeEmptySearch`. No real accounts are used.

The separate sample app, Release build 1582, was manually accepted on a physical Duo before submission. The contributor confirmed both actions work in all postures. Full-width portrait title and toolbar placement requirements are tracked in #153/#165.
