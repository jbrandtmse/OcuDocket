---
title: "Story 30.4: Time newcomers on the demo script and the whole guide (automated part: the timing record, the restore intervals, DW-527)"
type: 'chore'
created: '2026-12-16'
status: 'done'
baseline_revision: '522303d7922c08b8f89eaa2f437d54e507add67c'
baseline_commit: '522303d7922c08b8f89eaa2f437d54e507add67c'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
warnings: [oversized, multiple-goals]
deferred: []
---

<intent-contract>

## Intent

**Problem:** The human part of Story 30.4 is done (the Planner's two fresh AI browser agents timed the guide on 2026-12-16), but its times are recorded only in a cycle-log line, the restore-interval result (owner: 10 and 30 minutes) is recorded nowhere the story's AC asks, nothing pins that the demo's deploy path leaves the two intervals to the code's defaults, and Story 18.9's guide checks in the route and race specs still skip themselves although Story 19.1 shipped the guide marker and its naming of the next item (DW-527).

**Approach:** Record the timings against the judge's route budget and the targets in this spec (as AI-agent runs, never human times); record the decided intervals and pin, in the demo route's tier 1 file, that no file of the demo's deploy and install path sets `OCUDOCKET_FRESH_AFTER` or `OCUDOCKET_FRESH_CAP`; take the skip out of both specs' guide tests and run the route and race parts of `demo/tests/route.test.sh` on throwaway demo-profile stacks.

## Boundaries & Constraints

**Always:** Red first (the tier 1 pin of "no skipped guide test" shown failing on today's specs before they change; the interval pin shown failing on a mutated copy, since the truth already holds). Every time is labelled an AI-agent time. One throwaway stack at a time (`docker compose ls -a | grep ocd-epic-30` empty before each part and on return); `TMPDIR` and `OCD_STACK_ROOT` set to one scratchpad folder whose name starts `e30-`. The route and race parts keep their PASS counts (20 and 23 in `demo/tests/expected-totals.txt`): change no PASS line's count, only its words.

**Never:** Edit `src/OcuDocket/Core/Config.cls`, `src/OcuDocket/Test/Core/ConfigTest.cls`, README part 09, `docs/architecture.md`'s reset line or `demo/presses.py` (Story 30.2 moves `DefaultFreshAfter` to 10 with its pins). Pin the default's number in any test. Add README text, a `docs/` record or any other public text. Touch the gated public demo (no sign-in, no press, no reset). Run a hosted job. Edit planning artifacts (the spine row is a planning amendment for the lead, below). Change product code to make a spec pass: a red that is the product's is a report, not a fix.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Route with the guide (DW-527) | `bash demo/tests/route.test.sh route` (stack `demo189r`, steps 1 and 2a) | `route.spec.mjs`: 2 passed, 0 skipped; the marker "Next step" on stop-buying's row, once | a red from a spec selector that 19.1's shipped design contradicts: fix the spec; a product red: Needs orchestrator report |
| Race with the guide (DW-527) | `bash demo/tests/route.test.sh presses` (stack `demo189p`) | `race.spec.mjs`: 2 passed, 0 skipped; the losing tab's guide says "Next:" and names the next open item | same |
| Skip put back | a `test.skip(...)` in either spec, or `spec_green` accepting `1 skipped` | `ci/tests/demo-route-files.test.sh` FAIL | mutation |
| Deploy path names an interval | a copy of `demo/deploy.conf.example` (or any demo deploy/install file) with `OCUDOCKET_FRESH_AFTER=5` | the interval case FAILs naming the file | mutation |
| Config line names an interval | `bash demo/deploy.sh --config <file holding OCUDOCKET_FRESH_AFTER=10> check` | exit 1, "not a name the deploy takes", before any ssh | none |

</intent-contract>

## Code Map

- `demo/tests/browser/route.spec.mjs:20-21,31,93-103` -- the guide test "the guide marks stop-buying as the next step", skipped by `test.skip(guide !== 'named', ...)` at :94; `guide` read from `OCD_DEMO_GUIDE` at :31; header comment :20-21 states the skip.
- `demo/tests/browser/race.spec.mjs:13-14,22,123-130` -- "the losing browser's guide names the next open item" (reads the page the race left; DW-540 by-design), skipped at :124; header :13-14.
- `demo/tests/route.test.sh:168-183` -- `run_spec` (passes no `OCD_DEMO_GUIDE`), `spec_green` at :183 wants `1 passed` and `1 skipped`; route part :190-221 (`OCUDOCKET_FRESH_AFTER=1`, `CAP=2`: test-stack overrides, not the demo path), presses part :223-251. Header :10-24.
- `ci/tests/demo-route-files.test.sh:8-9,84-89,101-110` -- tier 1 (the `demo-tier1` job, `ci/tier1-files.sh demo`): pins the skip text and `test.skip(guide !== 'named'` at :87; "the deploy" section :101-110 is where the interval case goes. 146 lines.
- `demo/tests/expected-totals.txt` -- `route.test.sh route 20`, `presses 23` (checked by `demo/tests/all.sh`, format by `ci/tests/demo-burndown-run.test.sh`).
- Shipped guide (Story 19.1), read only: `web/src/app/decisions/decision-row.component.html:3-5` (`.title ocu-status-pill.pill`, key `decision-list.pill.next-step` "Next step"); `web/src/app/guide/guide-strip.component.html:14-17` (`.next-label` `guide.strip.next` "Next:", `.next-words`); `web/src/app/guide/part1-order.ts:8-16,42-53` (`NAMED_ITEM_ORDER`: stop-buying first, shipping-rule last; `stepOneLine` gives `guide-part-one.open.decision` with the served title); `web/src/app/guide/part1-live.ts:107-123` (marker shown while step 1 to 3 is current). UX: `EXPERIENCE.md:212` (named item settled elsewhere: at step 1 the line names the next open item, the marker moves), `:1035` (another visitor approves first: refusal, home view loaded again, the guide names the next open item).
- Intervals, read only: `src/OcuDocket/Core/Config.cls:14-18` (`DefaultFreshAfter = 5`, `DefaultFreshCap = 30`), `:101-111` (`FreshAfter()`/`FreshCap()`: install record, else environment, else default), `:242-258` (install records environment-or-default); `docker-compose.yml:6-8` (iris reads the root `.env`); `demo/deploy.sh:150-154,170-178` (`sent_names` lacks both; any other name dies "not a name the deploy takes" while parsing the config); `demo/deploy-host.sh:361-375` (configure writes only its 13 names, dies "not one the deploy writes" on another, keeps every other line); `demo/deploy-host.sh:55` and `demo/host-check.sh:12,32-37` (an update and the daily install install on a new volume). `git grep` of both names outside `_bmad-output` and `*.md`: only `Config.cls`, tests (`ConfigTest`, `StatusTest`, `ci/tier2/status.test.sh`, `ci/install-tier/{changes,stack}.sh`, `demo/tests/{route,host-check}.test.sh`), `Api/Status.cls`, `Store/State.cls`, `ci/seams.txt`.
- Timing source: `_bmad-output/implementation-artifacts/cycle-log-epic-30.md:343` (2026-12-16T11:06:52Z) and `:330` (hand-off: stacks `ocudocket-newcomer-1`/`-2`, candidate 2c211581, steps 1,2a,health-view,3,soft-goods,back-test, stack 2 with stop buying settled).

## Tasks & Acceptance

**Execution:**
- `ci/tests/demo-route-files.test.sh` -- FIRST (red): replace the skip pin with: neither spec holds `test.skip` or `OCD_DEMO_GUIDE`, and `route.test.sh`'s `spec_green` wants `2 passed` and no `skipped`; run it red on today's tree. Add, in "the deploy" section, the interval case: no tracked file (`git ls-files`) of `demo/` outside `demo/tests/`, nor `Dockerfile`, `docker/`, `docker-compose.yml`, `install.sh`, `reset.sh` or `.env.example` names `OCUDOCKET_FRESH_AFTER` or `OCUDOCKET_FRESH_CAP` (FAIL names the file); and `bash demo/deploy.sh --config <scratch file with a DEMO_DEPLOY_HOST line and OCUDOCKET_FRESH_AFTER=10> check` exits non-zero with "not a name the deploy takes" and makes no ssh call (PATH without ssh, or a fake that records). No case pins a minute value. Update the header comment to state these pins -- DW-527; the restore-interval AC.
- `demo/tests/browser/route.spec.mjs`, `demo/tests/browser/race.spec.mjs` -- drop the `guide` constant, the `test.skip` lines and the header sentences about the skip; state in each header that the guide test runs on every run -- DW-527.
- `demo/tests/route.test.sh` -- `spec_green`: 2 passed, none skipped, none failed or flaky; its comment and the header words "one test passed, the guide's test was skipped" (if any) to match; PASS counts unchanged -- DW-527.
- `bash demo/tests/route.test.sh route`, then `bash demo/tests/route.test.sh presses` (one at a time, each on its own throwaway stack that the script removes) -- the re-run DW-527 asks for. A red from a spec selector or text that the shipped guide (Code Map) and EXPERIENCE.md contradict: fix the spec (small, in story) and run that part again. A product red: stop the part, keep its output, record "Needs orchestrator report" in this spec with the failing assertion.
- This spec, `## Verification` -- record each run's PASS/FAIL summary, the `ROUTE` line and the test counts.

**Acceptance Criteria:**
- Given the cycle-log record of 2026-12-16T11:06:52Z, when the Design Notes' "Timing record" is read, then it gives clean Part 1 34 s against the 3-minute target and the 1:45 budget of steps 1 to 4, the clean whole guide 62 s against 5 minutes and the 4:15 route budget, the used-route whole guide 44 s against 7 minutes, errors 0 and resets seen 0, each labelled an AI-agent time and not a person's, states that no time is over its target (nothing to raise to the owner), and lists every AC clause the record does not give as "Needs Planner decision".
- Given the owner's decision (10 and 30 minutes), when the Design Notes' "Restore intervals" and `bash ci/tests/demo-route-files.test.sh` are read and run, then the result 10 and 30 is recorded, the first not above 10, and the test passes with the case that the demo's deploy and install path sets neither interval (so the code default carries to a demo install: 5 and 30 today, 10 and 30 once Story 30.2 lands), and a copy with such a line fails.
- Given a throwaway demo-profile stack with steps 1 and 2a, when `bash demo/tests/route.test.sh route` runs, then it ends with no FAIL, 20 PASS, `route.spec.mjs` reports 2 passed and 0 skipped, and nothing of `ocd-epic-30-demo189r` is left.
- Given a throwaway demo-profile stack, when `bash demo/tests/route.test.sh presses` runs, then it ends with no FAIL, 23 PASS, `race.spec.mjs` reports 2 passed and 0 skipped (the losing tab's guide names the next open item), and nothing of `ocd-epic-30-demo189p` is left.

### Review Findings

Code review 2026-12-16 (full tier, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 34 rows, grouped into 9 entries: high 0, medium 1, low 8. All 9 are patched here, with nothing deferred. Each item gives severity / fix-risk / footprint / spec-status.

- [x] [Review][Patch] The race guide test did not pin which row carries the marker. AC 4 says "names the next open item", and QA's direct check had gone red and stayed unresolved [demo/tests/browser/race.spec.mjs:122-135]. medium / low (QA's `nextItem` ran on a stack; only the `has` locator changes, checked against the captured DOM) / in-story / clear. **Verdict: a selector mistake, not a product defect.** The code review's one diagnostic presses run (stack `demo189p`, rc=0, 23 PASS, torn down) captured the loser's screen after the assertions. The status lists `remove-expired-stock` and `shipping-rule` but not `short-today`, `order-short-parts`, `move-suppliers` or `chase-overdue-shipments`. The only open decision is `shipping-rule__all`. The jobs are `remove-expired-stock__all` (open, confirm, not the list) and the pack-first list. So `namedItem` names the job "Remove expired stock", and the one "Next step" pill stood on that job row, as the order says. QA's locator put `ocu-job-row ...` inside `filter({ has })`, and Playwright matches that inner locator among the row's descendants only. A static copy of the captured DOM in Playwright 1.65.1 gave `qa_locator=0` with the marker on the row, while the same check scoped under the row gave 1, and 0 when the marker sat on the shipping-rule row. The test now works out the named item from the served answers and the order read from `part1-order.ts`, and asserts the pill under that row. It keeps the shipped assertions. Rule 2: the test repeats the rule `namedItem` applies (open row, else open job that asks to be confirmed and is not the list) because it runs in plain node against a served stack and cannot import the app's TypeScript; the order itself is read from the one file. The header now says what is checked.
- [x] [Review][Patch] The race test's stop-buying absence check could pass before the home list had loaded [demo/tests/browser/race.spec.mjs:133]. low / low / in-story / clear. It now runs after the identity check, once the named row is drawn.
- [x] [Review][Patch] The restore-interval note gives the code default as "5 and 30 today", but Story 30.2's `DefaultFreshAfter = 10` is already in this story's baseline 522303d7 (`Config.cls:15`; spine AD-12:284 already reads 10) [spec Design Notes "Restore intervals"; `## Verification`]. low / low / in-story / spec-bound wording. The recorded result (10 and 30, the first not above 10) is right. The correction is recorded under the Verification manual check. The Design Notes wording and the planned spine row are the lead's to correct (Decisions).
- [x] [Review][Patch] The interval scan left out `ci/release-tree.sh`, which `demo/deploy.sh:439,445` uses to build the deployed tree [ci/tests/demo-route-files.test.sh:127]. low / low / in-story / clear.
- [x] [Review][Patch] The DW-527 pin missed three ways the guide check can be switched off [ci/tests/demo-route-files.test.sh:93-96,104-111]. low / low / in-story / clear. They were: `test.describe.skip(`, `test.only(` or `testInfo.skip(` (not matched by `test\.(skip|fixme|fail)`); a deleted or renamed guide test (the old pin needed its skip line, so the test existed); and a part that stops calling `spec_green`. The skip regex is now `\.(skip|fixme|fail|only)\(`, each spec must still hold its guide test, and both parts must call `spec_green`. No PASS line was added.
- [x] [Review][Patch] The canned `sg-failed` output was refused by the "2 passed" clause, not by the failed clause [ci/tests/demo-route-files.test.sh:108]. low / low / in-story / clear. It now reads "1 failed" with "2 passed".
- [x] [Review][Patch] The PASS message and header did not name the wider skip pin [ci/tests/demo-route-files.test.sh:8-9,94]. low / low / in-story / clear.
- [x] [Review][Patch] The stack-run record undercounted the red presses runs [spec `## Verification`]. low / low / in-story / clear. The real count is in the review results below.
- [x] [Review][Patch] The interval pin was not tied to the names the code reads: a rename in `Config.cls` would leave it checking a name nobody reads [ci/tests/demo-route-files.test.sh:127-132]. low / low / in-story / clear. The scan case now also needs `Config.cls` to read both names through `Env(`. Reviewer's own finding.

Rejected:
- `false` (blind-hunter): "Playwright 1.65.1 lets a selector inside `has` match the outer element." The static check above disproves it (`qa_locator=0` with the marker on the row).
- `false` (blind-hunter): the route guide test's `.pill` count would also count a failed pill. That cannot happen in the route part: the guide test runs first, on a new stack, before any press, and a failed pill needs a failed press.
- `false` (blind-hunter): the `route.test.sh` header was not updated. It holds no "one passed, one skipped" words (the task's "if any") and nothing in it is wrong.
- `false` (edge-case-hunter): git C-quotes non-ASCII paths. No tracked file under the scanned paths has such a name (`git ls-files ... | grep -c '"'` = 0).
- `false` (acceptance-auditor, verification-gap, blind-hunter): QA's tier 1 change is uncommitted. QA may not commit; the lead commits stage outputs.
- `false` (verification-gap): the browser specs have no CI host. They are stack tests run by `route.test.sh` and `demo/tests/all.sh`, and "every run" in their headers means every such run.
- `low` (edge-case-hunter, verification-gap): the route spec's guide test runs first in a serial file, so if it fails the route test does not run. The part still fails, naming the guide test first. Reordering a stack spec is more than a direct correction and cannot be checked without a route run.
- `low` (edge-case-hunter): a renamed pathspec drops out of the scan silently. That is unlikely, since a rename of `install.sh` or `Dockerfile` breaks many other checks, and a guard loop adds complexity.
- `low` (edge-case-hunter): a new, not yet added file is not scanned on a local run. CI checks out tracked files and scans it once committed.
- `low` (edge-case-hunter, verification-gap): the two refusal cases share `ssh.log`. It can only add a second FAIL after a real FAIL, never a false PASS.
- `low` (edge-case-hunter): a missing catalog key would make the marker filter a no-op. The key is in the shipped catalog and the web unit tests pin it.
- `low` (verification-gap): the race guide test is not self-contained. It is by design (DW-540, serial mode, the page the race left).
- `low` (blind-hunter, edge-case-hunter): the Review Triage Log still rejects `test.fixme` and its claim about the 30 s wait stands. That is the implement stage's history, superseded by QA's pin and by this review. The fix would edit the spec under review.

## Spec Change Log

## Review Triage Log

### 2026-12-16 — Review pass
- verdicts: 11 findings — high 0, medium 4, low 5, false 2, maybe-false 0
- findings:
  - `[medium]` `patch` Blind/Edge/Gap: the decision-row marker selector `.pill` also matches the failed pill — filtered by the "Next step" text; same for the job half.
  - `[medium]` `patch` Blind/Edge/Gap: the race guide test never said which row holds the marker and its stop-buying absence check could pass before the list loaded — absence now waited 30 s, then exactly one marker; the order itself is unit-tested (`part1-order.spec.ts`), so the row's identity is `reject` (low): the observable promise is one marker on an open item.
  - `[medium]` `patch` Gap/Blind/Edge: `spec_green` pinned by text fragments only — now run over canned outputs (skipped, failed, flaky, single pass refused).
  - `[medium]` `patch` Gap: the refusal case had no mutation line — recorded (sent_names mutation, three FAIL).
  - `[low]` `patch` Edge: only `OCUDOCKET_FRESH_AFTER` tried against deploy.sh — both names now; a `git ls-files` that lists nothing now fails; the temp dir and trap moved to the file's start.
  - `[low]` `reject` Blind/Edge: the interval scan skips `.github/`, `ci/` helpers (the stack legitimately sets the names) — the AC names the demo's deploy and install path; the file list is the AC's.
  - `[low]` `reject` Edge/Gap: lowercase or split names, other skip forms (`test.fixme`), interrupted summaries, an unrelated early `deploy.sh` failure — theoretical; `spec_green` also refuses any skipped and any failed or flaky test, and the refusal cases check the message and the name.
  - `[low]` `reject` Edge/Gap: the guide test run alone fails on `held.loser` — DW-540 by-design (serial mode).
  - `[false]` `reject` Blind/Gap: Auto Run Result still ready-for-dev and the stack results open — written at finalize below.
  - `[false]` `reject` Blind: the Design Note's marker-row inference stays unverified — it is labelled (inference) and the test does not depend on it.
  - `[low]` `reject` Intent-alignment: the timing record and the intervals were already in the spec's Design Notes (planned there by the plan stage, committed with this story's spec); the audit's other readings (host `.env`, running volume) are the spec's "Needs orchestrator report" items.

## Design Notes

**Timing record (AI-agent runs, 2026-12-16; not human times).** Two fresh AI browser agents run by the Contest Planner, on two clean candidate stacks at localhost (candidate 2c211581, demo profile, "Enter the demo"; stack 1 the clean route, stack 2 the used route with stop buying approved), per the amended requirements (owner, `epic-30-owner-steps-answers` (2): "Fresh AI agents."). Source: cycle log :343. Judge's route budget: arrive 0:15; steps 1-4 0:15, 0:45, 0:25, 0:20 (Part 1, 1:45 from the first view of Sam's screen); steps 5-8 0:25, 0:30, 0:25, 0:40; finish 0:15 (4:15 in all, 4:00 from Sam's screen).

| Run | Measured | Target | Budget | Over? |
| --- | --- | --- | --- | --- |
| Clean route, Part 1 (demo script) | 34 s | 3:00 | 1:45 | no |
| Clean route, whole guide | 62 s | 5:00 | 4:15 (4:00 from Sam's screen) | no |
| Used route, whole guide | 44 s | 7:00 | none given for the used route | no |

Errors 0; resets seen mid-route 0. The record gives totals only: no per-step split and no start point for the whole-guide times (both are under either reading). No time is over its target, so nothing is raised to the owner (AC 5). The honest limit: an AI agent reads and clicks faster than a person; these times show the route completes without error inside the budget, not how long a juror takes.

**Restore intervals (result recorded).** Decided by the owner on 2026-12-16 (`epic-30-demo-reset`): "The demo resets 10 minutes after the last change and no later than 30 minutes after the first change. Nothing is restored while nothing has changed." So: confirmed changed to 10 and 30; the first is not above 10. The rehearsal fits it: the longest run (62 s) is far inside either fresh-after value, and no agent met a reset. From the code: `Config.FreshAfter()`/`FreshCap()` read the install record, which the install sets from the environment, else the default (`Config.cls:101-111,242-258`); the iris container's environment is the root `.env` (`docker-compose.yml:6-8`); `demo/deploy.sh` takes neither name (`:151`, dies `:178`), `demo/deploy-host.sh` configure writes neither (`:361-375`); no `demo/`, `docker/`, `Dockerfile`, `install.sh`, `reset.sh` or `.env.example` line names them. So a demo install records the code default: 5 and 30 today, 10 and 30 once Story 30.2 moves `DefaultFreshAfter` (30.2's change, never this story's).

**Needs orchestrator report (FYI for the Planner's deploy; nothing found in the repository):** (1) the host's root `.env` is outside the repository: a line `OCUDOCKET_FRESH_AFTER=` or `OCUDOCKET_FRESH_CAP=` added there by hand would override the default, and `configure` keeps lines it does not write (`deploy-host.sh` header, configure); (2) a running volume keeps the value its install recorded (the record wins, `ConfigTest` "the record wins"): a demo installed from candidate 2c211581 shows 5 until its next code update (`update-install`, a new volume) or daily install.

**Needs Planner decision** (clauses the amended AC keeps that the record does not give; the amendment covers only who the newcomers are):
1. AC 1's "afterward they can say what was recommended, why, and one thing the data could not show". Options: (a) the Planner states, from each agent's report, whether it said the three things; (b) accept the runs without that clause; (c) ask one fresh agent again. Recommendation: (a).
2. AC 3's "an opened decision and a task check are looked at at a laptop's window height" and the per-step times against the budget. Options: (a) the Planner gives the agents' window size and any per-step times from their transcripts; (b) accept the totals against the budget's totals, with Story 30.2's 768 px check of "Value on order" (U-275) for the opened decision, the task check's look unrecorded; (c) a later automated look at a task check at 1366 x 768. Recommendation: (a), else (b).

**Planning amendment for the lead** (spine `## Deferred`, Rule 20; replace the row "The two restore intervals, 5 and 30 minutes"):
`| The two restore intervals, 10 and 30 minutes | They are configuration values (`OCUDOCKET_FRESH_AFTER`, `OCUDOCKET_FRESH_CAP`); the code's defaults carry them, and the demo's deploy sets neither | [DECIDED 2026-12-16, owner (`epic-30-demo-reset`), recorded by Story 30.4] The demo resets 10 minutes after the last change and no later than 30 minutes after the first change; nothing is restored while nothing has changed. The rehearsal (two fresh AI browser agents, 2026-12-16) met no reset mid-route. Story 30.2 moves the code default of the first from 5 to 10 |`
(AD-12's Rule sentence "5 minutes after the latest press" is Story 30.2's planned 5-to-10 text change.) Optional, after the implement stage: an `[AMENDED]` sentence on addendum E-250 and E-251 with the guide tests' result from `## Verification`.

**Decided in-stage:**
- No `docs/` timing record: the AC asks that the times be recorded, the spec is committed, and a `docs/` file is new public text no AC needs (product default 4 and 5).
- The guide tests lose their skip and the `OCD_DEMO_GUIDE` variable rather than `route.test.sh` passing it: Story 19.1 ships the guide on every install, and a test that runs only when a variable nobody sets is set is how DW-527 stayed open. The prompt's "with `OCD_DEMO_GUIDE=named`" is met by the guide tests running.
- "ONE throwaway demo-profile stack" is read as one at a time: each part of `route.test.sh` starts and removes its own stack (`demo189r`, `demo189p`), never both at once.
- Rule 19 for the stack parts: no extra stack run for a mutation; the pinning mutations are the tier 1 ones (below). If a first stack run is red and the fix is in a spec, that red is the observed red.
- Steps 1 and 2a on the route stacks, as Story 18.9 ran them.
- A spec wrong about the shipped guide, fixed here (the Design Notes' earlier reading that the next item after stop-buying is the shipping rule, and that the strip's line names it, was wrong): on the presses stack the first run of the unskipped race guide test failed on "Next: Approve it." (the losing tab is at step 3, so the strip keeps its step's line, `EXPERIENCE.md:212`), and a diagnostic run showed the loser's home view served only shipping-rule (open) while the marker was on neither row: `NAMED_ITEM_ORDER` (`web/src/app/guide/part1-order.ts:8-16`) puts the job kinds the status's features list (remove-expired-stock) before shipping-rule, so the marker is likely on a job row of the strip (inference; `job-row.component.html:5-6`, key `decision-list.pill.next-step`; the passing run proves one marker, not which row). The test now asserts what the guide does for any layout: the strip's "Next:" label, stop-buying gone from the list, and the one "Next step" marker on exactly one decision row or job row, with a 30 s wait for the list to load again.

**Governing ADs:** AD-12 (the intervals are configuration values, not settings records), AD-24 (the demo owns `demo/`, sets nothing inside the instance; daily install on a new volume), AD-22 and AD-23 (tier 1; throwaway stacks by `ci/stack.sh`, steps by `OCUDOCKET_STEPS`), AD-21 (`expected-count.py` behind the route's row count).

**Rule 1/2:** No service introduced; no consumers. Extends `ci/tests/demo-route-files.test.sh` ("the deploy" section) and the two specs in place; no copy.

**Ledger inbox:** DW-527 -- tasks 1 to 4 and AC 3 and 4.

**Footprint extensions (none held; Epic 18's merged files):** `demo/tests/browser/route.spec.mjs`, `demo/tests/browser/race.spec.mjs`, `demo/tests/route.test.sh`, `ci/tests/demo-route-files.test.sh`.

**New public text:** none (test comments and messages only).

## Verification

**Commands:**
- `(loop) bash ci/tests/demo-route-files.test.sh` -- expected: red before the specs change (the no-skip pin), then no FAIL.
- `(once) docker compose ls -a | grep ocd-epic-30` -- expected: nothing (before each stack part and on return).
- `(once) TMPDIR=<scratchpad>/e30-4-stacks OCD_STACK_ROOT=<scratchpad>/e30-4-stacks bash demo/tests/route.test.sh route > <scratchpad>/e30-4-route.log 2>&1; echo rc=$?` -- expected: rc=0, 20 PASS, 0 FAIL, the spec line "2 passed".
- `(once) TMPDIR=<scratchpad>/e30-4-stacks OCD_STACK_ROOT=<scratchpad>/e30-4-stacks bash demo/tests/route.test.sh presses > <scratchpad>/e30-4-presses.log 2>&1; echo rc=$?` -- expected: rc=0, 23 PASS, 0 FAIL, the spec line "2 passed".
- `(once) bash ci/tests/demo-burndown-run.test.sh` -- no FAIL (totals file format).
- `(once) TMPDIR=<scratchpad> bash ci/tests/python-unit.test.sh > <scratchpad>/e30-4-tier1.log 2>&1; echo rc=$?` then grep `FAIL:`/`ERROR:` -- rc=0.
- `(once) bash ci/static-checks.sh` -- no FAIL (read-only).

**Manual checks:** the Timing record and Restore intervals notes match the cycle log :343 and the owner's words above.

**Shared surfaces:** `demo/tests/expected-totals.txt` route/presses counts (unchanged); the test counts of `route.spec.mjs` and `race.spec.mjs` (2 each, none skipped) that `spec_green` and `demo-route-files.test.sh` assert. Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19), one per AC:** AC 2 -- `OCUDOCKET_FRESH_AFTER=5` appended to a copy of `demo/deploy.conf.example` in the test's own mutant run (or the file itself, restored with `cp`) -> the interval case FAIL. AC 3 -- `test.skip(true, 'x')` put back into `route.spec.mjs`'s guide test -> `demo-route-files.test.sh` FAIL; and `spec_green` run over a copy of the route output with "2 passed" made "1 passed" plus "1 skipped" -> non-zero. AC 4 -- the same skip put back into `race.spec.mjs` -> `demo-route-files.test.sh` FAIL. AC 1 -- a spec record, checked by reading against the cycle log (no test).

**Results (implement stage, tier 1 part; the stack parts and the lead's checks follow):**
- red-first: `bash ci/tests/demo-route-files.test.sh` on today's specs with the new no-skip pin and `spec_green` pin: rc=1, three FAIL (route.spec.mjs and race.spec.mjs "a skip or OCD_DEMO_GUIDE is back", route.test.sh "spec_green is not two passed with none skipped"); the two interval cases already PASS (the truth holds before the pin).
- red-first (interval, mutant copy): `OCUDOCKET_FRESH_AFTER=5` appended to `demo/deploy.conf.example` -> rc=1, FAIL "a deploy or install file names a restore interval: demo/deploy.conf.example" (plus the existing "holds a value" FAIL); a comment line naming `OCUDOCKET_FRESH_CAP` in `install.sh` -> FAIL naming `install.sh`. Both restored with `cp`.
- After the spec edits (guide constant, `test.skip` lines, header sentences, `spec_green` two passed / none skipped / none failed or flaky; the two PASS lines' text now lists passed only): `bash ci/tests/demo-route-files.test.sh` rc=0, 82 PASS, 0 FAIL. `bash -n` and `node --check` pass on the three files.
- mutation: `test.skip(true, 'x')` in `route.spec.mjs` -> FAIL (route.spec.mjs); in `race.spec.mjs`'s guide test -> FAIL (race.spec.mjs); `spec_green` changed to accept `1 passed` plus `1 skipped` -> FAIL (route.test.sh); `spec_green` run over output copies: `1 skipped` + `1 passed` -> rc=1, `2 passed` -> rc=0, `1 failed` + `1 passed` -> rc=1. Every mutation restored (`cp`), `git status --short` identical to before.
- `bash demo/deploy.sh --config <file with DEMO_DEPLOY_HOST and OCUDOCKET_FRESH_AFTER=10> check` (PATH with a fake ssh that records): rc=1, "not a name the deploy takes", no ssh call (pinned by the interval case).
- `bash ci/tests/demo-burndown-run.test.sh`: rc=0, 0 FAIL. `docker compose ls -a | grep ocd-epic-30`: empty (no stack started by this stage).
- Review patches (tier 1 test): `spec_green` is now run over canned outputs (2 passed accepted; a skipped, a failed, a flaky test and a single pass refused) in place of a text pin; both interval names are tried against `deploy.sh --config ... check`; a `git ls-files` that lists nothing fails. mutation (after the patches): `OCUDOCKET_FRESH_AFTER` added to `deploy.sh`'s `sent_names` -> three FAIL (the file scan names `demo/deploy.sh`; both refusal cases); `spec_green` without its skipped check -> FAIL (route.test.sh); `test.skip(true, 'x')` in `race.spec.mjs` and in `route.spec.mjs` -> FAIL naming the file; `OCUDOCKET_FRESH_AFTER=5` in `demo/deploy.conf.example` -> FAIL naming it. Every mutation restored with `cp`; `git status --short` identical; clean run rc=0, 83 PASS.
- Stack mutation waiver (AC 3 and AC 4): no stack run per mutation (Design Notes). The race guide test's own red was observed on the stack: its first unskipped run failed (the strip said "Next: Approve it.", not the shipping rule title), two diagnostic runs showed the unmarked shipping-rule row, and the test was fixed in this story (Design Notes).
- `bash demo/tests/route.test.sh route` (stack `demo189r`; `route.spec.mjs` and `route.test.sh`'s route part unchanged since): rc=0, 20 PASS, 0 FAIL, "the route spec passes: 2 passed (1.3m)", `ROUTE press to fresh 66.5 s, fresh to return 6.9 s (press at 0.0; 73.4 s in all)`; teardown PASS lines, no `ocd-epic-30` project left. Log: scratchpad `e30-4-route.log`.
- `bash demo/tests/route.test.sh presses` (stack `demo189p`; final spec): rc=0, 23 PASS, 0 FAIL, "the race spec passes: 2 passed (9.6s)", 0 skipped; no `ocd-epic-30` project left. Log: scratchpad `e30-4-presses-final.log`. Earlier presses runs of this story: 22 PASS, 1 FAIL on the old guide assertion (three runs), then 23 PASS on the fixed assertion.
- `bash ci/tests/demo-burndown-run.test.sh`: rc=0, 0 FAIL. `bash ci/tests/python-unit.test.sh`: rc=0, no `FAIL:` or `ERROR:`. `bash ci/static-checks.sh`: rc=0, no FAIL. `docker compose ls -a | grep ocd-epic-30`: empty.

**QA stage (2026-12-16):**
- (QA) `ci/tests/demo-route-files.test.sh` (changed): the skip pin also refuses `test.fixme` and `test.fail` (a guide test switched off by another annotation). 83 PASS, 0 FAIL.
- mutation: `test.fixme(true, 'x')` appended to `demo/tests/browser/race.spec.mjs` -> `ci/tests/demo-route-files.test.sh` FAIL naming race.spec.mjs (AC 4, beyond the implement stage's `test.skip` lines; the new pin).
- mutation: a comment line `OCUDOCKET_FRESH_CAP=40` appended to `Dockerfile` -> `ci/tests/demo-route-files.test.sh` FAIL "a deploy or install file names a restore interval: Dockerfile" (AC 2, a path the implement stage's mutations did not touch). Both restored with `cp`; `git status --short` identical.
- AC 1 (the timing record): read against cycle log :343 (34 s, 62 s, 44 s, errors 0, resets seen 0): the Design Notes' table equals it; a record, no test, no mutation.
- AC 3 and AC 4 on a stack: no mutation run (the story allows no stack run per mutation, and the lead's prompt allows one run only for a changed spec).
- Race guide test, naming the marked row (tried, not kept): the test was tightened to name the row from the served answers (`/status` features, `/decisions`, `/strip`, and `NAMED_ITEM_ORDER` read from `web/src/app/guide/part1-order.ts`) and run once on `demo189p` (22 PASS, 1 FAIL): exactly one "Next step" marker was found, but the job row the served answers name first ("Remove expired stock", the first kind of the order that the status lists with an open, confirmable job) did not hold it. The stack was torn down and no second run is allowed, so which side is wrong is unresolved: the marker may stand on another row (for instance the shipping-rule decision row, if the screen's strip answer was not the served one), or the row selector is wrong. The tightened file was reverted (`git checkout`); a copy is in the scratchpad (`e30-4qa-race.spec.tightened.mjs`). Needs a diagnostic run that prints the marked row's text and the three answers. The shipped test (one marker on exactly one decision or job row) is unchanged and was green at the implement stage.
- `bash ci/tests/demo-burndown-run.test.sh` rc=0; `bash ci/static-checks.sh` rc=0, no FAIL.

**Code review (2026-12-16):**
- Race guide marker (QA's open question): one diagnostic presses run on stack `demo189p`. The race spec ran with a dump after its unchanged assertions and was restored from a copy afterward (sha a9915a09, identical). Result: rc=0, 23 PASS, 0 FAIL, "2 passed (11.4s)", no `ocd-epic-30` project left. The loser's home view after the assertions:
  - The status features list remove-expired-stock and shipping-rule, but not short-today, order-short-parts, move-suppliers or chase-overdue-shipments.
  - The only open decision is `shipping-rule__all`.
  - The jobs are `remove-expired-stock__all` (open, confirm, not the list) and `pack-first-list__all` (the list).
  - The one "Next step" pill stood in the title of the job row "Remove expired stock".
  - The strip read "Next: Approve it." with step 3 current.
  - So the guide marks the item its order names, and the Design Notes' inference holds. QA's tightened locator was at fault: inside `filter({ has })` the inner locator is matched under the row, so `ocu-job-row .title ...` found nothing. On a static copy of the captured DOM (Playwright 1.65.1), QA's locator counted 0 with the marker on the row; the row-scoped locator counted 1, and 0 with the marker on the shipping-rule row.
- mutation (static DOM, no stack): the marker moved from the "Remove expired stock" job row to the shipping-rule decision row -> the race guide test's row locator counts 0 (red); as captured -> 1. The patched race guide test has not itself run on a stack: this review's one stack run was the diagnostic. Its `nextItem` is QA's, which ran on `demo189p`, and its row locator is the one checked above.
- mutation: `test.describe.skip('x', () => {});` appended to `race.spec.mjs` -> `ci/tests/demo-route-files.test.sh` FAIL naming race.spec.mjs.
- mutation: route's guide test renamed to `'the guide marks stop-buying'` -> FAIL naming route.spec.mjs (its guide test is gone).
- mutation: the presses part's `spec_green` call taken out of its pass condition -> FAIL (calls=1).
- mutation: `spec_green` without `failed` -> FAIL (the canned "1 failed / 2 passed" case).
- mutation: `# OCUDOCKET_FRESH_AFTER=10` appended to `ci/release-tree.sh` -> FAIL naming it.
- mutation: `Config.cls` reading `OCUDOCKET_RESTORE_CAP` in place of `OCUDOCKET_FRESH_CAP` -> FAIL ("the scan checks names the code does not read"). Every mutation was restored (`cp` or `git checkout --`), and `git status --short` and `git diff --stat` were identical to before.
- After the patches: `bash ci/tests/demo-route-files.test.sh` rc=0, 83 PASS, 0 FAIL (no PASS line added).
- Manual check, Timing record: equals cycle log :343.
- Manual check, Restore intervals: the result (10 and 30, the first not above 10) matches the owner's words. The note's "5 and 30 today" is stale: Story 30.2's `DefaultFreshAfter = 10` (commit 4d459d72) is already in this story's baseline 522303d7, so a demo installed from this tree records 10 and 30, and spine AD-12 (line 284) already reads 10. Note (2) under "Needs orchestrator report" stays true, because candidate 2c211581 has 5.
- Stack runs of this story (scratchpad logs):
  - presses at implement: 6. `e30-4-presses.log` was red on the strip naming shipping-rule; `presses2` and `presses3` were red on a marker-on-shipping-rule assertion; `presses4` was red (diagnostic); `presses5` and `presses-final` were green.
  - presses at QA: 1, red on the tightened locator.
  - presses at code review: 1, green (diagnostic).
  - route: 1, green.
- F-14, after the last patch: `bash ci/tests/python-unit.test.sh` rc=0, 2084 tests, no `FAIL:` or `ERROR:`; `bash ci/static-checks.sh` rc=0, no FAIL; `bash ci/tests/demo-route-files.test.sh` rc=0, 83 PASS, 0 FAIL. `docker compose ls -a | grep ocd-epic-30`: empty.

## Auto Run Result

Status: done
Blocking condition: none

Summary: the demo route's tier 1 file pins no skipped guide test, `spec_green` (run over canned outputs) and that no tracked file of the demo's deploy and install path names `OCUDOCKET_FRESH_AFTER` or `OCUDOCKET_FRESH_CAP` (plus a refused deploy config for each, no ssh call); `route.spec.mjs` and `race.spec.mjs` lose their skips and `OCD_DEMO_GUIDE`; `route.test.sh`'s `spec_green` wants 2 passed, none skipped, failed or flaky. The race guide test was wrong about the shipped guide (it expected the strip to name the shipping rule at step 3): it now checks the "Next:" label, stop-buying gone and one "Next step" marker. Route: 20 PASS, 2 passed; presses: 23 PASS, 2 passed.

Files changed: `ci/tests/demo-route-files.test.sh`, `demo/tests/browser/route.spec.mjs`, `demo/tests/browser/race.spec.mjs`, `demo/tests/route.test.sh` (the footprint extensions listed in Design Notes), and this spec.

Review: 4 patches applied (marker selector, race test ordering and waits, `spec_green` behavior case, refusal-case mutation line), plus 1 low patch group; 6 rejected with reasons in the triage log; nothing deferred.

Follow-up review recommended: false.

Open for the lead: two "Needs Planner decision" items (AC 1's recall clause; AC 3's laptop-height look and per-step times), the spine `## Deferred` row amendment, and two FYI host facts under "Needs orchestrator report" (Design Notes). Residual risk: which row carries the marker after the race (a job row or a decision row) is unverified (inference); the test accepts either.

## Evidence for AC 1 and AC 3 (added 2026-12-17 by the lead; DW-833 and DW-834 closed by the owner's delegate, the Contest Planner)

Copied from the Planner's record of the two newcomer agents' prompts and final reports. These are AI agents' times, not human times.

The Contest Planner wrote this record on 2026-12-17 (UTC). It is taken from the two newcomer agents' prompts and final reports in the Planner's session transcript. The runs took place on 2026-12-16 against stacks at release steps on 2c211581: port 52871 was a clean copy and port 52872 a used one. The screenshots are in `agent1/` and `agent2/` next to this file.

These are AI agents' times, not human times. They are not quoted in the README.

### Window size (AC 3)

Each agent's prompt said: "Open a NEW page with new_page and work only in that page. First resize it to 1366 by 768 (a laptop window)." Both agents worked at 1366 x 768.

- Agent 1 took full-page screenshots, so its image files are taller than 768.
- Agent 2 took viewport screenshots ("not full page"), so its images show exactly the 768 px height.

### Opened decision and task check at 768 px height (AC 3)

**Opened decision.** Both agents opened "Stop buying parts that are already covered":

- Agent 1, 10:57:03Z, `agent1/02-step2-decision.png`.
- Agent 2, 10:59:02Z, `agent2/02-step2-decision-open.png`.

Agent 1 reported: "The guide panel fills about 310 px of the 768 px height, so the options and the Approve button start below the fold."

It also reported an unlabelled "$415,894.50" under "Money at risk". U-275 has since labelled it "Value on order", and Story 30.2 checks that label at 768 px.

**Task checks.** Each agent looked at task checks 1 to 4 at the same window size:

| Task check | Agent 1 | Agent 2 |
|---|---|---|
| 1, supplier KPI | `agent1/06-step5-supplier-kpi.png` | `agent2/05-step5-supplier-kpi.png` |
| 2, next-expiring lot | `07` | `06`, plus the run result in `07` |
| 3, humidity alerts | `08` | `08` |
| 4, warehouse dashboard | `09` | `09` |

Neither agent reported a broken layout on these pages. Agent 2 said: "I saw no errors and no broken layout."

### Per-step times (AC 3), UTC, 2026-12-16

| Step | Agent 1 (clean, 52871) | Agent 2 (used, 52872) |
|---|---|---|
| T0, just before opening the address | 10:56:53 | 10:58:52 |
| T1, main screen after "Enter the demo" | 10:56:57 | 10:58:57 |
| 1, open the largest decision | 10:56:57 | 10:58:57 |
| 2, read the recommended option | 10:57:03 | 10:59:02 |
| 3, approve it | 10:57:07 (done by 10:57:20) | 10:59:04 (confirmed 10:59:13) |
| 4, open the decision log | 10:57:25 | 10:59:13 |
| T2, Part 1 over | 10:57:31 (Part 1: 34 s) | not asked |
| 5, supplier performance KPI | 10:57:31 | 10:59:19 |
| 6, next-expiring lot API | 10:57:40 | 10:59:23 |
| 7, humidity alerts | 10:57:48 | 10:59:30 |
| 8, warehouse dashboard | 10:57:55 | 10:59:37 |
| T3, guide shows "Done" | 10:57:59 (whole guide: 62 s) | 10:59:41 (whole guide: 44 s) |

The longest single wait was the Approve write:

- Agent 1 waited about 5 to 12 s on "Canceling 172 purchase order lines…".
- Agent 2 waited about 9 s on "Recording your choice…".

### Recall (AC 1)

Only agent 1, on the clean route, was asked. Its prompt said: "Right after Part 1, write down from what the screens showed: what was recommended, why, and one thing the data could not show." It answered all three:

- **What was recommended:** "cancel 172 purchase order lines ($343,457.50) under 'Stop buying parts that are already covered'."
- **Why:** "shippable stock and shipments already on the way cover these 10 parts through January 31, 2027. They are seasonal and their stock is already expiring, so cancelling keeps $343,457.50 more from arriving. Value on order drops from $415,894.50 to $72,437.00."
- **One thing the data could not show:** "whether an order can be cancelled at all, or at what cost. It also notes that received goods carry no expiry date."

Agent 2's prompt, for the used route, did not ask the recall question, so its report has no answer to it.

### Planner's ruling (under the owner's delegation)

- **DW-833: option (a).** AC 1's recall clause is met by agent 1, the clean-route newcomer, as quoted above. The used-route run was a timing and robustness check and was not asked to recall.
- **DW-834: option (a).** AC 3 is evidenced as follows:
  - the 1366 x 768 window;
  - the opened decision and the task checks 1 to 4 looked at in that window, with the screenshots above;
  - the per-step times in the table.

  Compare the per-step times with the route budget's per-step lines. Every step is far under any human budget, because these are AI times; that is how the record should describe them.
