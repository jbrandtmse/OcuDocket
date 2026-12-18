---
title: 'Epic 12 burn-down: one home for the copied test helpers, and a not-listed failure that says why'
type: 'refactor'
created: '2026-12-09'
status: 'done'
baseline_revision: 'de5f155a51c82229308b218975f393f25f111479'
baseline_commit: 'de5f155a51c82229308b218975f393f25f111479'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred:
  - summary: 'CandidateKpiFixture.QuietKinds keeps its own copy of the withdrawn-record shell; once Epic 16 merges, make it call QuietFixture.Quiet(..#QuietUid, ..#QuietKind) (DW-509 residual, Rule 2)'
    evidence: 'CandidateKpiFixture.cls L836-845 is an Epic 16 file (edited on OCD-epic16), so this story may not change it'
    location: 'src/OcuDocket/Test/Product/CandidateKpiFixture.cls'
    severity: low
---

<intent-contract>

## Intent

**Problem:** Stories 12.6 and 12.2 copied test helpers between classes: the withdrawn-record shell that quiets a real step 2a decision (`PackFirstListTest.QuietReal`, `StopBuyingPlanTest.QuietOther`, both from `CandidateKpiFixture.QuietKinds`; DW-509) and `Press`, `Approve` and `PlanOf` (`StopBuyingPlanTest` from `ShippingRulePlanTest`; DW-518). A fix to one copy misses the others. Also, when the recorded storm warning is not listed, `IssueKpiFixture.NotListed` names only the state, so a hosted red (DW-481) cannot be diagnosed from its log.

**Approach:** Two new helper classes of this epic, named so tier 2 does not run them: `OcuDocket.Test.Flow.QuietFixture` (quiet a real kind by uid and kind) and `OcuDocket.Test.Flow.DecisionPlanCase` (the shared `PlanOf`, `Press`, `Approve`, which both plan tests extend). `NotListed` adds one diagnostic line: the record's state and cause, its issue's status and the issue's latest analysis. Test code only.

## Boundaries & Constraints

**Always:**
- Every class keeps its `Test` method count and every assertion unchanged: `ShippingRulePlanTest` 7, `StopBuyingPlanTest` 5, `PackFirstListTest` 5.
- Helper class names do not end in `Test` (tier 2 runs `OcuDocket.Test.*Test`). Only methods named `Test*` run.
- `NotListed` returns an error in exactly the cases it does today; only its text grows, on one line (the humidity-task script prints it in one `RES` line). A diagnostic read that fails never changes the status (Try/Catch: it then says the diagnosis could not be read).
- New SQL is constant text with `?` parameters (U-130); table names are written out, never concatenated.
- Each class leaves `^OcuDocket.Config`, `^OcuDocket.State`, `^OcuDocket.Test`, the minimum days and the analysis item's process instances as it found them, with 0 uncompleted analyses.
- Tests run only on a throwaway stack `s128` from `ci/stack.sh`, one class per call. Slot A is used only to load and compile.

**Never:**
- Edit any `Flow/**`, `Product/**`, engine, `contract/**`, `ci/**` or `python/**` file, or a contended path.
- Edit Epic 16's test files: `CandidateKpiFixture`, `ShippingRuleCase`, `ShippingRuleTest`, `ApproveTest`, `RecomputeTest`, `MinimumDaysTest`, `SettingsAreaTest`, `KpiReaderTest`, `ApproveFlowTest`, `MinimumDaysFlowTest`, `OnTimeTest`, `ShippableStockTest`, `StepOneCase`.
- In `PackFirstListTest`, change anything but the bodies of `QuietReal` and `UnquietReal` and `QuietReal`'s doc comment. The class doc, `OnAfterAllTests` and `Wipe` (Epic 16's hunks) stay byte-identical.
- Change product behavior, or add a clock read (AD-3, `ci/clock.py`).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Quiet a real kind (DW-509) | `QuietFixture.Quiet("shipping-rule__all","shipping-rule")`, with or without an earlier record | Any record of that uid is deleted, then a withdrawn record with the empty decision shell is written to `OcuCandidate`. The next recompute writes nothing for it (AD-27) | Returns the data API's create status |
| Unquiet | `QuietFixture.Unquiet(uid)` | That record is deleted. Nothing happens when there is no record | No error |
| Shared plan helpers (DW-518) | `ShippingRulePlanTest` and `StopBuyingPlanTest` call `PlanOf`, `Press`, `Approve` | Each is resolved from `DecisionPlanCase`, with the subclass's `Kind`, `KindUid`, `Command` and `Who` | As today |
| Not listed, record found (DW-481) | A failed `OcuHumidPeriod` record with cause `product`, an issue for it in status `closed` and one analysis (sequence 1, `failed`) | `NotListed(uid, "failed")` is an error whose text keeps today's sentence and adds the record's state and cause, the issue's uid and status, and the latest analysis's sequence and status | Error status, as today |
| Not listed, no record | `NotListed("", "not listed after 150 seconds")` | Today's sentence with `(no record)`, plus a diagnosis saying there is no record | Error status |
| Not listed, no issue | A record with no `issueUid` and no issue whose `impactedObjectId` is its uid | The diagnosis says `no issue` and `no analysis` | Error status |

</intent-contract>

## Code Map

- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls` L825-851 -- READ-ONLY (Epic 16). `QuietKinds` holds the original shell: record `{uid, kind, subject:"all", state:"withdrawn"}`, with `detail` set to the JSON of `{"acts":false,"deadline":"2026-12-11","facts":[],"group":"kinds","moneyAtRisk":"0.00","options":[],"params":{}}` as a string, `DataApi.Delete` then `DataApi.Create` on `PathOf("OcuCandidate")`.
- `src/OcuDocket/Test/Flow/PackFirstListTest.cls` L95-116 -- `QuietReal` (L99-109; its shipping part L103-108 is the copy) and `UnquietReal` (L112-116). Epic 16's branch changes only L6-9, `OnAfterAllTests` and `Wipe` (`git diff $(git merge-base HEAD OCD-epic16) OCD-epic16 -- <file>`).
- `src/OcuDocket/Test/Flow/StopBuyingPlanTest.cls` -- `OnBeforeOneTest` L101-107 calls `QuietOther` L109-117 (the copy). `PlanOf` L134-143, `Press` L232-246, `Approve` L250-261, `Row` L264, `Record` L270 and `Calls` L217 duplicate `ShippingRulePlanTest`. Its own: `Kind`, `KindUid`, `Command`, `Who` and `OtherKind`/`OtherUid` parameters, `Clean`, `Canons`, `Differing`, `Lines`, `Dated`, `Cancelled`, `JournalRows`, `Entries`, `LineFacts`, `ClearDates`.
- `src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls` (not an Epic 16 file; 12.6 edited it) -- the originals: `PlanOf` L245-256, `Calls` L287-291, `Press` L293-309, `Approve` L311-325 (keep this doc: an empty id names none), `Row` L579-583, `Record` L585-589. `Command` and `Who` are its parameters. Extends `ShippingRuleCase` L21.
- `src/OcuDocket/Test/Api/ShippingRuleCase.cls` -- READ-ONLY (Epic 16). It is the base of both plan tests (`Kind`, `KindUid`, `Raise`, `OptionOf`, `Clean`, `RealUids`). Epic 16 adds no `PlanOf`, `Press` or `Approve` to it (checked on `OCD-epic16`), so the new case does not collide with it.
- `src/OcuDocket/Test/Api/ListsCase.cls` L14 -- `Parameter Object = "OcuCandidate"`.
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls` (not an Epic 16 file) -- `ListRecorded` L113-145 calls `NotListed` L184-188 (`[ Private ]`). Read: `RecordedObject`, `RecordedState` L147, `RecordedLine` L170-181 (issue lookup by `impactedObjectId`) and `LatestAnalysis` L461-478 (`found`, `sequence`, `status`). Test seams: `Record` L531, `AddIssue` L410, `AddAnalysis` L419, `RemoveIssues` L428, `Load`/`Unload` L277/L318. `CandidateKpiFixture` overrides `Object` but inherits `ListRecorded`, so the diagnosis reads `SC_Data.OcuHumidPeriod` by name, never `..#Object`.
- `src/OcuDocket/Ops/OcuHumidPeriodObject.cls` L25-36 -- columns `state`, `issueUid`, `cause` (action or product).
- `src/OcuDocket/Test/Flow/IssueKpiTest.cls` L17-33 -- the pattern for `Load`/`Unload` in `OnBeforeAllTests`/`OnAfterAllTests`, and for `Guard`. `src/OcuDocket/Test/Product/IssuesTest.cls` -- issues made by SQL under a trigger no KPI has.
- `ci/tier2/humidity-task.test.sh` L64-75 -- prints the `LoadHeads` error text in its FAIL line: this is the log DW-481 needs.
- `ci/tier.sh` L66-70, L96 -- tier 2 runs `src/OcuDocket/Test/**/*Test.cls` outside Tier3. `--list` gives 92 classes, 906 methods and 15 scripts before this story.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Test/Flow/QuietFixture.cls` (new, `Extends %RegisteredObject`) -- `Parameter Object = "OcuCandidate"`. `ClassMethod Quiet(uid As %String, kind As %String) As %Status` deletes the record of the uid and creates the withdrawn shell (the same fields as `QuietKinds`). `ClassMethod Unquiet(uid As %String)` deletes it. The class doc says what it pins and that it is the one home of the shell (DW-509).
- `src/OcuDocket/Test/Flow/DecisionPlanCase.cls` (new, `Extends OcuDocket.Test.Api.ShippingRuleCase`) -- declares `Parameter Command;` and `Parameter Who;` (each subclass sets them). It holds `PlanOf`, `Press`, `Approve` (with `ShippingRulePlanTest`'s doc), `Row`, `Record` and `Calls`, moved verbatim from `ShippingRulePlanTest`. No `Test` methods. The class doc says the subclass gives `Kind`, `KindUid`, `Command` and `Who` (DW-518).
- `src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls` -- Extend `DecisionPlanCase`, remove the six moved methods, and keep everything else (DW-518).
- `src/OcuDocket/Test/Flow/StopBuyingPlanTest.cls` -- `OnBeforeOneTest` calls `##class(OcuDocket.Test.Flow.QuietFixture).Quiet(..#OtherUid, ..#OtherKind)`. Remove `QuietOther`. Extend `OcuDocket.Test.Flow.DecisionPlanCase`. Remove `PlanOf`, `Press`, `Approve`, `Row`, `Record` and `Calls`, and update the class doc to name the case (DW-509, DW-518).
- `src/OcuDocket/Test/Flow/PackFirstListTest.cls` -- In `QuietReal`, keep the `QuietKinds` call and the `ShippingRuleKpi` guard, and replace L104-108 with `Quit ##class(OcuDocket.Test.Flow.QuietFixture).Quiet(..#ShippingUid, ..#ShippingKind)`. In `UnquietReal`, the shipping delete becomes `QuietFixture.Unquiet(..#ShippingUid)`. `QuietReal`'s doc may name `QuietFixture`. Nothing else in the file changes (DW-509).
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls` -- `NotListed` drops `[ Private ]`. Its text is today's sentence, then a space and `Diagnosis(uid)`. New `ClassMethod Diagnosis(uid As %String) As %String` gives one line: `Record: state <s>, cause <c or none>; issue <uid or none> <status>; latest analysis <sequence> <status> (or none).` The issue is the record's `issueUid`, or else the last issue whose `impactedObjectId` is the uid. It uses `LatestAnalysis`, reads inside Try/Catch, and with an empty or unknown uid says `Record: none.` `ListRecorded`'s logic is unchanged (DW-481).
- `src/OcuDocket/Test/Product/NotListedTest.cls` (new, `Extends %UnitTest.TestCase`, STACK ONLY) -- `OnBeforeAllTests` calls `IssueKpiFixture.Load()` and sets `Ready`, as `IssueKpiTest` does. `OnAfterAllTests` calls `Unload()`. `OnAfterOneTest` removes its issues (`RemoveIssues` with trigger `OcuZzNotListedTrigger`, which no KPI has) and its record. Test 1: a `zz-test-notlisted__...` record of kind `zz-not-listed` (not the fixture KPI's kind), set `failed` with cause `product` (`Record`, then one constant SQL update of `cause` and `issueUid`), an `AddIssue` in status `closed` and an `AddAnalysis` (1, `failed`). The `NotListed` text contains `failed`, `product`, the issue uid with `closed`, and `1 failed`. Test 2: a record with no `issueUid` and no issue: the text says `no issue` and no analysis (the matrix row "no issue"). Test 3: `NotListed("", ...)` keeps `(no record)` and says `Record: none.` Every test asserts `$$$ISERR`.

**Acceptance Criteria:**
- Given the tree after this story, when it is searched (the two grep commands under Verification), then the withdrawn-record shell appears only in `QuietFixture` and in `CandidateKpiFixture.QuietKinds` (the original, an Epic 16 file), and `ShippingRulePlanTest` and `StopBuyingPlanTest` define none of `PlanOf`, `Press`, `Approve`, `Row`, `Record` and `Calls`: `DecisionPlanCase` holds them. A `git diff` against the story base shows no change to any Epic 16 test file listed under Never, and no change to `PackFirstListTest` outside `QuietReal` and `UnquietReal`.
- Given a fresh `s128`, when `StopBuyingPlanTest`, `ShippingRulePlanTest`, `PackFirstListTest` and `NotListedTest` each run in their own session, forward and then reversed on a new stack, then they pass 5/5, 7/7, 5/5 and 4/4. A snapshot after each class shows 0 uncompleted analyses and only the `sys` job key, and `AfterInstallTest` passes 15/15 after them (Integration: the consumers `StopBuyingPlanTest` and `PackFirstListTest` read `QuietFixture` and leave no running analysis; `StopBuyingPlanTest` and `ShippingRulePlanTest` read `DecisionPlanCase` and their Approves are applied).
- Given the whole tree, when `bash ci/tier.sh 2` runs, then it ends `PASS tier 2: 93 classes, 910 methods, 15 scripts` with rc=0 (909 before QA added `NotListedTest`'s fourth method).

### Review Findings

Code review 1 (2026-12-09), tier full-opus, layers blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor: 42 rows, 9 entries (high 0, medium 1, low 8), the rest rejected below.

- [x] [Review][Patch] `Diagnosis` drops the record's `issueUid` when the product holds no issue of that uid (DW-481's "not held" case: `Reconcile.IsFailing`, `Issues.Held`) and falls back, so the line reads "no issue" and the record's link is lost; no test covered it. MED, fix-risk low (one branch of a test fixture's log line, pinned by a new assertion in test 1) [src/OcuDocket/Test/Product/IssueKpiFixture.cls:206]
- [x] [Review][Patch] `Diagnosis`'s doc says every failed read says "could not be read"; a failed analysis read (`LatestAnalysis`) reads as "no analysis". LOW, fix-risk low (doc only) [src/OcuDocket/Test/Product/IssueKpiFixture.cls:190]
- [x] [Review][Patch] `NotListedTest` test 4's comment and class doc item (4) say a read fails; the error is the first use of the omitted uid. LOW, fix-risk low (comments only) [src/OcuDocket/Test/Product/NotListedTest.cls:129]
- [x] [Review][Patch] `NotListedTest`'s class doc narrates history ("the sentence it always had") and runs to 223 characters on one line (Rule 14). LOW, fix-risk low (doc only) [src/OcuDocket/Test/Product/NotListedTest.cls:1]
- [x] [Review][Patch] `QuietFixture`'s doc says "the plan tests" use it (`ShippingRulePlanTest` quiets stop buying through `ShippingRuleCase`, not this class) and breaks a line mid-sentence. LOW, fix-risk low (doc only) [src/OcuDocket/Test/Flow/QuietFixture.cls:1]
- [x] [Review][Patch] AC 1's `git diff` clause has no command in `## Verification` (the planned commands were lost with the section). LOW, fix-risk low (tracking section) [spec ## Verification]
- [x] [Review][Patch] AC 3 as amended (910 methods) was never observed in a full tier 2 run. LOW, fix-risk low (a run, no code) [spec ## Verification]
- [x] [Review][Defer] `ShippingRulePlanTest` and `StopBuyingPlanTest` each still carry the press-record, decision-log and `^OcuDocket.State` clean-up, the `^OcuDocket.State` save and restore and the command build (12.2's copy, outside DW-518's three helpers); `ApproveTest`, `ConfirmTest`, `ChangesTest` and two tier 3 classes carry the same per-class clean-up [src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls:219, src/OcuDocket/Test/Flow/StopBuyingPlanTest.cls:111] — deferred: LOW, not a two-way door (the spec keeps everything else in both classes; the idiom spans an off-limits Epic 16 file), wontfix-accepted DW-523
- [x] [Review][Defer] No test asserts the record `QuietFixture.Quiet` writes; a no-op `Quiet` leaves `StopBuyingPlanTest` green and turns only `AfterInstallTest` red (QA's mutation) [src/OcuDocket/Test/Flow/QuietFixture.cls:18] — deferred: LOW, not a two-way door (a new test class changes AC 3's counts), wontfix-accepted DW-524

Rejected:
- Spec damage from the implement commit `69b51511` (the `## Auto Run Result` heading swallowed by a cut-off Review Triage Log row, 26 of 27 triage rows, `## Design Notes`, the planned Verification commands, Shared surfaces and mutation table): real, but the fix edits the spec under review; reported to the lead.
- Stale counts after QA's fourth method (AC 2 "3/3", the Auto Run Result's "3 tests", Tasks' "Every test asserts `$$$ISERR`"): real, but the fix edits the spec; reported to the lead.
- `QuietKinds` deferred "on a wrong premise", DW-522 terminal: false. `origin/OCD-epic16` edits `CandidateKpiFixture.cls` (the layer's own evidence), so the lead's off-limits list binds; DW-522 is a LOW (Rule 15: `burndown` never owns a LOW) with a reopen probe.
- `NotListedTest` loads the whole fixture (`Load`, with `Attach` and `Detach`) where `LoadHeads` would do: by-design, the spec's task names `Load()` "as IssueKpiTest does".
- `ListRecorded` builds `NotListed`, now with `Diagnosis`, on every poll: low, rejected. The spec keeps `ListRecorded`'s logic; at most 30 small reads over 150 s on a path that is already failing, and a diagnosis 5 s older reads the same for a 150 s condition.
- AC 2's mutations show only `StopBuyingPlanTest`; matrix rows have no `mutation:` line; the planned "`NotListed` without `Diagnosis`" was not run: false against Rule 19 (one demonstrated mutation per AC; AC 2 has two, DW-481 two).
- The precedence and `ORDER BY %ID DESC` of the issue lookup are unpinned: the precedence is now pinned by the not-held assertion (the issue naming the record still exists, so a fallback-first lookup goes red); "deleting the `issueUid` block stays green" is false (the status stays empty, so "issue ... closed" goes red); `DESC` is low, rejected (which of several issues naming one record a log line names; a pin needs a second issue and analysis).
- `Diagnosis`'s Catch drops the exception text, and an error raised at fetch time reads as no row: low, rejected (queries of fixed tables; the fix adds branches). The doc now says what the method does.
- Test 4 depends on the process's handling of undefined variables: false as a defect; another setting turns it red, never falsely green.
- `QuietFixture` with an empty uid sends a DELETE to the collection: low, rejected (every caller passes a constant parameter; the moved code had no guard either).
- `Unquiet` drops a failed Delete, so Create fails with a duplicate error: low, rejected (moved verbatim; Create's status still fails the setup).
- `DecisionPlanCase` with an empty `Command` or `Who` throws: false; a subclass that sets neither fails loudly at its first Approve, and both subclasses set them.
- `Press` raises INVALID OREF when the option is not served: low, rejected (moved verbatim; the test errors, it never passes).
- The fallback issue lookup does not filter `impactedObjectType`: false; a uid is the kind and the subject (AD-27) and each kind has one head object.
- NULL, `$C(0)` or a line break in the state or a status: false; product enum values, and the cause and `issueUid` `$C(0)` are handled.
- `ShippingRulePlanTest`'s class doc changed although its task says keep everything else: false; it named the old superclass, which the task's Extend made wrong.

## Spec Change Log

- 2026-12-09 lead repair after code review: the implement commit 69b51511 had cut the Review Triage Log and dropped `## Design Notes`, the planned Verification and the `## Auto Run Result` heading. Design Notes and the planned Verification are restored from the plan-stage spec (de5f155a); the Auto Run Result is back under its heading; 26 lost triage rows are not recoverable (counted in the pass summary). AC 2 now reads 4/4 for `NotListedTest`.

- 2026-12-09 QA: `NotListedTest` gained a fourth `Test` method (the `Diagnosis` catch branch). Tier 2 lists 93 classes, 910 methods, 15 scripts (`ci/tier.sh 2 --list`). Not re-run in full (the lead's rule); the class count is unchanged.

## Review Triage Log

### 2026-12-09 — Review pass
- verdicts: 27 findings — high 0, medium 3, low 16, false 8, maybe-false 0
- findings:
  - (The other 26 rows of this pass were lost when the implement commit 69b51511 cut this line; the counts above and the Auto Run Result summary stand for them. Lead repair, 2026-12-09.)

## Design Notes

**Lead note (spec gate, 2026-12-09):** `PackFirstListTest.cls` is NOT edited on Epic 16's branch: `git diff --name-only origin/feature/OCD_OcuDocket_Build...origin/OCD-epic16` (Epic 16 head d4f3cf3f) lists no such file. The epic AC ("no file Epic 16 also edits is changed") therefore holds as written; no amendment. Keep the edit to `QuietReal`/`UnquietReal` anyway (smallest change). Epic 16's test files are: `SettingsAreaTest`, `ShippingRuleCase`, `ShippingRuleTest`, `OnTimeTest`, `ShippableStockTest`, `StepOneCase`, `ApproveTest`, `MinimumDaysTest`, `RecomputeTest`, `CandidateKpiFixture`, `KpiReaderTest`, `ApproveFlowTest`, `MinimumDaysFlowTest`: extending `ShippingRuleCase` without editing it is fine.

**Architecture decisions:** AD-22 (tests in tiers; tier 2 on an instance), AD-23 (only `ci/stack.sh` starts a stack; each lane has its own), AD-27 (the candidate writer writes nothing for a withdrawn record: this is why the quiet shell works) and AD-3 (no clock read in the new code). No AC contradicts an AD.

**Ledger inbox (Rule 17):** DW-509 is addressed by the `QuietFixture` tasks and AC 1-2. DW-518 is addressed by the `DecisionPlanCase` tasks and AC 1-2. DW-481 is addressed by the `IssueKpiFixture` and `NotListedTest` tasks and the matrix rows "Not listed". None is declined.

**Decided in-stage:**
- *`PackFirstListTest` is edited, narrowly.* The epic's AC says no file Epic 16 also edits is changed, and Epic 16's branch does edit `PackFirstListTest`. But the lead's dispatch for this plan says to make both callers use the new method, and its list of files not to edit leaves this one out. Removing the copy without editing the file is impossible. The edit is limited to the bodies of `QuietReal`/`UnquietReal` (Epic 12's own lines from 12.6, which Epic 16's hunks do not touch), so the merge gains no new conflicting hunk. Recommended for the lead's gate (Rule 5, apply and report): change the AC to "... except the bodies of `PackFirstListTest.QuietReal`/`UnquietReal`".
- *Names:* `QuietFixture` (after `ExecutorFixture` and `WriterFixture`) and `DecisionPlanCase` (after `ShippingRuleCase`). Neither ends in `Test`.
- *`Row`, `Record` and `Calls` move with the three named helpers.* They are identical one-line delegations in both classes, and moving them adds no risk.
- *A new test class instead of a new method.* Adding a method to `IssueKpiTest` would change its count. `NotListed` loses `[ Private ]` so that the test reaches the surface the script prints.
- *`..#Kind`, `..#Command` and `..#Who` in inherited methods take the subclass's value.* This is already proven: `StopBuyingPlanTest` overrides `Kind` and `KindUid` and inherits `ShippingRuleCase.Raise`.

**Extend, don't copy (Rule 2):** `QuietFixture.Quiet` is a sibling of `CandidateKpiFixture.QuietKinds`. It cannot extend it, because that file belongs to Epic 16. Residual for the lead to route after Epic 16 merges: `QuietKinds` should call `QuietFixture.Quiet(..#QuietUid, ..#QuietKind)`. `DecisionPlanCase` takes the place of the ledger's suggested home, `ShippingRuleCase`, which belongs to Epic 16.

**Consumes:** `ShippingRuleCase`, `IssueKpiFixture.Load/Record/AddIssue/AddAnalysis/LatestAnalysis`, `DataApi`. **Consumed-by:** `StopBuyingPlanTest`, `PackFirstListTest` (QuietFixture); `StopBuyingPlanTest`, `ShippingRulePlanTest` (DecisionPlanCase); `ci/tier2/humidity-task.test.sh` and every `ListRecorded` caller (`NotListed` text). Integration is shown by AC 2, against a real stack.

**Footprint extensions (report):** `src/OcuDocket/Test/Flow/PackFirstListTest.cls`, `src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls` and `src/OcuDocket/Test/Product/IssueKpiFixture.cls`, all test code outside Epic 16's files.

## Verification

Searches (AC 1), from the worktree root; expected output in brackets:
- `grep -rn '"state": "withdrawn"' src/OcuDocket/Test` [two lines: `Product/CandidateKpiFixture.cls` (Epic 16's original) and `Flow/QuietFixture.cls`]
- `grep -cE '^(Class)?Method +(PlanOf|Press|Approve|Row|Record|Calls)\b' src/OcuDocket/Test/Flow/StopBuyingPlanTest.cls src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls` [0 and 0; `DecisionPlanCase.cls` holds all six]

Stack runs (QA, throwaway stack `q128`, `OCD_STACK_CAP=8`, one class per call, torn down): forward `ShippingRulePlanTest` 7/7, `StopBuyingPlanTest` 5/5, `PackFirstListTest` 5/5, `NotListedTest` 3/3 (4/4 after QA's method), `AfterInstallTest` 15/15; reversed `AfterInstallTest` 15/15, `NotListedTest` 4/4, `PackFirstListTest` 5/5, `StopBuyingPlanTest` 5/5, `ShippingRulePlanTest` 7/7, `AfterInstallTest` 15/15. The snapshot (`^OcuDocket.Config`, `^OcuDocket.State`, `^OcuDocket.Test`, uncompleted `OcuDocket_Product.Analysis` rows, job keys of OcuDocket Analysis) after every class: 0 uncompleted, only the `sys` key, and no diff except `^OcuDocket.State("changeNumber")` after `PackFirstListTest`. F-14: `bash ci/static-checks.sh` rc=0, `bash ci/tests/python-unit.test.sh` rc=0 (1102 tests).

Mutations (QA; each applied to a scratch copy loaded over the class on the stack, or to the tree with a backup copied back; `git status --short` showed only `NotListedTest.cls` changed before and after):
- mutation: `StopBuyingPlanTest` regains a `Calls` method (AC 1, no copies of the helpers) -> the second search prints 1 for that file instead of 0; and a literal `"state": "withdrawn"` added to `PackFirstListTest` -> the first search prints 3 lines instead of 2. Restored, both back to 0 and 2.
- mutation: `QuietFixture.Quiet` returns `$$$OK` without writing the record (AC 2, DW-509) -> `StopBuyingPlanTest` still passes 5/5 but the snapshot shows 3 uncompleted analyses and job keys 147, 149, 151 beside `sys`, and `AfterInstallTest:TestAnAnalysisItemThatRunsAlreadyIsRestarted` goes red ("the analysis item OcuDocket Analysis did not start"). A fresh stack followed.
- mutation: `DecisionPlanCase.Approve` sends `PressId = ""` (AC 2, DW-518) -> `StopBuyingPlanTest` 3 of 5 pass: `TestAnApproveOfKeepIsAppliedChangesNoLineSettlesTheRecordAndWritesOneEntry` and `TestAnApproveOfKeepWhoseSettleWriteFailsIsAppliedAndTheErrorIsInTheEventLog` red.
- mutation: `IssueKpiFixture.Diagnosis` prints `cause none` always (DW-481, matrix row "record found") -> `NotListedTest:TestAFailedRecordWithAnIssueAndAnAnalysisIsNamedInTheError` red ("the record's cause is named").
- mutation: `IssueKpiFixture.Diagnosis`'s Catch text changed to `Record: none.` (DW-481, a failed diagnostic read never raises) -> `NotListedTest:TestAReadThatFailsSaysTheDiagnosisCouldNotBeReadAndNeverRaises` red.
- mutation: `QuietFixture.cls` renamed `QuietFixtureTest.cls` in a scratch copy of the tree (AC 3, the helper must not be run by tier 2) -> `ci/tier.sh 2 --list --from <copy>` prints 94 classes instead of 93. The full tier 2 is not re-run by QA.

Files created by QA:
- (QA) `src/OcuDocket/Test/Product/NotListedTest.cls` (a fourth `Test` method, `TestAReadThatFailsSaysTheDiagnosisCouldNotBeReadAndNeverRaises`, pins the `Diagnosis` catch branch; the two throw-on-failed-query branches stay untested: a query on a fixed table cannot be made to fail without breaking the instance, and they change only a log line's text).

Review (code review 1, 2026-12-09):
- AC 1, its `git diff` clause, from the worktree root against the story base `b8532ff1`: `git diff --quiet b8532ff1 -- src/OcuDocket/Flow src/OcuDocket/Product contract ci python` plus the nine Epic 16 test files this branch holds (`SettingsAreaTest`, `ShippableStockTest`, `MinimumDaysTest` and `MinimumDaysFlowTest` exist only on Epic 16's branch) [rc=0], and `git diff -U0 b8532ff1 -- src/OcuDocket/Test/Flow/PackFirstListTest.cls | grep '^@@'` [three hunks: L98 `QuietReal`'s doc, L104 `QuietReal`, L115 `UnquietReal`]. Both observed as bracketed.
- mutation: `IssueKpiFixture.Diagnosis` clears a record's `issueUid` that names no issue and falls back to the issue naming the record (HEAD's version, loaded over the class on the throwaway stack `r128`, then the patched version loaded back; the tree untouched) -> `NotListedTest:TestAFailedRecordWithAnIssueAndAnAnalysisIsNamedInTheError` red ("the issue the record names is named not held, before the issue that names the record"). With the patch, `NotListedTest` 4/4 before and after the mutation. `r128` taken down.
- Slot A compile (`ocudocket-slot-a`, 2026.1, web 52860, `SC`): `IssueKpiFixture`, `NotListedTest` and `QuietFixture` clean. F-14 after the patches: `bash ci/static-checks.sh` rc=0, `bash ci/tests/python-unit.test.sh` rc=0 (1102 tests).
- `bash ci/tier.sh 2` after the patches, on its own stack: `PASS tier 2: 93 classes, 910 methods, 15 scripts`, rc=0 (`tier_seconds=1238`), no stack of this worktree left (AC 3 as amended, observed).


### Planned verification (from the plan stage, restored by the lead)

**Setup** (as Story 12.6): every call exports `TMPDIR=<stage scratchpad>`.
- Fresh tree: `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-128; bash ci/release-tree.sh --ref "$t" "$D"`.
- Stack: `OCD_STACK_CAP=8 bash ci/stack.sh up --name s128 --from "$D" > "$TMPDIR/s128-up.log" 2>&1; echo rc=$?`. Expect rc=0 and attempt=1. Take it down with `bash ci/stack.sh down --name s128`. Run one stack at a time.
- Running class C: `printf '%s\n' 'Set ^UnitTestRoot="/tmp/ocd-unit"' 'Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")' 'Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")' Halt | bash ci/stack.sh session --name s128 SC > "$TMPDIR/C.log" 2>&1`. Read the totals from `%UnitTest_Result`, as `ci/tier.sh`'s `unit.cos` does. A call over about 180 s is moved to the background: wait for its notice, and never start a second call meanwhile.
- Snapshot N, as in 12.6: `ZWrite ^OcuDocket.Config,^OcuDocket.State,^OcuDocket.Test`, the minimum days, `SELECT COUNT(*) FROM OcuDocket_Product.Analysis WHERE %IsCompleted = 0`, and the job keys of `^IRIS.Temp.EnsHostMonitor("SC","OcuDocket Analysis","%Job",*)`.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/clock.py check && bash ci/static-checks.sh` -- expected: exit 0.
- (loop) `git diff --quiet -- src/OcuDocket/Flow src/OcuDocket/Product src/OcuDocket/Test/Product/CandidateKpiFixture.cls src/OcuDocket/Test/Api ci python contract && git status --short` -- expected: exit 0. The only changes are the seven files in Tasks.
- (loop) `git diff -U0 -- src/OcuDocket/Test/Flow/PackFirstListTest.cls | grep '^@@'` -- expected: hunks only inside `QuietReal`/`UnquietReal` (current L95-116).
- (loop) `grep -rln '"moneyAtRisk": "0.00", "options": \[\]' src/OcuDocket/Test | sort` -- expected: exactly `src/OcuDocket/Test/Flow/QuietFixture.cls` and `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`. Today it lists those plus `PackFirstListTest` and `StopBuyingPlanTest`.
- (loop) `grep -rn 'Method \(Press\|Approve\|PlanOf\)(' src/OcuDocket/Test` -- expected: `DecisionPlanCase` (PlanOf, Press, Approve), plus `ApproveTest` (Press, Approve) and `ConfirmTest` (Press), which are unchanged. Those two have their own signatures for other commands and are not copies of these helpers. No hit is left in `ShippingRulePlanTest` or `StopBuyingPlanTest`.
- (loop) Slot A, compile only: `iris_server_info` on `ocudocket-slot-a` (2026.1, web 52860), then `iris_doc_load` and `iris_doc_compile` in `SC` for `QuietFixture`, `DecisionPlanCase`, `StopBuyingPlanTest`, `ShippingRulePlanTest`, `PackFirstListTest`, `IssueKpiFixture`, `CandidateKpiFixture` (a subclass, unchanged) and `NotListedTest` -- expected: clean.
- (loop) Forward, on a fresh `s128`, one class per call: Snapshot 0, `OcuDocket.Test.Flow.StopBuyingPlanTest`, Snapshot 1, `OcuDocket.Test.Flow.ShippingRulePlanTest`, Snapshot 2, `OcuDocket.Test.Flow.PackFirstListTest`, Snapshot 3, `OcuDocket.Test.Product.NotListedTest`, Snapshot 4, then `OcuDocket.Test.Ops.AfterInstallTest`. Expected: 5/5, 7/7, 5/5, 3/3 and 15/15. Snapshots 1-4 show 0 uncompleted analyses and only the `sys` job key. Config, State (apart from the `changeNumber` counter, as ruled in 12.6) and Test are as in Snapshot 0.
- (loop) Reversed, on a new fresh `s128` (down, then up): `NotListedTest`, `PackFirstListTest`, `ShippingRulePlanTest`, `StopBuyingPlanTest`, then `AfterInstallTest`, with a snapshot after each. Expected: the same counts, the same snapshots, and 15/15. Then `bash ci/stack.sh down --name s128`.
- (once) `bash ci/tier.sh 2 > "$TMPDIR/tier2.log" 2>&1; echo "rc=$?" >> "$TMPDIR/tier2.log"`, run with `s128` down first. It takes about 21 min and moves to the background, so poll `tail -n 3 "$TMPDIR/tier2.log"` with short foreground calls until the `rc=` line appears. Expected: `PASS tier 2: 93 classes, 909 methods, 15 scripts` (or what `bash ci/tier.sh 2 --list` prints) and `rc=0`.
- (once) `bash ci/tests/python-unit.test.sh > "$TMPDIR/py.log" 2>&1; echo rc=$?` -- expected: rc=0 (no Python is touched).
- (once) `bash ci/stack.sh ls` -- expected: no `s128` or `tier2` project of this worktree left.

**Shared surfaces:** the tier 2 class roster and method count (92/906 → 93/909); the `shipping-rule__all` and `stop-buying__all` withdrawn records (`QuietFixture`, `QuietKinds`, `ShippingRuleCase.Clean`); the superclass chain of `ShippingRulePlanTest` and `StopBuyingPlanTest`; the text of `IssueKpiFixture.NotListed` (no test asserts on it today: `grep -rn 'The recorded storm warning' src/OcuDocket/Test`). Every test added or changed passes on a fresh environment, in either order.

**Planned mutations (Rule 19).** Load a scratch copy over the stack's class, observe the red, then reload the original. Never edit the tree; afterwards `git status --short` and `git diff --stat` are unchanged.

| AC | Mutation | Red |
| --- | --- | --- |
| 2 (DW-509) | `QuietFixture.Quiet` writes `state: "open"` | Snapshot after `StopBuyingPlanTest` or `PackFirstListTest` shows uncompleted analyses and job keys beside `sys`; `AfterInstallTest:TestAnAnalysisItemThatRunsAlreadyIsRestarted` red right after (as measured for `QuietReal` in 12.6) |
| 2 (DW-518) | `DecisionPlanCase.Approve` sets no `PressId` | `ShippingRulePlanTest` (3 methods) and `StopBuyingPlanTest`'s two keep tests red: both consume the one helper |
| DW-481 | `Diagnosis` leaves out the cause | `NotListedTest` test 1 red |
| DW-481 | `NotListed` without `Diagnosis` | `NotListedTest` tests 1, 2 and 3 red |

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The withdrawn-record shell has one new home, `QuietFixture` (DW-509). `PlanOf`, `Press`, `Approve`, `Row`, `Record` and `Calls` live once in `DecisionPlanCase`, which both plan tests extend (DW-518). `IssueKpiFixture.NotListed` now ends with `Diagnosis(uid)`: the record's state and cause, the issue and its status, and the latest analysis (DW-481). Test code only.

**Files.**
- `src/OcuDocket/Test/Flow/QuietFixture.cls` (new): `Quiet`, `Unquiet`.
- `src/OcuDocket/Test/Flow/DecisionPlanCase.cls` (new): the shared plan helpers.
- `src/OcuDocket/Test/Flow/ShippingRulePlanTest.cls`, `StopBuyingPlanTest.cls`: extend `DecisionPlanCase`, copies removed; `StopBuyingPlanTest` calls `QuietFixture`.
- `src/OcuDocket/Test/Flow/PackFirstListTest.cls`: `QuietReal`, `UnquietReal` and `QuietReal`'s doc only.
- `src/OcuDocket/Test/Product/IssueKpiFixture.cls`: `NotListed` public, plus `Diagnosis`.
- `src/OcuDocket/Test/Product/NotListedTest.cls` (new): 4 tests (QA added the fourth).

**Review.** 27 findings (high 0, medium 3, low 16, false 8). Patched: the `Quiet` mutation now shows `AfterInstallTest` red; `Diagnosis` turns a failed query into the "could not be read" text; test 1 pins the `impactedObjectId` fallback; `NotListedTest` cleans before each test and checks one row updated; three doc comments. Deferred: none new (the `QuietKinds` residual stays in `deferred:`). Rejected rows carry their reasons in the Review Triage Log.

**Follow-up review recommended: true** (three medium entries patched). Unverified risk: the new throw-on-failed-query branches of `Diagnosis` have no test; they only change the text of a log line.

**Verification.** Static checks (`layers`, `signature`, `clock`, `static-checks.sh`) pass. Slot A compile clean. On a fresh `s128`: `NotListedTest` 3/3 after the patches; mutations red as logged. Handoff pass before the patches: forward and reversed on fresh stacks, 5/5, 7/7, 5/5, 3/3, `AfterInstallTest` 15/15, snapshots clean. `bash ci/tier.sh 2`: `PASS tier 2: 93 classes, 909 methods, 15 scripts`, rc=0. `bash ci/tests/python-unit.test.sh` rc=0. `ci/stack.sh ls` shows no stack of this worktree.

**Residual risks.** The handoff saw one run in which `ShippingRulePlanTest` left an uncompleted analysis, which it could not reproduce (the DW-507 race noted in 12.6); tier 2 was green. Footprint extensions: `PackFirstListTest.cls`, `ShippingRulePlanTest.cls`, `IssueKpiFixture.cls` (test code outside Epic 16's files).
