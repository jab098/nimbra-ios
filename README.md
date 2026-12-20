# PR #163 rebase verification

Upstream b143397. Rebased fix 09ca1b7, the same commit already integrated into PR #165.

Conflict resolution retained the root Search presentation from #166 and the grouped column transition and Reduce Motion behavior of #156.

The standalone branch passed 623 unit tests in 63 suites and seven native UI scenarios on iOS 27.3 using bundled sample mail:

- Folded Inbox to unfolded landscape and back, selecting a different message in landscape.
- All inboxes through both fold directions and Back.
- Another sample account's conversation through both fold directions.
- Automatic landscape preview returns to an unopened cover Inbox.
- Unfolded landscape/portrait rotation round trip.
- Ordinary iPhone Inbox and named-mailbox reader navigation.
- iPad landscape/portrait rotation round trip.

Screenshots, selected test result lines, the UI harness, and three trimmed native screen recordings are included. The earlier PR evidence documents the original baseline and physical acceptance. This rebase was verified independently on simulators.
