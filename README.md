# Issue #152 verification

Current upstream baseline `a824e37` and fixed source `71539f2`. All screenshots and videos use built-in sample mail from native iOS 27.3 simulators. The baseline regression failed with Done at y=46 pt. The fixed layout had Done at y=575 pt and 64 × 48 pt action targets, in both split and fullscreen reading. The sample-data build was also manually accepted on a physical iPhone Duo by the reporter.

The screenshots show matching sample mail in light and dark, fullscreen, long-message scrolling, action interactions and the unaffected layouts. The UI observations and the full Swift Testing results are in [test-results.txt](tests/test-results.txt).

[ActionBarsEvidenceTests.swift](tests/ActionBarsEvidenceTests.swift) is the local XCTest harness for the real Nimbra views. To reproduce it, use a separate checkout at the source revision, copy this file into a `NimbraUITests` folder, add an iOS `bundle.ui-testing` target in the local XcodeGen spec with a dependency on Nimbra, and add it to the Nimbra scheme's test targets. On iOS 27.3, select the unfolded native Duo simulator and run the landscape tests with the default text size, then the accessibility check with the largest text size. The test launches use `-SignedIn YES` for bundled sample data. The compact check also runs on the folded Duo and a standard iPhone. The iPad check uses a regular-width landscape iPad. The UI-only harness is outside the proposed source diff.

To run the full existing test suite, generate the normal Xcode project with `xcodegen` and run the Nimbra scheme's tests on an iOS simulator. The local full suite passed 597 tests in 62 suites.
