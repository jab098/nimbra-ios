# iPhone Duo header clearance regression (#145)

Native iOS 27.3 Duo simulator evidence with bundled sample mail. Baseline upstream `08b6b16` and first fix `e479cda` and revised source commit `0d0975f`. Both cover and unfolded landscape headers measured y=0 before and y=16 pt after. The revised landscape sidebar button matches this top margin with x=16 pt (previously x=12 pt); the dockable iPad with its sidebar hidden retains x=12 pt. The screenshots include both themes, rotation, ordinary iPhone and iPad, and the largest Dynamic Type. The short recordings contain actual simulator screen captures of the sample inbox, trimmed to the app. The XCTest source measures actual rendered controls in an isolated UI harness; upstream has no UI-test target. The full upstream suite passed (583 tests in 58 suites). Physical acceptance by Jabed is pending.

See [test results](verification/test-results.txt) and [UI regression](verification/HeaderClearanceUITests.swift).
