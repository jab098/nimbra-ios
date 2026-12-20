from pathlib import Path
import os, sys, subprocess
root = Path(sys.argv[1])
source = Path(sys.argv[2])
evidence = Path(sys.argv[3])
root.mkdir(parents=True, exist_ok=True)
# Archive the upstream baseline and apply the current production diff.
archive = subprocess.Popen(["git", "-C", str(source), "archive", "HEAD"], stdout=subprocess.PIPE)
subprocess.run(["tar", "-xf", "-", "-C", str(root)], stdin=archive.stdout, check=True)
assert archive.wait() == 0
diff = subprocess.check_output(["git", "-C", str(source), "diff", "HEAD", "--binary"])
if diff:
    subprocess.run(["git", "apply"], cwd=root, input=diff, check=True)
tests = root / "NimbraUITests"
tests.mkdir(exist_ok=True)
(tests / "RefreshUITests.swift").write_text((evidence / "RefreshUITests.swift").read_text())
project = root / "project.yml"
project.write_text(project.read_text().replace("testTargets: [NimbraTests]", "testTargets: [NimbraTests, NimbraUITests]") + """
  NimbraUITests:
    type: bundle.ui-testing
    platform: iOS
    sources:
      - path: NimbraUITests
    dependencies:
      - target: Nimbra
    settings:
      base:
        GENERATE_INFOPLIST_FILE: YES
        PRODUCT_BUNDLE_IDENTIFIER: com.riangle.nimbra.uitests
""")
model = root / "Nimbra/Model/AppModel.swift"
text = model.read_text()
old = "let engine = SampleEngine(accounts: accounts, offline: offline, signedOut: signedOut, firstSync: firstSync)"
assert old in text
model.write_text(text.replace(old, "let engine = SampleEngine(accounts: accounts, items: DemoLaunch.bool(\"EmptySampleInbox\") ? [] : SampleData.mail(), offline: offline, signedOut: signedOut, firstSync: firstSync)"))
# Surface a persistent count of completed actual refresh actions to the test runner.
# This instrumentation is confined to the transient sample harness.
modifier = root / "Nimbra/Design/PullToRefresh.swift"
text = modifier.read_text()
text = text.replace("@State private var phase = Phase.idle", "@State private var phase = Phase.idle\n    @State private var completedChecks = 0")
text = text.replace("        content\n            .", '        content\n            .accessibilityIdentifier("NimbraRefreshSurface")\n            .accessibilityValue(Text(verbatim: String(completedChecks)))\n            .', 1)
text = text.replace("            let new = await action()", "            let new = await action()\n            completedChecks += 1\n            print(\"NIMBRA_REFRESH_COMPLETED count=\\(completedChecks) new=\\(String(describing: new))\")")
modifier.write_text(text)

# In the integration harness, the next real sample-engine refresh can expose
# a previously unseen dummy message. The production refresh still does its work.
text = modifier.read_text()
text = text.replace("            let new = await action()", """            if DemoLaunch.bool("DeliverOnPull") { UserDefaults.standard.set(true, forKey: "Nimbra168Deliver") }
            let new = await action()""", 1)
modifier.write_text(text)

engine = root / "Nimbra/Model/SampleEngine.swift"
text = engine.read_text()
needle = "        if Self.isInbox(mailbox) { holdFirstListing() }"
assert needle in text
text = text.replace(needle, needle + """
        if DemoLaunch.bool("DeliverOnPull"), UserDefaults.standard.bool(forKey: "Nimbra168Deliver"),
           Self.isInbox(mailbox), accountId == SampleData.work.id,
           let arrival = SampleData.mail().first(where: { $0.thread.subject == "November payout" }) {
            state.withLock { state in
                if state.items.isEmpty { state.items.append(arrival) }
            }
            UserDefaults.standard.set(false, forKey: "Nimbra168Deliver")
        }""", 1)
engine.write_text(text)
app = root / "Nimbra/App/NimbraApp.swift"
text = app.read_text()
needle = '    private static func makeModel() -> AppModel {'
assert needle in text
app.write_text(text.replace(needle, needle + '\n        UserDefaults.standard.set(false, forKey: "Nimbra168Deliver")', 1))

# Observe the real scroll phase during input diagnostics on the unfolded simulator.
text = modifier.read_text()
text = text.replace("                pull = pulled", '                if pulled > 0 { NSLog("NIMBRA168_PULL %f", Double(pulled)) }\n                pull = pulled', 1)
text = text.replace("                isDragging = new == .interacting", '                NSLog("NIMBRA168_PHASE %@ -> %@", String(describing: old), String(describing: new))\n                isDragging = new == .interacting', 1)
modifier.write_text(text)

# The merged inbox refresh uses the sample engine's allInboxes entry point.
text = engine.read_text()
needle = "        let rows = try cachedAllInboxes()"
assert needle in text
text = text.replace(needle, """        if DemoLaunch.bool("DeliverOnPull"), UserDefaults.standard.bool(forKey: "Nimbra168Deliver"),
           let arrival = SampleData.mail().first(where: { $0.thread.subject == "November payout" }) {
            state.withLock { state in
                if state.items.isEmpty { state.items.append(arrival) }
            }
            UserDefaults.standard.set(false, forKey: "Nimbra168Deliver")
        }
""" + needle, 1)
engine.write_text(text)

# An optional fourth Space with no accounts lets the test distinguish it from a listed, empty inbox.
text = model.read_text()
needle = "        if spaced { engine.makeSampleSpaces() }"
assert needle in text
text = text.replace(needle, needle + """
        if spaced, DemoLaunch.bool("EmptySpaceFixture"),
           let empty = try? engine.addSpace(firstName: "Personal", name: "Empty Test", icon: nil, color: nil) {
            try? engine.switchSpace(spaceId: empty)
        }""", 1)
model.write_text(text)
