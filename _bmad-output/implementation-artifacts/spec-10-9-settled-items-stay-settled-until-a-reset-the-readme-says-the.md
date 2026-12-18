---
title: 'Story 10.9: Settled items stay settled until a reset, the README says there is no Undo, and the issue flow comment is capped'
type: 'feature'
created: '2026-12-07'
status: 'done'
baseline_revision: 'f2215b716a4ff39ecd76032ee3ad66e34055cb9d'
baseline_commit: 'f2215b716a4ff39ecd76032ee3ad66e34055cb9d'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-6 L173-183, AD-7 L185-195, AD-8 L197-209, AD-12 L269-288, AD-19 L390-400, AD-22 L426-445, AD-27 L492-507 only)'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-10-8-epic-9-deferred-cleanup-part-2-the-on-time-members-and-the-r.md (Verification "Setup" only: the fresh tree and class-call recipes)'
  - '{project-root}/ci/tier3/listed-install.test.sh (the pattern of the new tier 3 script: a copy of the tier stack tree, its own stack, the restore and its wait)'
warnings: ['multiple-goals', 'oversized']
deferred: []
---

# Story 10.9: Settled items stay settled until a reset, the README says there is no Undo, and the issue flow comment is capped

<intent-contract>

## Intent

**Problem:** Nothing shows, end to end, that a decision settled (by an option or leave-as-is), withdrawn or failed, or a job confirmed, withdrawn or failed, stays that way when its condition holds again, and is back open and listed with its capture-time issue after `reset.sh`. Only the storm warning's restore is pinned (`ci/tier3/listed-install.test.sh` check iii) (AC 3, DW-429, DW-430). The README does not say there is no Undo (AC 4). `Issues.Complete` sends any comment length, although the product applies the choice and then answers 500 for a comment over 512 characters (DW-431, tracker #45, unverified). The `Flow/Feed.cls` class doc misstates its prune step (DW-406).

**Approach:** Add a tier 3 script `ci/tier3/settled-reset.test.sh`. Its own stack installs with step 2a and the test decision and job written into a copy of the tree, so the install lists them before the capture. Real presses then settle, fail and confirm them, a row change withdraws two, and a later Approve makes every condition true again. The checks run over HTTP before and after `ci/stack.sh restore`. Add `docs/readme/36-no-undo.md` with a static-check pin. In `Issues.Complete`, cap the comment at 512 characters and, on an error answer, re-read the issue's status with the existing `StatusOf`. Fix the Feed doc.

## Boundaries & Constraints

**Always:**
- The design is unchanged (FR-11, AD-12, AD-27). The candidate match (`python/ocudocket/candidates.py` `match`, pinned by `test_a_settled_withdrawn_or_failed_row_gets_nothing_returned_or_not`), `kpiissues` (E-45) and the saved copy give the behavior. This story pins it and changes none of it.
- The test decision kind and job are `CandidateKpiFixture`'s plug-ins and declarations, written only into the script's throwaway copy of the tree, never committed under `python/` or as `src/` classes. The file texts come from the fixture's own XData, not a second copy.
- Presses go over HTTP as `sam` with `X-OcuDocket-Channel: screen`. Reads validate against the contract's read operations.
- `Issues.Complete` stays the one call that takes a decision (AD-8), and `Api/DecisionsComplete` stays its one production caller. The cap is `$Extract(comment, 1, 512)`: characters, the product's `resolutionNote` MAXLEN (inference: the field the reported 500 fits).
- A choice reads as taken only when the re-read status is `workflow action triggered` (`Triggered`) or `workflow action error` (`ActionError`). An empty, `open`, `workflow` or `closed` status, or a re-read that raises, keeps the call's own error.
- Tier 2 and 3 runs and the restore happen only on this session's `ci/stack.sh` stacks. Slot B is for load and compile only.

**Never:**
- Add a `%ExecDirectNoPriv` or `&sql` read in product code (`python/tests/test_lots_source.py` stays unchanged: `Product/Issues.cls` 5).
- Add a product call, change `Client`, or send a comment from `DecisionsComplete`. `CloseOne` keeps its empty body `{}`, so tracker #45's closeissue half does not apply.
- Edit `web/**`, `contract/**`, `Api/Feeds*`, `Api/Humidity*`, `python/ocudocket_io/weather*`, `data/**`, `demo/**`, the humidity formats or AD-15 (U-128). Change the behavior of `Flow/Feed.cls` (doc only).
- Refactor `listed-install.test.sh`, which `ci/tests/tier.test.sh` pins against a fake tree.
- Name another contest entry, or use a non-US spelling, in the README part.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Listed at install (setup) | Copy tree with steps `0 1 2a`. Decision subjects `all` (base), `zz-keep1`, `zz-break1`, `zz-until1`. Job subjects `all` (base), `zz-break1`, `zz-until1`. | `up` exits 0 on attempt 1. All seven records are open with an `issueUid` and a `listedAt` at or before the capture. `GET /v1/decisions` and `/v1/strip` list them open. Each one's issueUid, listedAt and issue status are recorded. | FAIL, stop |
| Withdrawn (DW-430) | `MakeRows` (adds `zz-test-pol-1`) and `MakeJobRows("zz-break1")`, then a Recompute and a Reconcile through the gate | Decision and job `zz-until1` are withdrawn and their issues read `closed` | — |
| Settled, failed, confirmed | HTTP: Approve `keep` of `zz-keep1`, Approve `cancel` of `zz-break1`, Confirm job `zz-break1`, Confirm job `all` | 200 `applied`, `failed`, `failed`, `applied`. Records `settled`, `failed`/`action`, `failed`/`action`, `confirmed`. | — |
| Condition true again, before a restore (AC 3) | HTTP: Approve `cancel` of decision `all` (deletes `zz-test-pol-1`, so `zz-until1` is returned again). Then a Reconcile through the gate. | `all` is settled. No test decision or job is open. `/v1/decisions` holds only `zz-break1`, marked failed. `/v1/strip` holds job `all` confirmed (no Confirm) and `zz-break1` failed, and neither `zz-until1`. Each record keeps its capture-time issueUid, and the product holds exactly one issue for it. | — |
| After a restore (AC 3, DW-429) | `ci/stack.sh restore` (runs `./reset.sh`), then wait for `GET /v1/status` 200 (at most 300 s) | All seven are open with the issueUid, listedAt and issue status recorded after `up`. `/v1/decisions` lists the four test decisions open, none failed. `/v1/strip` lists the three test jobs open. `GET /v1/log` holds no entry. Prints `settled_reset_seconds=`. | FAIL |
| Cap (DW-431) | `Issues.Body(1, <600 characters>)`, `Body(1, <512>)`, `Body(1, "")` | `comment` is the first 512 characters, the 512 whole, and `""`. `selectedOption` is `"1"`. | — |
| Taken, then an error answer (AD-7 partial: an error after a write) | SQL-made issue `workflow action triggered` (or `workflow action error`), with no analysis. `Complete(uid, 1, <600 characters>)`. | The product refuses it, the re-read reads the status, and Complete answers OK | — |
| Not taken | SQL-made issue `closed`, `workflow` or `open`, and a uid no row holds | Complete answers the call's error (coded `internal` or `not-found`) | Error kept |
| Repeated Complete (AD-7 partial: repeated) | A second `Complete` on an issue whose choice was taken: its status reads `workflow action triggered` or `workflow action error` (the "Taken" row's issues) | OK, so `DecisionsComplete.Run` (which quits on OK, L24) sends no `Refusal` | — |

</intent-contract>

## Code Map

- `src/OcuDocket/Product/Issues.cls`:
  - header L1-8, and `Complete` L60-66 (builds the body inline);
  - `CloseOne` L84-91 is the sibling pattern: an error, then `StatusOf`;
  - `StatusOf` L94-103 (throws on an unreadable table), `Triggered` L39, `ActionError` L45.
- `src/OcuDocket/Api/DecisionsComplete.cls` `Run` L17-38 -- calls `Complete(issueUid, optionNumber)` with no comment, and sends a `Refusal` on any error. Unchanged. `Flow/Refusal.cls` L29: a record that already has an outcome is left as it is.
- `src/OcuDocket/Test/Product/IssuesTest.cls`:
  - header L1-7 ("with no product call": restate it);
  - `Trigger` L19, and `OnBeforeOneTest`/`OnAfterOneTest` `RemoveIssues` L65-75;
  - `TestHeldIsOne...` L136-145 is the model;
  - `IssueKpiFixture.AddIssue(trigger, uid, recordUid, status)` L402.
- `src/OcuDocket/Test/Tier3/Flow/DecisionStopTest.cls` L139 -- the one direct `Complete` call with a comment (unchanged; run it).
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`:
  - `XData DeclarationSource` L99, `JobDeclarationSource` L109, `JobCatalogSource` L119, `CatalogSource` L48;
  - `DecisionPlugin` L366-418 (the `zz-shared` rule L388) and `JobPlugin` L429-479 (the `zz-gone` rule L453);
  - `MakeRows` L481, `MakeJobRows` L520, `PluginSource` L667, `Plant` L691;
  - `DecisionFile`/`JobFile` L42-44, and `Catalog`/`Declaration`/`JobCatalog`/`JobDeclaration` L18-37.
  - `OcuDocket.Test.Core.ClassFixture.Source(owner, xdata, name, prefix, step)` (L8) gives a class text; `LoadJobDeclaration` L660 shows the call.
- `ci/tier3/listed-install.test.sh`:
  - L59-75: the tree copy from `ci/stack.sh info`;
  - L84-127: probe files and `release/steps`;
  - L129 `session`, L131-147 `up` and `attempt=`, L150 `in_stack`, L166 the capture time;
  - L292-326: the restore and its 300 s wait.
- `ci/tier3/approve.test.sh` L81-88 (`press`, `outcome`), L120 (`get`) and `ci/tier3/confirm.test.sh` L70-74 (the Confirm path `/v1/strip/<uid>/confirm`) -- the press helpers.
- `ci/stack.sh` L6, L49 -- `restore` runs `./reset.sh`; `info` prints `dir=` and `url=`.
- `src/OcuDocket/Flow/Feed.cls` L11 -- step 4 to restate. `Run` L50-67: the prune runs after the event and, for a good attempt, the readings were written. A failed readings write returns before it. `Product/FeedRetention.cls` L3-25 says what `Prune` removes.
- `docs/readme/35-decisions.md` (the neighbor), `20-reset.md` (the "Reset" heading). `ci/release-tree.sh` L45-58 assembles `docs/readme/*.md` in name order.
- `ci/static-checks.sh` L129-163 -- the README pins (`grep -qF`). `ci/tests/static-checks.test.sh` L111-113 -- the `mutant` pattern.
- `.github/workflows/ci.yml` L95-118 -- tier 3 `timeout-minutes: 74` with its terms comment. `ci/tests/package-files.test.sh` L31, L436-451 -- the terms and the sum.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- last row E-144, then `## 3. Not tested` L264. `ci/tests/addendum.test.sh`.

## Tasks & Acceptance

- [ ] [Lead] Raise tier 2's `timeout-minutes` in `.github/workflows/ci.yml` from 20 to 30, with a comment naming the measurement (the merged tree's tier 2 took 1052 s locally on 2026-12-07, over the 1000 s the orchestrator set as the trigger before hosted run 13), and keep `ci/tests/package-files.test.sh`'s pins in step (red first: the pin test fails until both change). This overrides Design Notes (h).

**Execution:**
- `src/OcuDocket/Product/Issues.cls`:
  - add `Parameter CommentLength = 512` and `ClassMethod Body(optionNumber, comment) As %DynamicObject`, which returns `{"selectedOption", "comment"}` with the comment cut to `CommentLength` characters;
  - `Complete` sends `..Body(...)`. On an error it answers `$$$OK` when `..Taken(..StatusOf(issueUid))` is 1 (inside a Try: a throw keeps the error), else the error;
  - add the pure `ClassMethod Taken(status) As %Boolean` (`Triggered` or `ActionError`);
  - restate the header and `Complete`'s doc (DW-431).
- `src/OcuDocket/Test/Product/IssuesTest.cls` -- restate the header. Add tests for:
  - `Body`: the 600-, 512- and 0-character cases;
  - `Taken`: every status of the matrix;
  - `Complete` on SQL-made issues under `..#Trigger`: `workflow action triggered` and `workflow action error` answer OK with a 600-character comment; `closed`, `workflow` and an unknown uid answer an error.
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`:
  - both plug-ins: a subject that starts with `zz-until` is returned only while `zz-test-pol-1` is not in `SC_Data.PurchaseOrderLine` (the reverse of `zz-shared`; no existing subject starts so);
  - add `ClassMethod TreeFiles(subjects, jobSubjects) As %DynamicArray`: `[{path, text}]` for the two plug-ins (`python/` + `DecisionFile`/`JobFile`, through `PluginSource`) and the four classes (`src/` paths of `Declaration`, `JobDeclaration`, `Catalog` and `JobCatalog`, through `ClassFixture.Source`, step `2a`);
  - update the XData docs.
- `ci/tier3/settled-reset.test.sh` -- NEW (header documents every check; the matrix rows "Listed at install" through "After a restore"):
  - copy the tier stack's tree (as listed-install does) and write `release/steps` `0`, `1`, `2a`;
  - in a session on the tier stack, write `TreeFiles("zz-keep1,zz-break1,zz-until1", "zz-break1,zz-until1")` to the container's `/tmp`, then `docker compose cp` them into the copy;
  - `up --name settled$$`, then run the rows in order;
  - `down` in a trap;
  - print `settled_install_seconds=`, `settled_reset_seconds=` and `settled_fails=<n>`, and exit non-zero when n > 0.
- `docs/readme/36-no-undo.md` -- NEW. The exact text is under Design Notes (AC 4).
- `ci/static-checks.sh`, `ci/tests/static-checks.test.sh` -- pin `There is no Undo.` and `An approved decision stands until a reset.` in `docs/readme/36-no-undo.md`, with one mutant for each.
- `src/OcuDocket/Flow/Feed.cls` -- replace step 4 of the class doc with: "4. once the event and, for a good attempt, the readings are written, prunes through `OcuDocket.Product.FeedRetention.Prune`: the readings older than 14 days, the forecast rows `PruneForecasts` no longer needs (Story 20.5) and the completed feed messages older than 14 days. A failed write prunes nothing, and no feed event is ever removed." The `Run` code stays unchanged (DW-406).
- `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh` -- add the term `tier3_settled` (twice the script's measured local minutes, rounded up), the comment line and the sum (DW-121).
- `addendum.md` -- the next free E-row (E-145 at plan time). Record the date and the stack, what the product answered `completeissueworkflow` for the SQL-made issues, the script's install and reset seconds, and the issue statuses after the restore. Then run `ci/tests/addendum.test.sh`.

**Acceptance Criteria:**
- Given a stack whose install listed the test decisions `all`, `zz-keep1`, `zz-break1` and `zz-until1` and the test jobs `all`, `zz-break1` and `zz-until1`, when the decisions are settled (cancel), settled (leave-as-is), failed and withdrawn, the jobs are confirmed, failed and withdrawn, and a later Approve makes every kind's condition true again, then over HTTP none of them is open again, each keeps its one capture-time issue, and no second issue is raised (AC 3, DW-430).
- Given that stack, when `ci/stack.sh restore` runs `./reset.sh`, then each of the seven is open and listed on `/v1/decisions` or `/v1/strip`, with the issueUid, listedAt and issue status it had right after the install, and the decision log is empty (AC 3, DW-429).
- Given the assembled README, when it is read, then a part beside "The decision list, the strip and the decision log" says "There is no Undo." and "An approved decision stands until a reset.", and `ci/static-checks.sh` fails without either one (AC 4).
- Given a comment over 512 characters, or an error answer for an issue whose choice reads taken, when `Issues.Complete` runs, then the body carries the first 512 characters, and the call answers OK only for `workflow action triggered` or `workflow action error` (DW-431).
- Given `src/OcuDocket/Flow/Feed.cls`, when its class doc is read, then step 4 says that the prune runs only after successful writes, that it keeps feed events, and names `PruneForecasts` (DW-406).

### Review Findings

Code review 2026-12-07 (cr-1; full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; diff `f2215b71` to the working tree, QA's additions and the addendum row included). 40 raw findings, 15 entries after grouping: 0 high, 3 medium, 12 low. 14 patched, 1 deferred (DW-439), the rest rejected below.

- [x] [Review][Patch] (medium; verification-gap, blind) Step 5 of the tier 3 script never asked the plug-ins again after the delete: it relied on the Approve's own recompute, whose failure is only logged, so both zz-until1 could stay withdrawn by default and every "again" row pass. A `gate Recompute` that must answer applied now runs before the Reconcile; mutation recorded under Verification [ci/tier3/settled-reset.test.sh, check 5]
- [x] [Review][Patch] (medium; blind, verification-gap, lead's question) Tier 3's cap of 81 was under twice the measured whole: the tier took 2718 s locally (twice is 90.6 min), and the 587 s of methods added since Story 10.7's 1944 s measurement (seven of them WeatherWarningTest's, merged with Epic 20 with no term) had no term. Term `tier3_merged` = 20, cap 101, comment and pins in step, new mutant "tier3 back at 81" [.github/workflows/ci.yml tier3; ci/tests/package-files.test.sh]
- [x] [Review][Patch] (medium; acceptance, edge, blind) The tier 3 script validated only some answers, though its header and the Always rule ("Reads validate against the contract's read operations") said more: the failed and Confirm press answers, the three getDecision reads, `strip-1` and both log reads were not validated, and the reads that feed the press bodies dropped their HTTP codes (a failed read showed as a failed press). Every read now checks 200 and validates (the log with `record` taken out of each entry, Story 10.2's ruling (h), as `ci/tier2/log.test.sh` does), and every press answer validates against approveDecision or confirmJob; checked offline against the saved answers of the five implement runs before the stack run [ci/tier3/settled-reset.test.sh]
- [x] [Review][Patch] (low; all four layers) The tier 3 comment counted "IssuesTest's four new methods": IssuesTest runs in tier 2, and the story adds six [.github/workflows/ci.yml tier3]
- [x] [Review][Patch] (low; acceptance, blind) "Not taken" row: `open` never went through Complete and the error code was never checked. The test now runs closed, workflow and open, each coded `internal`, and the unknown uid coded `not-found` [IssuesTest.cls TestCompleteKeepsTheErrorWhenTheChoiceDoesNotReadTaken]
- [x] [Review][Patch] (low; edge) `TestOnlyTheStatusesOfATakenChoiceReadAsTaken` used `workflow action succeeded`, which is no product status; the product's VALUELIST holds `workflow action success` [IssuesTest.cls]
- [x] [Review][Patch] (low; blind) The IssuesTest header said every product call is on an SQL-made issue; two go to a uid no row holds [IssuesTest.cls header]
- [x] [Review][Patch] (low; acceptance) A failure of "Listed at install" did not stop the script (matrix: FAIL, stop); it now stops after check 2 [ci/tier3/settled-reset.test.sh]
- [x] [Review][Patch] (low; blind) Check 5's header claimed "nothing was written to a settled, withdrawn or failed record" while it compares state, cause, issueUid and the issue count; reworded to what it compares [ci/tier3/settled-reset.test.sh header]
- [x] [Review][Patch] (low; acceptance, edge, blind) Static check 5d read every `///` line of Feed.cls, method docs included; it now reads only the lines before `Class`, pinned by the mutant "PruneForecasts only in a method's doc" [ci/static-checks.sh 5d]
- [x] [Review][Patch] (low; edge) No mutant removed the prune-call phrase of 5d; added [ci/tests/static-checks.test.sh]
- [x] [Review][Patch] (low; acceptance, blind) Headers and messages behind the new checks: the static-checks header and README PASS line did not name the no-undo statements, and the feed-doc header line sat among the README lines; the static-checks.test.sh header did not name the new mutants; the package-files.test.sh header did not name "tier2 back at 20" [ci/static-checks.sh; ci/tests/static-checks.test.sh; ci/tests/package-files.test.sh]
- [x] [Review][Patch] (low; blind) The second-attempt pin of `ci/tests/tier.test.sh` did not cover the copy of the awk line in the new script; added [ci/tests/tier.test.sh]
- [x] [Review][Patch] (low; verification-gap, Rule 19) The measured line of the `candidates.match` mutation named five red rows against `settled_fails=4`; re-run on the patched script and corrected under Verification.
- [x] [Review][Defer] (low; acceptance) The spine's "Decision call path" row says "A product error sends the Refusal command"; with DW-431 an error answer for an issue whose re-read status reads taken is no error, so no Refusal is sent and the analysis process's Approve writes the outcome [ARCHITECTURE-SPINE.md L550] — deferred: the row is the lead's to amend (Rule 20); DW-439 wontfix-accepted with reopen_if.

**Rejected:**
- (false) E-145 says "IssuesTest (10 methods)": it records the run it measured; QA's 11th method came after.
- (false) A fixture text above 127 written through `%Stream.FileBinary`: `CandidateKpiFixture.cls` holds no byte outside printable ASCII.
- (false) The taken tests pass if the product accepts the call: the mutation "Complete without the re-read" went red on a stack, so the product refuses it.
- (by-design) `workflow action success` does not read as taken: the Always rule says only Triggered or ActionError; in that window a Refusal finds the record ended (Design Notes (d)), at the cost of one warning.
- (by-design) The No Undo part says nothing of the IPM install: the text is the spec's (lead ruling, PRD wording); on IPM there is no way back at all, and `40-ipm.md` says it has no reset.
- (by-design) Feed.cls step 4's PruneForecasts wording: the task gives the exact text, and `FeedRetention`'s doc states the rule.
- (by-design) Tier 2's IssuesTest makes product calls: the spec asks for them; E-145 measured an immediate 400 or 404.
- (binding ruling) Tier 2 at 30 minutes against the 1.5 to 2.1 hosted factor: the lead's ruling.
- (low, theoretical) Complete answers OK for a repeated call whose send fails before it reaches the product while the status reads taken: the repeated case is OK by the spec, and a settled record refuses a new press (AD-27).
- (low, theoretical) One re-read right after a 30 s client timeout can read `workflow` and keep the error for a choice the product applies later: real only if `completeissueworkflow` is measured answering after `Client.Timeout` and still applying it (E-143: about 5 s); the behavior before this story was the same.
- (low, theoretical) A surrogate pair cut at 512 characters: no production caller sends a comment.
- (low) Complete leaves no trace of the product's error when the choice reads taken: a log path the spec does not ask for, and with the cap the over-long comment's 500 no longer arises.
- (low) `TestCompleteBuildsItsBodyWithBody` records only what Complete asks Body for: a change that calls Body and sends another body is contrived.
- (low) The script's scratch folder with the tree copy is never removed: as in `listed-install.test.sh`, it lives under TMPDIR.
- (low) `ci/stack.sh`'s header names only two callers that fail on attempt=2: cosmetic; the tier.test.sh pin now covers the third.

## Spec Change Log

## Review Triage Log

### 2026-12-07 — Review pass
- verdicts: 25 findings from the three review layers, grouped by root cause into the rows below (the intent audit was descriptive) — 5 patched, 0 deferred, the rest rejected with their reasons
- findings:
  - `[low]` `patch` Blind: ci.yml comment says IssuesTest's "five methods" — the story adds four; fixed to "four new methods".
  - `[low]` `reject` Blind: tier 2 cap 30 vs 2x local — the lead ruled 30 (spec Design Notes); an owner/lead number, not this story's.
  - `[low]` `patch` Blind: CommentLength doc states the product's limit as fact — now says inference from tracker #45.
  - `[low]` `reject` Blind: silent cut — by-design (the spec's Boundaries fix the cap as `$Extract(comment, 1, 512)`).
  - `[medium]` `reject` Blind, Verification-gap, Intent-alignment: `Complete` not pinned to the capped body — by-design: Design Notes (e) pins the cap on `Body`, the outermost surface that is ours; the product's own 500 cannot be reproduced and a refused call hides the body.
  - `[low]` `reject` Blind: `workflow action error` reads as taken — by-design (Always: Triggered or ActionError).
  - `[low]` `reject` Blind, Edge: scratch folder not removed — `ci/tier3/listed-install.test.sh` leaves its folder the same way; Rule 22 forbids a computed removal; scratchpad is cleaned.
  - `[low]` `reject` Blind: listedAt vs capture-time string compare — both read the same layout; the script passed on three stacks.
  - `[low]` `reject` Blind: spec Auto Run Result stale — written at finalize.
  - `[low]` `reject` Blind: README pin checks only two sentences — the spec asks for those two.
  - `[false]` `reject` Blind: Feed.cls doc outside the story — DW-406 is in the story's task list.
  - `[medium]` `patch` Edge, Verification-gap: `$out` unbound under `set -u` on a non-200 read — `out=""` set before each of the four reads.
  - `[low]` `reject` Edge: restore still answered 200 before the restart — copied from listed-install, measured twice with `settled_fails=0`; the records are read after the status.
  - `[low]` `reject` Edge: `await_states` result discarded — the mismatch row prints the states.
  - `[low]` `reject` Edge: the Approve's own recompute — the mutation `zz-until` always returned goes red on the "again" rows.
  - `[low]` `reject` Edge: character count against bytes — by-design (characters, inference recorded in E-145).
  - `[medium]` `reject` Edge: a genuine refusal turned into OK when the status already reads taken — by-design (matrix row "Repeated Complete").
  - `[low]` `reject` Edge: the test could pass if the product accepted the call — E-145 measured HTTP 400 for every status with no analysis.
  - `[false]` `reject` Edge: cleanup leak in IssuesTest — `OnBeforeOneTest` and `OnAfterOneTest` remove the issues under the trigger.
  - `[medium]` `patch` Verification-gap: the Catch of `Complete`'s re-read is untested — `TestCompleteKeepsTheErrorWhenTheReReadRaises` (FetchProbe) added; mutation recorded.
  - `[low]` `patch` Verification-gap: tier 2 timeout 30 has no mutant — mutant "tier2 back at 20 minutes" added; mutation recorded.
  - `[low]` `reject` Verification-gap: tests rely on the product refusing the call — the measured 400, in E-145.
  - `[low]` `reject` Verification-gap: fixed `/tmp/settled-tree` — tier runs are serial.
  - `[none]` `reject` Intent-alignment: descriptive only, no finding beyond the cap-wiring row above.

## Design Notes

**Lead rulings at spec validation (2026-12-07):** (h) is overridden: tier 2's cap goes to 30 minutes (orchestrator instruction for hosted run 13; measured 1052 s on the merged tree). The `Flow/Feed.cls` edit is Epic 10's (Epic 20 merged). The README sentences are the PRD's wording, not new public text. DW-431's `closed` staying an error is decided as planned (no new SQL read).

**AC 4 text** (`docs/readme/36-no-undo.md`, fixed by PRD FR-34, L351; US spelling):

```markdown
## No Undo

There is no Undo. An approved decision stands until a reset.

No call, command or screen of OcuDocket takes an action back. A decision you approved, including one you chose to leave as it is, and a job you confirmed stay as they are. So does a decision or a job that was withdrawn because the data no longer called for it, or that failed. None of them comes back to be decided again, even when the data calls for it again later.

A reset is the only way back: `./reset.sh` (see "Reset") puts back the copy saved at the end of the install, with every decision and job as it was then.
```

**Decided in-stage:**
- (a) **One new tier 3 script, not a class.** The saved copy is taken once per install (AD-12), so the test items must be listed by the install itself. Only a stack started from a copy of the tree does that, as `listed-install.test.sh` does. A tier 3 class runs on the shared tier stack, which has no capture of the test kinds.
- (b) **`zz-until` subjects** are returned while a row is absent: absent at install, present after `MakeRows`, absent again after the `cancel` Approve. So one real press is "the later action" that makes the condition true again, and the withdrawal needs no new command.
- (c) **The file texts come from `TreeFiles`**, run on the tier stack, so the XData stays the one source (Rule 2).
- (d) **Taken means `Triggered` or `ActionError`**, and `closed` is not taken. A withdrawal also closes an issue (resolution `manual`, 10.7), and reading the resolution would be a new SQL read. Excluding `closed` is safe:
  - the analysis process sends its Approve about 0.1 s after the choice (E-40), well before `completeissueworkflow` answers (about 5 s);
  - the issue closes only after that Approve, so a `Refusal` sent then finds the record ended and leaves it (`Refusal.Run` L29). The cost is one warning.
  - The decisions area refuses a second press while one is in flight, so no other press record waits on the same issue.
- (e) **The cap is 512 characters**, the product's MAXLEN on `SC.Core.Data.Internal.Issue` `resolutionNote` (tracker #45, platform leads). The cap is pinned on `Body`, the outermost surface that is ours. The product's own 500 is not reproduced, because the re-read would hide it (inference; recorded in the E-row).
- (f) **The README file name** `36-no-undo.md` places the part right after the decision calls (`ci/release-tree.sh` name order).
- (g) **Copy instead of extending.** The tree-copy, `session`, `press`, `get` and restore-wait snippets (about 40 lines) are copied from `listed-install.test.sh` and `approve.test.sh`. Both scripts run on load and cannot be sourced, and listed-install is pinned by `tier.test.sh` against a fake tree (Rule 2).
- (h) **Tier 2 time:** the new `IssuesTest` methods make five product calls, each refused at once (inference: seconds). Tier 2's 20-minute cap is not raised, and the implement stage records the class's seconds.

**Ledger inbox:**
- DW-429 is covered by the second AC and the matrix row "After a restore".
- DW-430 is covered by the first AC and the rows "Withdrawn" and "Condition true again" (jobs included).
- DW-431 is covered by the fourth AC and the rows "Cap", "Taken", "Not taken" and "Repeated Complete". It uses the existing read `StatusOf`, with no new `%ExecDirectNoPriv`.
- DW-406 is covered by the fifth AC and the `Feed.cls` task.

**Governing ADs:**
- AD-6: each candidate is raised once between restores.
- AD-7: the install lists every candidate before the capture, and withdrawal goes through `closeissue`.
- AD-8: `completeissueworkflow` is the only call that takes a decision, and it lives in `OcuDocket.Product`.
- AD-12: the saved copy is taken once, and `reset.sh` is the only restore.
- AD-19: confirmed jobs stay on the strip.
- AD-22: tier 2 and tier 3.
- AD-27: settled, withdrawn and failed rows are never written again.
- No AC contradicts an AD.

**F-13:** `src/OcuDocket/Flow/Feed.cls` is in common.md's contended list as Epic 20's grant. The prompt and `epic-10-context.md` say Epic 20 has merged and the file is now Epic 10's. The edit is the doc only.

**Integration:** no new service. Consumes `Api/DecisionsComplete` (the production caller of `Complete`; its refusal path is pinned unchanged by `DecisionsAreaTest.TestApproveWhenTheProductRefusesTheCallSendsARefusalAndTheChangeItemEndsTheRecord`), Stories 10.5 and 10.6's presses, Epic 9's writer and reconciler, and the install's `reset.sh` (AD-12). Consumed by Story 19.4 (DW-422, the browser case of the same restore) and by Epics 12 to 15 (every kind keeps this rule).

**Footprint extensions to report:**
- `src/OcuDocket/Product/Issues.cls`
- `src/OcuDocket/Test/Product/{IssuesTest,CandidateKpiFixture}.cls`
- `ci/tier3/settled-reset.test.sh`
- `ci/static-checks.sh`
- `ci/tests/{static-checks,package-files}.test.sh`
- `docs/readme/36-no-undo.md`
- `.github/workflows/ci.yml`
- `addendum.md`

## Verification

**Setup:** every call exports `TMPDIR` as the session scratchpad. Build the fresh tree `D` and make class calls exactly as spec 10.8's Verification "Setup" does, with the stack `s109` and the tree `ocd-109`. Destructive checks run only on `s109`, on the script's own `settled<pid>` stack and on `ci/tier.sh` stacks, never on slot B.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/clock.py check && python3 -I ci/readme.py check && bash ci/static-checks.sh` -- expected: exit 0.
- (loop) `bash ci/tests/python-unit.test.sh > "$TMPDIR/py.log" 2>&1; echo rc=$?` -- expected: rc=0, with `test_lots_source` unchanged and green.
- (loop) Slot B, compile only: `iris_server_info` (`ocudocket-slot-b`: 2026.1, web 52861), then `iris_doc_load` and `iris_doc_compile` (namespace `SC`) of each changed class -- expected: clean.
- (loop) `bash ci/stack.sh up --name s109 --from "$D" > "$TMPDIR/s109.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) On `s109`, one class per call: `OcuDocket.Test.Product.IssuesTest`, `OcuDocket.Test.Api.DecisionsAreaTest` -- expected: the total equals the `Test` methods, 0 failed. Record IssuesTest's seconds.
- (loop) On `s109`, one class per call: `OcuDocket.Test.Tier3.Flow.DecisionStopTest`, `OcuDocket.Test.Tier3.Flow.ApproveFlowTest` -- expected: 0 failed.
- (loop) `OCD_TIER_STACK=s109 OCD_TIER_URL=<url from s109.log> OCD_TIER_ROOT="$(git rev-parse --show-toplevel)" bash ci/tier3/settled-reset.test.sh > "$TMPDIR/settled.log" 2>&1; echo rc=$?` -- expected: rc=0, `settled_fails=0`, and the seconds recorded for the timeout. It may run past 180 s: wait for it.
- (loop) `bash ci/stack.sh down --name s109` -- expected: gone from `ci/stack.sh ls`.
- (loop) `bash ci/tests/static-checks.test.sh && bash ci/tests/package-files.test.sh && bash ci/tests/addendum.test.sh && bash ci/tests/tier.test.sh` -- expected: rc=0.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: rc=0. It took about 14 minutes and moves to the background: wait for it, as 10.7 and 10.8 did.
- (once) `bash ci/tier.sh 3 --from "$D" > "$TMPDIR/tier3.log" 2>&1; echo rc=$?` -- expected: rc=0. Record the minutes against the new timeout and wait for it.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then the same for `[n-z]*` -- expected: no RED line.

**Manual checks:**
- `Feed.cls` step 4 reads as the task says, and `git diff` of the file touches comment lines only.
- `ci/release-tree.sh` output README holds "## No Undo" right after the decision calls part.

**Shared surfaces:**
- The test plug-in sources and the fixture's methods (every `CandidateKpiFixture` user: DecisionFlowTest, ApproveFlowTest, ConfirmFlowTest, StripAreaTest, ShapeTest, ListsCase).
- `Issues.Complete`'s answer on an error (DecisionsAreaTest's refusal path).
- The README's part list.
- The static-check pins.
- The tier 3 script list and the tier 3 timeout pins.
- The addendum's row order.

Every test added or changed passes on a fresh environment, in either order.

**Planned mutations (Rule 19)** (apply on `s109`, the script's stack or a mutated copy of `D`; observe red; revert; check that `git status --short` is unchanged):

| Mutation | Red test |
| --- | --- |
| `candidates.match` updates a settled, withdrawn or failed returned row to `open` (in a mutated `D`) | `settled-reset.test.sh` "Condition true again" (AC 3) |
| The restore branch of `docker/before-start.sh` copies nothing (in a mutated `D`) | `settled-reset.test.sh` "After a restore" (DW-429) |
| `zz-until` treated as always returned | `settled-reset.test.sh` "Withdrawn" |
| `Body` without the cut | `IssuesTest` cap test (DW-431) |
| `Complete` without the re-read | `IssuesTest` taken tests (DW-431) |
| `Taken` also 1 for `closed` | `IssuesTest` not-taken test (DW-431) |
| Either README sentence removed | `ci/tests/static-checks.test.sh` mutants (AC 4) |

**Measured mutations (Rule 19; implement stage, on stack s109 and the script's own `settled<pid>` stacks; each reverted, the file compared with its original):**
- mutation: `Body` without the cut (`$Extract` removed), loaded on s109 -> `IssuesTest.TestBodyCutsTheCommentToTheFirst512Characters` (the 512-character and the equality asserts red)
- mutation: `Complete` without the re-read (`Quit sc` right after the call), loaded on s109 -> `IssuesTest.TestCompleteAnswersOKForAnErrorAnswerWhenTheChoiceReadsTaken` (the 600-character and the second call red)
- mutation: `Taken` also 1 for `closed`, loaded on s109 -> `IssuesTest.TestCompleteKeepsTheErrorWhenTheChoiceDoesNotReadTaken` and `TestOnlyTheStatusesOfATakenChoiceReadAsTaken`
- mutation: `candidates.match` updates a settled, withdrawn or failed returned row to `open` (in the tree the script copies) -> `settled-reset.test.sh` "settled: the records read" and the four "again" rows (`settled_fails=4`)
- mutation: the restore branch of `docker/before-start.sh` copies nothing (`put_back` returns 0 for restore, in the tree the script copies) -> `settled-reset.test.sh` "reset: not as at the install", "/v1/decisions", "/v1/strip" and "GET /v1/log" (`settled_fails=4`)
- mutation: `zz-until` treated as always returned (both skip lines removed from `CandidateKpiFixture`, loaded on s109) -> `settled-reset.test.sh` "withdrawn: the records read" and the three "again" rows (`settled_fails=4`)
- mutation: either README sentence removed -> `ci/tests/static-checks.test.sh` mutants "the no-undo part without its first sentence" and "... second sentence" (both PASS: the static check names `no-undo-statement(...)`)
- mutation: `Complete`'s Catch sets `taken = 1` (a re-read that raises reads as taken), loaded on s109 -> `IssuesTest.TestCompleteKeepsTheErrorWhenTheReReadRaises` (the not-OK assert red; the original reloaded and green)
- mutation: tier 2's `timeout-minutes` back at 20 in a copy of `ci.yml` -> `ci/tests/package-files.test.sh` mutant "tier2 back at 20 minutes" (`tier2 timeout: 20`)
- Measured: `IssuesTest` 10 of 10 in under 1 s; `settled_install_seconds` 97 to 118, `settled_reset_seconds` 11 to 12, the script about 176 to 187 s (3.1 min), so `tier3_settled` is 7.

**QA stage (2026-12-07; stack q109, torn down; slot B for load and compile only):**
- (QA) test added: `src/OcuDocket/Test/Product/IssuesTest.cls` `TestCompleteBuildsItsBodyWithBody` (a probe subclass `ZzIssuesBodyProbe` records what `Complete` asks `Body` for; before this, no test tied `Complete` to `Body`, so the cap was pinned on `Body` only). `IssuesTest` 11 of 11 on q109.
  - mutation: `Complete` sends the inline body `{"selectedOption", "comment"}` with no cut, loaded on q109 -> `IssuesTest.TestCompleteBuildsItsBodyWithBody` (the only red; the original reloaded, 11 of 11 green)
- (QA) check added: `ci/static-checks.sh` section 5d pins the `Flow/Feed.cls` class doc (AC 5 had no pin): the prune call, `PruneForecasts`, "A failed write prunes nothing" and "no feed event is ever removed", read from the `///` lines only. Three mutants in `ci/tests/static-checks.test.sh`.
  - mutation: `PruneForecasts` renamed in the doc and code -> `static-checks.test.sh` "the feed class doc without PruneForecasts" (`feed-doc(PruneForecasts)`); "failed-write rule" and "feed-event rule" mutants likewise red. The full `static-checks.test.sh` (88 mutants) was green.
- (QA) the failure branches of `ci/tier3/settled-reset.test.sh` (never red before). Mutated copies of the script in the scratchpad (the committed script is unchanged), run against the tier stack q109 with its own `settled<pid>` stack:
  - mutation: a file copy out of the tier stack points at a wrong path -> "files: ... could not be copied" x6, "0 of the 6 files", `settled_fails=7`, exit 1
  - mutation: `up --from` a tree that does not exist -> "install: ci/stack.sh up exited 1", `settled_fails=1`, exit 1
  - mutation: every `get` of `list-0, strip-0, list-1, strip-2, log-1, list-2, strip-3, log-2` answers 000, one record's listedAt read as 2099 and a second issue made for zz-keep1 by SQL -> "listed: not as expected" (listedAt after the capture), the six read rows, "again: not as at the install ... 2 issue(s)", "log: GET /v1/log answered 000", the three "reset:" read rows and "reset: not as at the install" (`settled_fails=13`; the `set -u` branches ran with no unbound variable; the product rows between them stayed PASS)
  - mutation: every press (`p-keep, p-break, c-break, c-all, p-all`) answers 000 and the `down` call is skipped -> the four press rows, "settled: the records read", "again: Approve of cancel for all", "again: the line zz-test-pol-1 is still there", "again: the records read", "/v1/decisions", "/v1/strip", "log: ... '0' entries" and "down: ... still listed" (`settled_fails=12`; the trap took the stack down: `ci/stack.sh ls` shows none)
- (QA) other runs: `ci/static-checks.sh` rc=0, `package-files.test.sh`, `linux-static.test.sh`, `instance-changed.test.sh` rc=0. Slot B: `IssuesTest` loaded and compiled clean.

**Code review (cr-1, 2026-12-07; stack r109 from a fresh tree of the patched working tree, torn down; the script's own `settled<pid>` stacks, gone after each run; slot B for load and compile only):**
- (CR) `IssuesTest` 11 of 11 on r109 (the open status coded `internal`, the unknown uid `not-found`, `workflow action success` not taken). Slot B: `IssuesTest` loaded and compiled clean.
- (CR) `ci/tier3/settled-reset.test.sh` as patched, on r109: 31 PASS, `settled_fails=0`, `settled_install_seconds=127`, `settled_reset_seconds=11`; every read and press answer validated (the log with `record` taken out).
- mutation: `candidates.match` updates a returned row whose state is `withdrawn` to `open` (in r109's tree, which the script copies) -> `settled-reset.test.sh` "again: the records read" naming only `zz-test-decision__zz-until1` and `zz-test-job__zz-until1`, "again: /v1/decisions" and "again: /v1/strip" (`settled_fails=3`): the step 5 recompute asks both plug-ins again and the withdrawn rows go through `match` (DW-430). The file was put back with cp and compared equal.
- mutation: `candidates.match` updates a returned row whose state is settled, withdrawn or failed to `open` (r109's tree) -> "settled: the records read", "again: the records read" (the decisions all, zz-keep1, zz-break1 and zz-until1 and the jobs zz-break1 and zz-until1, each reopened and then failed by the product), "again: /v1/decisions" and "again: /v1/strip" (`settled_fails=4`). This supersedes the implement stage's line for the same mutation, which named five rows against `settled_fails=4` on the script before this review.
- mutation: tier 3's `timeout-minutes` back at 81 in a copy of `ci.yml` -> `ci/tests/package-files.test.sh` mutant "tier3 back at 81 minutes, without the term of the methods merged since Story 10.7" (`tier3 timeout: 81`); the file 38 PASS.
- mutation: the prune-call phrase taken out of the Feed class doc -> `static-checks.test.sh` "the feed class doc without the prune call" (`feed-doc(OcuDocket.Product.FeedRetention.Prune)`); `PruneForecasts` moved from the class doc to a method's doc -> "PruneForecasts only in a method's doc" (`feed-doc(PruneForecasts)`), where 5d as it was (every `///` line) still finds it. The whole `static-checks.test.sh`: 94 PASS, 0 FAIL.
- mutation: the start `/^The install failed on its first attempt/` changed in `settled-reset.test.sh` -> `ci/tests/tier.test.sh` "the second-attempt line of ci/stack.sh and the start that ... settled-reset.test.sh look for differ" (rc 1); the file put back with cp, `git diff --stat` unchanged; then 44 PASS.
- (CR) F-14: `bash ci/tests/python-unit.test.sh` rc=0 (883 tests); `bash ci/static-checks.sh` rc=0. `ci/tests/issue-calls.test.sh` rc=0.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `Issues.Complete` cuts the comment to 512 characters (`Body`) and, on an error answer, re-reads the status with `StatusOf` and answers OK only for `workflow action triggered` or `workflow action error` (`Taken`); a re-read that raises keeps the call's error (DW-431). The new tier 3 script `ci/tier3/settled-reset.test.sh` proves over HTTP that settled, failed, withdrawn and confirmed decisions and jobs stay so when their condition holds again, and that `ci/stack.sh restore` brings all seven back open with their capture-time issue (AC 3, DW-429, DW-430). `docs/readme/36-no-undo.md` carries the no-Undo text, pinned by two static-check phrases (AC 4). The `Flow/Feed.cls` class doc names the prune correctly (DW-406). Tier 2's `timeout-minutes` is 30 and tier 3's is 81 (`tier3_settled` = 7), with the pins in step.

**Files.**
- `src/OcuDocket/Product/Issues.cls`: `CommentLength`, `Body`, `Taken`, `Complete` with the re-read.
- `src/OcuDocket/Test/Product/IssuesTest.cls`: five new methods (cap, taken statuses, OK on taken, error kept, error kept when the re-read raises).
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`: the `zz-until` rule in both plug-ins; `TreeFiles`.
- `ci/tier3/settled-reset.test.sh` (new): the end-to-end script.
- `docs/readme/36-no-undo.md` (new), `ci/static-checks.sh`, `ci/tests/static-checks.test.sh`: the README part and its pins.
- `src/OcuDocket/Flow/Feed.cls`: class doc only.
- `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`: the two timeouts, the `tier3_settled` term and two mutants.
- `addendum.md`: row E-145.

**Review.** Patches applied: 5 (the unbound `out` on a failed read, the re-read-raises test, the tier 2 timeout mutant, the CommentLength inference wording, the "four new methods" comment). Deferred: 0. Every rejected finding and its reason is in the Review Triage Log.

**Verification.** The (loop) lines were green after the last patch: `layers.py`, `signature.py`, `clock.py`, `readme.py`, `static-checks.sh`, `python-unit.test.sh` (rc=0), `package-files.test.sh`, `addendum.test.sh`, and `IssuesTest` 10 of 10 on a fresh stack (the re-read-raises mutant red, then green). Slot B compile of `Issues` and `IssuesTest` was clean. The (once) lines: `ci/tier.sh 2` rc=0 in 1076 s locally (17.9 min); `ci/tier.sh 3` rc=0 in 2718 s locally (10 classes, 70 methods, 4 scripts; `settled_install_seconds=97`, `settled_reset_seconds=12`, `settled_fails=0`); the full `ci/tests` sweep `[a-m]` and `[n-z]` printed no RED line. No `ocd-epic-10` stack is left up.

**Residual risk.**
- Tier 3 took 2718 s locally against an 81-minute hosted cap; the cap is the sum of per-story terms and has not been measured on a hosted runner since Story 10.7.
- The patched failure branches of `settled-reset.test.sh` (`out=""`) run only when a read fails and were checked by syntax and review, not by a failing run.
- The product's own 500 for an over-long comment was not reproduced (E-145); the cap rests on the field length in tracker #45 (inference).
- Slot B's copy of `Flow/Feed.cls` was not loaded (its load is refused over a Storage block); the edit is comment-only.
- Footprint extensions to report: `src/OcuDocket/Product/Issues.cls`, `src/OcuDocket/Test/Product/{IssuesTest,CandidateKpiFixture}.cls`, `ci/tier3/settled-reset.test.sh`, `ci/static-checks.sh`, `ci/tests/{static-checks,package-files}.test.sh`, `docs/readme/36-no-undo.md`, `.github/workflows/ci.yml`, `addendum.md`.

**Follow-up review recommended: true.** Two medium findings were patched (the unbound `out` and the re-read-raises test); the unverified risk is the failure branches of `settled-reset.test.sh`, which no failing run has exercised.
