# iPhone Duo portrait navigation and conversation retention

Verification for [PR #165](https://github.com/nimbra-mail/ios/pull/165), issues #153 and #161, and [discussion #164](https://github.com/nimbra-mail/ios/discussions/164).

The final source is commit `ad7b3bf2f1a6f78223d89a88eb51e358be808eb5`, based on upstream `b143397`. The sample app uses the built-in mail engine and sample mail.

- 625 unit tests in 64 suites passed.
- 15 simulator UI test executions passed across the iPhone 17e, iPhone 18 Pro Max, Duo cover and unfolded displays, and iPad Pro 11-inch (M5), all on iOS 27.3.
- The Duo's portrait reader, mailbox and Mailboxes overlay were checked in light and dark, including the largest text size. Inbox and All inboxes conversations stayed selected across rotation. Folding and unfolding retained the same open conversation in two runs.
- The iPad retained its selected conversation across landscape, portrait and landscape.
- The Mailboxes title uses the existing localized resource. The matching header buttons are 44 × 44 pt; the reachable controls in the mailbox and reader capsules have matching 54 pt height and vertical center at y=899 pt on the 669 × 951 pt unfolded portrait viewport.
- Physical iPhone Duo acceptance: I manually tested the isolated sample app, build 1652, and all requested behavior worked as expected. Physical screenshots and recording are unavailable.

[Simulator test results and harnesses](tests/) · [After screenshots](screenshots/) · [After recordings](videos/).

The original simulator baseline captures predate the fix:
- [Portrait navigation before](https://github.com/jab098/nimbra-ios/tree/f59355bea3b84b8047708ce74127a2cab2a2ef74/before)
- [Lost conversation during folding and unfolding before](https://github.com/jab098/nimbra-ios/tree/1ebc02b42134230027a5404bb554d90363cd8099/screenshots)
