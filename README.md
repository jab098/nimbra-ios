# Nimbra iOS read/Done investigation evidence

21 December 2026. Diagnostic reproductions on iOS `343f79ad9a3bb2f87ff1e74f69430e26e838c00f`, using the pinned core `v0.1.103` (`09f0b98d63c439d01c4af12c4062074aff532334`). The probes deliberately assert the observed baseline failure/state transitions. They are not patches proposed for a fix.

## Evidence

- [Successful reads and archives: IMAP output](logs/imap-auto-read-all-success.txt) and [server operations](logs/imap-auto-read-server-events.jsonl). Six initially unread dummy emails were read and archived successfully, the server counted zero unread, the badge still reported six, and a mailbox refresh cleared it.
- [Stale UID archive probe](logs/imap-stale-uid.txt) and [server operations](logs/imap-stale-uid-server-events.jsonl). Two UID changes were deliberately injected before archive commands. All six archives reported Done, but two remained in the Inbox. Retrying with current UIDs cleared both. This protocol probe exercised archive without automatic read for the two remaining samples.
- [FFI queued read and Done](logs/core-auto-read-queued.txt). A memory provider temporarily failed requests for two samples; four read/archive changes awaited retry and the two conversations were still unread in the Inbox. Catch-up and refresh cleared them.
- [iOS simulator matrix](logs/ios-reader-auto-read-matrix.txt) (9 tests each on iPhone 17e, iPhone 18 Pro Max, iPhone Duo and iPad Pro 11-inch M5, iOS 27.3). Both acknowledged and queued provider outcomes were exercised with auto-read on open, the reader's Done action, background entry, refresh, fake notifier and controlled 120-second suppression window.
- [Delayed original Done diagnostic](logs/ios-late-original-done.txt) (10 tests on iPhone 17e, iOS 27.3). One original Done was held in flight until a stale row returned after advancing the test clock. Opening that row triggered only auto-read. Releasing the original request and refreshing an empty provider listing displayed the Marked done toast with the reader retained and the Inbox empty, despite exactly one Done call for the conversation. This is a controlled model reproduction of a possible pathway.
- [Physical device follow-up screenshot](screenshots/reader-followup-redacted.png) (iPhone Duo, 10:35, after reopening the app and tapping a conversation only). Opaque redaction covers the email, notification and underlying content. The Marked done/Undo toast, empty inbox background and reader controls are retained. It is unknown whether the conversation had previously been marked Done. The screenshot documents the displayed state, not the server action or initiating code path.

The exact original trigger for returning or unexpectedly disappearing unread conversations remains unconfirmed. No real account, private email, production push endpoint or physical device was used by the diagnostic tests. Test logs below are excerpts with local build paths and process IDs omitted. The Swift tests validate app-model state and fake-notifier badge values; they do not render SpringBoard or exercise both Duo postures separately. The original TestFlight build was not captured.

## Reproduce locally

**iOS**

On a clean checkout of the specified iOS revision, copy `probes/BadgeDoneInvestigationTests.swift` to `NimbraTests/` and apply `probes/ios-delayed-done-gate.patch` (a test-only gate for the follow-up case). Generate the Xcode project with `xcodegen` if needed, then run the `BadgeDoneInvestigationTests` and `LeftListingTests` suites on an iOS simulator using the project's documented test command. The controlled clock advances 121 seconds without waiting in real time.

**Core**

On a clean checkout of core v0.1.103, apply `probes/core-reproduction.patch`. The patch only adds diagnostic tests and makes `127.0.0.1:19995` enter the Gmail IMAP branch. The fixture is bound to loopback and uses dummy test accounts. Run the isolated memory provider probe:

```sh
cargo test -p nimbra-ffi investigate_auto_read_and_pending_done --locked -- --nocapture
```

For the actual provider probes, copy `probes/mock_imap.py` into a throwaway fixture directory. Generate a local test CA and TLS certificate for `127.0.0.1` according to [core's local test instructions](https://github.com/nimbra-mail/core/blob/v0.1.103/docs/testing.md), including `IP:127.0.0.1` in the server certificate's subject alternative names. Place `ca.pem`, `server.pem` and `server.key` under the fixture's `certs/`. The following commands use two shells. Set `FIXTURE` to the absolute path of the throwaway fixture directory in each.

For the normal archive control, create the fixture's `allow-retry.flag`, then start `python3 "$FIXTURE/mock_imap.py" serve`. Run:

```sh
NIMBRA_TEST_CA="$FIXTURE/certs/ca.pem" \
  NIMBRA_FIXTURE_RETRY_FLAG="$FIXTURE/allow-retry.flag" \
  NIMBRA_FIXTURE_ALL_SUCCEED=1 \
  cargo test -p nimbra-ffi investigate_gmail_imap_reader_done_on_loopback --locked -- --nocapture
```

For the stale-UID case, stop the fixture, remove the fixture's `allow-retry.flag` and start a fresh fixture with `NIMBRA_FIXTURE_STALE_UID=1 python3 "$FIXTURE/mock_imap.py" serve`. Run the same test with `NIMBRA_FIXTURE_STALE_UID=1` instead of `NIMBRA_FIXTURE_ALL_SUCCEED=1`. The test creates the retry flag at the point where manual reapplication is simulated. It is designed for these local test conditions only. Never apply the classifier change to a production build or connect this fixture to a real mailbox.
