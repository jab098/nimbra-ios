# Issue #175 verification results

- Upstream baseline: `b143397672909dc2823306ec4357edef39fc4a13`
- Verified fix: `387623b5f82e90ee5853d11314e8a6a2ab8b6d6b`
- Xcode 27.3 (27C47), iOS/iPadOS 27.3, NimbraCore 0.1.103
- The sample harness exercises the actual Nimbra reader and a synthetic 693-character HTTPS URL. Sample fixture and UI target changes are outside the production commit.

## Full production unit suite

Build the project with XcodeGen and run the Nimbra scheme on an iOS simulator with ad hoc signing.

```sh
xcodegen
xcodebuild -project Nimbra.xcodeproj -scheme Nimbra \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro Max' \
  CODE_SIGN_IDENTITY=- test
```

Final output excerpt:

```
Test run with 625 tests in 64 suites passed after 18.139 seconds.
✔ Test shortLinksKeepTheirCompleteAddress() passed after 0.001 seconds.
✔ Test longPathsAndQueriesHaveABoundedPreviewAndKeepTheOriginalAddress() passed after 0.001 seconds.
✔ Test aVeryLongHostShowsItsBeginningAndEndAndCanBeInspected() passed after 0.002 seconds.
✔ Test theHostRemainsTheActualDestinationEvenWithUserInfoAndAnIDN() passed after 0.001 seconds.
✔ Test accessibilitySizesBoundEvenModeratelyLongPreviews() passed after 0.001 seconds.
✔ Test accessibilityTextOnShortDisplaysOpensTheFullAddressDirectly() passed after 0.001 seconds.
```

## UI tests

The local XCUITest harness opened the built-in sample payout thread, tapped an added tracking link, recorded the native confirmation, checked that all applicable actions were hittable, inspected the exact URL, copied it and closed the sheet.

### final duo cover

```
LINK_TEST after-largest-direct-full viewport=(0.0, 0.0, 466.0, 678.0) open=true copy=true copyVisible=true
LINK_TEST after-largest-full viewport=(0.0, 0.0, 466.0, 678.0) open=true copy=true copyVisible=true
LINK_TEST after-largest-scrolled viewport=(0.0, 0.0, 466.0, 678.0) open=true copy=true copyVisible=true
LINK_TEST after-largest-copied viewport=(0.0, 0.0, 466.0, 678.0) open=true copy=true copyVisible=true
PASS: testLongLargest (118.805 seconds)
LINK_TEST after-portrait-confirmation viewport=(0.0, 0.0, 466.0, 678.0) open=true copy=true copyVisible=true
LINK_TEST after-portrait-full viewport=(0.0, 0.0, 466.0, 678.0) open=true copy=true copyVisible=true
LINK_TEST after-portrait-copied viewport=(0.0, 0.0, 466.0, 678.0) open=true copy=true copyVisible=true
PASS: testLongPortrait (44.057 seconds)
```

### final duo inner portrait retry

```
LINK_TEST after-landscape-confirmation viewport=(0.0, 5.684341886080802e-14, 669.0, 951.0) open=true copy=true copyVisible=true
LINK_TEST after-landscape-full viewport=(0.0, 5.684341886080802e-14, 669.0, 951.0) open=true copy=true copyVisible=true
LINK_TEST after-landscape-copied viewport=(0.0, 5.684341886080802e-14, 669.0, 951.0) open=true copy=true copyVisible=true
PASS: testLongLandscape (22.037 seconds)
```

### final duo unfolded

```
LINK_TEST after-portrait-confirmation viewport=(0.0, -5.684341886080802e-14, 951.0, 669.0) open=true copy=true copyVisible=true
LINK_TEST after-portrait-full viewport=(0.0, -5.684341886080802e-14, 951.0, 669.0) open=true copy=true copyVisible=true
LINK_TEST after-portrait-copied viewport=(0.0, -5.684341886080802e-14, 951.0, 669.0) open=true copy=true copyVisible=true
PASS: testLongPortrait (34.115 seconds)
```

### final phone17e

```
LINK_TEST after-light-confirmation viewport=(0.0, 0.0, 390.0, 844.0) open=true copy=true copyVisible=true
LINK_TEST after-light-full viewport=(0.0, 0.0, 390.0, 844.0) open=true copy=true copyVisible=true
LINK_TEST after-light-copied viewport=(0.0, 0.0, 390.0, 844.0) open=true copy=true copyVisible=true
PASS: testLongLight (30.170 seconds)
LINK_TEST short-link viewport=(0.0, 0.0, 390.0, 844.0) open=true copy=true copyVisible=true
PASS: testShortLink (16.668 seconds)
```

### pr final phone17e dark

```
LINK_TEST after-portrait-confirmation viewport=(0.0, 0.0, 390.0, 844.0) open=true copy=true copyVisible=true
LINK_TEST after-portrait-full viewport=(0.0, 0.0, 390.0, 844.0) open=true copy=true copyVisible=true
LINK_TEST after-portrait-copied viewport=(0.0, 0.0, 390.0, 844.0) open=true copy=true copyVisible=true
PASS: testLongPortrait (17.104 seconds)
```

### final phone accessibility

```
LINK_TEST long-hostname-largest-direct-full viewport=(0.0, 0.0, 390.0, 844.0) open=true copy=true copyVisible=true
LINK_TEST long-hostname-largest-full viewport=(0.0, 0.0, 390.0, 844.0) open=true copy=true copyVisible=true
LINK_TEST long-hostname-largest-scrolled viewport=(0.0, 0.0, 390.0, 844.0) open=true copy=true copyVisible=true
PASS: testLongHostnameLargest (43.174 seconds)
LINK_TEST after-largest-direct-full viewport=(0.0, 0.0, 390.0, 844.0) open=true copy=true copyVisible=true
LINK_TEST after-largest-full viewport=(0.0, 0.0, 390.0, 844.0) open=true copy=true copyVisible=true
LINK_TEST after-largest-scrolled viewport=(0.0, 0.0, 390.0, 844.0) open=true copy=true copyVisible=true
LINK_TEST after-largest-copied viewport=(0.0, 0.0, 390.0, 844.0) open=true copy=true copyVisible=true
PASS: testLongLargest (28.958 seconds)
```

### final phone actions

```
LINK_TEST copied-original viewport=(0.0, 0.0, 390.0, 844.0) open=false copy=false copyVisible=false
PASS: testCopyOriginalLongLink (16.526 seconds)
LINK_TEST external-browser viewport=(0.0, 0.0, 130.0, 281.3333333333333) open=false copy=false copyVisible=false
PASS: testOpenFromFullLink (15.005 seconds)
```

### final promax

```
LINK_TEST after-portrait-confirmation viewport=(0.0, 0.0, 440.0, 956.0) open=true copy=true copyVisible=true
LINK_TEST after-portrait-full viewport=(0.0, 0.0, 440.0, 956.0) open=true copy=true copyVisible=true
LINK_TEST after-portrait-copied viewport=(0.0, 0.0, 440.0, 956.0) open=true copy=true copyVisible=true
PASS: testLongPortrait (34.479 seconds)
```

### final ipadmini

```
LINK_TEST after-landscape-confirmation viewport=(0.0, 0.0, 1158.0, 756.0) open=true copy=true copyVisible=true
LINK_TEST after-landscape-full viewport=(0.0, 0.0, 1158.0, 756.0) open=true copy=true copyVisible=true
LINK_TEST after-landscape-copied viewport=(0.0, 0.0, 1158.0, 756.0) open=true copy=true copyVisible=true
PASS: testLongLandscape (37.186 seconds)
LINK_TEST after-portrait-confirmation viewport=(0.0, 0.0, 756.0, 1158.0) open=true copy=true copyVisible=true
LINK_TEST after-portrait-full viewport=(0.0, 0.0, 756.0, 1158.0) open=true copy=true copyVisible=true
LINK_TEST after-portrait-copied viewport=(0.0, 0.0, 756.0, 1158.0) open=true copy=true copyVisible=true
PASS: testLongPortrait (31.653 seconds)
```

**14 focused passing UI cases across the final runs.** Earlier harness attempts had an invalid long accessibility identifier, an offscreen WebKit link, or a split-view demo navigation race. The affected checks were repeated successfully with the corrected harness.

## Exact address and external handoff

```
Full Link sheet copy on iPhone 18 Pro Max: exactMatch=true, expectedLength=693, actualLength=693
Confirmation copy on iPhone 17e: exactMatch=True, expectedLength=693, actualLength=693
Final confirmation copy on iPhone 17e: exactMatch=True, expectedLength=693, actualLength=693
```

Open Link from the full address view brought the default simulator Safari to the foreground. The example.com fixture need not resolve.

## Physical acceptance

The issue author manually tested Nimbra Sample Test 1.0 build 1752 on the physical iPhone Duo and approved the fix for submission. The separate TestFlight app was preserved. All published screenshots and recordings use the simulator sample data.

The new Full Link key contains translations for the 24 existing non-English locales. English UI was exercised. Translations have not been independently reviewed by native speakers.
