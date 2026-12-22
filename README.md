# iOS mail arrival and background refresh evidence

December 22, 2026. Tested on iOS main 58fcdaf and the four separate fixes. NimbraCore 0.1.111.

- [Issue 155](issue-155/test-results.txt) — merged inbox publication, with light-mode before/after screenshots and recordings in device-specific folders. Recordings are trimmed to the app itself and re-encoded; the PNGs show the same delayed merged-response checkpoint. The Duo inner frames come from the upstream debug layout harness; its native unfolded simulator display was unavailable.
- [Issue 185](issue-185/test-results.txt) — overlapping checks.
- [Issue 186](issue-186/test-results.txt) — independent account checks and delivery cursor.
- [Issue 187](issue-187/test-results.txt) — early background refresh scheduling.
- [Combined sample acceptance](combined-acceptance/test-results.txt) — combined compatibility verification, simulator UI and reporter's physical Duo results.

Every test uses isolated sample data or upstream fake account fixtures. The device acceptance is reported by the tester. The original Gmail IMAP network incident and Apple's actual background task timing were not reproduced with a live mailbox.
