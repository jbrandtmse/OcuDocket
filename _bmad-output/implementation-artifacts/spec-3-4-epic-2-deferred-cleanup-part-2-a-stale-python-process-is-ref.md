---
title: 'Story 3.4: Epic 2 deferred cleanup, part 2: a stale Python process is refused, and a repeat in the same process is not'
type: 'bugfix'
created: '2026-12-04'
status: 'done'
baseline_revision: '699fcd3362b64c6d27f2988996304b72db2479db'
baseline_commit: '699fcd3362b64c6d27f2988996304b72db2479db'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** `Install()` records a new clock-based Python stamp first, and `Bridge.Invoke` refuses any process whose imported `ocudocket` package keeps another stamp. So the README's IPM block retried in the same terminal refuses itself, under `PluginMessage` when the plan loads nothing (R-1, DW-84). The stamp also misses two stale processes. A package imported before the stamp existed has no mark and adopts the new one. And a repeat refused inside the package manager's transaction rolls the stamp back while its copied files stay (E-90), so processes holding the old modules are not refused (R-2).

**Approach:** The freshness mark is a digest of the copied package files' contents. `Bridge.Invoke` computes it from disk at every call and compares it with the digest it kept on the `ocudocket` package at that process's first import. Same files: the call runs. Different files, or a package that is loaded and carries no mark: the call is refused with the existing restart text. The refusal reaches the install's caller without the plug-in prefix. The recorded clock stamp (`^OcuDocket.Config("pythonStamp")`) goes away.

## Boundaries & Constraints

**Always:** Nothing reloads or evicts a module (AD-1, E-28): a stale process is refused, never repaired. The digest is computed only in `OcuDocket.Rules.Bridge` (AD-1: `ocudocket` reads no file). It covers every regular file of the three copied package folders (`ocudocket`, `ocudocket_io`, `ocudocket_tools`, as `Installer.Copies` names them), found next to the `ocudocket` package the process imports. It skips `__pycache__`, and it hashes relative path and bytes, never time stamps or sizes alone. The restart text stays word for word: "The Python packages were copied after this process loaded them, so the instance must be restarted before they can run." It moves into a `Bridge` parameter. `Install()` still records `installStarted` before `Config.Record()` (Story 3.0's order). Install-level and destructive checks run only on throwaway stacks from `ci/stack.sh`. Slot A runs only `ConfigTest` and `InstallerTest`.

**Never:** No new caller-facing surface, status-call field or `contract/` change. No edit to `ci/seams.txt` (the `bridge` seam's four members keep their signatures). No new clock read. No early freshness check in `Install()` with its own text (DW-84's rejected option). No contended path. No Python package installed.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Same-process repeat (R-1, DW-84) | one IRIS session runs the README `ipm-package` block twice, over the same files | both runs `Activate SUCCESS`; no restart text and no `PluginMessage` in the output | none |
| Same files copied again | a package file rewritten with the same bytes (new modification time) | the next call in the process that loaded before it runs | none |
| Files changed (upgrade) | a file added to, or changed in, a package folder after this process's first call | `Call`, `Tool`, `Plugins` refused with the restart text; `RecordFeatures` leaves the record as it was; a process started after the change runs | refused, no result |
| Change undone | the added file removed again | the same process runs again (the digest matches its mark) | none |
| Rolled-back repeat (R-2) | a file added inside a transaction that is rolled back (the file stays) | refused with the restart text | refused |
| Loaded before the mark existed (R-2) | `ocudocket` in `sys.modules` with no digest mark (as older bridge code left it) | refused with the restart text; the mark is not adopted | refused |
| Refusal inside the install | the bridge refuses during `Installer.CheckPlugins`, `Figures.CheckFigures` or `Figures.CompareFigures` | the status text is the restart text alone, with no `PluginMessage` | as today otherwise |
| First call in a process | `ocudocket` not yet imported | the digest is computed, the package imported, the digest kept as its mark, and the call runs | the import error's text, as today |

</intent-contract>

## Code Map

- `src/OcuDocket/Rules/Bridge.cls` L78-L94 -- `Run` passes `Config.PythonStamp()` into `Invoke`. L96-L138 is `Invoke` (`Language = python`, Private): the importer-cache clean-up (L111-L113), the stamp check (L114-L121) and the hard-coded restart text (L121). The `bridge` seam pins only `Call`, `Tool`, `Plugins` and `Features` (`ci/signature.py` L251), so `Invoke`'s arguments and a new public method are free.
- `src/OcuDocket/Core/Config.cls` L291-L303 -- `RecordPythonStamp()` and `PythonStamp()`: removed. Nothing else reads `pythonStamp`.
- `src/OcuDocket/Ops/Installer.cls` L49-L50 (doc comment) and L82 (`RecordPythonStamp()`, the first step, followed by `RecordInstallStarted()` at L83). L327-L332 is `CheckPlugins`, which wraps any `RecordFeatures` error in `PluginMessage`.
- `src/OcuDocket/Ops/Figures.cls` L42-L43 and L74-L75 -- `CheckFigures` and `CompareFigures` wrap a `Plugins` error in `PluginMessage` the same way. `Product/Dataset.cls` L298 (`Fetch`) already passes the bridge's text through unchanged.
- `src/OcuDocket/Test/Rules/BridgeTest.cls` -- runs on stacks only (it needs the copied packages). L7-L21: setup and teardown save and restore `^OcuDocket.Config`. L43-L67: the in-process stamp test. L69-L115: the long-lived second process (`Worker`, `WaitFor`), driven by the stamp. 9 `Test` methods.
- `src/OcuDocket/Test/Core/ConfigTest.cls` L353-L359 -- `TestThePythonStampIsRecordedAsTheClocksInstant`: removed (30 to 29).
- `src/OcuDocket/Test/Ops/InstallerTest.cls` L62 and L76-L78 -- the `RecordPythonStamp` needle and its three asserts in `TestInstallRecordsItsEndLast`.
- `ci/install-tier/ipm.sh` L10-L22 -- the `clean` header. L171-L324 is `case_clean`. The second run (`clean-2`, a plan of none over a 404 commit) ends at L301. The refused third run starts at L302. `run_os_block` (L82-L88) types one README block per session.
- `ci/install-tier/rules.sh` L11-L13 (header), L146-L155 and L252-L262 -- the two checks that read `^OcuDocket.Config("pythonStamp")`.
- `ci/tier.sh` L18 -- the comment "a session's Python stamp binds the classes that follow it".
- `ci/layers.py` rule (b) -- only `src/OcuDocket/Rules/` may import `ocudocket` (as an `import`, `import_module` or `__import__`). A test's Python method may use `sys.modules`. `ci/clock.py` flags clock reads, not `hashlib` or `os.walk`.
- Package size today: 19 files, about 62 KB (`python/ocudocket` 11, `ocudocket_io` 7, `ocudocket_tools` 1). On the stacks the packages are under `<manager directory>python/` (`ipm.sh` L254).

## Tasks & Acceptance

**Execution:**
1. `src/OcuDocket/Rules/Bridge.cls` -- add `Parameter RestartMessage` (the existing text). Add `ClassMethod Stale(sc As %Status) As %Boolean`: 1 when the status's text is that message. `Invoke` loses `stamp` and takes the message as an argument instead. After the cache clean-up, it computes the digest of the three package folders next to the `ocudocket` package (`importlib.util.find_spec`; sorted relative paths and bytes into SHA-256, skipping `__pycache__`). With no `ocudocket` in `sys.modules` it imports the package and sets the mark (`bridge_digest`) to that digest. With the package loaded, it refuses when the mark is missing or differs from the digest. Rewrite the doc comments of `Run` and `Invoke` (contract only). (R-1, R-2, DW-84)
2. `src/OcuDocket/Core/Config.cls` -- remove `RecordPythonStamp()` and `PythonStamp()`.
3. `src/OcuDocket/Ops/Installer.cls` -- remove the `RecordPythonStamp()` line, so `RecordInstallStarted()` is the first record. Rewrite the doc comment's first sentences: no stamp is recorded, and a process that loaded other package files is refused by the bridge. `CheckPlugins` returns the bridge's status unchanged when `Bridge.Stale(sc)`.
4. `src/OcuDocket/Ops/Figures.cls` -- `CheckFigures` and `CompareFigures` do the same for their `Plugins` error.
5. `src/OcuDocket/Test/Rules/BridgeTest.cls` -- add a helper that writes a probe file (`zz_bridge_probe.txt`) into `<manager directory>python/ocudocket_tools/`, and one that removes it. Teardown removes the probe and puts back a mark the test took away. Python helpers read and set `sys.modules["ocudocket"].bridge_digest`; they never import `ocudocket`. Rewrite L43-L67 as `TestAProcessWhosePackageFilesChangedIsRefused`: a call runs, the probe is written, and `Call`, `Tool` and `Plugins` are refused with `RestartMessage`. `RecordFeatures` keeps the record, and `Installer.CheckPlugins()` answers the restart text without `PluginMessage`. Then the probe is removed and the same process runs again. Rewrite the long-lived worker test to change files with the probe instead of the stamp; the fresh process runs while the probe is there. Add three tests. `TestThePackageFilesCopiedAgainAreNotRefused`: a call, `Hang 1`, one package file rewritten with its own bytes, then a call that runs. `TestARolledBackRepeatWhoseCopiedFilesStayedIsRefused`: a call, then `TStart`, a write to `^OcuDocket.Config`, the probe, `TRollback`; the next call is refused. `TestAPackageLoadedWithoutTheMarkIsRefused`: a call, the mark removed, the next call refused, and `Installer.CheckPlugins()` without `PluginMessage`; then the mark is put back and a call runs. 9 tests become 12.
6. `src/OcuDocket/Test/Core/ConfigTest.cls` -- remove `TestThePythonStampIsRecordedAsTheClocksInstant` (30 becomes 29).
7. `src/OcuDocket/Test/Ops/InstallerTest.cls` -- in `TestInstallRecordsItsEndLast`, replace the stamp needle. `Install()` holds no `RecordPythonStamp`, and `RecordInstallStarted()` is found before `Config).Record()` and before every other step. The method count stays 17.
8. `ci/install-tier/ipm.sh` -- in `clean`, after the second run's checks and before the refused third run, add the same-process repeat. One `SC` session runs the README `ipm-package` block twice; the first run in it calls the bridge. Then three `pass`/`fail` lines: `Activate SUCCESS` twice with no `FAILURE`; no `RestartMessage` text; no `PluginMessage` text. Update the header. (DW-84)
9. `ci/install-tier/rules.sh` -- remove the two `pythonStamp` checks and their header words. `ci/tier.sh` L18: say that a session keeps the Python modules it loaded.

**Acceptance Criteria:**
- Given an IRIS process that already called the bridge, when a second install runs in it with the same files on disk, then the install is not refused and succeeds as a fresh one would. `ipm.sh` `clean` pins this with two README installs in one session, and goes red with a mark that changes with every install (R-1, DW-84).
- Given a process that loaded the package before the mark existed, or before the files on disk changed (a change, or a repeat rolled back with its files kept), when it calls the bridge, then it is refused with the restart text and no plug-in is named. `BridgeTest` pins each case on a stack and goes red when the stale process is let through (R-2).
- Given this story's changes, when `--ipm clean`, `--rules` and tier 2 run on throwaway stacks, then all pass.

### Review Findings

Code review 2026-12-04 (four layers on the diff from `baseline_commit` plus QA's uncommitted `BridgeTest`): 30 findings, 11 entries after grouping (0 high, 2 medium, 9 low), 9 patched, 2 deferred, 12 rejected.

- [x] [Review][Patch] (medium) Nothing pinned `Bridge.Stale` answering 0, so a `Stale` that matched every `$$$GeneralError` dropped `PluginMessage` from a broken plug-in at all three sites with every test green. `TestTheFigureStepsStopWhatTheyShould` now asserts 1 for the restart refusal and 0 for another bridge error and for `$$$OK` [src/OcuDocket/Test/Ops/InstallerTest.cls:200]
- [x] [Review][Patch] (medium) AC 1's "succeeds as a fresh one would" was not checked for the step after the install: each run of the same-session pair starts its own after-install job. `ipm.sh` `clean` now waits for `AfterInstallOutcome()` = passed with `IsReady()` 1 for the install that ended last, requires that to hold for ten more reads, and checks that the pair changed no table. Run on the patched tree: rc=0, 34 PASS, 0 FAIL [ci/install-tier/ipm.sh:327]
- [x] [Review][Patch] The worker test's refusal assertion compared with `$Parameter(...)`, which is "" after a rename, and `x [ ""` always holds. Both sites now use `##class(OcuDocket.Rules.Bridge).#RestartMessage` [src/OcuDocket/Test/Rules/BridgeTest.cls:152]
- [x] [Review][Patch] Teardown restored `^OcuDocket.Config` after the Python helpers, and `SetMark` raised `KeyError` with no package loaded, so the restore could be skipped. Teardown now restores the record first, and `SetMark` does nothing without the package [src/OcuDocket/Test/Rules/BridgeTest.cls:20]
- [x] [Review][Patch] `UnchangeFile` dropped the kept bytes even when writing them back failed. They are now dropped only after a successful write (a session that dies mid-test still leaves the change: throwaway stacks only) [src/OcuDocket/Test/Rules/BridgeTest.cls:92]
- [x] [Review][Patch] `Stale`'s doc comment claimed every wrapping caller passes the refusal through, while three callers' comments did not mention it. It now names the plug-in scan and the two figure steps, and `CheckPlugins`, `CheckFigures` and `CompareFigures` state it [src/OcuDocket/Rules/Bridge.cls:102]
- [x] [Review][Patch] The same-session pair had no unchanged-tables check, so a row change by it would be blamed on the refused run (whose baseline predates the pair); the comments still called that run the "third" [ci/install-tier/ipm.sh:341]
- [x] [Review][Patch] Bare `TRollback` in the rolled-back test rolls back every open level; now `TRollback 1` [src/OcuDocket/Test/Rules/BridgeTest.cls:210]
- [x] [Review][Patch] An `InstallerTest` message said "the first call of the install", but `InstallEnded()` is read before `Try`; it now says the first step (the first call in its `Try` block) [src/OcuDocket/Test/Ops/InstallerTest.cls:82]
- [x] [Review][Defer] (low) A process whose first bridge call lands while files are in flux (an IPM copy, a probe) keeps that digest and is refused until a restart; the Risks paragraph's "refused once" holds only for a process marked before [src/OcuDocket/Rules/Bridge.cls:156] — deferred: DW-150 wontfix-theoretical; real if a long-lived job (Story 3.1's change item) makes its first call mid-copy
- [x] [Review][Defer] (low) An install whose first bridge call is `Dataset.Fetch` (a plan that loads rows) and that then prunes a stale `python/` file is refused at `CheckPlugins` [src/OcuDocket/Ops/Installer.cls:85] — deferred: DW-151 wontfix-accepted; needs an earlier copy with a since-deleted module and a plan that loads rows

**Rejected:**
- low: the `ipm.sh` pair does not prove its first run calls the bridge. The AC 1 mutation turned it red, so it does today; a probe of `sys.modules` from a session adds a runtime-only check for an unlikely regression.
- low: the `Installer` doc does not say "no stamp is recorded". That would narrate removed code (Rule 14).
- false: "`Run`'s doc comment was not rewritten". It never named the stamp and is accurate.
- low: the digest's three folders are not tied to `Installer.Copies`. A new copied package needs `Bridge` edits anyway (`TargetPattern`, `ToolPattern`); reopen if `module.xml` gains a fourth `python/` FileCopy.
- low: a vanishing, unreadable or non-UTF-8-named package file gives the generic error. Same as the implement review's Blind 3 and Edge 2/4; the package's file names come from the repository.
- low: the `ExpectedMessage`/`WorkedMessage` sites in `Figures` still wrap a refusal. By design (Design Notes: the three `PluginMessage` sites only).
- low: a first install refused as stale removes every copy, and the restart text does not say to install again. The text is fixed word for word, and IPM prints `Activate FAILURE`.
- low: `WriteProbe` ignores its save status. A missing probe turns the refusal assertions red (never a false green), and the rolled-back test asserts the probe exists.
- low: AC 3 has no `mutation:` line. Same as the implement review's Gap 5: AC 3 is pinned by the runs.
- low: the rolled-back test cannot fail on its own. By design (Design Notes; implement review's Gap 3).
- low: the pair does not replay DW-84's retry after a failed fetch (`RemoveCopies`, then FileCopy). The digest depends only on relative paths and bytes, which that path recreates, and AC 1 names the `clean` pin.
- low: no install-level check that changed files are refused. Task 9 removed the stamp checks, and `BridgeTest` drives `CheckPlugins`, `CheckFigures` and `CompareFigures` directly (implement review's Blind 10).

## Spec Change Log

## Review Triage Log

### 2026-12-04 — Review pass
- verdicts: 28 findings — high 0, medium 5, low 23, false 0, maybe-false 0 (the intent-alignment layer reported no finding)
- findings:
  - `[low]` `[patch]` Blind 1: the `Invoke` doc comment says "never a size" while the length frames each file — comment reworded (the length only frames the bytes)
  - `[medium]` `[patch]` Blind 2: no test changes an existing file's bytes or probes `ocudocket` and `ocudocket_io`, so a digest of paths only passes — `ChangeFile`/`UnchangeFile` (same-length change of `ocudocket/plain.py`) added to the copied-again test and probes in the other two folders to the files-changed test; the without-bytes and without-`ocudocket_io` mutations go red
  - `[low]` `[reject]` Blind 3: a file vanishing between the walk and the read gives the generic error — the window is a call during an install's file copy, which the spec's Risks name (refused once); a guard adds branches for it
  - `[low]` `[reject]` Blind 4: the restart text is wrong for a loaded package with no mark — the intent fixes the text word for word
  - `[low]` `[reject]` Blind 5: `BridgeTest` writes probes into the instance's package folders with no guard — the spec limits the class to stacks and teardown removes the probes
  - `[low]` `[reject]` Blind 6: the other `Figures` `Call` sites still wrap a refusal — decided in Design Notes: the three `PluginMessage` sites only
  - `[low]` `[reject]` Blind 7: the Risks paragraph still says "inference" beside the `Measured:` line — the fix edits this build's spec
  - `[low]` `[reject]` Blind 8: the mutation bullets overlap — the fix edits this build's spec
  - `[medium]` `[patch]` Blind 9: no mutation evidence for the new `ipm.sh` checks — the digest-joined-with-`InstallEnded()` mutation was run on a tree built for it: `--ipm clean` rc=1, the same-session lines FAIL; the line is in `## Verification`
  - `[low]` `[reject]` Blind 10: the removed `rules.sh` checks have no install-level replacement — their removal is Task 9; the `BridgeTest` cases cover the refusal
  - `[low]` `[patch]` Blind 11: the `ipm.sh` header sentence was a run-on — split
  - `[low]` `[reject]` Edge 1: a first call mid-copy keeps a partial digest — same window as Blind 3; theoretical
  - `[low]` `[reject]` Edge 2: `OSError` in the digest gives the generic error — same as Blind 3
  - `[low]` `[reject]` Edge 3: a digest of None is stored as the mark — `ocudocket` is a regular package, so the import fails before a mark is set when there is no location
  - `[low]` `[reject]` Edge 4: an unreadable package folder should get its own error — a restart is the safe answer, and no such state is reachable
  - `[low]` `[reject]` Edge 5: the mark is not restored after an aborted no-mark test — needs an abort between two lines of one test; every test reads the mark before acting
  - `[low]` `[reject]` Edge 6: the rolled-back test has no `$TLevel` guard — a test-hygiene hardening with no reachable failure on a stack
  - `[low]` `[reject]` Edge 7: `TestInstallRecordsItsEndLast` reads source text — the existing shape of the test; the new needle pins the first call
  - `[low]` `[reject]` Edge 8: the `ipm.sh` negative greps could pass on a wrapped line — the first check (two `Activate SUCCESS`, no `FAILURE`) carries AC 1 and went red under the mutation; the output is not wrapped
  - `[low]` `[reject]` Edge 9: the removed `rules.sh` stamp checks — same as Blind 10
  - `[low]` `[reject]` Edge 10: the `Figures` call sites after `Plugins` still wrap a refusal — same as Blind 6
  - `[medium]` `[patch]` Gap 1: the digest's file bytes and folder coverage are unpinned — same root cause as Blind 2; patched together
  - `[medium]` `[patch]` Gap 2: the `Figures` pass-through has no test — assertions for `CheckFigures` and `CompareFigures` added to the files-changed test; dropping both `Stale` lines goes red
  - `[low]` `[reject]` Gap 3: the rolled-back test cannot fail on a rollback regression — decided in Design Notes (the mark holds no global); its assertion is the refusal with the file left behind
  - `[medium]` `[patch]` Gap 4: the `ipm.sh` same-process lines have no executed mutation line — same root cause as Blind 9; patched together
  - `[low]` `[reject]` Gap 5: AC 3 and the removed `rules.sh` checks have no mutation line — AC 3 is pinned by the runs themselves (spec)
  - `[low]` `[reject]` Gap 6: the negative text greps can pass vacuously — same as Edge 8
  - `[low]` `[reject]` Gap 7: self-containment of the `ipm.sh` block, the open transaction and the shared folder — the block runs in the `clean` sequence by design; the probes are removed in teardown

## Design Notes

**Governing ADs:** AD-1 (only `OcuDocket.Rules` imports the packages, `ocudocket` reads no file, nothing reloads a module, and a change needs a restart: E-28), AD-17 (the installer is safe to repeat and removes stale copies; one package with the Python copies), AD-12 (the installer's steps on both paths), AD-3 (the clock stamp's removal takes away a clock read and adds none), AD-22 (install and destructive cases on throwaway stacks). Facts: E-28 (a loaded module stays old), E-90 (the package manager's rollback leaves copied files). No AD conflict: the restart rule is unchanged, and fewer healthy processes are refused.

**Ledger inbox:** DW-84 is addressed by Tasks 1, 3, 5 and 8 and the matrix's first row. The plan follows the recorded decision: the mark is a digest of the copied files, checked at call time.

**Decided in-stage:**
- "Checked at call time" means the digest of the files on disk is taken at every call, not read from a global. A digest recorded in `^OcuDocket.Config` by the install would roll back with a refused repeat while the files stay (E-90), the case R-2 names. So `pythonStamp` has no remaining reader, and it is removed with its writer. An upgraded instance keeps the old node, which nothing reads; removing it is not worth an upgrade step.
- The digest hashes contents, not modification times or sizes. A repeat install copies the same files again with new times, and R-1 needs that repeat to run.
- A loaded package with no mark is refused, never adopted. Only the bridge imports the packages (AD-1, `ci/layers.py` rule b), so an unmarked package was loaded by code older than this mark. A package that carries the old `bridge_stamp` and no digest is refused the same way.
- The digest lives in `Bridge.Invoke`, not in `ocudocket/__init__.py`, because AD-1 forbids file reads in `ocudocket`.
- The refusal passes through unwrapped only at the three `PluginMessage` sites, since the AC says "naming no plug-in". The `ExpectedMessage` and `WorkedMessage` sites in `Figures` follow a successful `Plugins` call in the same process, so they meet a refusal only if files change mid-install.
- The rolled-back case is pinned in a unit test (`TStart`, file, `TRollback`) rather than by a refused IPM repeat with changed files. The mark holds no global, so a rollback cannot reach it, and the unit test shows that.

**Risks (inference until measured):** A call made while the package manager is copying files mid-install can be refused once, then runs again once the files match. Story 3.1, whose recompute calls the bridge on every command, should treat a bridge error as an error, not as a withdrawal. The per-call digest of about 62 KB is expected to cost a few milliseconds; Verification measures it.

**Measured:** on a throwaway stack (s34), 100 calls of `Bridge.Call("ocudocket.plain:to_plain",[1,"x"],.r)` in one session took 0.23 ms per call, digest of the 19 files included.

**Extend, don't copy (Rule 2):** the new `BridgeTest` tests reuse its setup, teardown, `Worker` and `WaitFor`. `Bridge.Stale` is the one test for the refusal, used at all three sites instead of three text comparisons.

**Integration ACs (Rule 1/2):** no service is introduced. Consumed-by: `Ops.Installer` (`CheckPlugins`) and `Ops.Figures` (they pass the refusal through), `Product.Dataset.Fetch` (unchanged pass-through), Story 3.1 (the change item's recompute calls the bridge on every command), Epic 18 (its repeat installs). Consumes: Stories 1.10 (the bridge), 2.0 and 2.5 (the stamp), 2.9, and 3.0 (`installStarted`).

## Verification

Export `TMPDIR` as the session scratchpad. Make folders only with `mktemp -d "$TMPDIR/ocd.XXXXXX"` and never remove them (Rule 22). Build the after tree `$D` from the working tree as in Story 3.0: a `GIT_INDEX_FILE` in the scratchpad, `git add -A`, `git write-tree`, then `bash ci/release-tree.sh <new folder> --ref <tree>`. `$D1`, `$D2` and `$D3` are `cp -R` copies of `$D`, one per install-tier or tier run, each under a new folder name. Run each command in its own foreground call with `timeout: 600000`, one stateful run at a time, with its log in the scratchpad. When the harness moves a run to the background, wait for it (common.md) and never start it again. A stack session runs one class with `Set ^UnitTestRoot="/tmp/ocd-unit"`, `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")` and `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")`.

**Commands:**
- (loop) Slot A: first `iris_server_info` (`server: "ocudocket-slot-a"`), which must report 2026.1 on port 1960. Then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of `Core.Config`, `Ops.Installer`, `Ops.Figures`, `Rules.Bridge`, `Test.Core.ConfigTest` and `Test.Ops.InstallerTest`. Then one `iris_execute_tests` call per class: `ConfigTest` (29/29) and `InstallerTest` (17/17).
- (loop) `bash ci/static-checks.sh` -- exit 0 (layers, clock and signature included); `python3 -I ci/signature.py print | diff - ci/seams.txt` prints nothing.
- (loop) `bash ci/stack.sh up --name s34 --from "$D" > "$TMPDIR/s34.log" 2>&1; echo rc=$?`, then `ci/stack.sh session --name s34 SC` with `OcuDocket.Test.Rules.BridgeTest` (12/12), twice. In one more session, time 100 `Bridge.Call("ocudocket.plain:to_plain",[1,"x"],.r)` calls and record the milliseconds per call under Design Notes. Then `bash ci/stack.sh down --name s34`; `ci/stack.sh ls` lists no `s34`.
- (loop) `bash -n ci/install-tier/ipm.sh ci/install-tier/rules.sh ci/tier.sh`, `bash ci/tests/install-tier-cli.test.sh`, `bash ci/tests/tier-checks.test.sh`, `bash ci/tests/tier.test.sh` -- exit 0.
- (once) `bash ci/install-tier.sh --tree "$D1" --ipm clean --down > "$TMPDIR/ipm-clean.log" 2>&1; echo rc=$?` -- rc=0, FAIL 0, and the three same-process lines pass.
- (once) `bash ci/install-tier.sh --tree "$D2" --rules --down > "$TMPDIR/rules.log" 2>&1; echo rc=$?` -- rc=0, FAIL 0.
- (once) `bash ci/tier.sh 2 --from "$D3" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- PASS; methods = the run before this story + 2 (BridgeTest +3, ConfigTest -1); no stack left.

The default and `--demo` install-tier cases are not run: they change only by the removed stamp line, and tier 2's stack is a default install.

**Shared surfaces:** `^OcuDocket.Config("pythonStamp")` is no longer written (`rules.sh` and `ConfigTest` asserted it; both change). `BridgeTest` 9 to 12, `ConfigTest` 30 to 29, tier 2 methods +2. `InstallerTest`'s `Install()` needles. The `ipm.sh` `clean` PASS count rises by 5 (3 in the build, 2 in code review), and the `rules.sh` PASS count falls by 2. While a `BridgeTest` probe exists, other processes on that stack are refused; teardown removes it. Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; apply, observe red, restore with `git checkout --` or `cp`, then check `git status --short`):**
- AC 1: in a tree built for the run only, a mark that changes with every install (for example the digest joined with `Config.InstallEnded()`) -> `ipm.sh` `clean` same-process lines red.
- AC 1 (loop): a digest of names, sizes and modification times -> `TestThePackageFilesCopiedAgainAreNotRefused` red.
- AC 2: an unmarked package adopts the digest -> `TestAPackageLoadedWithoutTheMarkIsRefused` red. Comparing the mark with itself (no call-time digest) -> the files-changed, rolled-back and worker tests red. `CheckPlugins` wrapping a stale refusal in `PluginMessage` -> the files-changed and no-mark tests red.
- AC 3: pinned by the runs themselves.
- mutation (BridgeTest, applied to a copy loaded into stack s34, the tree untouched): the digest of file sizes and modification times in place of the bytes -> `TestThePackageFilesCopiedAgainAreNotRefused` red. `getattr(package, "bridge_digest", digest)` (an unmarked package adopts the digest) -> `TestAPackageLoadedWithoutTheMarkIsRefused` red. The call-time digest replaced by the kept mark -> `TestAProcessWhosePackageFilesChangedIsRefused`, `TestARolledBackRepeatWhoseCopiedFilesStayedIsRefused` and the long-lived worker test red. `CheckPlugins` without its `Bridge.Stale` line (a stale refusal wrapped in `PluginMessage`) -> `TestAProcessWhosePackageFilesChangedIsRefused` and `TestAPackageLoadedWithoutTheMarkIsRefused` red. Each was loaded, run, then the tree's class loaded again; the final `BridgeTest` run was 12/12.
- mutation (BridgeTest, review pass; each applied to a copy loaded into stack s34b, the tree untouched, the tree's class loaded again after, the final run 12/12 twice): the digest without the file bytes (path and length only) -> `TestThePackageFilesCopiedAgainAreNotRefused` red (the same-length change of `ocudocket/plain.py`). The folder `ocudocket_io` left out of the digest -> `TestAProcessWhosePackageFilesChangedIsRefused` red (the probe added to that folder). `CheckFigures` and `CompareFigures` without their `Bridge.Stale` line -> `TestAProcessWhosePackageFilesChangedIsRefused` red.
- mutation (`ipm.sh` clean, AC 1, review pass): in a tree built for the run only, the digest joined with `Config.InstallEnded()` -> `--ipm clean` rc=1 with `FAIL clean: the two runs in one session` and `FAIL clean: the repeat in the same session shows the restart text`. The unmutated tree: rc=0, FAIL 0, the three same-session lines PASS.
- (QA) `src/OcuDocket/Test/Rules/BridgeTest.cls` (extended, 12 `Test` methods as before): the worker reports the digest mark it kept after its first call, and `TestALongLivedSecondProcessRefusesAfterTheFilesChangeAndANewOneRuns` asserts that the long-lived and the fresh process each keep a non-empty mark and that the two marks differ (the first-call row of the matrix: digest computed, package imported, mark kept). A test that takes the mark away keeps it in `^||OcuDocketBridgeLostMark`, and `OnAfterOneTest` gives it back, so a test that ends in an error cannot leave the process unmarked for the tests after it.
- mutation (QA, each applied to a copy loaded into stack q34 with the tree untouched, the tree's classes loaded again after, final run 12/12 twice): the first import does not keep the mark (`bridge_digest` not set) -> the two new mark assertions in `TestALongLivedSecondProcessRefusesAfterTheFilesChangeAndANewOneRuns` red, with `TestAProcessWhosePackageFilesChangedIsRefused` and `TestAPackageLoadedWithoutTheMarkIsRefused` (matrix: first call in a process). A refusal adopts the digest as the mark (`bridge_digest = digest` before the refusal) -> `TestAProcessWhosePackageFilesChangedIsRefused` red on `Tool`, `Plugins` and `RecordFeatures` still refused and on the process running again once the file is removed (matrix: files changed, change undone), and `TestAPackageLoadedWithoutTheMarkIsRefused` red on "the refusal does not give the package a mark". `RecordFeatures` without its `If $$$ISERR(sc) Quit sc` line -> `TestAProcessWhosePackageFilesChangedIsRefused` and `TestAPackageLoadedWithoutTheMarkIsRefused` red (matrix: `RecordFeatures` leaves the record as it was); before the lost-mark restore, this mutation turned 11 further tests red as a cascade, and with it only those two.
- mutation (InstallerTest): one more call of the class before `Config.RecordInstallStarted()` in `Install()` -> `TestInstallRecordsItsEndLast` red (the first-call assertion); the tree's class back -> green.
- mutation (code review, slot A, a copy of `Bridge.cls` from the scratchpad loaded, the tree untouched): `Stale` answers `$SYSTEM.Status.Equals(sc, 5001)` (every bridge error counts as the refusal, so `PluginMessage` is lost) -> `TestTheFigureStepsStopWhatTheyShould` red on "any other bridge error keeps the plug-in stop"; the tree's class back -> `InstallerTest` 17/17.
- (code review) `ipm.sh` `clean` after the same-session pair: the step after the install passed for the install that ended last, stayed passed with `IsReady()` 1 for ten more reads, and the 17 tables are unchanged. `--ipm clean` on a release tree of the review's working tree: rc=0, 34 PASS, 0 FAIL, stack removed. The `BridgeTest` review patches (the `#RestartMessage` references, the teardown order, `SetMark` without a loaded package, `UnchangeFile`, `TRollback 1`) were compiled on slot A and not run on a stack in this pass; they change nothing on the passing path.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The freshness mark is a digest of the copied package files, computed in `Bridge.Invoke` at every call and compared with the digest kept on `ocudocket` at the process's first import. A changed file, a file added to any of the three folders, or a loaded package with no mark is refused with the restart text (now `Bridge.RestartMessage`; `Bridge.Stale` tests for it). The same files copied again run. `Installer.CheckPlugins`, `Figures.CheckFigures` and `Figures.CompareFigures` pass the refusal through without `PluginMessage`. `^OcuDocket.Config("pythonStamp")` has no writer or reader.

**Files changed.**
- `src/OcuDocket/Rules/Bridge.cls`: `RestartMessage`, `Stale`, the call-time digest in `Invoke`.
- `src/OcuDocket/Core/Config.cls`: `RecordPythonStamp` and `PythonStamp` removed.
- `src/OcuDocket/Ops/Installer.cls`, `src/OcuDocket/Ops/Figures.cls`: the stamp step removed; the refusal passes through.
- `src/OcuDocket/Test/Rules/BridgeTest.cls`: 9 to 12 tests (probe, same-bytes, same-length change, three-folder and `Figures` cases included).
- `src/OcuDocket/Test/Core/ConfigTest.cls` (30 to 29), `src/OcuDocket/Test/Ops/InstallerTest.cls` (first-record needle).
- `ci/install-tier/ipm.sh` (same-session repeat, three lines), `ci/install-tier/rules.sh` (two stamp checks removed), `ci/tier.sh` (comment).

**Review.** 28 findings: 5 medium and 23 low, none high. Patches applied: 3 medium entries (byte and folder coverage of the digest, the `Figures` pass-through, the `ipm.sh` mutation run) and 2 low (doc comment, header). Deferred: none. The other 21 low were rejected, each with its reason in the triage log.

**Follow-up review recommended: false.** Three medium entries were patched, but every patch was re-run: `BridgeTest` 12/12 twice after them, each new assertion goes red under its mutation, and the three `(once)` runs ran on the patched tree. No unverified risk remains to name.

**Verification.**
- Slot A: `ConfigTest` 29/29, `InstallerTest` 17/17 (`ocudocket-slot-a`, IRIS 2026.1).
- `ci/static-checks.sh` exit 0; the `ci/signature.py` diff against `ci/seams.txt` is empty; `bash -n` and `install-tier-cli`, `tier-checks`, `tier` shell tests exit 0.
- Throwaway stack: `BridgeTest` 12/12 twice; 0.23 ms per bridge call with the digest; stack removed.
- (once) `--ipm clean`: rc=0, FAIL 0, 32 PASS, the three same-session lines pass. `--rules`: rc=0, FAIL 0. Tier 2: PASS, 39 classes, 314 methods (312 before this story, +2), no stack left.
- Mutations: see `## Verification`; the `ipm.sh` same-session lines go red under a mark that changes with every install.

**Residual risks.** A bridge call made during an install's file copy can be refused once and runs again after (spec Risks). `^OcuDocket.Config("pythonStamp")` stays on upgraded instances, unread. AC 2's stale states are made with a probe file and a removed mark, not by an older bridge or a real IPM rollback (spec decision).
