# Issue 157 search presentation verification

Tested upstream main `a824e37` and fix `053e8ab` on native iOS 27.3 simulators using Nimbra's built-in sample mail. No personal mailbox data is in the screenshots or recordings.

## Results

- On upstream, three focused UI checks fail: an empty Social category in light and dark, and an empty All inboxes. Search appears on rotation from the empty category. The same empty All inboxes failure occurs on the iPad. With the fix, all three Duo scenarios and the iPad scenario pass.
- Search stays presented through the unfolded Duo's portrait/landscape round trip. Closing and reopening succeeds. The populated Inbox, Sent, a visible `payout` result, native portrait Search, iPhone Inbox/Sent, and iPad Inbox Zero/Sent at the largest accessibility text size also pass.
- The cover Inbox's synthesized coordinate tap did not activate its existing header control on either revision. Direct accessibility activation opened Search on the fixed simulator. Cover Sent passed the automated open, close, and reopen check.
- The initial populated-mailbox run selected the underlying list's matching row and treated the native search editor's first Close as the sheet dismissal. The corrected driver checks a hittable result and closes the editor and sheet. Its final rerun passed.
- Full Swift Testing suite: **597 tests, 62 suites, all passed**, using the project's CI-style ad hoc signing command.

The reporter confirmed the fix on a physical iPhone Duo in the isolated sample app, build 1571. TestFlight remained installed.

## Reproducing the tests

The repository has no UI test target. `SearchPresentationUITests.swift` is the local XCTest driver used against the actual app. Use XcodeGen to add a temporary `bundle.ui-testing` target depending on `Nimbra`, include the driver as a source, and add the target to the `Nimbra` scheme's test targets. The driver launches debug sample mail with `-SignedIn YES`. For the whole-empty Inbox tests, allow `-EmptySampleInbox YES` in the sample factory only by passing `items: DemoLaunch.bool("EmptySampleInbox") ? [] : SampleData.mail()` to its `SampleEngine` initializer. This keeps the built-in Sent fixtures available. All shipping views and the Search implementation are exercised unchanged.

On the native unfolded Duo simulator, XCTest's `.portrait` device orientation request corresponds to the horizontal inner display (951 × 669 pt), while `.landscapeLeft` corresponds to the upright inner display (669 × 951 pt). Run the three empty inbox tests, `testPopulatedInboxAndSent`, and `testUnfoldedPortraitSearch` there. Run `testCompactSentSearch` on the cover, `testCompactInboxAndSent` on a regular iPhone, and `testIPadRegularSearch` on an iPad. For the largest-text iPad check, set the simulator content size to `accessibility-extra-extra-extra-large` and repeat `testIPadRegularSearch`.

For the upstream unit suite:

```sh
xcodegen
xcodebuild -project Nimbra.xcodeproj -scheme Nimbra \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  CODE_SIGN_IDENTITY=- test
```

`test-results.txt` contains the relevant test result and screenshot checkpoint lines. Screenshots and recordings are arranged by simulator and revision. The baseline clip records the device turning within the original framebuffer orientation.
