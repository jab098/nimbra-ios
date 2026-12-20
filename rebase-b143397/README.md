# Rebase verification

Rebased PR #165 onto upstream b143397. The new head is 38e0500. The conflict resolution retained upstream's root-owned Search sheet (#166) and grouped column transition with Reduce Motion (#156). The Spaces changes (#173 and #174) remain in the app.

- All 625 unit tests in 64 suites passed.
- Eight simulator UI scenarios passed: full-width mailbox and reader, explicit selection across rotation, sidebar and named mailbox, repeated Compose from Inbox and All inboxes in both appearances, largest Dynamic Type, Spaces and Search from the floating sidebar, standard iPhone and iPad.
- Spaces verification used the built-in Work and Side project sample accounts. Switching into Side project showed its own Inbox, and switching back restored Work. Search presented directly from the floating sidebar using upstream's adaptive-root sheet.
- The prior physical acceptance and before/after visual evidence are in the original evidence commit. The updated source was retested on simulators.

The screenshots, sample UI harness, selected test results and the Spaces/Search recording in this directory are from the rebased source.
