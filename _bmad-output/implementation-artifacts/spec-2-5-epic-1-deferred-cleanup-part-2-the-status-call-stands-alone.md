---
title: 'Story 2.5: Epic 1 deferred cleanup, part 2: the status call stands alone, and the small fixes'
type: 'bugfix'
created: '2026-12-02'
status: 'done'
baseline_revision: '65aa9431b3541e3653f3098a1d2d10ae95b4b060'
baseline_commit: '65aa9431b3541e3653f3098a1d2d10ae95b4b060'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-retro-2026-12-03.md'
warnings: [oversized, multiple-goals]
deferred: []
---

<intent-contract>

## Intent

**Problem:** The status call, the screen's two-second heartbeat, goes through the router's full context load (manifest read and settings query) and a Python plug-in scan on every call, so one broken plug-in file or a missing manifest copy puts every screen into the no-answer state (R-7, A-11). Six small Epic 1 findings remain: stale Python modules in a long-lived process (R-8), two manifest readers that disagree (R-13), a 200 `index.html` for any missing screen file (R-14), stale files left in `load/` (R-16), a plug-in id the scan lists but the figure reader refuses (R-18), and a state version read after the payload (R-19).

**Approach:** The installer records the plug-in features when its scan passes, and the status call reads that record together with the live area prefixes. The status call's envelope comes from a context that holds only the recorded dataset, as-of date and state version. Every context reads the state version first, and the envelope takes it from the context. The six small findings each get a narrow fix. The status contract shape is unchanged.

## Boundaries & Constraints

**Always:** `contract/status.json`, `contract/common.json` and the status payload's eight keys stay exactly as they are (the screen in `web/` reads them unchanged). Every pinned line in `ci/seams.txt` keeps its text: `Area.Context()`, `Area.Reply(data)`, `Envelope.Wrap(data, context)`, `Bridge.Features()`, `Bridge.Plugins(.list)`, `plugins.FIGURE_NAME` and the `_check reads ...` lines. Areas other than status keep the full context load, and a load failure still answers `internal` with exactly `{code, message}`. A broken plug-in still stops an install or reload with the message that names its module (`Installer.CheckPlugins`). Restart-after-copy stays as AD-1 states it. Every new test creates and removes its own state and passes on a fresh environment, in either order. Non-ASCII in code is written as escapes (Rule 14).

**Never:** Do not change `web/**`, `demo/**`, `contract/**` or `ci/seams.txt`. Do not reload or evict a module in a running process (AD-1, E-28). No new dependency. Do not run `Install`, `Record` or an install case on slot A.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| R-7 broken plug-in | Installed stack. A plug-in file with STEP "0" and no `detect` is written into the instance's `python/ocudocket/warnings/` | `GET /v1/status` answers 200. The envelope validates against `contract/status.json`, and `features` equals its value before the file was written | none |
| R-7 missing manifest | The installed dataset's `manifest.json` copy is moved away | `GET /v1/status` answers 200 with the recorded `asOf` and `dataset`. A route of any other area answers 500 with exactly `{"code":"internal","message":...}` | the other areas keep the one error shape |
| R-7 steps re-recorded | `^OcuDocket.Config("steps")` changed, then `Bridge.RecordFeatures()` run | The status features follow the new steps. Before `RecordFeatures` runs, they stay as last recorded | none |
| R-8 (ruled: option A) | A process that has imported `ocudocket` calls the bridge after the install stamp changed | `Bridge.Call/Tool/Plugins` return an error status saying the Python packages were copied after this process loaded them and the instance must be restarted. A new process runs normally | no module is reloaded |
| R-13 entry table | Each case of the shared table `ManifestEntryCases` | `Dataset.IsEntry` and `manifest.is_entry` both give the case's `usable` value. Rows must be a JSON integer of 0 or more, written without a fraction or exponent: `true`, `"12"`, `-1`, `1.5`, `3.0`, `1e2`, `null` and a missing value are refused. Table is `SC_Data.` + an ASCII letter + ASCII letters or digits | none |
| R-14 missing file | `GET /ocudocket/sign-in.json` with no such file, `/x.js`, `/old-ABCDEFGH.js`, `/../secret.txt` | 404, an empty body, `Cache-Control: no-store`, nosniff and the three security headers | never a file outside the folder |
| R-14 route-like path | `/`, `/a/b/c`, `/sub/`, `/a.b/`, `/../MARKER` | 200 `index.html`, as today | none |
| R-16 dropped file | `load/` holds `old.csv`, which the new manifest does not list, and the fetch succeeds | `old.csv` is gone. Every listed file is written | on a fetch or hash problem `load/` is left as it was |
| R-18 naming | On-step module `zz__x`, `zz_`, `Zz` | The scan raises `PluginError` naming the module. Every id the scan lists is accepted by `expected.read` | none |
| R-19 order | An area route that moves the state version while it builds its payload | The envelope's `stateVersion` is the version from before the route ran. In the status answer, `data.stateVersion` equals the envelope's | none |

</intent-contract>

## Code Map

- `src/OcuDocket/Api/Router.cls` -- `OnPreDispatch` L25-L47 loads `Context.Load` for every area (L31-L32). The status branch goes here.
- `src/OcuDocket/Api/Area.cls` -- `Context()` L25-L31 (direct-call path, which does a full load), `Reply` L36-L41 (wraps after the payload is built). Signatures pinned.
- `src/OcuDocket/Api/Status.cls` -- `Get` L27-L39 reads `StateVersion.Current()` itself (L30). `Features` L42-L58 is the union of `Area.Prefixes()` and `Bridge.Features()`.
- `src/OcuDocket/Api/Envelope.cls` -- `Wrap` L7-L16 reads `StateVersion.Current()` at L13. Pinned signature and key order.
- `src/OcuDocket/Core/Context.cls` -- `Load` L22-L29, `Reload` L35-L53 (manifest and settings). This is the sibling for `Recorded()`.
- `src/OcuDocket/Core/Config.cls` -- `RecordFullName`/`FullName` (from L232) are the sibling pattern for an install-time record in `^OcuDocket.Config`. `AsOf()` and `Dataset()` (L46, L97) read the record first.
- `src/OcuDocket/Rules/Bridge.cls` -- `Features` L54-L64 scans and throws. `Invoke` L95-L125 clears the finder caches only (R-8).
- `src/OcuDocket/Ops/Installer.cls` -- `Install` L124-L178 calls `CheckPlugins` (L139, L337-L342) after `Config.Record()` (L130).
- `src/OcuDocket/Api/ScreenFiles.cls` -- `Serve` L52-L78, where L60-L61 falls back to the index for every unresolved path. `Answer` L82-L93 is the empty-body answer.
- `src/OcuDocket/Product/Dataset.cls` -- `IsEntry` L107-L114 uses `1A.AN` and `%GetTypeOf("rows")="number"`.
- `python/ocudocket_io/manifest.py` -- `TABLE` L6 is letters only, and `isinstance(rows, int)` L33 accepts a boolean.
- `python/ocudocket/plugins.py` -- `scan` L86-L96 lists `name.replace("_","-")` with no name rule. `_check` L69-L83.
- `python/ocudocket_io/expected.py` -- `read` L79-L81: the owner must match `NAME` (the figure-name rule).
- `python/ocudocket_io/dataset_fetch.py` -- `fetch` L210-L214 writes `load/` over what is there.
- Tests to extend: `src/OcuDocket/Test/Api/{StatusTest,EnvelopeTest,AreaTest,ScreenFilesTest}.cls`, `src/OcuDocket/Test/Core/ContextTest.cls` (L144-L158 expects the status call to answer `internal` with a missing manifest, so it must change), `src/OcuDocket/Test/Rules/BridgeTest.cls`, `src/OcuDocket/Test/Product/DatasetTest.cls` (`TestAManifestNeedsCompleteEntries` L216), `python/tests/{test_readers,test_plugins,test_expected,test_dataset_fetch}.py`, `ci/tier2/status.test.sh`, `ci/install-tier.sh` (`--rules` steps rows L1658-L1671; `--screen` deep paths L2802 and stale rows L2887-L2899).
- Read only: `contract/status.json`, `web/src/app/shell/frame.ts` (`POLL_MS` 2000), `web/src/app/shell/shell-api.ts` L133-L139 (`readFile` already maps any failure to null).

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Core/Context.cls` -- add `Property StateVersion`, read by `Load` before anything else (`Reload` leaves it). Add `ClassMethod Recorded() As OcuDocket.Core.Context`: the state version, then `Config.Dataset()` and `Config.AsOf()`, with no manifest read and no settings query; the horizon is empty and the settings are `{}`. -- R-19, R-7
- `src/OcuDocket/Api/Envelope.cls` -- `Wrap` takes `stateVersion` from `context.StateVersion`, and falls back to `StateVersion.Current()` only for a context that holds none. -- R-19 (DW-72)
- `src/OcuDocket/Api/Area.cls` -- add `Parameter FullContext As BOOLEAN = 1;`. `Context()` with no request context loads `Recorded()` when the calling class's `FullContext` is 0. Confirm on slot A that an inherited class method reads the subclass's parameter value. -- R-7
- `src/OcuDocket/Api/Router.cls` -- when `$Parameter(area, "FullContext")` is 0, hold `Context.Recorded()` instead of loading. Every other area keeps the full load and its `internal` answer. -- R-7
- `src/OcuDocket/Api/Status.cls` -- `Parameter FullContext = 0;`. `Get` sets `stateVersion` from `..Context().StateVersion`. `Features` keeps the union of `Area.Prefixes()` (live) and `Bridge.Features()` (now the record). -- R-7, R-19
- `src/OcuDocket/Core/Config.cls` -- add `RecordPluginFeatures(features As %DynamicArray)` and `PluginFeatures() As %DynamicArray` (`^OcuDocket.Config("pluginFeatures")`, JSON text; an empty array when the node is missing or unreadable). -- R-7
- `src/OcuDocket/Rules/Bridge.cls` -- add `RecordFeatures() As %Status`: run `Plugins`, then record the ids plus `soft-goods` (the logic that `Features` holds now). `Features()` returns `Config.PluginFeatures()`: it never scans and never throws. Fix the doc comments. -- R-7 (DW-71 is unaffected)
- `src/OcuDocket/Ops/Installer.cls` -- `CheckPlugins` calls `Bridge.RecordFeatures()` in place of `Plugins`, with the same `PluginMessage` on failure. Update the `Install` doc comment. -- R-7
- R-8 (DW-66): lead ruling 2026-12-03, option A (see Design Notes): in `Installer.Install`, set `^OcuDocket.Config("pythonStamp")` to `Clock.Now()` as the first step. `Bridge.Run` passes that stamp to `Invoke`. The first `Invoke` in a process that imports `ocudocket` keeps the stamp on the package. When the package was already imported under another stamp, the call answers `{"ok": false}` with a plain error: the Python packages were copied after this process loaded them, and the instance must be restarted. Nothing is reloaded.
- `src/OcuDocket/Api/ScreenFiles.cls` -- in `Serve`, when `Resolve` gives "" and the path's last segment (after the last `/`) contains a `.`, call `Answer("404 Not Found", "no-store")`. Any other path still answers `index.html`. Update the class doc. -- R-14 (DW-68)
- `python/ocudocket_io/manifest.py` -- add `is_entry(entry)`: `file` is a str, `table` fully matches `^SC_Data\.[A-Za-z][A-Za-z0-9]*$`, `rows` is an `int` and not a `bool` and is 0 or more, and `loader` is in `LOADERS`. `load` uses it. `src/OcuDocket/Product/Dataset.cls` `IsEntry` -- `$Match(entry.table, "SC_Data\.[A-Za-z][A-Za-z0-9]*")`, and rows of type number whose `%Get("rows",,"json")` text matches `1.N`. Measured on slot A: that call returns the source text, `3.0` for 3.0. -- R-13 (DW-67)
- `src/OcuDocket/Test/Product/DatasetTest.cls` -- add `XData ManifestEntryCases [ MimeType = application/json ]`, a JSON array of `{"case", "entry", "usable"}` that covers every row value and table form in the matrix: a complete entry, extra `path`/`sha256` keys, `SC_Data.Supply2`, `SC_Data.2x`, `SC_Data.`, `SC_Data.A_B`, `SC_Data.Café`, `Other.Thing`, a lowercase loader, a missing loader, a missing file, a numeric file, and an entry that is not an object. Add a test that runs `IsEntry` on every case. `python/tests/test_readers.py` -- add a test that reads that XData block from the `.cls` source and runs `manifest.is_entry` on every case. -- R-13 (DW-67)
- `python/ocudocket_io/dataset_fetch.py` -- after `load/` is written, remove every regular file directly in `load/` that no manifest entry names. A removal error is a `fetch` problem, and it never raises. `python/tests/test_dataset_fetch.py` -- a stale `load/old.csv` is gone after a successful fetch and still there after a hash problem. -- R-16 (DW-70)
- `python/ocudocket/plugins.py` -- add `PLUGIN_ID = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")`. `_check` raises `PluginError(full_name, ...)` when `name.replace("_","-")` does not match it. `python/ocudocket_io/expected.py` `read` checks owners with `plugins.PLUGIN_ID`. Tests: `test_plugins.py` (an on-step `zz__x`, `zz_` or `Zz` is refused with its module name; an off-step one is not listed), and `test_expected.py` (every id that a temporary-package scan lists passes `read`). -- R-18 (DW-71)
- `src/OcuDocket/Test/Api/{StatusTest,EnvelopeTest,AreaTest}.cls`, `src/OcuDocket/Test/Core/{ContextTest,ConfigTest}.cls`, `src/OcuDocket/Test/Rules/BridgeTest.cls` -- pin the matrix rows R-7, R-19 and R-8 (the last after the ruling):
  - Envelope: a context holding `7-3` wraps `7-3` whatever `Current()` gives.
  - AreaTest: a probe route that calls `Store.State.Moved()` answers the version from before it (save and restore `^OcuDocket.State`).
  - ContextTest: with an unreadable manifest, `/v1/status` answers 200 and the test area's route answers `internal`.
  - StatusTest: `Get()` works with no dataset. Features come from the record (save and restore `^OcuDocket.Config`).
  - ConfigTest: `PluginFeatures` read and write, and its empty default.
- `ci/tier2/status.test.sh` -- add row 3. With an SC session, write the broken plug-in file into `$SYSTEM.Util.ManagerDirectory()_"python/ocudocket/warnings/"` and move the dataset's `manifest.json` copy aside. Then: the status call answers 200, validates, and its features equal row 1's; `zz-status/ping` (made again for the row) answers 500 with exactly `{code, message}`. The existing cleanup removes the file, puts the manifest back and restores. -- R-7 (AC tier 2 pin)
- `ci/install-tier.sh` -- `--rules`: after each `Set ^OcuDocket.Config("steps")=...`, run `Do ##class(OcuDocket.Rules.Bridge).RecordFeatures()` in the same session, and add one row: before that call, the features are unchanged. `--screen`: `/x.js` moves from the deep-path list to a 404 row. The stale extras answer 404 with an empty body and the security headers. Update the header comment. -- R-7, R-14

**Acceptance Criteria:**
- Given an installed throwaway stack with a broken plug-in file and the manifest copy moved aside, when the status call is read, then it answers 200 with an envelope that validates against `contract/status.json`, while another area answers `internal` in the one error shape (pinned by `ci/tier2/status.test.sh` row 3).
- Given the install-tier `--rules` and `--screen` modes and `ci/tier.sh 2`, when each runs on a fresh tree, then every check passes with the updated rows.
- Given the shared `ManifestEntryCases` table, when both readers' tests run, then each case gives the same `usable` value in Python and in ObjectScript.
- Given the six ledger entries DW-66, DW-67, DW-68, DW-70, DW-71 and DW-72, when the story is done, then each is closed by the task that cites it (DW-66 per the lead's ruling).

### Review Findings

Code review, 2026-12-03 (first review; full-opus tier; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). Measured outside the layers: `ci/static-checks.sh` exits 1 on the tree under review (`ci/clock.py` AD-3 (a): `BridgeTest.cls` L72, L118 and L119 read `$ZHorolog`); on slot A, which has no copied packages, `Installer.CheckPlugins()` answers "a plug-in breaks its contract.  failed: ModuleNotFoundError ..." and names no function; `Dataset.IsEntry([])` and a manifest whose files hold `[]` both answer 0; a recorded feature `"9"` stays a JSON string in `Status.Features()`. The earlier triage row "each tier 2 class runs in its own process" is wrong: `ci/tier.sh` runs every class in one session (DW-85). After the patches: `ci/static-checks.sh` passes (the clock check included); `ci/tests/python-unit.test.sh` passes (118 tests); slot A, after loading and compiling the nine changed classes: `DatasetTest` 21 of 21 and `StatusTest` 13 of 13; on fresh trees `ci/tier.sh 2` passes (34 classes, 261 methods, `status_fails=0`) and `ci/install-tier.sh --rules` passes with the new reload `stamp:` row; `--screen` passed every row but the six the 404 mutation targets, on a tree holding every other patch; `tier-checks`, `addendum`, `tier`, `instance-changed` and `package-files` tests pass; `ci/stack.sh ls` lists no stack afterward. In one tier 2 run on a mutated tree, `DataApiTest`, which runs before `BridgeTest` and never calls the bridge, also failed once: the license-unit flake recorded on DW-25 (occurrence appended).

- [x] [Review][Patch] (high, AD-3, Rule 6) The QA test reads the clock with `$ZHorolog`, so `ci/clock.py` and `ci/static-checks.sh` fail, and its wait never ends across midnight [src/OcuDocket/Test/Rules/BridgeTest.cls:72,118] — the run tag is `$Job` plus a process-private counter, and `WaitFor` counts polls of 0.1 s (the `AfterInstallTest` pattern); `ci/clock.py` and `ci/static-checks.sh` pass.
- [x] [Review][Patch] (med, Rule 19) Nothing executed shows that a repeat install moves the Python stamp: making `Install` record it only when none exists brings DW-66 back with every test green [ci/install-tier.sh --rules reload; src/OcuDocket/Ops/Installer.cls:131] — `--rules` reads the stamp after the reload and requires a stamp other than the first install's (row `stamp: the reload's install recorded a new Python stamp`); mutation below.
- [x] [Review][Patch] (low) `Bridge.Invoke` imports `ocudocket` before `where` is set, so a failed import in `plugins` or `tool` mode names no function, against the method's doc [src/OcuDocket/Rules/Bridge.cls:114] — `where` is set for each mode before the import; measured on slot A: "ocudocket.plugins:scan failed: ..." and "ocudocket_tools.zz_tool:main failed: ...".
- [x] [Review][Patch] (low) A module file with a hyphen (`zz-x.py`, which `pkgutil` lists and imports) passes the plug-in id rule, against the rule's own message and the snake_case convention, and can share an id with `zz_x.py`; the name is checked only after the module ran [python/ocudocket/plugins.py:_check] — `_check` refuses a name holding `-` and checks the name before the import; `test_plugins` adds `zz-x`, red before the change.
- [x] [Review][Patch] (low) `ManifestEntryCases` has no list entry and no null entry, where the two readers take different paths [src/OcuDocket/Test/Product/DatasetTest.cls ManifestEntryCases] — two cases added (a list, null); `DatasetTest` 21 of 21 on slot A, `test_readers` green.
- [x] [Review][Patch] (low, Rule 19) The symbolic-link test links to a file that does not exist, so `isfile` already refuses it and the test passes without the `islink` guard [python/tests/test_dataset_fetch.py:162] — the link points at a real file, and the test checks that both stay; removing `and not os.path.islink(stale)` turns it red.
- [x] [Review][Patch] (low, Rule 19) "RecordFeatures is refused, and records nothing" is a message, not an assertion [src/OcuDocket/Test/Rules/BridgeTest.cls:58] — a sentinel record `["zz-kept"]` is written before the refused call and must still be there; mutation below.
- [x] [Review][Patch] (low, Rule 19) The no-plug-in-id breach cases share one folder, so the `zz_` case also passes on `zz__x`'s leftover message [python/tests/test_plugins.py:136] — each case removes its module file.
- [x] [Review][Patch] (low, Rule 19, Rule 2) AreaTest's move test puts `^OcuDocket.State` back in line, so an error in the dispatch leaves the change number moved; the class's per-test hooks already restore `^OcuDocket.Config` [src/OcuDocket/Test/Api/AreaTest.cls:146] — the per-test hooks save and restore `^OcuDocket.State` beside `^OcuDocket.Config`; the test no longer restores in line.
- [x] [Review][Patch] (low) `status.test.sh` reads row 1's answer as JSON in every row, so a bad row 1 turns rows 2 and 3 into a traceback [ci/tier2/status.test.sh:108] — row 1's answer is read only for row 3.
- [x] [Review][Patch] (low) An area whose `FullContext` is empty gets the recorded context; only 0 should opt out of the full load (the safe default) [src/OcuDocket/Api/Router.cls:32; src/OcuDocket/Api/Area.cls:32] — the router and `Area.Context()` hold the recorded context only for `FullContext = 0`.
- [x] [Review][Patch] (low) Comments not updated with the change: the `--rules` header (no `stamp:` rows), the `--screen` header and two of its comments (traversal and stale paths still "index.html"), `ScreenFiles.Serve` and the class doc's "folder path", `Area.Reply` (no state version), the `Context` class doc and `Reload` ("four fields"), `Context.Recorded` and the router ("reads no manifest", but `Config.AsOf()` reads it before an install records the date), the `dataset_fetch` module doc (only files directly in `load/`), the `ContextTest` recorded-context test doc [ci/install-tier.sh; src/OcuDocket/Api/{ScreenFiles,Area,Router}.cls; src/OcuDocket/Core/Context.cls; python/ocudocket_io/dataset_fetch.py; src/OcuDocket/Test/Core/ContextTest.cls] — each comment now says what the code does.
- [x] [Review][Patch] (low, Rule 19) AC 2's install-tier rows (`--rules` "stay as last recorded", `--screen` missing-file rows) had no `mutation:` line [spec ## Verification] — mutation lines recorded below (`--rules` and `--screen` runs on mutated trees).
- [x] [Review][Defer] (med) A repeat install in a process that already used the bridge is refused with the restart text, under `PluginMessage` ("a plug-in breaks its contract") when the plan loads nothing; a `zpm "load"` retried in the same terminal after a fetch failure meets it [src/OcuDocket/Ops/Installer.cls:131; src/OcuDocket/Rules/Bridge.cls] — deferred: DW-84, decision-pending (a product call; under the ruling and the spec's `Clock.Now()` stamp the refusal is AD-1's; the options are in the entry).
- [x] [Review][Defer] (med) tier 2 runs every class in one session, so the first bridge call fixes the process's Python stamp for every later class; `BridgeTest` is green only because no earlier class reaches the bridge [ci/tier.sh:172-190] — deferred: DW-85, routed to Story 2.1 (in-epic; the first story whose ObjectScript tests reach the bridge).
- [x] [Review][Defer] (low) `ci/dataset.py` holds a third copy of the entry rule, which accepts rows below 0 and any table text [ci/dataset.py:104-108] — deferred: DW-86, wontfix-accepted (pre-existing, out of footprint).
- [x] [Review][Defer] (low) The R-8 restart refusal reaches an API caller only as `internal`, and no log keeps its text [src/OcuDocket/Api/ErrorWriter.cls] — deferred: DW-87, wontfix-accepted (no area calls the bridge per request yet).

Rejected:
- The stamp is written after IPM copied the files and inside its transaction, so a process can import in that window, and a failed repeat's rollback puts the old stamp back (acceptance-auditor): low; no API path calls the bridge today and the Docker path restarts; real when an area calls the bridge per request during an IPM repeat install of changed Python files.
- AD-3: the status context holds no horizon and no settings (acceptance-auditor): by design; the AC (A-11) requires the status call to stand apart from the full load, Design Notes record it, and AD-3's "one context per request" holds. The lead may add a clarifying sentence to AD-3 (Rule 20).
- AD-14: plug-in features are the install's record while area prefixes stay live (acceptance-auditor): false on every supported path; a step reaches an instance only through an install or `ci/stack.sh reload` (AD-17), and both record the features.
- A failed stale-file removal is reported as "could not be fetched from ." (acceptance-auditor, blind-hunter, edge-case-hunter, verification-gap): low and not reachable in practice; the listed files were just written into `load/`, so the folder is writable and removing a regular file in it succeeds; real with a sticky `load/` holding another user's file, or an immutable file.
- `Status.Get` has no fallback for a context without a state version (acceptance-auditor, blind-hunter, edge-case-hunter): low; the router and `Area.Context()` always hold a context made by `Load` or `Recorded`; real when a caller sets `%ocuContext` to a `%New()` context and calls the status area.
- AC 4's ledger entries are still routed, and the QA test is uncommitted (acceptance-auditor): false as defects; the lead's `ledger_adjudicated` step closes them, and QA may not commit.
- An all-digit plug-in id is pushed as a JSON number (blind-hunter): false; measured on slot A, it stays a string. Its sort place ahead of the text ids is cosmetic and needs a module named only with digits.
- The state version is read before the router's `Try`, and `Recorded()` has no `Try` (blind-hunter): low; `StateVersion.Current()` reads a file inside a `Try` and a global with `$Get`, and `Recorded()` reads `$Get` values and `ManifestAsOf`, which answers a status; real with a `<PROTECT>` on `^OcuDocket.State` or `^OcuDocket.Config` for the API's account.
- Row 3 has no positive control for `zz-status/ping` (blind-hunter): low; the row checks that the area compiled, and `ContextTest.TestTheRouterRefusesARouteThatNeverAsksForTheContextWhenTheLoadFails` pins the same rule with a positive control.
- Two installs in one second share a stamp (edge-case-hunter): by design; the spec fixes the stamp as `Clock.Now()`, and its residual risks record it.
- A concurrent fetch into the same target loses its `.part` file (edge-case-hunter): low; one installer runs at a time; real with two installs on one instance at once.
- A repeat install that fails between `Config.Record` and `CheckPlugins` outside a transaction leaves the old features beside the new steps (edge-case-hunter): low; IPM and the Docker path run the installer inside IPM's transaction; real only for a hand-run `Install()`.
- A process that imported the packages under a bridge from before this story takes the new stamp (edge-case-hunter): low; no build before this story was released, and the Docker path restarts; real for an in-place IPM upgrade from such a build with live processes.
- Assertions that cannot fail on their own (`StatusTest` L154, `BridgeTest` L28, two `test_expected` empty-list checks) (verification-gap): low; each is a corroborating check, and each behavior has a sibling test with a recorded mutation.

## Spec Change Log

- 2026-12-03, plan intent gap (round 1 of 3): Story 2.5's R-8 AC asked a long-lived process to run new plug-in code, which AD-1 forbids (no in-process reload, E-28). Lead ruling (decide, comply first): option A, a process that imported the packages before the latest install refuses with a plain restart error; nothing reloads. epics.md AC amended. Status set ready-for-dev by the lead (the rest of the plan was complete).

## Review Triage Log

### 2026-12-03 — Review pass
- verdicts: 23 findings (the four layers' raw findings, grouped by shared root cause; each row keeps its members) — high 0, medium 4, low 14, false 4, maybe-false 1
- findings:
  - `[medium]` `patch` Blind/EdgeCase/VerificationGap: a failed stale-file removal in `dataset_fetch.fetch` names the last manifest entry, not the stale file — the removal now has its own handler that names the stale file; a test makes `os.remove` fail and a second pins that a symbolic link is left alone.
  - `[medium]` `patch` VerificationGap: `Status.Get` taking `data.stateVersion` from the context had no test that could fail (a stable state made both reads equal) — added `StatusTest.TestGetSaysTheStateVersionOfTheRequestContext`; mutation recorded below.
  - `[medium]` `patch` VerificationGap: nothing executed shows `Install` records the Python stamp (only a source-order check) — added a `stamp:` row to `ci/install-tier.sh --rules`; mutation recorded below.
  - `[medium]` `patch` EdgeCase: a recorded features list with null, object, array, empty or number elements made `Status.Features` throw although `Features()` never throws — `Config.PluginFeatures` keeps only non-empty text entries; `ConfigTest` pins it.
  - `[low]` `patch` Blind/EdgeCase: `rows` written `-0` was usable in Python and refused in ObjectScript — `Dataset.IsEntry` accepts the text `-0`; three cases added to `ManifestEntryCases` (`-0`, `1E2`, a table name ending in a new line).
  - `[low]` `patch` VerificationGap: `EnvelopeTest.TestWrapTakesTheStateVersionFromTheContext` assumed the instance is not at `7-3` — it picks a version that differs from `Current()`.
  - `[low]` `reject` Blind/EdgeCase/IntentAlignment (the stamp is the clock to the second, so two installs in one second share a stamp) — the spec fixes the stamp as `Clock.Now()` (task R-8); a process that loaded the packages in the same second as the next copy is not a case a person reaches; the residual risk is recorded under Auto Run Result.
  - `[low]` `reject` EdgeCase (a caller's rollback of `Install` reverts the stamp) — a rollback reverts every record the install made, and the packages are copied again by the next install; no user-reachable stale answer.
  - `[low]` `reject` EdgeCase (a package imported outside the bridge before the stamp changed is stamped with the new stamp) — the bridge is the only importer in the process, and the status call, the only heartbeat path, never calls the bridge.
  - `[low]` `reject` EdgeCase (a case-insensitive file system with a stale `Alpha.csv` beside a listed `alpha.csv`) — the instance runs Linux; not reachable.
  - `[low]` `reject` Blind/EdgeCase (a missing script with its dot percent-encoded, `/x%2ejs`, answers the index) — `Resolve` refuses `%`, so no file outside the folder is read; the answer is today's behavior for a name no hashed build emits.
  - `[low]` `reject` Blind/EdgeCase (a real folder with a dot in its name requested without a trailing slash answers 404) — decided in-stage: routes are hash routes (AD-18), the web build has no such folder; spec-bound.
  - `[false]` `reject` Blind (the `Bridge.Features` doc says a reload records the features, but no code does) — a reload is the installer run again, and `Install` calls `CheckPlugins`, which calls `RecordFeatures`.
  - `[false]` `reject` Blind (`Envelope.Wrap` reports the pre-route version, so a command's answer carries the old version) — the R-19 row of the matrix states this order.
  - `[false]` `reject` Blind (`Context.Recorded` leaves horizon and settings empty without a guard) — the `FullContext` parameter doc and the `Context.Recorded` doc state it; only the status area sets it.
  - `[false]` `reject` EdgeCase (`Recorded()` reads a manifest when the as-of record is empty) — `Config.AsOf()` falls back to the manifest only before an install recorded the date; the status call on an installed stack reads the record.
  - `[low]` `reject` VerificationGap (the install-tier rows have no recorded mutation) — the behaviors they check have their own mutation lines below (ScreenFilesTest, status.test.sh row 3, ContextTest, BridgeTest); the install-tier rows corroborate them; one mutation (the stamp row) is recorded because it is that row's only pin.
  - `[low]` `reject` VerificationGap (two `test_expected` assertions pass with the old `NAME` rule or on an empty list) — the second test goes red on `zz--x` when the name rule is removed (mutation recorded); the first is a corroborating positive case.
  - `[low]` `reject` VerificationGap (`ConfigTest` stamp test restates the method body; `BridgeTest.TestThePackageShipsNoPlugIn` equals the default) — each has a format or write-observing sibling (`TestFeaturesReadTheRecordAndOnlyRecordFeaturesScans`) that can fail.
  - `[maybe-false]` `reject` VerificationGap (`BridgeTest` depends on Python process state) — each `iris_execute_tests` call and each tier 2 class runs in its own process; the class passed in tier 2 (260 methods, 0 failures) and on a fresh stack.
  - `[low]` `reject` Blind (`BridgeTest.OnAfterOneTest` kills and merges all of `^OcuDocket.Config`) — the same pattern the sibling test classes use, on a throwaway stack in tier 2; not a product defect.
  - `[low]` `reject` Blind (the `_check` error text and the id grammar in several places; the check could run before the import; a header comment is long) — the message names the module, the grammar is defined once in `plugins.PLUGIN_ID`, and the check order matches the other contract checks; cosmetic.
  - `[low]` `reject` Blind/VerificationGap (tier row 3 omits a corrupt record and an unreadable settings table) — both are unit-tested (`ConfigTest`, `ContextTest`); the row pins the AC's two named failures.
  - Intent Alignment (descriptive, 1 report): the diff implements the "Approach" reading of every item; its gaps are the tier-surface items named above (long-lived second process, reload path), each covered by a row or ruled by-design; nothing prescribes new work.

## Design Notes

**Ruled (lead, 2026-12-03, decide: comply with AD-1, doctrine U7 step 1): option A.** The epics.md AC for R-8 is amended to match ([AMENDED 2026-12-03]). Background: The story's R-8 AC says "a long-lived process ... runs the new code, not a module imported before the copy". AD-1's Rule says: "After the Python packages change on an instance, the instance is restarted. Nothing reloads a module in a running process (E-28)". Addendum E-28 records that a reload inside the process did not reliably pick up the new file. Making a running process run new code means evicting or reloading modules, which AD-1 forbids. The options:
- (A, recommended) Amend the AC to AD-1: the bridge never runs code imported before the latest copy. It refuses with a plain "restart the instance" error, and nothing reloads. This is the safe default: a silent stale answer becomes a visible error, about 30 lines plus a BridgeTest row.
- (B) Amend AD-1 to allow evicting `ocudocket*` from `sys.modules`. This is a veto item and needs E-28 measured again.
- (C) Close DW-66 `by-design` under AD-1 and drop the R-8 AC line. This is the smallest option, but it drops an AC.

**Decided in-stage (R-7 design):**
- Features recorded at install, chosen over "the scan's failure in its own field". It keeps the contract shape unchanged (no new field, so `web/` and the screen need nothing). It removes the per-call Python scan that A-11 names, and AD-14's "features of the loaded plug-ins" is what the passing install scan saw. Area prefixes stay live because they are a cheap ObjectScript subclass query, and `ci/tier2/status.test.sh` row 2 adds an area at run time.
- The record is one new node, `^OcuDocket.Config("pluginFeatures")`, beside the other install-time values. It is not a table or a custom object, and a restore brings it back with the saved copy. This is flagged for the lead's veto window ("how stored data is kept").
- The status call's context holds only the recorded dataset, as-of date and state version, and it never fails on a missing manifest. AD-3's "one context per request" still holds: one context, holding just what the status call reads.

**Decided in-stage (others):** R-13 rows must be "a JSON integer of 0 or more, with no fraction or exponent". This is the stricter rule of the two readers, and the supplied manifest meets it. R-14 uses "the last segment has a dot", because routes are hash routes (AD-18), so no real deep link reaches the server with an extension. R-16 removes files only after a successful fetch. R-18 checks names in `_check`, on the on-step modules only, as the other contract checks do. R-19 puts the version on the context, which the router loads before any area runs, so no pinned signature changes.

**Decided in-stage (implementation):**
- The Python stamp is kept on the `ocudocket` package as the attribute `bridge_stamp`. `Bridge.Invoke` imports `ocudocket` first (the only package the bridge checks; `ocudocket_io` imports it, so every bridge call passes the check first), keeps the stamp when the package has none, and refuses with a plain restart message when it differs. A package that was imported with no stamp at all (a process that imported it other than through the bridge) takes the stamp of its first bridge call. `Config.RecordPythonStamp`/`PythonStamp` hold the node `^OcuDocket.Config("pythonStamp")`, and the stamp is the clock's instant, to the second.
- `Area.Context()` reads `..#FullContext`. Measured on slot A: `Status.Context()` called directly returns the recorded context (no manifest on that slot, so a full load would fail), so an inherited class method reads the subclass's parameter value.
- `Config.PluginFeatures()` reads a stored text that is not a JSON array as an empty list.
- R-14: a path whose last segment holds a dot and names no file answers 404 (HEAD too). `/../secret.txt` and the other traversal paths that end in a file name are now 404 in `ScreenFilesTest` and in the install-tier `--screen` rows; traversal paths whose last segment has no dot still answer the index.
- R-16: a symbolic link in `load/` is left alone (only regular files are removed), as are folders.
- R-18: `_check` raises when the module name written with hyphens is not a plug-in id (`PLUGIN_ID`), before the KIND comparison, so a module such as `zz__x` is refused whatever its KIND says.
- `ci/tier2/status.test.sh` row 3 restores the stack and removes the test area first, so its features equal row 1's; it reads the status call, then makes the area again for the `zz-status/ping` check.
- `TestTheRouterRefusesARouteThatNeverAsksForTheContextWhenTheLoadFails` is unchanged. `ContextTest.TestAContextThatCannotBeLoadedIsAnsweredInternal` is renamed `...ExceptForTheStatusCall` and now expects 200 for the status call and `internal` for the test area.

**Rule 2 (extend, don't copy):** `Context.Recorded()` extends `Context.Load` (the same Config reads). `Config.RecordPluginFeatures`/`PluginFeatures` follow `RecordFullName`/`FullName`. `Bridge.RecordFeatures` takes over the body of today's `Features`. The entry rule stays in two places (`Dataset.IsEntry`, `manifest.is_entry`) because ObjectScript and Python cannot share code. One case table both tests read replaces a shared implementation, which is what the AC asks for.

**ADs:** AD-1 (R-8, purity of `ocudocket`), AD-2 (plug-ins by convention), AD-3 (context), AD-12 (install steps; a restore brings the record back), AD-14 (envelope, state version, status features; contract unchanged), AD-17 (installer safe to repeat), AD-18 (hash routes, screen served by the instance), AD-21 (expected-file owners), AD-22 (tiers), AD-23 (steps; seams).

**Integration ACs (Rule 1):** no new service. The consumer row is the screen's heartbeat path: `ci/tier2/status.test.sh` row 3 reads the status call over HTTP on a real stack. Consumes: Story 1.2 (router, error writer), 1.8 (polling), 1.10 (bridge, scan), 1.15 (status call). Consumed-by: Story 2.4 (new areas use `Area.Reply`/`Envelope.Wrap` with the R-19 order) and the Epic 18 host check (reads the status call).

**Footprint extensions (Rule 11):** `src/OcuDocket/Api/**`, `src/OcuDocket/Core/{Context,Config}.cls`, `src/OcuDocket/Rules/Bridge.cls`, `src/OcuDocket/Ops/Installer.cls`, `src/OcuDocket/Product/Dataset.cls`, `python/ocudocket/plugins.py`, `python/ocudocket_io/{manifest,expected,dataset_fetch}.py`, the tests named above, `ci/tier2/status.test.sh`, `ci/install-tier.sh`. None is `demo/**`.

**Ledger inbox:** DW-67, DW-68, DW-70, DW-71 and DW-72 are addressed by the tasks that cite them. DW-66 is addressed by the R-8 task (option A).

## Verification

Export `TMPDIR` as the session scratchpad. Make temporary folders only with `mktemp -d "$TMPDIR/ocd.XXXXXX"`, and never remove them (Rule 22). Restore a mutated file with `cp` or `git checkout --`, then check `git status --short`. Build a fresh tree for every install-tier or tier call, as Story 2.0 did (`git write-tree` with a temporary index, then `ci/release-tree.sh --ref`).

**Commands** (each in its own foreground call with `timeout: 600000`; one test-runner call at a time):
- (loop) `bash ci/static-checks.sh`, then `bash ci/tests/python-unit.test.sh`, then `python3 -I ci/signature.py check`. Expected: exit 0. The signature check must pass with `ci/seams.txt` unchanged.
- (loop) Slot A: check `iris_server_info` (`server: "ocudocket-slot-a"`), which must report 2026.1. Then `iris_doc_load` and `iris_doc_compile` of the changed classes (`namespace: "SC"`), then one `iris_execute_tests` call each for `OcuDocket.Test.Api.StatusTest`, `EnvelopeTest`, `ScreenFilesTest`, `OcuDocket.Test.Product.DatasetTest` and `OcuDocket.Test.Core.ConfigTest`. Each count must equal the class's `Test` methods. A class that fails only because it needs the installed dataset runs in the tier 2 call below instead; record which.
- (loop) `bash ci/tier.sh 2 --from "$D"` (Epic 1 measured 94 s). Expected: pass, with the method count equal to the `Test` methods; `status.test.sh` prints `status_fails=0`.
- (loop) One call each, each on a fresh tree: `bash ci/install-tier.sh --tree "$D" --rules`, then `--screen`. Expected: every check passes, and `ci/stack.sh ls` lists none of their stacks afterward.
- (once) One call each, each on a fresh tree: the default run with `--down`, `--stack`, `--ipm clean`. Then every other `ci/tests/*.test.sh`, one command per file. Expected: pass.

**Shared surfaces:** the status features' source (`StatusTest`, `ci/tier2/status.test.sh`, the install-tier `--rules` steps rows); the screen fallback (`ScreenFilesTest` deep-path and traversal tests, the install-tier `--screen` deep-path and stale rows); the router's `internal` answer for an unloadable context (`ContextTest` L144-L171); the manifest entry rule (`DatasetTest`, `test_readers.py`); plug-in naming (`test_plugins.py`, `test_expected.py`). The contract (`contract/*.json`) and `ci/seams.txt` are unchanged. Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; the implement stage applies each, records the test that goes red, restores, and checks `git status`):**
- R-7: `Bridge.Features()` scans again, so `status.test.sh` row 3 goes red. The router loads the full context for status, so row 3 and the ContextTest status row go red.
- R-13: `manifest.TABLE` back to letters only, so the shared-table test goes red in Python. `IsEntry` back to `%GetTypeOf`, so the ObjectScript test goes red on `3.0`.
- R-14: the 404 branch removed, so the `ScreenFilesTest` missing-file row goes red.
- R-16: the removal loop removed, so the `test_dataset_fetch` stale-file test goes red.
- R-18: the `_check` name rule removed, so `test_expected` goes red on `zz--x`.
- R-19: `Wrap` reads `Current()` always, so the EnvelopeTest `7-3` row and the AreaTest move row go red.

**Mutation results (Rule 19, implement stage, 2026-12-03; each mutation applied, observed red, reverted, tree byte-identical):**
- mutation: R-7 `Bridge.Features()` scans again (`$$$ThrowOnError(..Plugins(.list))` added before the record read) -> `ci/tier2/status.test.sh` row 3 red ("status (alone): the status call answers 500"; the tier 2 run on a mutated release tree).
- mutation: R-7 the router loads the full context for every area (`If $Parameter(area, "FullContext")` replaced by `If 1`) -> row 3 red and `ContextTest.TestAContextThatCannotBeLoadedIsAnsweredInternalExceptForTheStatusCall` red (tier 2 on a mutated tree).
- mutation: R-13 `IsEntry` without the row-text check (back to `%GetTypeOf`) -> `DatasetTest.TestEveryManifestEntryCaseGivesItsUsableValue` red on slot A, on the cases "rows below 0", "rows with a fraction", "rows written 3.0" and "rows written with an exponent". `manifest.TABLE` back to letters only -> `test_readers.test_every_manifest_entry_case_gives_its_usable_value` red.
- mutation: R-14 the 404 branch of `ScreenFiles.Serve` removed -> `ScreenFilesTest.TestAMissingFileAnswers404WithNoBody` and `TestAPathThatLeavesTheFolderNeverReadsOutsideIt` red on slot A.
- mutation: R-16 the removal test in `dataset_fetch.fetch` made `False and ...` -> `test_dataset_fetch.test_a_file_in_load_that_the_manifest_does_not_name_is_removed_after_a_successful_fetch` red.
- mutation: R-18 the `_check` name rule made `if False:` -> `test_plugins` red on `zz__x`, `zz_` and `Zz`, and `test_expected.test_a_module_name_that_the_scan_lists_is_an_owner_and_one_it_refuses_is_never_listed` red (`read` refuses the listed `zz--x`, `zz-` and `Zz`).
- mutation: R-19 `Envelope.Wrap` reads `Current()` always -> `EnvelopeTest.TestWrapTakesTheStateVersionFromTheContext` red on slot A, and `AreaTest` red in tier 2 on a mutated tree (with the router mutation above, which fails `ContextTest` and row 3 instead).
- mutation: R-8 the stamp comparison in `Bridge.Invoke` made `elif False:` -> `BridgeTest.TestAProcessThatLoadedThePackagesBeforeTheInstallStampChangedRefusesToRunThem` red (the only red class in that tier 2 run).
- mutation: R-19 `Status.Get` sets `data.stateVersion` from `StateVersion.Current()` again -> `StatusTest.TestGetSaysTheStateVersionOfTheRequestContext` red on slot A.
- mutation: R-8 (installer half) the `RecordPythonStamp()` call removed from `Install` (on a mutated copy of the release tree) -> `ci/install-tier.sh --rules` row `stamp:` red ("the install left no Python stamp").
- mutation: R-16 the removal-error handler names `alpha.csv` instead of the stale file -> `test_dataset_fetch.test_a_stale_file_that_cannot_be_removed_is_a_fetch_problem_that_names_it` red.
- mutation: R-13 `IsEntry` without the `-0` allowance -> `DatasetTest.TestEveryManifestEntryCaseGivesItsUsableValue` red on the case "rows written -0" (observed before the allowance was added).

**QA additions (Rule 19, QA stage, 2026-12-03):**
- (QA) `src/OcuDocket/Test/Rules/BridgeTest.cls` `TestALongLivedSecondProcessRefusesAfterTheStampChangesAndANewOneRuns`: a JOBed process imports the packages under one stamp and stays alive, the stamp changes, its next call is refused with the restart message, and a process started afterward runs normally (closes the residual risk "no test starts a genuine second long-lived process"). Runs in tier 2 (261 methods).
- mutation: R-8 the stamp comparison in `Bridge.Invoke` made `elif False:` -> `BridgeTest` red with 2 failed methods in the tier 2 run on a mutated tree (this test and the single-process one); restored with `git checkout`, tree identical.
- R-7 over HTTP (broken plug-in file and moved manifest copy) is already pinned by `ci/tier2/status.test.sh` row 3; not duplicated.

**Code review additions (Rule 19, code review, 2026-12-03; each mutation written into a git tree with a temporary index, the working files restored at once and checked byte-identical, the tree assembled with `ci/release-tree.sh` and run):**
- mutation: R-8 (installer half) `Install` records the stamp only when none exists (`If ##class(OcuDocket.Core.Config).PythonStamp() = "" Do ...RecordPythonStamp()`) -> `ci/install-tier.sh --rules` row `stamp: the reload's install recorded a new Python stamp` red (the reload kept the first install's stamp); no other row red but the next one.
- mutation: AC 2 (`--rules`), in the same tree: `Bridge.Features()` runs `RecordFeatures()` before it reads the record -> `--rules` row `steps: ... the status features stay as last recorded` red. These two were the only red rows of that run.
- mutation: AC 2 (`--screen`) the 404 branch of `ScreenFiles.Serve` made `If 0` -> `ci/install-tier.sh --screen` rows `missing file /x.js`, `/old-ABCDEFGH.js`, `/a/b/missing.css` and the three `stale:` paths red (200 with index.html); every other row of that run passed.
- mutation: R-7 (record kept on a refused scan) `RecordFeatures` records `[]` before it returns a scan error -> `BridgeTest` red in `ci/tier.sh 2` (`TestAProcessThatLoadedThePackagesBeforeTheInstallStampChangedRefusesToRunThem`, "and the record stays as it was").
- mutation: R-16 (links) `and not os.path.islink(stale)` removed -> `test_dataset_fetch.test_a_symbolic_link_in_load_is_left_alone` red.
- mutation: R-18 (module names) the `"-" in name` refusal absent (observed before it was added) -> `test_plugins.test_a_module_name_that_gives_no_plug_in_id_is_a_breach_naming_the_module` red on `zz-x`.
- The QA test's wait helper and run tag changed (no clock read); its assertions did not, and it passes in tier 2. Its R-8 mutation line above stands.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The status call no longer loads the manifest, the settings or a plug-in scan. The installer records the plug-in features when its scan passes (`^OcuDocket.Config("pluginFeatures")`), and `Status` reads that record plus the live area prefixes through `Context.Recorded()` (the recorded dataset, as-of date and state version). Every context reads the state version first and the envelope takes it from the context (R-19). R-8 (option A): `Install` records a Python stamp, `Bridge.Run` passes it, and a process that imported `ocudocket` under an earlier stamp refuses with a plain restart message; nothing is reloaded. R-13: one `ManifestEntryCases` table drives `Dataset.IsEntry` and `manifest.is_entry`. R-14: a missing file with a dot in the last segment answers 404. R-16: `load/` loses unlisted regular files after a successful fetch. R-18: `plugins.PLUGIN_ID` gates the scan and `expected.read`.

**Files changed.** `src/OcuDocket/{Api/{Area,Envelope,Router,ScreenFiles,Status},Core/{Config,Context},Ops/Installer,Product/Dataset,Rules/Bridge}.cls`; `python/ocudocket/plugins.py`, `python/ocudocket_io/{dataset_fetch,expected,manifest}.py`; tests `src/OcuDocket/Test/{Api/{AreaTest,EnvelopeTest,ScreenFilesTest,StatusTest},Core/{ConfigTest,ContextTest},Ops/InstallerTest,Product/DatasetTest,Rules/BridgeTest}.cls` and `python/tests/test_{dataset_fetch,expected,plugins,readers}.py`; `ci/tier2/status.test.sh` (row 3), `ci/install-tier.sh` (`--rules` steps, stamp and `--screen` 404 rows). No `web/**`, `demo/**`, `contract/**` or `ci/seams.txt` change.

**Review.** Patches applied: 6 (medium 4, low 2): removal-error naming and two fetch tests, the status payload version test, the install stamp row, non-text features entries, `-0` rows plus three cases, a robust envelope test. Deferred: 0. Rejected: 17 rows, each with its reason in the Review Triage Log.

**Follow-up review recommended:** false (no high patched; four mediums patched, each a narrow fix with its own failing-first test or mutation).

**Verification.** `ci/static-checks.sh` pass (31 seams, `ci/seams.txt` unchanged); `ci/tests/python-unit.test.sh` pass (118 tests); slot A: StatusTest 13/13, EnvelopeTest 5/5, DatasetTest 21/21, ConfigTest 26/26 (ScreenFilesTest 11/11 and the others ran in the implement pass; their classes did not change in review); `ci/tier.sh 2` on a fresh tree pass (34 classes, 260 methods, `status_fails=0`, row 3 pass); `ci/install-tier.sh --rules` pass on a fresh tree (25 checks, stack list empty afterward). The implement pass also ran `--screen`, the default run with `--down`, `--stack` and `--ipm clean`, and every `ci/tests/*.test.sh`, all passing; review patches touch none of the `--screen`, `--down`, `--stack` or `--ipm` code paths.

**Residual risks.** The Python stamp is the clock to the second, so two copies in one second share a stamp. After any install, a long-lived process that used the bridge must be restarted before it uses it again (AD-1); the status call never calls the bridge. No test starts a genuine second long-lived process; `BridgeTest` changes the stamp inside one process. Features are as last recorded until `RecordFeatures` runs (an install or a re-run of it).
