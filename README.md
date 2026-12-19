# iPhone Duo selected thread retention across folding

Native iPhone Duo simulator, iOS 27.3, upstream Nimbra iOS `a824e37944ea15610236b4baf1e4d57f628cefb1`. All screenshots use bundled sample mail. Captured during one continuous session, without quitting or relaunching the app between captures.

1. On the folded cover, open the second Inbox thread, November payout.
2. Unfold into landscape. The first Inbox thread, Q4 launch plan, final review, is now selected.
3. Select November payout again in the unfolded landscape reader.
4. Fold closed. The cover now shows the Inbox list.

The images are resized for display.

## Fix verification

Source commit `b0126df` (base `a824e37`), sample data on iOS 27.3.

- **Duo cover → unfolded landscape:** [before](screenshots/02-unfolded-wrong-first-thread.png), [after](after/landscape-reader-loaded.png).
- **Duo unfolded landscape → cover:** [before](screenshots/04-folded-back-to-inbox.png), [after](after/cover-retained.png).
- **Duo named mailbox:** [retained in landscape](after/mailbox-landscape-retained.png) and [retained on the cover](after/mailbox-cover-retained.png).
- **Duo second sample account:** [retained in landscape](after/personal-landscape-retained.png) and [retained on the cover](after/personal-cover-retained.png).
- **Duo unfolded rotation:** [landscape](after/landscape-before-rotation.png), [portrait](after/portrait-retained.png), [landscape return](after/landscape-return-retained.png).
- **iPad Pro 11-inch:** [baseline after rotating to portrait](before/ipad-portrait-reader-lost.png), [fixed portrait](after/ipad-portrait-retained.png), [fixed landscape return](after/ipad-landscape-return.png).
- **iPhone 17e:** [baseline Inbox reader](before/ordinary-phone-inbox-reader.png), [fixed Inbox reader](after/ordinary-phone-inbox-reader.png), [fixed named mailbox reader](after/ordinary-phone-mailbox-reader.png).

### Native screen recordings

| Platform | Baseline | After fix |
| --- | --- | --- |
| iPhone Duo, cover | [Video](videos/duo-before-cover.mp4) | [Video](videos/duo-after-cover.mp4) |
| iPhone Duo, inner | [Video](videos/duo-before-inner.mp4) | [Video](videos/duo-after-inner.mp4) |
| iPad Pro 11-inch | [Video](videos/ipad-before.mp4) | [Video](videos/ipad-after.mp4) |
| iPhone 17e | [Video](videos/iphone-before.mp4) | [Video](videos/iphone-after.mp4) |

The Duo recordings exercise the two displays in separate runs. The native simulator blanks the inactive screen during posture changes.

### Automated and physical verification

- 601 Swift unit tests in 62 suites passed, including four new navigation tests.
- Seven simulator UI scenarios passed. The iPad baseline reader-retention test reproduced the failure, while the ordinary iPhone Inbox and named mailbox test passed on both builds.
- The UI harness and concise result extracts are in [tests](tests/). The harness uses the production views and bundled sample engine.
- I personally tested isolated sample build 161 on my physical iPhone Duo and approved the change for review.

The iPad video excerpts have their display orientation normalised so the reader stays legible. Launch-screen and idle time is trimmed from the iPad and ordinary iPhone excerpts.
