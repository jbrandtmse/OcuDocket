---
title: 'Story 33.4: Split tier 2 and re-base the CI time limits'
type: 'chore'
created: '2026-12-13'
status: 'done'
baseline_revision: '937b0134ca1c6a06d7c9b4accf57d3b7fd7b9742'
baseline_commit: '000c974c8a7b7fe11cb384a2b338aa4193001aea'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized', 'multiple-goals']
deferred:
  - summary: >-
      The tier2 job becomes a matrix, so its check is reported as tier2 (1) and tier2 (2); a required status check named tier2 in the repository settings would not be reported.
    evidence: |-
      No file in the repository names the check, so the tree cannot show it. Whether branch protection requires the old name is a repository setting (owner-only to read or change). Settle it by reading the required checks of the trunk before the release run.
    location: >-
      .github/workflows/ci.yml:tier2
    severity: medium (unverified)
  - summary: >-
      The static job's 31.6-minute basis without the moved test rests on an estimated tail (1.3 to 1.8 min) after run 49128825016 was cancelled 627 s into web.test.sh.
    evidence: |-
      The hosted time of the rest of web.test.sh, the MCP tests and the YAML parse was never observed, and the gallery specs of that run were failing on timeouts (DW-708, Epic 35). Settle it on the first hosted run of the split (ci-check/epic33-run-1): the static job's minutes must stay under 40.5.
    location: >-
      .github/workflows/ci.yml:static
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** The tier 2 CI job sits at its 109-minute limit (hosted 63.97 min on run 49128825016, local 3246 to 3406 s at 0.6 CPU) (DW-635). The tier 3 and install-probes limits are built from per-story additions and have no terms for scripts and cases added since: `mcp-reads.test.sh` (DW-562), `--log` (DW-490), Epic 19's guide-route specs in `--settings` (DW-663), and Story 11.1's specs (DW-313). The tier 2 log hides what the plan tests' teardown ended (DW-636). `MinimumDaysTest` depends on the shipping rule KPI going quiet within 40 polls of the minute task (DW-508).

**Approach:** `ci/tier.sh 2 --part 1|2` runs alternate classes and scripts, in sorted order, each part on its own stack. The `tier2` job becomes a two-part matrix whose limit comes from Story 3.5's rule on the larger part's derived hosted minutes. Tier 3 and install-probes are re-based by the same rule on their largest hosted job, with every later term listed. The unit session's timing query also prints the teardown's "uncompleted analysis(es)" lines. `ShippingRuleCase.ClearKpi` runs the product's status check between polls, so it no longer waits on the minute task.

## Boundaries & Constraints

**Always:**
- Story 3.5's rule: slow = largest hosted job minutes + 8.25; limit = ceil(max(slow x 35/24.5, slow + 10.5)). Every term is measured or derived, its basis written in the `ci.yml` comment and computed in the `package-files.test.sh` pin. Unmeasured items are labeled (inference).
- Each part keeps the per-class settle, the uncompleted-analysis check (per class and for the part as a whole), the weather check and the instance-class check. `ci/tier.sh 2` with no `--part` behaves exactly as today.
- Epic 18's one check (`package-files.test.sh` `tier1_lists_check`: every `ci/tests/*.test.sh` in exactly one of static and demo-tier1) stays the only check of its kind, unchanged. `demo-tier1` keeps running on every event, so it is in the release run. Its 49 stays: hosted 23.2 and 24.9 min since, under its 25.9-minute basis.
- `static` stays 45 (Planner): only its comment changes (DW-313). DW-708 (Epic 35, Story 35.1) owns making the gallery fit.
- Constant SQL (U-130). AD-3: no new clock read.

**Never:**
- Edit a held file: `MinimumDaysTest.cls` (epic34), `ci/install-tier.sh`, `install-tier-cli.test.sh`, `linux-static.test.sh`. `ci.yml` and `package-files.test.sh` are edited only under the orchestrator's grant (Design Notes), never on Epic 21's lines (the `--second` step, the modes list).
- A committed class list for the split. It would be a shared list every test story edits (AD-2).
- Change `ClearPolls` or any wait bound, or raise a limit without its arithmetic.
- `--part` for tier 3.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Part lists | `ci/tier.sh 2 --list --part 1` and `--part 2` on the shipped tree | Part 1 holds sorted positions 1, 3, 5, ... of the classes and, separately, of the scripts; part 2 holds the even positions. Together they equal `--list`, with no overlap. Each `count=` is the part's own | none |
| Bad part | `--part 0`, `--part 3`, `--part` with no value, `ci/tier.sh 3 --part 1` | usage line, exit 2 | starts nothing |
| Part run | `ci/tier.sh 2 --part 2` | stack `tier2-part2`; the instance-class check still compares the full tier; runs only part 2's classes and scripts; the verdict counts part 2's methods; prints one line naming the part and its class, method and script counts | an existing stack of that name gives exit 2, as today |
| Teardown line (DW-636) | a LogMessage holding ` uncompleted analysis(es)` (for example ShippingRuleTest's `TestATestThatEndsWhileItsDecisionIsAnalyzedLeavesNoAnalysis`) | `RES teardown <class>:<method> <text>` (cut at 300 characters) before the PASS or FAIL line, whether the run passed or failed. `RES timing` lines are unchanged | none |
| Quiet without the minute task (DW-508) | minute task held, the shipping rule decision raised, `ClearDecision(mark, 10)` | status OK: the KPI goes quiet because `DecisionPlanCase.CheckStatus` runs between polls | an error status still names the KPI after the polls |

</intent-contract>

## Code Map

- `ci/tier.sh` -- arg loop `:59-77` (add `--part`, tier 2 only); class and script lists `:103-129`; `--list` `:131-137`; stack `name="tier$tier"` `:143` (`tier2-partN` for a part); `wanted_names`/`quoted` `:294-305` (the full list stays for the instance check `:295`; the run loop `:325` and `quoted` use the part's names); `timed` query `:352-353` and its print `:360` (DW-636); header `:1-46` (document `--part` and the teardown lines). The Story 33.1 note says a `teardown` line has no `_seconds=`.
- `ci/tests/tier.test.sh` (657 lines, free) -- sibling cases to extend: list cases `:141-146`, the fake `ci/stack.sh` `:185`/`:234` (`FAKE_TIMING`), timing pins `:561-585`, usage cases `:654`. Its header lists what it pins.
- `.github/workflows/ci.yml` (HELD for epic21's `--second` line; grant needed) -- static comment `:17-21`; tier2 `:75-129`; tier3 comment and limit `:134-182`; install-probes comment and limit `:294-347`. Epic 21 adds one step after `:402` (`git diff origin/feature/OCD_OcuDocket_Build...origin/OCD-epic21`).
- `ci/tests/package-files.test.sh` (941 lines, HELD; grant needed; static-checks caps ci/ scripts at 1000 lines) -- header limit sentences `:24-49`; jobs list `:437` (key `tier2` kept); `install-probes => 132` `:449`; `tier2 timeout` `:453`; the tier3 terms `:454-499` (replace them with the rule plus one term, which frees lines); demo pin `:501-505`; tier2 step pins `:582-603`; timeout mutants `:728-746` and on; `tier1_lists_check` `:635-662` (untouched); Epic 21's modes line `:554` (untouched).
- `src/OcuDocket/Test/Api/ShippingRuleCase.cls` (free) -- `ClearPolls` `:209`; `ClearKpi` `:229-246`: the poll loop `Hang 3` gets a `DecisionPlanCase.CheckStatus()` call before it; `Analyzing` `:314` treats a waiting analysis that holds its task as quiet, and only the product's status check moves it there.
- `src/OcuDocket/Test/Flow/DecisionPlanCase.cls` (free since Epic 32 merged; call only) -- `CheckStatus()` `:229`, which calls `ProductTasks.CheckAnalysis()` (33.2's pattern).
- `src/OcuDocket/Test/Api/ShippingRuleTest.cls` (free) -- the forced-test siblings `TestClearDecisionAnswersAnError...` `:188` and `TestATestThatEndsWhileItsDecisionIsAnalyzedLeavesNoAnalysis` `:277` (`MinuteTask.Hold`/`Release` in every path). The second one logs "ended 1 uncompleted analysis(es)" through its explicit `OnAfterOneTest`, so every tier 2 run has one teardown line.
- `src/OcuDocket/Test/Flow/MinimumDaysTest.cls:326` (HELD epic34; unchanged) -- `ClearDecision(+..Mark)` with the default 40 polls.
- Hosted data (read-only `gh`; logs saved as `e33-4-h-*.log` in the session scratchpad): tier2 49128825016 job 3,838 s, tier step 3,759 s, stack up 109 s, 120 classes; tier3 49071062353 job 5,864 s (the largest; 49128825016 took 5,659 s); install-probes 49128825016 job 5,140 s (`--settings` 1,245 s with DW-707's three failing specs; `log_seconds=417`, `screen_seconds=352`); static 33.8 to 44.2 min on complete runs, 45.2 cancelled on 49128825016 (DW-708).

## Tasks & Acceptance

**Execution:**
- `ci/tier.sh` -- add `--part 1|2` (tier 2 only) by sorted position, as in the matrix. A part run names its stack `tier2-part<N>`, prints `tier 2 part <N> of 2: <c> of <C> classes, <s> of <S> scripts` after the class check, and keeps every other line and check as it is. Extend the `timed` query to `(ta.Description [ '_seconds=' OR ta.Description [ ' uncompleted analysis(es)')` and print each row as `RES timing` or `RES teardown` by whether it holds `_seconds=`. Print both kinds where `RES timing` prints today. Update the header -- DW-635, DW-636.
- `ci/tests/tier.test.sh` -- cases: (a) the parts are disjoint, their union is the whole, and the counts add up, on the shipped-tree copy (the one check that every tier 2 class and script runs in exactly one part); (b) usage errors for the bad parts; (c) a fake two-class, two-script run with `--part 2` runs only the second class and script, on `tier2-part2`; (d) `FAKE_TEARDOWN=1` lines are printed on a passing and a failing run; (e) the extended query pin. Update the header -- DW-635, DW-636.
- `src/OcuDocket/Test/Api/ShippingRuleCase.cls` -- in `ClearKpi`, call `##class(OcuDocket.Test.Flow.DecisionPlanCase).CheckStatus()` before each `Hang 3`. Restate the doc comment: the wait does not depend on the minute task -- DW-508.
- `src/OcuDocket/Test/Api/ShippingRuleTest.cls` -- add `TestClearDecisionGoesQuietWithTheMinuteTaskHeld`, built like `:277`: hold the task, recompute, send reconciles until the record holds its issue, then `ClearDecision(mark, 10)` must be OK and no uncompleted analysis of the issue is left. Release in every path. Observe it red on the unfixed `ClearKpi` first. If it is not red, the cause is not the minute task: stop with `blocked` and the data -- DW-508.
- Measure (once, Verification): both parts locally. P1 and P2 are their `tier_seconds`, and U is the smaller of their "the stack is up (N s)" values.
- `.github/workflows/ci.yml` (after the grant) -- tier2: matrix, run line, artifact name and limit L2 = ceil(max((E + 8.25) x 35/24.5, E + 18.75)), with E = (3838 - 3759)/60 + (3759/60) x max(P1, P2) / (P1 + P2 - U). The comment carries this arithmetic and labels it (inference: a part's hosted time as its share of the whole hosted tier step). Tier3: 157 = rule(5864 s) 152 + 5 (Story 33.7 `web-jobs.test.sh`). The comment lists the basis run's 13 scripts, each own-stack script with its measured local time (`mcp-reads` 125-130 s, DW-562; `mcp-approve` 183-238 s; `move-suppliers` about 155 s; and the older ones from the current comment), notes that Stories 33.2 and 33.6 add no time (inference), and says a script merged later brings its own term. Install-probes: 145 = rule(5140 s) 135 + 5 (DW-588 soft goods: 104 s local, doubled, rounded up to 5) + 5 (Epic 21 `--second`: 145 s local on Story 21.3, doubled, rounded up to 5; hosted is inference; the step lands with Epic 21). The comment lists every case's hosted `*_seconds` on 49128825016: `--log` 417 (DW-490), `--settings` 1,245 with Epic 19's four specs and demo stack, against 725-759 s locally (DW-663), and `--screen` 352 with Story 11.1's spec (DW-313). It notes that 33.5's two-width check and 33.3's notes add no time (inference). Static: the basis of 45 (Planner; hosted minutes; Story 11.1's 52 gallery tests are inside them; DW-708) -- DW-635, DW-562, DW-490, DW-663, DW-313.
- `ci/tests/package-files.test.sh` (after the grant) -- the pins compute each limit from these inputs, the tier2 matrix, run line and artifact pins, and re-derived mutants (each old value, plus a matrix without part 2). Header restated. Under 1000 lines -- DW-635, DW-562, DW-490, DW-663, DW-313.

**Rework iteration 1 (Planner ruling under delegation, relayed by the orchestrator 2026-12-14; orchestrator note on Epic 26):**
- [x] [Ruling] static under 45 with margin (DW-717; choice (a), logged `ruling question=static_45_vs_DW-717 choice=a`): hosted run 49128825016's static job would end at about 46.5 to 47 min even with Story 35.1's fix, because `ci/tests/static-checks.test.sh` grew to 15.4 min. Move `ci/tests/static-checks.test.sh` out of the static job into a job of its own, the way `demo-tier1` was split: `ci/tier1-files.sh` gains a third list (for example `checks`: exactly `ci/tests/static-checks.test.sh`; `static` then excludes it), and a new job loops over that list exactly as `demo-tier1` does (set up what the test needs and nothing more; its own `timeout-minutes` by Story 3.5's rule on the test's measured hosted time, read from run 49128825016's log or a measured local run, basis in its comment). Keep the static job's `run:` lines unchanged (they are pinned line by line by `ci/tests/linux-static.test.sh`, held by Epic 35); if any change to them or to `ci/linux-static.sh` turns out to be needed, STOP with spec `blocked` naming the exact edit (no grant exists for those files). Static stays at `timeout-minutes: 45`, and its comment states the new basis: the hosted static time without the moved test, with at least 10% margin under 45 (at most 40.5 min). Measure it: run the static job's remaining tier 1 loop locally (`ci/tier1-files.sh static`, each file in its own foreground call, or batches that fit the cap) and the moved test alone, record the seconds, and derive the hosted estimate from run 49128825016's per-file times where they exist (inference labelled). Only if the measured basis shows (a) cannot reach the 10% margin, take (b) (raise static by the same rule) and say why in Design Notes. `ci/tests/package-files.test.sh` pins (inside the ci.yml grant): the three lists together are every `ci/tests/*.test.sh` file, each in exactly one job; the new job's run lines are exactly its loop; no other job calls its list; its limit is pinned from its recorded inputs; mutants (a missing third list, the file in two lists, the new limit's old or wrong value) each seen red and reverted (Rule 19). `ci/tests/tier1-files` coverage: whichever tier 1 test pins `ci/tier1-files.sh` (if any) gains the third list. Epic 21's lines stay untouched.
- [x] [Ruling] install-probes basis gains Epic 26's addition to the `--log` step (orchestrator, information): Epic 26 (not merged) adds about 4 minutes to `--log`: locally that step now takes 593 s, of which 117 s is a full-plan stack start and 131 s a new browser spec (its recent hosted `--log` step took 6.1 to 7.4 min). Count it as Epic 21's `--second` case is counted (its local seconds doubled, rounded up to whole minutes; inference), add it to the install-probes limit and list it in the comment beside the other additions; update the `package-files.test.sh` pin and its mutants (Rule 19).
- [x] [Ruling] Spec record: the choice and its basis under Design Notes, the two items above as ACs, and the Spec Change Log entry (the lead wrote them; keep them true to what you measured).

**Acceptance Criteria:**
- Given the tier2 job, when `package-files.test.sh` runs, then the job is a `fail-fast: false` matrix over parts [1, 2] running `ci/tier.sh 2 --part ${{ matrix.part }}`, each part uploading `tier2-log-<part>` on failure, and its limit equals the rule on E from the recorded P1, P2 and U (DW-635).
- Given the tier3 and install-probes jobs, when `package-files.test.sh` runs, then tier3 is 157 and install-probes 154 (rework iteration 1 added 9 for Epic 26's `--log` step) [AMENDED 2026-12-14, lead, after rework 1], each computed from its hosted seconds plus its listed terms (DW-562, DW-490, DW-663, DW-313).
- Given ci.yml's tier2 job (the consumer of `--part`), when both parts run locally on the final tree, then each prints PASS. Their classes add up to the tier's 121 and their methods to the whole. The part holding ShippingRuleTest prints `RES teardown OcuDocket.Test.Api.ShippingRuleTest:TestATestThatEndsWhileItsDecisionIsAnalyzedLeavesNoAnalysis ... ended 1 uncompleted analysis(es) ...` (integration, DW-636). MinimumDaysTest passes in its part's order (DW-508).
- Given the minute task held, when ShippingRuleTest runs alone on a fresh stack, then the new method passes, and it is red with the `CheckStatus` call removed (DW-508).
- Given the static job and the new tier 1 job (Planner ruling, DW-717), when `package-files.test.sh` runs, then `ci/tests/static-checks.test.sh` runs only in the new job, the three `ci/tier1-files.sh` lists together hold every `ci/tests/*.test.sh` file exactly once, static keeps its unchanged run lines and `timeout-minutes: 45` with a written basis at least 10% under 45, and the new job's limit equals Story 3.5's rule on its recorded input.
- Given the install-probes job, when `package-files.test.sh` runs, then its limit counts Epic 26's `--log` addition beside Epic 21's `--second` case, each with its basis in the comment.

### Review Findings

Code review 1 (2026-12-14; full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; whole story `000c974c..e0fa50ff`): 34 rows, 17 entries (medium 2, low 15), 12 rows rejected. Each row: severity, fix-risk, footprint, spec-status.

- [x] [Review][Patch] medium, fix-risk low, in-story, clear: the new test reads `Uncompleted(issue)` at once after `ClearDecision`, whose close ends the waiting analysis asynchronously (`DecisionPlanCase.EndAnalysis` waits for `ended` after the same `CloseOne`), a flaky red in a tier 2 part; the capped `AwaitUntil("ended", "", issue)` now comes first (edge-case-hunter) [src/OcuDocket/Test/Api/ShippingRuleTest.cls:348]
- [x] [Review][Patch] medium, fix-risk low, in-story, clear: nothing ties the ` uncompleted analysis(es)` phrase that `ci/tier.sh` selects to the two teardowns that log it (`ShippingRuleCase.EndRunning`, `DecisionPlanCase.EndRaised`): a reworded teardown drops DW-636's line from every tier 2 log with every test green; a tier 1 case now pins all three (verification-gap) [ci/tests/tier.test.sh]
- [x] [Review][Patch] low, fix-risk low, in-story, clear: install-probes' `needs: release-tree` pin was lost when its timeout left the shared loop (blind-hunter+acceptance-auditor) [ci/tests/package-files.test.sh:458]
- [x] [Review][Patch] low, fix-risk low, in-story, clear: three terms are typed numbers (web-jobs, soft goods, `--second`: 5 each), not computed from their recorded seconds as the Always bullet asks (acceptance-auditor) [ci/tests/package-files.test.sh:480-490]
- [x] [Review][Patch] low, fix-risk low, in-story, clear: the header's mutant list does not match the mutants (a static-checks second-loop mutant it names does not exist; existing ones are unnamed) (blind-hunter+verification-gap) [ci/tests/package-files.test.sh:21-60]
- [x] [Review][Patch] low, fix-risk low, in-story, clear: the "no teardown line" case cannot fail: the fake prints no teardown line without FAKE_TEARDOWN (blind-hunter+verification-gap) [ci/tests/tier.test.sh:626]
- [x] [Review][Patch] low, fix-risk low, in-story, clear: "in the order the run logged it" comes from the fake, which always prints the timing lines first, so two separate greps would pass (blind-hunter+verification-gap) [ci/tests/tier.test.sh:243-249]
- [x] [Review][Patch] low, fix-risk low, in-story, clear: `AssertNotTrue(..Analyzing(...))` after `ClearDecision` cannot fail (ClearKpi always clears the KPI's issues) yet claims quiet; relabeled as the siblings word it (blind-hunter+verification-gap) [src/OcuDocket/Test/Api/ShippingRuleTest.cls:347]
- [x] [Review][Patch] low, fix-risk low, in-story, clear: the class comment says one test holds the minute task; two do (blind-hunter) [src/OcuDocket/Test/Api/ShippingRuleTest.cls:19]
- [x] [Review][Patch] low, fix-risk low, in-story, clear: the tier3 comment calls web-jobs the one term after the basis, but three methods came after run 49071062353: Story 32.1's two (they ran in run 49128825016, 5,659 s, under the basis) and Story 33.2's Events test (six log rows, no wait) (blind-hunter) [.github/workflows/ci.yml:165-177]
- [x] [Review][Patch] low, fix-risk low, in-story, clear: the static comment does not say that Story 3.5's slow-mirror 8.25 min still fits (31.6 + 8.25 = 39.85, under 45) or that 45 is the Planner's figure, not the rule's (blind-hunter) [.github/workflows/ci.yml:17-22]
- [x] [Review][Patch] low, fix-risk low, in-story, clear: the tier2 comment's "(the two parts share one install)" reads as a CI fact, but each part installs its own stack; the formula itself is the spec's (by-design: counting the hosted install in full gives E = 42.23 and 73, inside the labeled inference) (blind-hunter) [.github/workflows/ci.yml:75]
- [x] [Review][Patch] low, fix-risk low, in-story, clear: Rule 14: the tier3 and install-probes comments narrate history ("This replaces the per-story additions that earlier comments listed") (reviewer) [.github/workflows/ci.yml]
- [x] [Review][Patch] low, fix-risk low, in-story, clear: Rule 19: pins with no `mutation:` line under Verification (fail-fast, the static 45 mutant, the static run lines that linux-static.test.sh pins, the teardown phrase); closed in this pass (verification-gap) [## Verification]
- [x] [Review][Patch] low, fix-risk low, in-story, clear: ClearKpi's tier 3 consumer `MinimumDaysFlowTest` (it calls ClearDecision) is not in Shared surfaces and was not run on this tree; run alone on a fresh stack in this pass (verification-gap) [src/OcuDocket/Test/Tier3/Flow/MinimumDaysFlowTest.cls:145]
- [x] [Review][Defer] low, fix-risk low, out-of-footprint (held by Epic 35), clear: `ci/linux-static.sh`'s header says only the demo files run outside its default tier 1 step; `static-checks.test.sh` now runs there only with `--tests` (blind-hunter+edge-case-hunter) [ci/linux-static.sh:21-23] — deferred: DW-738 wontfix-accepted, reopen_if=a local Linux run of the static job is taken as proof that static-checks.test.sh passed, or Epic 35 next edits that header
- [x] [Review][Defer] low, fix-risk med, in-story, clear: Rule 2: `TestClearDecisionGoesQuietWithTheMinuteTaskHeld` repeats about 25 lines of its sibling's set-up (hold, recompute, reconcile until the issue, wait until analyzed); the spec's "built like :277" is its reason (reviewer) [src/OcuDocket/Test/Api/ShippingRuleTest.cls:319-345] — deferred: DW-739 wontfix-accepted, reopen_if=a third test repeats the hold-recompute-reconcile-wait sequence

Rejected:
- low (edge): ClearKpi's last poll pauses with no re-read — ample at 40 polls, the error is reported, the fix adds a branch (as in the first pass).
- low (edge): 10 checks may be too few — spec-bound (`ClearDecision(mark, 10)`), measured green.
- low (edge): the analyzed condition passes for a finished analysis — `Uncompleted > 0` is required too; red was observed on the unfixed ClearKpi.
- low (edge): CheckStatus runs beside the minute task — `DecisionPlanCase.AwaitUntil` makes the same call throughout tier 2 with the task running; both parts green.
- low (edge): a part with scripts and no class skips the tier-wide count — unreachable at 121 classes; the same shape as a tier with no class.
- low (verification-gap): the query pin reads session files an earlier case of the same script made — the script makes its own fixtures; pre-existing (Story 33.1).
- low (verification-gap, acceptance-auditor): AC 2, the grant text and Decided in-stage still say install-probes 145 (and tier 2 about 61) — the fix edits the spec; for the lead (AC 6 and the rework ruling set 154).
- false (verification-gap): `tier-failures.test.sh`'s header is behind — it states what that script checks, which this story did not change.
- low (acceptance-auditor): the Always and grant text say `tier1_lists_check` is unchanged and the static job's change is comment-only — the rework ruling requires the three-list pins inside the grant; the static run lines are unchanged; for the lead.
- low (acceptance-auditor): the part line has no method count — the Tasks fix its text; rejected in the first pass too.
- low (acceptance-auditor): the static basis is an estimate — already DW-737 (routed, settled on the hosted run).

## Spec Change Log

- 2026-12-14 (lead, rework iteration 1): Planner ruling under delegation on static 45 vs DW-717 -- choice (a), move `ci/tests/static-checks.test.sh` to its own job and keep static at 45 with a measured basis at least 10% under it; (b) (raise static) only if the measurement shows (a) cannot reach the margin. Orchestrator note: install-probes counts Epic 26's `--log` addition (593 s local, of which 117 + 131 s new). Both added as [Ruling] items and ACs; the split stays inside the ci.yml grant.

- 2026-12-13 (implement stage, handoff scope): the two part runs take about 25 minutes each and cannot run inside a subagent's call, so the Measure step is the implement stage's own (Verification, once). The handoff does every other task, runs the loop commands and the forced-test red/green, and does NOT run `ci/tier.sh 2 --part`. For the tier2 limit it uses provisional inputs P1 = P2 = 1700 s and U = 109 s, written as named constants in the `package-files.test.sh` pin and in the `ci.yml` comment. The implement stage replaces them with the measured values after both part runs and re-derives the limit and its mutants. Done: the measured values P1 = 1079 s, P2 = 1887 s, U = 67 s replaced them, and the limit became 72.

## Review Triage Log

### 2026-12-13 -- Review pass
- verdicts: 36 findings -- high 0, medium 0, low 29, false 3, maybe-false 4
- findings:
  - `low` `reject` Blind: the parts are unequal (1079 s against 1887 s) -- the split by sorted position is the spec's (AD-2, no committed list); the limit follows the larger part
  - `low` `reject` Blind: the hosted estimate mixes the old tree's hosted step with the new tree's part ratio -- labeled inference in the ci.yml comment; the error is on the safe side (a longer limit); a bare scaling would add a second guess
  - `false` `reject` Blind: static not re-based -- the spec holds static at 45 (Planner) and only its comment changes; DW-708 (Epic 35) owns the fit
  - `low` `reject` Blind: install-probes counts a --second term whose step is not in ci.yml -- granted term (Design Notes): Epic 21 lands the step; the term is labeled inference
  - `low` `reject` Blind: tier3 basis run holds a failed script (stop-buying) -- the comment records it; the limit is the rule on the largest hosted job as the spec says
  - `low` `reject` Blind: tier.sh prints a RES teardown line and never fails on it -- DW-636 asks for visibility only; the per-class uncompleted-analysis check already fails the run
  - `low` `reject` Blind: the teardown filter and the teardown wording are tied by text -- the one real part 2 run printed both lines; a reword shows as a missing diagnostic line, not a wrong verdict
  - `low` `reject` Blind: no test for a part with no work -- theoretical: the tier holds 121 classes; the empty-part path is the existing 0 tests path
  - `false` `reject` Blind: the spec Auto Run Result is stale -- written at finalize in this pass
  - `low` `patch` Blind: package-files.test.sh header lost its possessive apostrophes -- restored in the header sentence
  - `false` `reject` Blind: the static mutant is fragile -- its assert on one match fails loudly (no wrong-reason green); the test passes on the tree
  - `maybe-false` `defer` Blind: the matrix renames the check from tier2 to tier2 (1) and tier2 (2) -- no repo file names the check; a required status check in the repository settings cannot be read from the tree (owner-only setting); recorded in deferred
  - `low` `reject` Edge: a class added later shifts the parts -- by design (Design Notes, Decided in-stage): safe because every class passes alone and in either order; the part runs prove it
  - `low` `reject` Edge: a teardown that could not end an analysis does not fail the tier -- same as the Blind row on teardown visibility
  - `maybe-false` `defer` Edge: required check named tier2 never reported -- same root cause as the Blind matrix-name row; carried into the one deferred item
  - `maybe-false` `reject` Edge: CheckStatus runs while the minute task runs it too -- the product's own status check, as Story 33.2 uses it; part 2 passed whole with the minute task running; if true, a flaky cleanup of a test helper (low)
  - `low` `reject` Edge: ClearKpi does not re-read Analyzing after the last pause -- the structure is as before the change; the error is on the safe side
  - `low` `patch` Edge: the new test skips the clearing when no issue appears -- the else branch now clears the decision
  - `low` `reject` Edge: the limit pin computes from constants beside it -- the spec asks for the pin to compute the limit from recorded inputs; the 109, 20 and part mutants prove it is live
  - `low` `patch` Edge: header apostrophes -- same fix as the Blind row
  - `low` `reject` Edge: per-term tier3 and install-probes mutants removed -- the terms are now inside the basis the rule is computed on; the remaining terms have their mutants (152, 136, 132, 135, 140)
  - `low` `reject` Edge: the known-case pin of the rule (32) removed -- the rule is pinned by the limits it computes (and their mutants)
  - `low` `reject` Edge: the U comment -- the whole tier is P1 + P2 - U (the spec's formula); the wording states it
  - `low` `patch` VG: the new test never waits for an analysis that is running before it clears -- a bounded wait for an uncompleted, not waiting analysis now comes first, as in the sibling test; green on a fresh stack (13 of 13, open analyses 0 before and after)
  - `low` `reject` VG: the teardown query is pinned by text and a fake only -- the real part 2 run printed the line (recorded results); diagnostic output, not a gate
  - `low` `patch` VG: usage cases and the fail-fast half of the strategy pin had no mutation line -- mutations applied and reverted: no tier check on --part -> red on the tier 3 usage cases; part 3 accepted -> red on the --part 3 case; fail-fast true -> red on tier2 strategy (new mutant)
  - `low` `reject` VG: the integration clause is one run's observation -- it is the Verification (once) part run; no pinning test applies
  - `low` `reject` VG: the limit pin copies its inputs -- same as the Edge row
  - `maybe-false` `defer` VG: check names change with the matrix -- same root cause as the Blind matrix-name row
  - `low` `reject` VG: the part limit rests on an inference -- labeled inference in the ci.yml comment, as the spec asks
  - `low` `reject` Intent: the limit is not measured on a hosted run of the split -- no such run exists before the merge; the spec's formula is the contract
  - `low` `reject` Intent: tier3 and install-probes basis claims are comment-only -- the spec asks for the basis in the comment and the integers in the pin
  - `low` `reject` Intent: a term beyond the Problem's list (Epic 21 --second) -- granted in Design Notes
  - `low` `reject` Intent: the part line holds no method count -- the Tasks fix the part line's text; the methods are on the PASS line
  - `low` `reject` Intent: stack-level behavior under --part is not in the shell tests -- the two real part runs are the evidence (recorded results)
  - `low` `reject` Intent: the teardown text is a fake in the shell test -- the real part 2 run printed the real line

### 2026-12-14 -- Review pass (rework iteration 1, follow-up pass)
- verdicts: 24 findings -- high 0, medium 1, low 18, false 2, maybe-false 3
- findings:
  - `low` `patch` Blind: the install-probes comment says each term is rounded up to whole minutes, but DW-588's 208 s is 5 -- the comment and the test header now say the first two terms are rounded up to 5 min and the Epic 26 term to whole minutes, as its ruling says
  - `low` `patch` Blind: the workflow check's label still says "the nine jobs" -- now "the ten jobs"
  - `maybe-false` `defer` Blind: the static basis is an estimate on a cancelled run and its pins check nothing real -- the tail is labeled inference; the pin half is the medium row below; the estimate is deferred (one item, settled on the first hosted run of the split)
  - `low` `reject` Blind: ci/linux-static.sh no longer runs static-checks.test.sh by default -- `ci/linux-static.sh --step tier1 --tests ci/tests/static-checks.test.sh` runs it through the existing glob; the header text is in a file held by Epic 35
  - `low` `patch` Blind: the spec's Auto Run Result and final limits are stale -- rewritten for this pass at finalize
  - `low` `reject` Blind: the local timings live in a scratchpad log -- the spec records the figures that the basis and the limit use (1,009 s, 1,058 s and its six largest files)
  - `low` `reject` Blind: nothing records a hosted first run of the new job -- the lead's ci-check run is that run; the job needs only what the test header names, which the runner has
  - `low` `patch` Edge: the check label says nine jobs -- same fix as the Blind row
  - `low` `patch` Edge: `ci/tier1-files.sh checks extra` is not tried -- the argument loop of tier1_lists_check gained "checks extra"
  - `low` `reject` Edge: the local Linux mirror stops running static-checks.test.sh -- same as the Blind row
  - `maybe-false` `defer` Edge: the 1.3 to 1.8 min tail is not measured and the gallery specs were failing on timeouts -- same root cause as the Blind estimate row; deferred
  - `low` `patch` Edge: the static-checks comment calls the measured 924 s an inference -- now says it was measured on that hosted run
  - `medium` `patch` VG: the 40.5 bound is computed from the test's own constants and the comment is matched anywhere in the workflow -- the pin now reads the basis from the static job's comment block, requires it to equal the derived 31.6 and to be at most 40.5; the 41.6 mutant now goes red on the bound text, and a 35.0 mutant on the equality text
  - `low` `patch` VG: no mutant for the demo job calling the checks list, for a test file named in static-checks, or for a job-level if on static-checks -- three mutants added, each seen red with its own text
  - `low` `patch` VG: "nine jobs" label -- same fix as the Blind row
  - `false` `reject` VG: the static job's step name was edited -- the run lines are unchanged and linux-static.test.sh passes (44 PASS)
  - `low` `reject` VG: the hosted bases exist only as comment text and constants -- the spec asks for the basis in the comment and the arithmetic in the pin; hosted data cannot be checked by a shell test
  - `low` `reject` Intent: the pin inputs are copied from the comments -- the spec asks for each limit computed in the pin from recorded inputs
  - `low` `reject` Intent: the new job's sufficiency is shown only by a local run -- ci/static-checks.sh needs bash, git, tar, awk, seq and python3; the lead's hosted run confirms it
  - `maybe-false` `defer` Intent: the static figure is a subtraction on a cancelled run, not an observed time -- same root cause as the Blind estimate row; deferred
  - `low` `reject` Intent: the install-probes term is a doubled local time of unmerged work -- labeled inference as the ruling asks; a mutant at 145 goes red
  - `low` `patch` Intent: the label says nine jobs -- same fix as the Blind row
  - `low` `patch` Intent: the rounding wording differs between terms -- same fix as the first Blind row
  - `false` `reject` Intent: the static step's name changed -- same as the VG row; the run lines are unchanged

## Design Notes

**Planner ruling, static 45 vs DW-717 (2026-12-14, relayed by the orchestrator, decide): choice (a).** Static at 45 with a predicted 47 is not an option (the release needs one fully green hosted run). (a) is preferred: bring static under 45 with at least 10% margin by moving `ci/tests/static-checks.test.sh` (15.4 min hosted) into its own job, the `demo-tier1` pattern; the static job's run lines stay unchanged, so `linux-static.test.sh` (held by Epic 35) is unaffected. (b), a raise by Story 3.5's rule, only if a measured local run shows (a) cannot reach the margin. A split into more jobs stays inside the ci.yml grant; Epic 21's lines stay untouched. **Orchestrator note (information):** Epic 26 adds about 4 minutes to install-probes `--log` (593 s local); it is counted like Epic 21's `--second` case.

**Rework 1: measured inputs and choices (implement stage, 2026-12-14; (a) reaches the margin, so (b) is not taken).**
- Local, this tree, 51 files of the remaining static list, one call each: 1,058 s in all (`web.test.sh` 368, `python-unit.test.sh` 196, `clock.test.sh` 84, `layers.test.sh` 55, `contract-step-2a.test.sh` 40, `tier.test.sh` 37; the other 45 files 278 s). The moved `static-checks.test.sh` alone: 1,009 s locally. Log: `e33-34-measure.log` in the session scratchpad.
- Hosted, run 49128825016 (per-file times from its static job log): `static-checks.test.sh` 924 s (15.4 min; 724 s on run 49071062353). The job was cancelled at its limit, 45.2 min, 627 s into `web.test.sh`. Without the moved test it had used 45.2 - 15.4 = 29.8 min at that point; the tail (the rest of `web.test.sh`, the MCP tests, the YAML parse) is the Planner's estimate of 1.3 to 1.8 min (inference), so the hosted static job without the moved test is about 31.1 to 31.6 min. The basis written is 31.6 min: 29.8% under 45, within the at-most-40.5 bound. Check (inference): the 1,107 s that the other files before `web.test.sh` took hosted are 1.6 times their local 690 s, and the local 1,058 s times 1.7 is 30 min.
- New job `static-checks` (after `demo-tier1`), list `checks` of `ci/tier1-files.sh` (exactly `ci/tests/static-checks.test.sh`; `static` excludes it). Setup: checkout only (the test needs bash, git, tar, awk, seq and python3, which the runner has). Limit: Story 3.5's rule on the hosted 924 s: slow = 15.4 + 8.25 = 23.65; ceil(max(23.65 x 35/24.5, 23.65 + 10.5)) = ceil(max(33.79, 34.15)) = 35.
- Epic 26's `--log` addition counted as Epic 21's case is: 117 s (full-plan stack start) + 131 s (new browser spec) = 248 s locally, twice that is 496 s, rounded up to whole minutes: 9. install-probes: 135 + 5 + 5 + 9 = 154.


**ADs:** AD-2 (convention, no shared list: the split is by position), AD-22 and AD-23 (tiers run through `ci/tier.sh`, each on its own `ci/stack.sh` stack), AD-1 (product steps only through `Test.Product.ProductTasks`), AD-3.

**Ledger inbox:** DW-635, DW-636, DW-562, DW-490, DW-663, DW-313 and DW-508 are each addressed above. None is declined. The row-count helper entry (orchestrator note) is not in this story's inbox, so it is not planned.

**Decided in-stage:**
- Reused the committed `epic-33-context.md`, as the lead instructed. The planning files are newer only by merge mtime, and the Story 33.4 block was read from `epics.md` directly.
- Split by alternate sorted position, not by the example's class list (lesson U-214: the class list breaks AD-2's Rule). The assignment shifts when a class is added. That is safe because Rule 19 requires every class to pass alone and in either order, and the part runs prove it.
- One matrix job, not two jobs. The `tier2` key, the jobs-list pin and `addendum.test.sh`'s job names stay the same. One limit, from the larger part.
- Tier 3 and install-probes are re-based on their largest hosted job, which already holds `mcp-reads`, `mcp-approve`, `move-suppliers`, `--log`, Epic 19's specs and Story 11.1's spec. This replaces the per-story addition history; only terms after the basis are added. Both limits rise (136 to 157, 132 to 145) by the rule; tier 2 falls (109 to about 61, inference).
- The basis install-probes run's `--settings` failed DW-707's three specs (Epic 35, Story 35.2). Its 1,245 s is at least 1.6 times the passing local 725-759 s, so it is taken as the bound (inference).
- The `--settings` step name is not changed. It sits next to Epic 21's granted `--second` lines, and the limit does not need the change.
- DW-508 is fixed in `ShippingRuleCase.ClearKpi` (free). The held `MinimumDaysTest` is unchanged: its 40 polls become ample once the quiet no longer waits on the minute task.

**Needs held-file grant:**
- Needs held-file grant: .github/workflows/ci.yml: tier2 job: add `strategy:` with `fail-fast: false` and `matrix: part: [1, 2]`. The tier step's run line becomes `bash ci/tier.sh 2 --part ${{ matrix.part }} 2>&1 | tee "$RUNNER_TEMP/tier2.log"` and its name says it runs one of two parts. The upload step's `name: tier2-log` becomes `name: tier2-log-${{ matrix.part }}`. `timeout-minutes: 109` becomes the part limit (Story 3.5's rule on the larger part's derived hosted minutes; about 61, inference), with the comment replaced by that arithmetic.
- Needs held-file grant: .github/workflows/ci.yml: tier3 job: `timeout-minutes: 136` becomes 157. The comment is replaced by the re-base: Story 3.5's rule on hosted run 49071062353's 5,864 s (152), every own-stack script listed with its local time (`mcp-reads.test.sh` for DW-562, `mcp-approve.test.sh`, `move-suppliers.test.sh` and the rest), + 5 for Story 33.7's `web-jobs.test.sh`.
- Needs held-file grant: .github/workflows/ci.yml: install-probes job: `timeout-minutes: 132` becomes 145. The comment is replaced by the re-base: Story 3.5's rule on hosted run 49128825016's 5,140 s (135), each case's hosted `*_seconds` listed (`--log` DW-490, `--settings` DW-663, `--screen` DW-313), + 5 for Story 33.3's soft goods install (DW-588), + 5 for Epic 21's `--second` case. No step is added, moved or renamed.
- Needs held-file grant: .github/workflows/ci.yml: static job: comment only, stating the basis of 45 (DW-313); `timeout-minutes: 45` unchanged.
- Needs held-file grant: ci/tests/package-files.test.sh: workflow check: the `"install-probes" => 132` pin becomes the computed 145 (rule on 5140 s + 5 + 5). The `tier2 timeout` pin becomes the computed part limit from its recorded inputs. The tier3 pin becomes the rule on 5864 s + 5, replacing the `tier3_*` per-story terms. New tier2 pins: `strategy` equals `{"fail-fast" => false, "matrix" => {"part" => [1, 2]}}`, the run line carries `--part ${{ matrix.part }}`, and the upload's artifact name is `tier2-log-${{ matrix.part }}`. The header's limit sentences and every timeout mutant are re-derived, plus one mutant for a matrix without part 2. Epic 21's modes line stays untouched. The file stays under 1000 lines.

**Note (lead, 2026-12-14):** the figures in the grant request above are the plan's; as delivered, tier2 is 72 per part (measured P1 1079 s, P2 1887 s), install-probes 154 (+ 9 for Epic 26's `--log`, rework 1), static 45 with its run lines unchanged but its comment re-based and `ci/tier1-files.sh`'s new `checks` list pinned (Planner ruling, choice (a)), and a new `static-checks` job at 35. The orchestrator's grant covers the split (its ruling: 'If (a) splits static into more jobs, that stays inside your ci.yml grant').

**Held-file grant (orchestrator, 2026-12-13, decide ruling, policy 948777f8): GRANTED.** `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh` are granted to Story 33.4 on exactly the five terms listed above under "Needs held-file grant": the tier2 matrix and part limit, tier3 136 -> 157, install-probes 132 -> 145, the static job's comment only, and the workflow pins with their mutants. Epic 21's granted lines stay untouched (the install-probes `--second` step; the `--second` mode at package-files.test.sh:550); whichever epic merges second takes the plain union. The install-probes limit counts Epic 21's `--second` case. Rule 19 binds every re-derived timeout mutant: apply it, see it go red, revert. No other held file is granted.

**Applied by the lead:** the spine row below is amended (2026-12-13, b63ea050).

**Needs planning change:** spine Conventions row "Test tiers and seams": add "tier 2 runs in CI as two parts, `ci/tier.sh 2 --part 1|2` (the classes and scripts at alternate sorted positions), each on its own stack". This is Rule 20, with architectural weight. The lead applies it; the spine is held by epic26.

**Consumed-by:** ci.yml `tier2` matrix job; Story 30.5's release run. **Consumes:** `ci/stack.sh`, `DecisionPlanCase.CheckStatus`, `ProductTasks.CheckAnalysis`, `MinuteTask`.

## Verification

Shared surfaces: ci.yml's tier2 shape (matrix, run line, artifact name) and the tier2, tier3 and install-probes limits, all pinned by `package-files.test.sh`. `ci/tier.sh`'s usage line and its new `RES teardown` and part lines, pinned by `tier.test.sh`. The tier 2 method count (+1), which `ci/tier.sh` counts from source. `ClearKpi`, used by ShippingRuleTest, AnalysisRestartTest, MinimumDaysTest and every `ClearRaised` caller. Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Throwaway environment** (never a slot; one stack at a time). Set `SCR=<tmp>/claude-501/s/808540221120/scratchpad; export TMPDIR=$SCR OCD_STACK_ROOT=$SCR`, and check that `docker compose ls -a | grep ocd-epic-33` is empty before each start and at the end. Use 33.2's pattern: start with `bash ci/stack.sh up --name e33-4a`, load with `bash ci/stack.sh reload --name e33-4a`, run one class with `DebugRunTestCase` piped into `bash ci/stack.sh session --name e33-4a SC`, and count `OcuDocket_Product.Analysis WHERE %IsCompleted = 0` before and after.

**Commands** (`timeout: 600000` each):
- (loop) `bash ci/tests/tier.test.sh` -- 0 FAIL. mutation: part 2 takes the odd positions too -> red on the parts check. Second mutation: the ` uncompleted analysis(es)` clause dropped -> red on the teardown cases.
- (loop) `bash ci/tests/package-files.test.sh` (after the grant) -- 0 FAIL. mutation: tier2 back at 109 -> red; tier3 at 136 -> red; install-probes at 132 -> red; `part: [1]` -> red.
- (loop) `bash ci/tests/tier-checks.test.sh`, `bash ci/tests/instance-changed.test.sh`, `bash ci/tests/hermetic.test.sh`, `bash ci/tests/addendum.test.sh`, `bash ci/tests/stack-sh.test.sh`, `bash ci/tests/linux-static.test.sh`, `bash ci/tests/demo-outside-check.test.sh`, one per call -- 0 FAIL. Also `ruby -ryaml -e 'YAML.load_file(".github/workflows/ci.yml")'` -- exit 0.
- (loop) ShippingRuleTest alone on fresh stack `e33-4a` -- all pass, count before = after. mutation: the `CheckStatus` line removed from `ClearKpi` (loaded into the stack only) -> the new method is red; then tear the stack down.
- (once) On fresh `e33-4a`: MinimumDaysTest alone, then ShippingRuleTest and MinimumDaysTest forward and reversed -- pass, before = after.
- (once) `bash ci/static-checks.sh` and `python3 -I ci/clock.py check` -- rc 0.
- (once) Part 1, then part 2, on the final tree with nothing edited while they run: `bash ci/tier.sh 2 --part <N> > $SCR/e33-4-part<N>.log 2>&1; echo rc=$?`. Each is longer than one call: the harness backgrounds it, so wait for its completion notice before starting the next. Each must have rc 0 and PASS, and record `tier_seconds=`, "the stack is up (N s)" and its counts. Together the parts must cover 121 classes and their methods sum to the source count. The `RES teardown` line for ShippingRuleTest must appear. Record P1, P2 and U in `## Auto Run Result`.

**Recorded results (implement stage):**
- mutation: part 2 takes the odd positions too -> red on the parts and part-run cases of `tier.test.sh`. mutation: the ` uncompleted analysis(es)` clause dropped from the timed query -> red on the query pin and both teardown cases. Both reverted; `tier.test.sh` 91 PASS, 0 FAIL on the final tree.
- mutation (applied by `package-files.test.sh` to a copy of `ci.yml`, each red with its named text): tier2 at 109 -> `tier2 timeout: 109`; tier2 at 20; tier3 at 136, 152 and 20; install-probes at 132, 140, 135 and 20; matrix `part: [1]` -> `tier2 strategy`; the run line without `--part` -> `tier2 does not run`; one shared artifact name -> `tier2: no last step that uploads tier2.log on failure`. 74 PASS, 0 FAIL; tree byte-identical after the run.
- DW-508 forced test `TestClearDecisionGoesQuietWithTheMinuteTaskHeld`: RED on the unfixed `ClearKpi` (still being analyzed after 10 checks, one open analysis left), GREEN with the `CheckStatus` call: ShippingRuleTest 13 of 13 on fresh stack `e33-4a`, open analyses 0 before and 0 after. mutation: the `CheckStatus` line removed from `ClearKpi` -> that method red.
- Part runs on the final tree, 0.6 CPU: part 1 PASS rc 0, `tier_seconds=1079`, stack up 69 s, 61 classes, 555 methods, 10 scripts; part 2 PASS rc 0, `tier_seconds=1887`, stack up 67 s, 60 classes, 566 methods, 9 scripts. Together 121 classes, 1121 methods, 19 scripts. P1 = 1079, P2 = 1887, U = 67: E = 42.10 min, slow = 50.35, limit ceil(max(71.92, 60.85)) = 72. Part 2 printed `RES teardown OcuDocket.Test.Api.ShippingRuleTest:TestATestThatEndsWhileItsDecisionIsAnalyzedLeavesNoAnalysis ... ended 1 uncompleted analysis(es) ...`; MinimumDaysTest passed in part 2. Logs: `e33-34-part1.log`, `e33-34-part2.log` in the session scratchpad.

- Rework 1 (the three [Ruling] items), `package-files.test.sh` 92 PASS, 0 FAIL after the review patches, 983 lines; every mutant is applied to a copy by the test, seen red with its named text, and the tree is unchanged after the run. mutation: the `checks` case dropped from `ci/tier1-files.sh` -> red on `ci/tier1-files.sh checks fails`; the checks file also in the static list -> red on `in two lists [ci/tests/static-checks.test.sh`; the checks file left to the static list alone -> red on `the checks list is not ci/tests/static-checks.test.sh alone`; a file dropped from every list and a file in two lists (existing mutants, re-pointed at the three lists). mutation: no `static-checks` job -> red on the jobs list; `static-checks` at 34 or at 45 -> red on `static-checks timeout`; the static job also running the checks list -> red on `the static job calls the checks list`; the `static-checks` job also running the demo list, with a setup step, with its loop missing its exit status, and its list call unguarded -> each red on its own text; the static comment's basis written as 41.6 min -> red on `is over 40.5 min` (read from the static job's comment block), and as 35.0 min -> red on `static: its comment does not write the basis 31.6 min`; the demo-tier1 job also running the checks list -> red on `the demo-tier1 job calls the checks list`; the static-checks job naming its test file -> red on `the static-checks job names a test file of its own`; a job-level `if` on static-checks -> red on `static-checks: has a job-level if`. mutation: install-probes at 145 (without Epic 26's `--log` term), 140, 135, 132 and 20 -> each red on `install-probes timeout`. Hand-run host tests on the final tree: `linux-static` 44 PASS, `demo-outside-check` 262, `addendum` 139, `hermetic` 44, `tier-checks` 111, `instance-changed` 40, `stack-sh` 148, `tier` 91, `ci/static-checks.sh` 45 PASS, all 0 FAIL; `ci.yml` loads as YAML; `ci/tier1-files.sh` lists: static 51, demo 25, checks 1 (51 + 25 + 1 = 77, every `ci/tests/*.test.sh` file).

**QA stage (QA): no test file added; every AC checked against an existing pin, each mutation applied to the real file, seen red, restored with `cp`, tree clean (`git status --short` empty) after each.** Baselines: `tier.test.sh` 91 PASS, `package-files.test.sh` 92 PASS, 0 FAIL.
- mutation: `ci/tier.sh` `pick_part` also gives part 2 the odd positions -> `tier.test.sh` red on the parts check, the `--part 2` run, the instance-check case and the part-totals case (AC part runs, DW-635).
- mutation: `ci/tier.sh` timed query drops ` OR ta.Description [ ' uncompleted analysis(es)'` -> `tier.test.sh` red on the query pin and on the passing and failing teardown-line cases (DW-636).
- mutation: `ci/tier.sh` accepts `--part` with tier 3 (the `[ "$tier" = 2 ] || usage` line removed) -> `tier.test.sh` red on `usage error: ci/tier.sh 3 --part 1` and `3 --list --part 2`.
- mutation: `ci.yml` tier2 `part: [1, 2]` -> `[1]` -> `package-files.test.sh` red on the workflow check (AC tier2 matrix).
- mutation: `ci.yml` tier3 157 -> 156 -> red on the workflow check (AC tier3); install-probes 154 -> 153 -> red on the workflow check (AC install-probes, Epic 26 term).
- mutation: `ci.yml` static-checks 35 -> 34 -> red on the workflow check (AC static-checks job limit).
- mutation: `ci/tier1-files.sh` loses its `checks` case -> red on `tier 1 lists` (`ci/tier1-files.sh checks fails`; AC three lists).
- Not re-run by QA: the DW-508 forced test `TestClearDecisionGoesQuietWithTheMinuteTaskHeld` (needs a stack; its red on the unfixed `ClearKpi` and green on the fix are recorded above by the implement stage on `e33-4a`), and the two part runs (1079 s and 1887 s, recorded above).

**Code review 1 (reviewer): the patches and their checks.** Each mutation was applied, seen red and restored with `cp` (`git diff --stat` of the file empty, or `cmp` equal).
- mutation: `ci/tier.sh` prints the timing and the teardown lines with two greps, timing first → `tier.test.sh` red on "a passing run with a teardown line" (the order case). mutation: `ShippingRuleCase.EndRunning`'s phrase reworded to "uncompleted analyses of the issue" → red on "the teardown phrase of the timing query is not the one the teardowns log (not in: Api/ShippingRuleCase)" (AC 3's teardown line, tier 1 half). `tier.test.sh` 91 PASS, 0 FAIL (the vacuous no-teardown case dropped, the phrase case added).
- mutation (applied by `package-files.test.sh` to a copy, each red with its own text): `fail-fast: true` → `tier2 strategy` (AC 1); the static job at 15 → `static timeout: 15` (AC 5, the 45); install-probes without `needs: release-tree` → `install-probes needs: "install"` (new pin); the static-checks job stops calling its list (new); static-checks with a second loop step → `static-checks: its run lines are not exactly the tier 1 loop` (new). 95 PASS, 0 FAIL; 990 lines.
- mutation: the static job's `run: bash ci/static-checks.sh` given an argument → `linux-static.test.sh` (held, unchanged) red on `pins: run-lines hold no longer` (AC 5, the unchanged run lines). 44 PASS on the patched `ci.yml`.
- Fresh stack `e33-4cr` (up in 66 s, attempt 1), the patched tree. ShippingRuleTest alone: 13 of 13, open analyses 0 before and 0 after (the new method 10.3 s). MinimumDaysFlowTest alone, ClearDecision's tier 3 consumer (the recorded warning absent, no restore): 1 of 1, 0 before and after. mutation: the `CheckStatus` line removed from `ClearKpi`, reloaded into the stack only → `TestClearDecisionGoesQuietWithTheMinuteTaskHeld` red on "the clearing ends quietly with the minute task held" (given up after 10 checks) and on the uncompleted count (open 0 before, 1 after). The stack was taken down.
- After the patches: `package-files` 95, `tier` 91, `linux-static` 44, `addendum` 139, `instance-changed` 40, `demo-outside-check` 262 PASS, 0 FAIL; `ci.yml` loads as YAML. F-14: `bash ci/static-checks.sh` rc 0 (45 PASS); `bash ci/tests/python-unit.test.sh` rc 0 (1777 tests).

## Auto Run Result

Status: done
Blocking condition: none

**Rework iteration 1 (this pass only).** `ci/tests/static-checks.test.sh` moved to its own job `static-checks` through a third list `checks` in `ci/tier1-files.sh`; the static job keeps its run lines and `timeout-minutes: 45`, its comment now written on a 31.6-minute hosted basis (29.8 percent under 45). install-probes counts Epic 26's `--log` addition. The spec record (Design Notes, the three [Ruling] boxes) is done.

**Measured seconds:** the moved test 1,009 s locally (924 s hosted, run 49128825016); the remaining 51 files of the static list 1,058 s locally (`web.test.sh` 368). Static basis 31.6 min hosted (inference for the tail; at most 40.5 required). New job limit 35 (the rule on 924 s). install-probes 154 = rule 135 + 5 (DW-588) + 5 (Epic 21 `--second`) + 9 (Epic 26 `--log`: 117 s + 131 s = 248 s locally, doubled 496 s, rounded up to whole minutes).

**Final limits:** tier2 72, tier3 157, install-probes 154, static 45, demo-tier1 49, static-checks 35.

**Mutations (each applied to a copy by `package-files.test.sh`, seen red, tree unchanged):** listed under Verification, Recorded results, "Rework 1".

**Files changed:** `ci/tier1-files.sh` (list `checks`), `.github/workflows/ci.yml` (job `static-checks`, the static and install-probes comments, install-probes 154), `ci/tests/package-files.test.sh` (pins and mutants, 983 lines), and this spec. `ci/linux-static.sh`, `ci/tests/linux-static.test.sh` and Epic 21's lines are untouched.

**Review:** 24 findings from four layers: high 0, medium 1, low 18, false 2, maybe-false 3. Patches applied: 8 rows (medium 1: the 40.5 bound is now read from the static job's comment; low 7: the "ten jobs" label, the rounding wording, the `checks extra` argument, the 924 s wording, three new mutants). Deferred: 1 (the static basis rests on an estimated tail; settle on the first hosted run of the split). Every other finding is rejected with its reason in the Review Triage Log. Follow-up review recommended: false (this pass patched no high).

**Verification:** `package-files.test.sh` 92 PASS 0 FAIL; `static-checks.test.sh` 95 PASS 0 FAIL (run on the tree before the review patches, which touch only `package-files.test.sh` and ci.yml comments); `linux-static` 44, `demo-outside-check` 262, `addendum` 139, `hermetic` 44, `tier-checks` 111, `instance-changed` 40, `stack-sh` 148, `tier` 91 PASS, 0 FAIL; `ci/static-checks.sh` rc 0; `python3 -I ci/clock.py check` rc 0; `ci.yml` loads as YAML.

**Residual risks:** the static basis (31.6 min) uses the Planner's estimate of the tail the cancelled run never reached (inference); the install-probes term for Epic 26 counts a step that is not merged (inference).
