# PR #169 — Pull to refresh at Inbox Zero

Updated commit `e4c258e7dcc9a9ffc6f895c661be1c5225431783` on upstream `91031cdc2e5e3dd4974c442ddcbac29d46493b7d`.

The full unit suite passed 625 tests in 64 suites.

The Duo cover, the unfolded display in both orientations, iPhone 17e and iPad passed refresh tests. Center and right-side pulls worked on the full-width portrait mailbox. New sample mail arrived, the full-width list remained visible, and opening the message worked. The iPad also passed All inboxes and refresh-to-arrival checks.

All captures use isolated sample mail on iOS/iPadOS 27.3 simulators.

## Updated screenshots and recordings

- [Duo cover refresh](duo-cover-refresh) (4 screenshots) · [recording](duo-cover-refresh/screen-recording.mp4)
- [Duo refresh](duo-refresh) (6 screenshots) · [recording](duo-refresh/screen-recording.mp4)
- [Ipad refresh](ipad-refresh) (6 screenshots) · [recording](ipad-refresh/screen-recording.mp4)
- [Phone refresh](phone-refresh) (4 screenshots) · [recording](phone-refresh/screen-recording.mp4)
