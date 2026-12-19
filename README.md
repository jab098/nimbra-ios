# Nimbra iOS #168 — verification

[Issue #168](https://github.com/nimbra-mail/ios/issues/168)

- Upstream baseline: `a824e37944ea15610236b4baf1e4d57f628cefb1`.
- Fix: `b297c703ac75610c4133840d739945a920e1ceff`.
- All visual evidence uses Nimbra's built-in sample mail on iOS 27.3 simulators. The recordings are clipped around the actual gestures and oriented to match their device displays.

| Layout | Before | After | Recordings |
| --- | --- | --- | --- |
| iPhone Duo cover | [Screenshot](screenshots/duo-cover-before.png) | [Screenshot](screenshots/duo-cover-after.png) | [Before](videos/duo-cover-before.mp4), [after](videos/duo-cover-after.mp4) |
| iPhone Duo unfolded portrait | [Screenshot](screenshots/duo-portrait-before.png) | [Screenshot](screenshots/duo-portrait-after.png) | [Before](videos/duo-portrait-before.mp4), [after](videos/duo-portrait-after.mp4) |
| iPhone Duo unfolded landscape | [Screenshot](screenshots/duo-landscape-before.png) | [Screenshot](screenshots/duo-landscape-after.png) | [Before](videos/duo-landscape-before.mp4), [after](videos/duo-landscape-after.mp4) |
| iPad Pro 11-inch portrait | [Screenshot](screenshots/ipad-portrait-before.png) | [Screenshot](screenshots/ipad-portrait-after.png) | [Before](videos/ipad-portrait-before.mp4), [after](videos/ipad-portrait-after.mp4) |
| iPad Pro 11-inch landscape | [Screenshot](screenshots/ipad-landscape-before.png) | [Screenshot](screenshots/ipad-landscape-after.png) | [Before](videos/ipad-landscape-before.mp4), [after](videos/ipad-landscape-after.mp4) |
| iPhone 17e (regression) | [Screenshot](screenshots/iphone-before.png) | [Screenshot](screenshots/iphone-after.png) | [Before](videos/iphone-before.mp4), [after](videos/iphone-after.mp4) |

The ordinary iPhone's empty Inbox with category chips already refreshed on upstream. That path continues to work. The native Duo baseline has a zero-width portrait refresh surface and no landscape refresh surface. The fixed unfolded portrait uses the full 669-point canvas, then restores its 300-point list column when mail arrives. Both the center and right side of the canvas were pulled successfully.

Additional evidence:
- [Right-side pull](screenshots/duo-portrait-right-pull.png)
- [New mail in unfolded portrait](screenshots/duo-portrait-new-mail.png) and [recording](videos/duo-portrait-arrival.mp4)
- [Largest accessibility text](screenshots/duo-cover-largest-text.png). The pull completes and the label stays readable. This also shows the existing clipped cover title and the scaled glyph extending beyond the glass circle.

The final source passed all **597 unit tests in 62 suites**. The reporter manually tested the isolated signed sample build 1683 on his iPhone Duo and approved this PR. See [test results](test-results.txt).

## Reproduction

The repository has no upstream XCUITest target. The local [harness preparation script](prepare-harness.py) generates a temporary XcodeGen project from a checkout's HEAD and its diff, adds [the XCUITest driver](RefreshUITests.swift), and provides isolated empty sample mail and a simulated incoming message. It also exposes a test-only completed-refresh count, which is incremented after the application's real refresh action returns.

With Xcode 27.3 selected, from this evidence directory, point the script at a checkout of the baseline or the proposed fix.

```sh
python3 prepare-harness.py /tmp/nimbra-168-ui /path/to/nimbra-ios "$PWD"
cd /tmp/nimbra-168-ui
xcodegen
xcodebuild -project Nimbra.xcodeproj -scheme Nimbra \
  -destination 'platform=iOS Simulator,id=<simulator-UDID>' \
  -parallel-testing-enabled NO CODE_SIGN_IDENTITY=- \
  -only-testing:NimbraUITests/RefreshUITests/testEmptyInbox \
  test
```

For an unfolded Duo on the fixed revision, run `RefreshIntegrationUITests/testPortraitCanvasRefreshFromCentreAndRight`, `testPortraitArrivalRestoresListColumn` and `testElementDragLandscapeDark`. The driver anchors the unfolded gestures to the actual scroll view because XCTest's application frame does not reliably track the native unfolded orientation. The baseline empty inbox tests fail on the affected layouts. The fixed versions pass.

Some intermediate attempts in the results file failed because of the app-coordinate driver or because the initial sample-arrival fixture only hooked the individual-account refresh. Those were rerun with the corrected driver and fixture. The final unit tests were run on the uninstrumented production checkout. The test-only project, fixtures and signing configuration are outside the PR's source diff.
