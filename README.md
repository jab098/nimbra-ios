# Issue #137 verification

- Issue [#137](https://github.com/nimbra-mail/ios/issues/137)
- Branch `fix/duo-inbox-header`, final commit `b4df47a`, based on upstream `061718e` (includes #127, #133 and #134).
- Isolated sample-mail app and local XCTest target. Physical device and simulators run iOS 27.3. The pinned released engine and the normal production views are used.

## Reproduction

In the native 669 × 951 pt unfolded portrait window at standard text size, the Inbox uses a 300 pt list column. The account and Search each have a 44 × 44 pt frame from y=82–126. The empty native navigation bar contributes no clearance inside this nested stack, so the list's existing 12 pt chip padding places Primary at y=94. The header and chip overlap by 32 pt vertically. The actual geometry check fails on upstream `8fe58db` on the physical Duo and simulator, and again on updated upstream `061718e` on the simulator.

| Measurement | Upstream | Fixed |
| --- | ---: | ---: |
| Header top | 82 pt | 82 pt |
| Header bottom | 126 pt | 126 pt |
| Primary chip top | 94 pt | 138 pt |
| Clearance between header and chip | −32 pt | 12 pt |

The correction makes each affected navigation page reserve the custom header's measured height, while the shared header driver continues to provide the existing morph and controls. On the Duo at accessibility text sizes, the title and date can occupy the column's full width below the controls and the reserved height follows the actual layout.

## Automated verification

| Check | Result |
| --- | --- |
| Full Swift Testing suite after rebasing | **575 tests in 57 suites passed**, including three new production-view measurements |
| Physical Duo (unfolded, final commit) | **5 UI tests passed**. Both portrait themes, category selection and scrolling, native Search presentation and dismissal, portrait-to-landscape-to-portrait rotation, selected-reader geometry, and Mailboxes push/back |
| Latest upstream native Duo simulator | Same 32 pt overlap reproduced; the prospective geometry assertion fails |
| Largest Dynamic Type, native Duo simulator (final commit) | Passed. Header title and date have their own lines, 44 pt glass controls remain visible, and horizontal dragging exposes and selects Primary |
| Standard iPhone and iPad simulator checks | iPhone 18 Pro passed on the equivalent fix before the upstream-only rebase. iPhone 17e and 13-inch iPad Pro passed on the final commit |
| Folded Duo | The physical cover geometry check captured the compact window. The native cover simulator passed on the final commit and has the same compact geometry on upstream. The subsequent manual unfold was confirmed and the physical inner-display tests were rerun successfully |
| Continuous fold/unfold capture | The initial live XCTest wait timed out before the confirmed manual unfold. Both display states and the subsequent return to the inner display are verified individually |
| Cover display observation | The existing main branch places the top controls at y=0 in the folded 466 × 678 pt window tested here, as does the fixed build. This is outside the portrait chip overlap reported in #137 |
| Build and hygiene | Current generated project builds with the pinned engine. No new warnings in changed Swift source files. Final diff is clean |

## Evidence

- [Physical before and after comparison](screenshots/physical-header-comparison.png)
- [Physical before](screenshots/before-physical-portrait-dark.png), [latest upstream simulator before](screenshots/before-latest-main-simulator.png)
- [Physical after dark](screenshots/after-physical-portrait-dark.png), [physical after light](screenshots/after-physical-portrait-light.png)
- [Selected thread](screenshots/after-physical-thread-selected.png), [scrolled categories](screenshots/after-physical-category-social.png), [landscape](screenshots/after-physical-landscape.png), [after rotating back](screenshots/after-physical-portrait-rotation-return.png)
- [Mailbox list](screenshots/after-physical-mailboxes.png), [pushed thread](screenshots/after-physical-mailbox-push.png), [popped thread](screenshots/after-physical-mailbox-return.png)
- [Largest text](screenshots/after-largest-text.png), [largest text after selecting a chip](screenshots/after-largest-text-selected.png), [iPhone 18 Pro](screenshots/after-iphone18-pro.png), [iPhone 17e](screenshots/after-iphone17e.png), [iPad Pro](screenshots/after-ipad-pro.png), [physical cover](screenshots/after-physical-cover.png)
- [Upstream and fixed simulator cover](screenshots/before-duo-cover-simulator.png), [fixed cover](screenshots/after-duo-cover-simulator.png)

## Test evidence

[Recorded test results and geometry excerpts](verification/test-results.txt) and [sample-mail UI test source](verification/DuoInboxHeaderUITests.swift).

The regression measurements are in `NimbraTests/InboxHeaderLayoutTests.swift` on the contribution branch. The UI tests ran with a separate, locally generated XCTest target attached to the sample-mail application. The log excerpts contain geometry and test outcomes from the recorded runs.
