#!/bin/bash
set -euo pipefail
source_dir="$1"
output_dir="$2"
mode="$3"
bundle="$4"
name="$5"
team="${6:-}"
mkdir -p "$output_dir"
git -C "$source_dir" archive upstream/main | tar -xf - -C "$output_dir"
if [[ "$mode" == fixed ]]; then
  git -C "$source_dir" diff upstream/main --binary | (cd "$output_dir" && git apply)
fi
python3 - "$output_dir" "$bundle" "$name" "$mode" "$team" "$(dirname "$0")/BadgeIconUITests.swift" <<'PY'
from pathlib import Path
import sys, plistlib
root = Path(sys.argv[1]); bundle, name, mode, team = sys.argv[2:6]
ui = (mode != 'device') and not team
p = root/'project.yml'; s = p.read_text().replace('bundleIdPrefix: com.riangle', 'bundleIdPrefix: uk.co.jabed')
s = s.replace('DEVELOPMENT_TEAM: 62TSR9B3L6', f'DEVELOPMENT_TEAM: "{team}"').replace('com.riangle.nimbra', bundle).replace('INFOPLIST_KEY_CFBundleDisplayName: Nimbra', f'INFOPLIST_KEY_CFBundleDisplayName: "{name}"')
s = '\n'.join(line for line in s.splitlines() if 'CODE_SIGN_ENTITLEMENTS:' not in line)+'\n'
if ui:
    s=s.replace('testTargets: [NimbraTests]','testTargets: [NimbraUITests]')
    s += f'''  NimbraUITests:
    type: bundle.ui-testing
    platform: iOS
    sources:
      - path: NimbraUITests
    dependencies:
      - target: Nimbra
    settings:
      base:
        GENERATE_INFOPLIST_FILE: YES
        PRODUCT_BUNDLE_IDENTIFIER: {bundle}.uitests
'''
    p2=root/'NimbraUITests'; p2.mkdir(exist_ok=True); test=Path(sys.argv[6]).read_text().replace('__DISPLAY_NAME__',name)
    test=test.replace('__EXPECTATION__','value.contains("6") || icon.label.contains("6")' if mode=='baseline' else '!value.contains("6") && !icon.label.contains("6")' ).replace('__EXPECTED_LABEL__','6' if mode=='baseline' else '0')
    # More specific final badge assertion: no numeric badge at all (including accidental nil if icon absent).
    if mode!='baseline':
        test=test.replace('!value.contains("6") && !icon.label.contains("6")','icon.exists && (value == "nil" || value == "Optional()" || value == "Optional(\\"\\")" || value == "Optional(0)" || value == "Optional(\\"0\\")")')
    (p2/'BadgeIconUITests.swift').write_text(test)
p.write_text(s)
p=root/'Nimbra/Info.plist'; info=plistlib.loads(p.read_bytes()); info.pop('CFBundleURLTypes',None); p.write_bytes(plistlib.dumps(info,sort_keys=False))
p=root/'Nimbra/Model/AppModel.swift'; s=p.read_text(); old='''        let accounts = spaced ? SampleData.spaced : signedIn ? SampleData.accounts : []
        let engine = SampleEngine(accounts: accounts, offline: offline, signedOut: signedOut, firstSync: firstSync)
'''; assert old in s
s=s.replace(old,'''        let account = SampleData.personal
        let accounts = signedIn ? [account] : []
        let recipient = Person(name: "Sample Recipient", email: "recipient@example.com")
        let items: [SampleData.Item] = (1...6).map { index in
            let date = Date().addingTimeInterval(-Double(index) * 60)
            let sender = Person(name: "Sample Sender \\(index)", email: "sender\\(index)@example.com")
            let message = Message(from: sender, to: [recipient], date: date, body: "Isolated badge reproduction message \\(index).", unread: true)
            let thread = MailThread(id: .init(account: account.id, thread: "badge-\\(index)"), subject: "Badge sample \\(index)", messages: [message], isUnread: true)
            return SampleData.Item(thread: thread, category: nil)
        }
        let engine = SampleEngine(accounts: accounts, items: items, offline: offline, signedOut: signedOut, firstSync: firstSync)
''',1).replace('if signedIn { app.accountID = SampleData.work.id }','if signedIn { app.accountID = SampleData.personal.id }',1); p.write_text(s)
p=root/'Nimbra/Model/SampleEngine.swift'; s=p.read_text(); old='''        var items: [SampleData.Item]
'''; assert old in s; s=s.replace(old,old+'''        // Local evidence harness: mirror the real engine's last-refreshed badge count.
        var cachedBadge: UInt32 = 6
''',1)
old='''        if Self.isInbox(mailbox) { holdFirstListing() }
        return ThreadPage(threads: try cachedThreads(accountId: accountId, mailbox: mailbox), nextPage: nil)'''; assert old in s; s=s.replace(old,'''        if Self.isInbox(mailbox) {
            holdFirstListing()
            state.withLock { $0.cachedBadge = UInt32($0.items.count { $0.thread.isUnread }) }
        }
        return ThreadPage(threads: try cachedThreads(accountId: accountId, mailbox: mailbox), nextPage: nil)''',1)
old='''        let elsewhere = preferences().badgeAllFolders ? settings.withLock { $0.unreadElsewhere.values.reduce(0, +) } : 0
        return state.withLock { state in UInt32(state.items.count { $0.thread.isUnread }) } + elsewhere'''; assert old in s; s=s.replace(old,'''        guard preferences().badge else { return 0 }
        return state.withLock { $0.cachedBadge }''',1)
p.write_text(s)
p=root/'Nimbra/App/NimbraApp.swift'; s=p.read_text(); old='''    private static func makeModel() -> AppModel {
'''; assert old in s; s=s.replace(old,old+'''        // Local evidence build: always sample mail and real system badge permission.
        if Bundle.main.bundleIdentifier == "__BUNDLE__" {
            let app = AppModel.sample()
            Task {
                if await app.notifier.permission() == .notAsked { _ = await app.notifier.requestPermission() }
                await app.loadNotificationSettings()
                await app.updateBadge()
            }
            return app
        }
'''.replace('__BUNDLE__',bundle),1)
s=s.replace('if phase == .active { countOpen() }','if phase == .active && Bundle.main.bundleIdentifier != "'+bundle+'" { countOpen() }'); p.write_text(s)
PY
(cd "$output_dir" && xcodegen >/dev/null)
