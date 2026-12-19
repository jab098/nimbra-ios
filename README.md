# Issue #153 verification

All screenshots and recordings are native simulator captures with bundled sample mail on iOS 27.3. The current-UI baseline is upstream a824e37, and the Compose before/after comparison uses f12c57c and 4179179. The issue implementation follows PR #163 (b0126df).

- The before and after folders show the three portrait views, both themes, and the regression targets.
- The videos folder contains the corresponding recorded app transitions, the inner display during a fold round trip, the ordinary iPhone and iPad checks, and the Compose transition with and without the refinement.
- The tests folder contains the simulator-only UI harness and selected test-result lines. The production unit suite includes the posture predicate and Compose delegate regressions. The UI harness uses the existing application with the bundled sample engine and is kept outside the source PR.

The native portrait display is 669 × 951 pt. Both capsules have a 62 pt overall visible height, the controls have a 54 pt accessible height, and their shared centre is y=899 pt. Account and Back share the same 44 × 44 pt frame, as do Search and Favourite. More stays in the same trailing frame.

The original dark Compose transition contains 57 consecutive near-black frames at 60 fps (0.95 seconds). The fixed Debug and optimized Release transitions have zero frames matching the same threshold. The measurement uses a 1600 × 1800 px content crop at (200,400), FFmpeg blackframe amount 98% and luma threshold 22. Clips are trimmed for display.

On the native Duo simulator, tapping the sidebar scrim and its Hide button each dismisses the overlay. Account switching, the named-mailbox reader, Compose, Search and Snooze were exercised. Both Debug and Release Compose transitions were checked. The reduced-motion setting was enabled for a separate Release verification and then restored.

All 603 unit tests in 63 suites passed against the final source. The optimized isolated sample build 1531 was also personally accepted by the contributor on the physical iPhone Duo.
