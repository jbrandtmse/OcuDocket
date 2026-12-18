---
title: 'Story 26.3: Test the full five-decision list and the Monday journey'
type: 'feature'
created: '2026-12-13'
status: 'done'
baseline_revision: '208eaf072b4a51c526cb117e1abe66ceed081bc2'
baseline_commit: '208eaf072b4a51c526cb117e1abe66ceed081bc2'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-26-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Step 3 is proven kind by kind only: no test reads the full plan's five decisions, its count and strip, the guide's order with step 3 on, Sam's Monday journey (UJ-1) in a browser, or a reset after the full journey. The overdue cell still reads "Longer than any delivery on record" while the rule is "at least as long as" (DW-653), and two Epic 23/32 retro checks are open (A-3, R-10).

**Approach:** First reword the overdue cell (DW-653) and every pin of the old words. Then add one browser spec, `web/browser/full-plan.spec.ts`, run on its own fresh install with steps `1 2a 3` by the `--log` install-tier mode: the fresh list and strip, UJ-1 with the guide off ending in the reset, the guide's order, and a press of a left-out option. Fix the stacked pack list's empty value (A-3) and make `mcp-approve.spec.ts` pick by the leave-as-is label.

## Boundaries & Constraints

**Always:**
- DW-653 FIRST, before any new test pins the cell: `short-today.row.overdue` = exactly `At least as long as the longest delivery on record`; `chase-overdue-shipments.row.overdue` = exactly `at least as long as the longest delivery on record`; the `contract/decisions.json` example cell and the `Row` description take the lowercase words (the example's own case).
- Every expected figure comes from `expected/supplied/2026-12-11/*.json` at run time (AD-21); no amount, count, line or unit figure is typed in a test. The list order is WORKED in the spec by FR-4's rule from each kind's deadline and money at risk; the spec never reads `decision-order.<n>` or `decision-order.<kind>.group`.
- Words pinned word for word only where Fixed (AD-22): "Data as of Friday, December 11, 2026", "5 decisions", the titles, `press.notice.done`/`recorded`, `log.by.screen`; all from `ci/catalogs.py dump`, rendered with served values.
- Every browser test starts on a fresh list (it runs `reset.sh` first only when the log holds an entry or a decision is not open) and every test that changes anything ends with `reset.sh` in a `finally`, so the four pass in either order. One stack at a time (`docker compose ls -a | grep ocd-epic-26` empty before `up`).
- Writes happen only on throwaway stacks from `ci/stack.sh`.

**Never:**
- No edit to a held file (`held-files.txt`): `approve-press.ts`, `decision-detail-approve.spec.ts`, `contract/codes.json`, `ci/install-tier.sh`, `ci/install-tier/{default,demo,ipm,lib,license,screen,settings}.sh`, `.github/workflows/ci.yml`, `ci/tier.sh`, `ci/stack.sh`, `web/browser/{guide-part1.spec.ts,pdf-text.ts}` (importing `pdf-text.ts` is fine), `CandidateKpiFixture.cls`, `ShippingRuleCase.cls`.
- No new install-tier mode, no `ci.yml` edit, no new tier 2 class, no new tier 3 script; nothing in `python/ocudocket/engine/`, `expected/`, `OcuDocket.Api`, `src/OcuDocket/Flow/`. No change to `KeyCellTest.cls` or the handoff doc's history line.
- Do not plan Story 26.4's items (DW-621, DW-655, cross-approval tests, A-9, R-8, R-9).

## I/O & Edge-Case Matrix

Measured at plan time (Design Notes). F = the fresh install, steps `0 1 2a 3`, as of 2026-12-11.

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| FRESH LIST | F | `GET /v1/decisions`: groups `today` [short-today__PART001], `this-week` [stop-buying, order-short-parts, move-suppliers, shipping-rule] = the order worked from the files; each `moneyAtRisk.value` = its file's figure; `count` = {text "5 decisions", value 5}; screen: same rows under "Today"/"This week" | No error expected |
| FRESH STRIP | F | `GET /v1/strip` jobs = remove-expired-stock, pack-first-list, chase-overdue-shipments; warnings = the one storm-warning from the recorded sample; the screen draws them in that order | No error expected |
| UJ-1 | F, guide off, 1024x768 | as-of line and "5 decisions" in view at scrollY 0; short today Approve (no dialog) -> 4 + "Changed"; pack list opened from the log; stop buying rows (lines and value from the file), Approve + agree -> 3 + "Changed"; shipping rule keep-21 -> "Recorded." 2 + "Changed"; Confirm "Remove expired stock" (effect units from the file) -> job confirmed; log: 4 entries newest first, each `By <full name>. Channel: Sam's screen.` | No error expected |
| REAL PACK LIST (A-3) | after short today's Approve | heads = served `record.packList` columns with the per-part heading of PART001; every served line once, the 0-unit lines included; stacked (container below 52rem): an empty-text cell draws neither label nor value; print: head row on every page with a line, every served line once | No error expected |
| RESET | after UJ-1 + order short parts (recommended, served amount) + chase Confirm | before: created orders > 0, the short today entry holds a pack list, marks = `listed.shipments` of the chase file, `CompareFigures` fails; after `reset.sh`: 0 created orders, log empty, 0 marks, `CompareFigures` OK, FRESH LIST and FRESH STRIP again | Reset in `finally` |
| GUIDE ORDER | F, guide on | names stop buying (Fixed `open.first`); each settled through the API (decisions by leave-as-is, jobs by Confirm) -> short today, order short parts, move suppliers, remove expired stock, chase overdue shipments, shipping rule (`open.decision`/`open.job` with the served title); never the pack-first list; then `nothing.local` | Reset in `finally` |
| GONE OPTION (R-10) | F; order short parts open on screen; status reads held; as-of set to 2026-12-21 + Recompute + Reconcile (cautious left out, decision open) | press cautious -> 400 `invalid-request`; the screen shows the failure notice (`shell.failure.message`, `shell.failure.no-answer`, "Try again"), no Approve in any block; no order, no log entry, decision open; "Try again" reloads it with full-order and order-nothing only | Reset in `finally` (restores the as-of) |

</intent-contract>

## Code Map

- `src/OcuDocket/Text/ShortToday.cls:55`, `src/OcuDocket/Text/ChaseOverdueShipments.cls:30` -- the two `row.overdue` keys (DW-653).
- Old-word pins (DW-653): `python/tests/test_short_today_catalog.py:218`, `python/tests/test_chase_overdue_shipments.py:554`, `src/OcuDocket/Test/Flow/ChaseOverdueShipmentsListTest.cls:64,66`, `ci/tier3/chase-overdue-shipments.test.sh:265`, `ci/tests/contract-step-3.test.sh:179,184,285` (pins and mutant), `contract/decisions.json:720-721` (example) and `:1366` (`Row` description), `docs/readme/56-chase-overdue-shipments.md:5` (definition marker text) and `:13` ("candy canes"). `KeyCellTest.cls:11,22` is a synthetic kind: leave it. `docs/handoff/ocudocket-bmad-handoff.md:73`: history, leave it.
- `docs/readme/38-short-today.md:3` and `python/tests/test_readme_short_today.py:106-109` -- how a part is named (`Candy Canes (12 ct)`) and its test, the sibling for README 56's new test.
- `web/browser/guide-route.ts` -- reuse: `strings` 20, `read` 113, `post` 120, `runReset` 135, `freshList` 162, `expectedFigures` 192, `openHome` 202, `setGuide` 217, `approve` 390 (stop buying Approve + agree + "Changed"), `openItems` 437, `settleAll` 447 (leave-as-is pick). `listedOpen` 141 is private (export it if the spec needs the wait alone).
- `web/browser/stack.ts` -- `session` 21, `signIn` 98; env `OCD_SCREEN_STACK|URL|USER|PASSWORD`; `OCD_SCREEN_RESET_DIR` read by the spec.
- `web/browser/decision-log.spec.ts:167` (full name by `Config.FullName("sam")` in a session), `:306,344` (by-line), log selectors `ocu-log-entry`, `.head .title`, `.choice`, `.by`.
- `web/browser/decision-list.spec.ts` selectors: rows `ocu-decision-row button`, count `ocu-decision-count h1`, option `ocu-option-block ocu-button-primary button`, agree `ocu-large-amount-step dialog ocu-button-primary button`, notice `ocu-approve-notice ocu-result-notice`, job Confirm `ocu-job-row ... ocu-button-secondary.side button`. `frame.spec.ts:101-109,158` (as-of line, no scroll).
- `web/browser/pack-list.spec.ts` -- open from the log (`ocu-log-entry[data-entry=id] ocu-pack-list button`, `tbody tr.line`), print emulation at 768 px 207-211, `pdfPages` 274. `mcp-approve.spec.ts:193-215` -- holding status reads with `page.route` (the R-10 precedent).
- `web/src/app/guide/part1-order.ts:8-16` `NAMED_ITEM_ORDER`, `namedItem` 42-53 (screen-side only); keys `guide-part-one.open.first|decision|job`, `nothing.local`.
- `src/OcuDocket/Flow/Lists.cls:23` `FixedJobs`, `JobOrder` 209-232, warnings 188-204; `DecisionList` 31-83 (calls `deadlines.groups`), `CountFigure` 86-90.
- `src/OcuDocket/Ops/Figures.cls:75-99` `CompareFigures()` -- the installer's compare over the instance's tables, every loaded plug-in and engine owner; OK or an error status at the first difference.
- `src/OcuDocket/Api/Decisions.cls:97-102,144-152` -- an option the item does not offer: 400 `invalid-request` before the open check and before any press record. `src/OcuDocket/Test/Flow/OrderShortPartsLateTest.cls:178-195` (the same press at tier 2, as of 2026-12-21); `Core/Config.cls:75-81` (`^OcuDocket.Config("asOf")` first); `ci/tier3/settled-reset.test.sh:236-240` (`OcuDocket.Flow.Gate.Send` Recompute/Reconcile in a session).
- `web/src/app/decisions/approve-press.ts:169-182` (HELD, read only) -- `failed()`: 409 `changes-stopped` refresh, 409 `not-open`/404 `not-found` -> home notice `common.error.not-open`, anything else (400 included) -> the block's `no-answer` failure notice (`shell.failure.*`, `Shell.cls:25-28`) and "Try again" reloads.
- `web/src/app/log/pack-list.component.html:23-28`, `.css:88-147` (stacked below 52rem; `.label` shown 130-133), `.ts:53-56` `cellText`; `web/src/styles/print.css:114-160` (table form, labels hidden); unit spec `web/src/app/log/pack-list.spec.ts` (CELLS 104). Short today's 0-unit lines carry `revenuePerUnit {text: "", value: "0.00"}` (`Text/PackList.cls:95-97`); per-part headings `{key, fallback}` (`short_today.py:297-304`, `ShortToday.cls:70-91`).
- `web/browser/mcp-approve.spec.ts:26-30` (`Option` has no `labels`), `:66-69` (first option with no amount), header 13-14; run by `ci/tier3/mcp-approve.test.sh:62-64,176` (steps `1 2a`).
- `ci/install-tier/log.sh` -- one stack `log$$` from `$tree` with step 0; `decision-log.spec.ts` block 86-100, `pack-list.spec.ts` block 102-113, `log_seconds=` 118-125; `log_cleanup` 36-44. Sibling for a second stack in one mode: `settings.sh` (held, read only) takes its first stack down, then starts the next.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Text/ShortToday.cls`, `src/OcuDocket/Text/ChaseOverdueShipments.cls` -- the two `row.overdue` texts per Boundaries; class docs unchanged unless they quote the words. -- DW-653.
- `contract/decisions.json` -- the example cell text and value, and the `Row` description's quoted words -> `at least as long as the longest delivery on record`. -- DW-653.
- `ci/tests/contract-step-3.test.sh` -- pins 179 and 184 and the mutant at 285 state the new words. -- DW-653.
- `python/tests/test_short_today_catalog.py:218`, `python/tests/test_chase_overdue_shipments.py:554`, `src/OcuDocket/Test/Flow/ChaseOverdueShipmentsListTest.cls:64,66` (text and message), `ci/tier3/chase-overdue-shipments.test.sh:265` -- the new words. -- DW-653.
- `docs/readme/56-chase-overdue-shipments.md` -- the definition marker's text takes the new words; line 13 "a late shipment of candy canes" -> "a late shipment of Candy Canes (12 ct)". -- DW-653, U-223.
- `python/tests/test_readme_chase_overdue_shipments.py` -- add the dataset-name test as `test_readme_short_today.py:106-109` (every "candy cane(s)" mention is `Candy Canes (12 ct)`). -- DW-653.
- `web/src/app/log/pack-list.component.{html,css}` -- a cell whose served text is empty gets class `empty`; in the stacked form (the container query) `.cell.empty` is not drawn; the wide table and print are unchanged (blank cell). No new text. `web/src/app/log/pack-list.spec.ts` -- one test: a line with an empty `revenuePerUnit.text` marks that cell `empty` and still renders the other six. -- A-3 (F-6).
- `web/browser/mcp-approve.spec.ts` -- `Option` gains `labels: string[]`; `targets()` picks `options.find((o) => o.labels.includes('leave-as-is'))`; the header comment says so. -- A-3 (F-8).
- `web/browser/full-plan.spec.ts` (new; serial; skips unless `OCD_SCREEN_STACK` and `OCD_SCREEN_RESET_DIR` are set; imports nothing from `src/generated`; reuses `guide-route.ts` and `stack.ts`) -- four tests: (1) FRESH LIST + FRESH STRIP, API and home view; (2) UJ-1 with REAL PACK LIST, then RESET; (3) GUIDE ORDER; (4) GONE OPTION. A helper `workedOrder(expected)` applies FR-4 (today: deadline <= as-of; this week: 1-7 days; inside a group money at risk largest first, then the earlier deadline) to the five kinds' figures: `short-today.json` `short-today.part001.deadline|money-at-risk` (the part from `step-3-engine.json` `short-today.parts`), `stop-buying.json` `stop-buying.deadline` and `stop-buying.stoppable.value` (its money at risk, `stop_buying.py:262`), `order-short-parts.json` and `move-suppliers.json` `<kind>.deadline|money-at-risk`, `shipping-rule.json` `shipping-rule.deadline` and `step-2a-engine.json` `supply.saves.0.value` (its money at risk, `shipping_rule.py:216`; pinned equal at `test_shipping_rule.py:369`). Prints `full_plan_seconds=`. -- AC 1-5, A-3, R-10.
- `web/browser/guide-route.ts` -- only if needed: export `listedOpen` (no behavior change). -- reuse.
- `ci/install-tier/log.sh` -- after the pack-list block: Unstage and take `log$$` down (staged=0), `up --name full$$ --from "$tree" --env 'OCUDOCKET_STEPS=1 2a 3'`, run `browser/full-plan.spec.ts` with `OCD_SCREEN_RESET_DIR` = its folder, PASS only on exit 0, the file named, no "skipped" and `full_plan_seconds=` printed; the trap takes down whichever stack is up; doc header gains the block. -- wiring.

- [x] [CI] Hosted run `ci-check/epic26-run-1` (run 49276244093, sha `2f926855`, job install-probes, step `--log`): `web/browser/full-plan.spec.ts` GONE OPTION (line 625) failed at line 684: after "Try again", `expect(page.locator('ocu-failure-notice')).toHaveCount(0)` still saw 1 notice at the default 5 s (the locator first resolved to 2, then 1); the other three tests passed; hosted `full_plan_seconds=208`, full-plan stack up 357 s. Locally 4 of 4 on three stacks. Lead's diagnosis (inference): the test still holds the screen's status route at Try again, and the last check is page-wide with the 5 s default. **Planner conditions (Contest Planner ruling, option (a), 2026-12-14), binding:** (1) Reproduce first if you can: try to make GONE OPTION fail locally under load (the `--log` run's timing, a throttled stack, CPU-limited container or slowed network through `page.route` delays) BEFORE changing the test; if you cannot, say so here and keep the diagnosis marked as inference. (2) The fix must not weaken what the test proves: after Try again, the failure notice in THAT decision's option area must be gone (scoping the check there is fine); release the held status route before Try again (that is what a real user's retry meets); use the test's 30 s waits. Record the mutation: re-introduce the defect the fix covers (or keep the notice on screen after Try again) and observe this check red. (3) Only `web/browser/full-plan.spec.ts` changes (no held file; no product code). (4) Prove it: the four full-plan tests pass on a fresh stack in file order and each alone in reverse order.
  - Result, condition (1), reproduced locally: on a throwaway stack (`e26-rw263`) GONE OPTION alone passed at full speed (15 s: the status reads were held for under about 6 s), then, with the stack's one container CPU-limited (`docker update --cpus 0.3`, that container only), failed at the same line 684 with the same Playwright call log (locator first resolved to 2 elements, then 1; 5 s default). Cause, now read from the screen's code rather than inferred: while the test holds the status route, the shell's frame counts a status read with no answer after 4 s (`web/src/app/shell/frame.ts` `READ_LIMIT_MS`, `noAnswer` after two such reads) and draws its own `ocu-failure-notice` in the shell's status slot (`root.component.html`); the page-wide count was that notice plus the block's; Try again removed the block's, the shell's stayed. A slow stack lengthens the held time past the 4 to 6 s that makes the shell's notice appear, so the failure is load-dependent; it was never the 5 s default alone.
  - Result, condition (2), the fix (only `web/browser/full-plan.spec.ts`): the check after Try again is scoped to the decision's option area (`ocu-option-block ocu-failure-notice` count 0, 30 s), followed (still while the reads are held, 30 s) by the option-block, radio and name checks, which only the decision's re-read by Try again can satisfy (before it the blocks are the first read's, one more than `offered`); then the status reads are released (`releaseStatus`: unroute, then continue the held requests; also in the `finally`) and the page-wide `ocu-failure-notice` count 0 at 30 s follows (the screen recovers once its status answers). DEVIATION for the Planner to rule on: the route is released after the Try again press, not before it. Measured with a probe (removed): releasing first makes both notices vanish within 500 ms by themselves (the screen learns the new state version and reloads the decision, dropping the press), so a click after the release finds no notice and waits for the test limit (the run hung for 6.5 minutes and was interrupted); and the check would no longer show that Try again is what clears the notice (mutation run below: with the route released first, the click-less test also passed). With the reads held at the press, nothing but Try again can clear the block's notice, so the scoped check proves it, and the release after it still covers the recovery of the screen.
  - Result, condition (3): only `web/browser/full-plan.spec.ts` changed (and this spec file); no held file, no product code, no `ci.yml`, no `log.sh`.
  - Result, condition (4), proof on a fresh stack `e26-rw263c` (steps `1 2a 3`, working tree, after the review pass's patches): the four tests in file order, 4 passed, none skipped, `full_plan_seconds=122`; then each alone in reverse order on the same stack (GONE OPTION `full_plan_seconds=17`, GUIDE ORDER 54, UJ-1 52, FRESH LIST 1), each passed with `full_plan_seconds=` printed. GONE OPTION also passed alone with the stack's container limited to 0.3 CPUs (`full_plan_seconds=41`), the condition that failed before the fix (the implement stage's earlier proof, on `e26-rw263b`, was the same: 4 passed at 122 s). Stacks down; `docker compose ls -a | grep ocd-epic-26` empty. `bash ci/tests/python-unit.test.sh` rc 0 (1852 tests, none FAIL or ERROR); `bash ci/static-checks.sh` rc 0; `node tools/lint-screen.mjs` rc 0.

**Acceptance Criteria:**
- Given DW-653 is done first, when the catalogs, contract and README are read, then both overdue cells read the new words, no file under `src python web ci contract docs expected` holds "longer than any delivery on record" except `KeyCellTest.cls` and the handoff doc, and `ci/readme.py check`, `ci/catalogs.py check` and `contract-step-3.test.sh` pass.
- Given a fresh install with steps `0 1 2a 3`, when the list and strip are read, then FRESH LIST and FRESH STRIP hold (order worked in the spec, never read from a file).
- Given the guide on that install, when the home view opens and the named items are settled in turn, then GUIDE ORDER holds.
- Given the guide off at 1024x768, when UJ-1 is walked, then UJ-1 and REAL PACK LIST hold.
- Given UJ-1 run with order short parts approved and the chase job confirmed, when `reset.sh` runs, then RESET holds.
- Given a decision screen opened before an option is left out, when that option is pressed, then GONE OPTION holds (the screen says it could not do it and offers "Try again", never silent).
- Given `mcp-approve.spec.ts`, when it picks its target, then it picks the leave-as-is option by its label.

### Review Findings

Code review 1 (2026-12-13; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the reviewer's own Rule 2 and AD checks). Each line: severity, fix-risk, footprint, then the outcome.

- [x] [Review][Patch] The UJ-1 by-line "Channel: Sam's screen." is typed in the test and the catalog is pinned to it; it is not Fixed wording (not in UX-DR154, not marked **Fixed** in EXPERIENCE), so AD-22 does not allow a word-for-word pin. The expected line must be the catalog's `log.by.screen` rendered with the account's full name, as the spec's own "from `ci/catalogs.py dump`, rendered with served values" says. "5 decisions" and the as-of line stay typed: both are UX-DR154 Fixed strings. -- high (Rule 6, AD-22), fix-risk low (test only), in-story [web/browser/full-plan.spec.ts:456-457,543]
- [x] [Review][Patch] The structural counts are typed where a served or derived value exists: GONE OPTION's `toHaveLength(2)` does not say which options remain (now the offered ids = the first read's options without the cautious one), and the log's `toHaveCount(4)` and `[by, by, by, by]` (now `order.length`). -- low, fix-risk low, in-story [web/browser/full-plan.spec.ts:540,543,679]
- [x] [Review][Patch] GUIDE ORDER falls back to `options[0]` when a decision has no leave-as-is option, so it would press an option that acts; the spec settles decisions by leave-as-is only (now it throws). -- low, fix-risk low, in-story [web/browser/full-plan.spec.ts:600]
- [x] [Review][Patch] GONE OPTION takes a recompute or reconcile whose outcome is `failed` or `refused` as sent, and then times out 180 s later with a message that hides the cause; the precedent `ci/tier3/settled-reset.test.sh` requires `applied` (now both must read `applied`). -- low, fix-risk low, in-story [web/browser/full-plan.spec.ts:639-640]
- [x] [Review][Patch] `approvePlain` waits 30 s for the notice while the press may take up to `PRESS_LIMIT_MS` (65 s), unlike `confirmJob` (now `PRESS_LIMIT_MS`). -- low, fix-risk low, in-story [web/browser/full-plan.spec.ts:257]
- [x] [Review][Patch] Assertions that cannot fail: "no dialog stood in the way" runs after the decision view (the dialog's only host) has left the page, and "never the pack-first list" follows an exact `toHaveText` of a line that cannot hold that title. Both deleted; "no dialog" is pinned by the POST being answered with no agree pressed (a dialog would hold the request), "never the pack-first list" by the exact line and the closing `nothing.local` with the pack-first list still open. -- low, fix-risk low, in-story [web/browser/full-plan.spec.ts:262,597]
- [x] [Review][Patch] UJ-1 leaves the log's choices and the notices' served sentences and effect line unchecked: the screen's `.choice` of each entry is now compared with the served one, and the three decisions' served choices with the names of the options pressed; `approvePlain` now compares the notice's first sentence with the served sentence, and `confirmJob` the effect line with `press.notice.effect` filled from the served effect (as the sibling `guide-route-used.spec.ts` does). -- low, fix-risk low, in-story [web/browser/full-plan.spec.ts:249-289,538-545]
- [x] [Review][Patch] UJ-1's screen part lets a 409 through (`apartFromDrops(problems, true)`), though no other session acts there, so a "changes stopped" refusal would go unreported (now without the 409 allowance). -- low, fix-risk low, in-story [web/browser/full-plan.spec.ts:545]
- [x] [Review][Patch] README 56's definition marker is not quoted, so "its row says at least as long as ..." can read as "says, at least, ..."; the sibling parts quote a marker that gives screen words (`37-stop-buying.md`). -- low, fix-risk low, in-story [docs/readme/56-chase-overdue-shipments.md:5]
- [x] [Review][Patch] The README dataset-name test misses a hyphenated variant ("candy-cane") (now `candy[\s-]*canes?`). -- low, fix-risk low, in-story [python/tests/test_readme_chase_overdue_shipments.py:110]
- [x] [Review][Defer] `ci/install-tier/log.sh` is now a held file: Epic 33's commit `1c246b98` (Story 33.5, 2026-12-13 12:34) edits it five minutes after this story's `8cefd29b` (12:29), and the held list (refreshed 15:05) names it. Both rewrite the doc header's sentence ending "log_seconds=." (old lines 24-26), so the second merge meets a text conflict there; the code blocks do not overlap. Not editable here. -- medium, fix-risk low (comment merge), held [ci/install-tier/log.sh:25-30] -- deferred: DW-731 escalated to the lead and orchestrator (grant the already-made edit to 26.3 and keep both header sentences at the second merge)
- [x] [Review][Defer] `log.sh` starts `full$$` without checking that `log$$` is gone: `log_cleanup`'s `down` discards its status, and the trap then names only `full$$`, so a failed `down` leaves two stacks (against "one stack at a time"); the sibling `settings.sh:92-94` counts the projects left and prints PASS/FAIL "the stack is removed". The file is held, so not patched here. -- medium, fix-risk low, held [ci/install-tier/log.sh:121-125] -- deferred: DW-732 escalated (the edit is in the ledger entry)
- [x] [Review][Defer] `web/browser/decision-log.spec.ts:306,344` pin the same non-Fixed by-line word for word (the precedent this story followed). -- high (Rule 6, AD-22), fix-risk low, out-of-footprint -- deferred: pre-existing; DW-733 routed to the burn-down
- [x] [Review][Defer] UJ-1 presses stop buying through `guide-route.ts` `approve`, whose 10 s notice limit (line 415) is the one DW-707 sees fail on hosted runners, so the hosted `--log` run can meet DW-707 in full-plan test 2. -- medium, out-of-footprint -- deferred: pre-existing root cause DW-707 (occurrence appended; owner 35-2)
- [x] [Review][Defer] `confirmJob` is a near-copy of `guide-route-used.spec.ts` `confirm` (Rule 2); the spec's stated reason (Decided in-stage 6: that spec runs under the held `settings.sh`) is a weak one. -- low, fix-risk med (cross-file move touching a spec run by a held script), in-epic -- deferred: DW-734 wontfix-accepted, reopen if a third Confirm-from-the-strip helper is written or `guide-route-used.spec.ts` is next edited

Rejected (19):
- false: an expected/ key missing makes the worked group wrong (edge) -- the served deadline is then compared with "undefined" and the test fails loudly at "the deadline is the file's figure".
- false: `cents` on a value without two decimals (edge) -- money is a two-place decimal string across every boundary (AD-15), and the served value is compared with the file's string, so a format slip fails loudly.
- false: short today's recommended option could be its leave-as-is one (edge) -- the lead would read "Recorded." and the test fails; on the supplied data it is not.
- false: Confirm with no dialog when the amount is below the large-amount setting (edge) -- the dialog wait fails loudly; on the supplied data the dialog shows.
- false: the cautious option asking first (edge) -- the response wait fails loudly at 65 s; not the case on the supplied data.
- false: a part with no heading keys of its own (edge) -- the heads comparison fails loudly; PART001 has them.
- false: `mcp-approve.spec.ts` sends `amountShown: null` for a leave-as-is option with an amount (blind, verification) -- the press would be refused loudly, not pass; no leave-as-is option carries an amount.
- low: `isFresh` swallows the cause behind the 240 s timeout (edge) -- diagnostic only; the timeout message names what was awaited (as triaged before).
- low: no uid tie-break in `workedOrder` (edge) -- FR-4 states two keys (money, then the earlier deadline); a tie is not reachable on the supplied data and would fail loudly.
- low: whitespace-only served text (edge) -- the formatter serves no whitespace-only cell.
- low: `full_plan_seconds=` not in the job summary (blind) -- the lead ruled it printed, and it is; `log.sh` is held.
- low: the empty-cell layout is checked only in install-probes, not in the per-change gallery (blind) -- needs new fixture data and assertions in another suite for an unlikely regression.
- low: no step-3 diagnostic (blind) -- `log.sh` always starts the stack with steps 1 2a 3; a wrong stack fails loudly.
- low: `toBeChecked` right after `.check()` for the shipping rule (verification) -- the helper's check is meaningful for its short today caller.
- low: the log read as empty right after `freshFull` (verification) -- it restates the AC's observable; `isFresh` is the pin.
- low: the plan's uids compared with the plan worked at the start (verification) -- `expectFreshList` in the same line compares the served list.
- low: the "open" checks just after `isFresh` (verification) -- a reusable helper's checks, redundant only in those two calls.
- low: the `log.sh` block has never run end to end (verification) -- the lead's `--log` run, by ruling; a broken block prints FAIL.
- low: AC 5's mutation goes red at `freshFull` before the explicit reset checks (verification) -- those checks are falsifiable (their "before" values are shown non-zero); restore cannot leave a partial state to show them red.

Code review 2 (2026-12-14; rework 1 re-review of `208eaf07..HEAD`; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the reviewer's runs on throwaway stacks `e26-cr263` and `e26-cr263b`, Verification).
- Planner conditions:
  - (1) Met: reproduced before the fix at 0.3 CPU, by the implement stage and again by QA.
  - (2) Met in intent, under U-256 (the lead's keep: Try again is pressed while the reads are held, then the reads are released). The option-area notice is gone after Try again at 30 s; every assertion before Try again is unchanged; the old page-wide count stays, after the release. This review adds two checks: Approve stands again, and a status read is answered before the page-wide count.
  - (3) Met: only `web/browser/full-plan.spec.ts` changed, besides this spec and the bookkeeping; the review's patches included.
  - (4) Met again after the patches.
- The same fragility elsewhere: none. No other held route or page-wide notice count, and the four tests pass with the stack at 0.3 CPU (`full_plan_seconds=348`; hosted 208).
- [x] [Review][Patch] After Try again, nothing checked that the press is dropped: a retry that re-read the decision but kept the failed press (no Approve in any block) passed. Now Approve must stand in the selected block (30 s, reads still held). -- low, fix-risk low (one assertion), in-story [web/browser/full-plan.spec.ts:697]
- [x] [Review][Patch] The page-wide "with the status answering" count could pass before any status read was answered (a fast stack never draws the shell's notice), and a held read left pending failed there with a misleading message. Now the test waits for a 200 status answer after the release, then counts. -- low, fix-risk low, in-story [web/browser/full-plan.spec.ts:698-702]
- [x] [Review][Patch] The `releaseStatus` comment said the reads go through before the hold stops, and that the screen's reader retries; in fact the frame waits on its one read under way. Comment corrected. -- low, fix-risk low, in-story [web/browser/full-plan.spec.ts:643]
- [x] [Review][Patch] The block, radio and name checks after Try again were "argued, not run" (Rule 19, stale mutation line). Now observed red with a test-side mutation (the re-read aborted); the line is corrected in Verification. -- low, fix-risk low, in-story [web/browser/full-plan.spec.ts:694-696]
- [x] [Review][Patch] The release-first probe behind the deviation was neither named nor kept. Now measured by this review and recorded in Verification. -- low, fix-risk low, in-story (record)
- Noted, not filed (outside the rework range and not high; for the lead):
  - What a real user meets: the status answers after a press of a left-out option, and the screen ends with no notice, no Try again and no Approve in any block.
  - Why: the version-driven reload removes the pressed block, but `approve-press.ts` (held) keeps the "no-answer" press, because only `retry` clears it and the epoch does not move.
  - Measured by the probe: the reload came 85 ms after the release; after 10 s there were 0 notices, 0 Try again, 0 Approve and 2 blocks.
  - It cannot be reached on the supplied data: no product action leaves an open decision's option out (Design Notes), and the as-of is set at install only.
  - It corrects the rework's "dropping the press".

Rejected (7):
- low: the [CI] item's Result (2), QA's heading "in the Planner's order" and the Rework 1 result still ask the Planner to rule, and U-256 is not cited (acceptance, blind). Fixing it means editing the spec; the Auto Run Result below cites U-256.
- low: the rework triage tally (low 9, false 3) does not match its 13 rows (acceptance, blind). Fixing it means editing the spec; record only.
- low: the shell's notice is said to appear "after about 4 s"; `frame.ts` (a 4 s limit, then two counted polls) gives about 6 to 8 s (acceptance, blind). Fixing it means editing the spec; the Auto Run Result below says 6 to 8 s.
- low: code review 1's row "Try again while the status route is held -- the held reads are released before the check" rested on a false premise (blind). It is history; the [CI] item supersedes it.
- low: two rework rejections say "the stack's next poll answers" a held request, but the frame starts no new read while one is under way (verification-gap). Fixing it means editing the spec; the outcomes stand, and a pending read now fails at the new status-answer wait.
- low: nothing shows the status hold has caught a read before the recompute (verification-gap, unchanged lines 639-653). Theoretical: a read under way at the route would have to answer after the recompute and reconcile commit, and it would show as a red, not a false pass.
- false: the default 5 s waits after API reads elsewhere in the file could turn a hosted run red (verification-gap). Measured: all four pass at 0.3 CPU (348 s, 1.7 times the hosted 208 s).

## Spec Change Log

- 2026-12-14 (lead): rework iteration 1 (trigger=ci, hosted run 49276244093): one [CI] item with the Planner's four conditions; status in-progress.

## Review Triage Log

### 2026-12-13 - Review pass
- verdicts: 29 rows (the layers' findings, grouped where one root cause; Intent Alignment reported none) - high 0, medium 3, low 26, false 0, maybe-false 0; 6 patched, 23 rejected
- findings:
  - `[medium]` `patch` Verification gap: AC 2 order half has no mutation that turns test 1 red -- the spec's `deadlines.py` mutation is refused by the installer first; patched by a serving-layer mutation (`Lists.cls` reversed group order) -> test 1 red, line written in Verification.
  - `[medium]` `patch` Verification gap: AC 7 (F-8) has no recorded mutation -- ran the F-8 mutation on `mcp-approve.test.sh`: red; line written.
  - `[medium]` `patch` Verification gap: wide-table form of an empty pack list cell is not pinned -- added a table-form check to `expectRealPackList` (host widened to 90rem, head row drawn, every empty cell a `table-cell`); mutation (rule moved out of the container query) -> test 2 red; line written.
  - `[low]` `patch` Blind Hunter / Edge: `productState` read a failed SQL line as 0 (`Number('')`) -- now requires digits for `orders` and `marks`.
  - `[low]` `patch` Verification gap: `not.toContain(cautious.id)` in test 4 true by construction -- deleted (the exact option-name and count assertions beside it stay).
  - `[low]` `patch` Verification gap: "four pass in either order" never run -- ran the four alone in reverse file order on one stack, all passed; recorded.
  - `[low]` `reject` Blind: `isFresh`/`freshFull`/`onFresh` repeat `guide-route.ts` helpers -- they differ in what freshness means (the full plan with steps 1 2a 3 and the strip); extending the shared helpers would touch their other users; no divergence shown.
  - `[low]` `reject` Blind: the overdue text has two casings -- owner-set (the epic's fixed text lowercase, short today's cell capitalized as a sentence start); the catalog tests pin each.
  - `[low]` `reject` Blind: planning text still holds the old words (`epics.md`) -- planning artifacts are the lead's (spec ruling); the grep gate names its folders.
  - `[low]` `reject` Blind: the `empty` class is checked by presence in the unit test -- the effect is pinned by the browser test in the stacked and the table form; whitespace-only served text is not a case the product serves.
  - `[low]` `reject` Blind / Edge: whitespace-only text and `cellText` called twice per cell -- no served value is whitespace; the cost is negligible.
  - `[low]` `reject` Blind / Edge: print line count by substring could over-count -- the served lines are distinct and the test passes; a collision would fail loudly, not hide.
  - `[low]` `reject` Blind / Verification: `full_plan_seconds` measured from file load, printed in `afterAll` -- the gate also needs exit 0; the figure is a report, not a gate.
  - `[low]` `reject` Blind / Edge: `log.sh` does not check that the log stack is down before the second `up` -- `ci/stack.sh up` has its own cap and wait; the sibling `settings.sh` does the same.
  - `[low]` `reject` Edge: trap targets only `full$$` -- `log_cleanup` runs `down` for the name in `sname` and the first stack was already taken down; a failed `down` is the same case as above.
  - `[low]` `reject` Edge: `short-today.parts` missing from the engine file -- the file is pinned by `FigureGateTest` and the reference-figure tests; a missing figure fails the test with a clear message at `String(undefined)`'s uid.
  - `[low]` `reject` Edge: `isFresh` hides the cause behind a 240 s timeout -- the timeout message names what was awaited; a fixture fault shows in the first test.
  - `[low]` `reject` Edge: guide-order cascade could make a kind not open -- measured: no product action on December 11 removes another open decision (Design Notes probe); the test fails loudly if that changes.
  - `[low]` `reject` Edge: `options[0]` fallback in the settle step -- every decision of the plan offers a leave-as-is option (mcp-approve and the labels measured); a miss would fail the guide-order sequence.
  - `[low]` `reject` Edge: Try again while the status route is held -- the held reads are released before the check; the test passed in all runs.
  - `[low]` `reject` Edge: an empty store cell loses the line's heading -- the store is never empty in a pack list line (served from the order's store).
  - `[low]` `reject` Edge (claim): typed counts 2 and 4 -- the matrix states them (four log entries; full order and order nothing).
  - `[low]` `reject` Edge (claim): guide order settles by leave-as-is "or the first option" -- same as the `options[0]` row.
  - `[low]` `reject` Edge (claim): one stack at a time is not checked by the tier -- same as the `log.sh` row above.
  - `[low]` `reject` Verification (other): `full_plan_seconds` printed in `afterAll` even on failure -- exit code decides; see above.
  - `[low]` `reject` Verification (other): `log.sh` does not require four passed -- Playwright's exit code 0 with no "skipped" is the gate, as for the sibling blocks.
  - `[low]` `reject` Verification (other): the chase catalog text has no mutation line of its own -- the DW-653 mutation lines (short today catalog, contract, README) cover the pins; the chase pins are the same assertions at three tiers.
  - `[low]` `reject` Verification (other): the `.empty` pack-list tests are not hollow -- no action.
  - `[low]` `reject` Intent alignment: the README "Candy Canes (12 ct)" change and `log.sh` edit are beyond the DW-653 list -- both are in the spec's Execution rows (U-223; wiring); no divergence.

### 2026-12-14 - Review pass (rework 1, [CI] item)
- verdicts: 13 findings (blind 3, edge 5, verification-gap 1 plus 4 other, intent-alignment reported readings only, grouped where one root cause) - high 0, medium 1, low 9, false 3, maybe-false 0; 3 patched, 10 rejected
- findings:
  - `[medium]` `patch` Blind / verification-gap: the option-block, radio and name checks ran after `releaseStatus()`, where the screen's own version-driven reload can satisfy them with Try again doing nothing -- moved before the release (they need only the decision's re-read, not the status), the page-wide notice check stays after it; the mutation line states why they pin the re-read.
  - `[low]` `patch` Blind: the comment said the shell's notice "stands" beside the block's, which nothing asserts and a fast stack may not show -- now "may stand"; the claim is not asserted.
  - `[low]` `patch` Edge / verification-gap: `page.unroute` in `releaseStatus` can throw in the `finally` (page closed after a timeout) and hide the real failure and skip the held releases -- `.catch(() => undefined)`.
  - `[low]` `reject` Blind: assert the shell's notice stands before the release -- it appears only after about 4 to 8 s of held reads, so asserting it would make the test depend on the load it is meant to survive.
  - `[low]` `reject` Blind: `30_000` repeated -- the test already spells it as a literal in its other waits; one constant for this test is a larger edit than the finding is worth.
  - `[low]` `reject` Edge: a held status request intercepted during unroute is never continued -- unroute removes the handler before the continue loop; the window is a request issued in the same tick and the stack's next poll answers it.
  - `[low]` `reject` Edge: the scoped zero count can pass while the area reloads -- covered by the option-block count checks that now follow it before the release.
  - `[low]` `reject` Edge: a swallowed `continue()` rejection leaves the shell's notice until the next poll -- within the 30 s window (poll interval in `frame.ts`); it passed on the throttled stack.
  - `[low]` `reject` Edge / verification-gap / intent-alignment: the release follows the press, not precedes it (Planner condition 2) -- a recorded deviation for the Planner to rule on (the probe is in the [CI] item: released first, both notices vanish by themselves and the click waits for the test limit); not a defect to patch.
  - `[low]` `reject` Verification-gap: the post-release checks have no mutation line -- they pin the screen's recovery by the status, which the version-driven reload gives with or without Try again; Try again's own re-read is pinned by the checks moved before the release (line written), and the notice-check mutation is recorded.
  - `[low]` `reject` Verification-gap other: `toHaveCount(0)` passes at the first zero -- same as the edge row above.
  - `[low]` `reject` Verification-gap other: hermeticity fine -- no action.
  - `[low]` `reject` Intent-alignment: the mutation sits at the test surface (the click), not the product -- the Planner asked for "re-introduce the defect the fix covers (or keep the notice on screen after Try again)"; the click removal is that.

## Design Notes

**Measured (plan stage, 2026-12-13).** Tier 1, CSV reader, `plugins.scan(["0","1","2a","3"])` + `plugins.detect`, minimum days 21, as of 2026-12-11, scratch `<tmp>/claude-501/s/251290080426/scratchpad/e26/e26-measure263.py` (not committed): exactly five decisions, `short-today__PART001` 2026-12-11 $499.90 (today); `stop-buying__all` 2026-12-13 $343,457.50, `order-short-parts__all` 2026-12-14 $145,311.08, `move-suppliers__all` 2026-12-12 $131,166.50, `shipping-rule__all` 2026-12-12 $96,135.00 (this week, in that order by `deadlines.groups`) -- each equal to the AC. From `expected/`: `stop-buying.stoppable.lines` 172, `remove-expired-stock` `listed.units` 5,091 and `left-out.units` 1,766, chase `listed.shipments` 18. Jobs: chase 18 shipments, pack-first 5 lots, remove expired stock 7 lots. "5 decisions" is `Formatter.Count(5, ...)` of `decisions.count.many`. No measured difference.

**R-10, what the screen does today (`approve-press.ts:169-182`, held):** a 400 is not refused/stopped, so the pressed block shows the failure notice "OcuDocket could not load or do that." / "The decision log shows whether your action was applied." with "Try again" (which reloads the decision without the left-out option) and Approve leaves every block. Not silent. **Probe:** no product action on December 11 removes another open decision's option (each plan applied at tier 1, `e26-probe263b.py`; minimum days 21/14/7/0 change no option set, `e26-probe263.py`), and the expired lots removed leave every decision and the shipping rule detected (`e26-probe263c.py`), so the guide walk meets each kind open; the spec reaches R-10's state as `OrderShortPartsLateTest` does: as-of 2026-12-21 on the stack, then Recompute and Reconcile; `reset.sh` restores the as-of (AD-12: the saved copy holds it).

**Decided in-stage:**
1. *One browser spec, one install, in `--log`.* AC 5's reset follows "the full UJ-1 journey on that install", so the list, strip, journey and reset share the install; `CompareFigures` (the installer's compare) is the all-kinds check after the reset, run in a session. No new tier 3 script (a second install for the same checks).
2. *The order's inputs:* each kind's own file where it holds them; the shipping rule's money at risk is in `step-2a-engine.json` only (its file holds the deadline alone). `decision-order.<n>` exists in that file (Epic 9's engine answers); the spec does not read it.
3. *R-10 reading A:* pin today's failure notice and "Try again" (no held edit). The lead may rule reading B instead (below).
4. *A-3 empty value:* not drawn in the stacked form (as the wide table and print leave it blank); no new text.
5. *Guide skip clause:* each next named item passes over every settled kind and never names the pack-first list (a job with no Confirm); no out-of-order settle (it would leave move suppliers unnamed).
6. *UJ-1's Confirm step* is written in the new spec (about 15 lines), not lifted from `guide-route-used.spec.ts`, which the held `settings.sh` runs; the stop buying Approve reuses `guide-route.ts` `approve`.
7. *Freshness:* a test resets first only when the list is not fresh, and resets after any change; T1 changes nothing.

**Needs held-file grant (optional, only if the lead rules R-10 reading B):** `web/src/app/decisions/approve-press.ts` -- `failed()` -- `else if (refused(error))` becomes `else if (refused(error) || (error instanceof ApiError && error.code === 'invalid-request'))`, so a left-out option shows the existing Fixed `common.error.not-open` notice on home; and `web/src/app/decisions/decision-detail-approve.spec.ts:563-594` moves "a 400" from the no-answer cases to the refused ones. The browser test (4) then expects the home notice. Without the grant, reading A stands and nothing waits.

**Public text proposed:** none new. README 56's "Candy Canes (12 ct)" is the dataset name (U-201/U-223); the overdue words are the owner's (U-240 A-1).

**Needs planning change (the lead applies):** (a) AC 1 "so no file states the order itself": `step-2a-engine.json` states the engine's `decision-order.1..5` and groups (Story 9.2); suggest "so the test reads no stated order". (b) Old overdue words still in planning text: `epics.md:553` (UX-DR92), `:695` (UX-DR154 Fixed strings), `EXPERIENCE.md:424` (**fixed:**), and done-story ACs `epics.md:4420,6497,6557,6592`.

**Architecture decisions:** AD-4 (the spec's FR-4 oracle is test code; the product's order stays `deadlines.groups`), AD-9 (left-out option refused before the product), AD-11, AD-12 (reset = restore; the R-10 as-of change is undone by `reset.sh`), AD-13, AD-15 (Fixed words from the catalog), AD-19 (a confirmed remove-expired-stock job stays on the strip; the chase job is withdrawn), AD-21, AD-22 (browser tier by area), AD-23 (`ci/stack.sh`, steps by `--env`), AD-27, AD-28 (contract and `web/` touched only where the AC names them: DW-653's example, A-3's fix).
**Siblings (Rule 2, checked against the ADs, U-214):** `guide-route.ts` helpers (AD-12, AD-22, AD-23), `decision-log.spec.ts` by-line and full name (AD-15), `pack-list.spec.ts` print (AD-22), `mcp-approve.spec.ts` status hold (AD-9), `OrderShortPartsLateTest` as-of change (AD-12: on a throwaway stack, restored by reset), `settings.sh`'s second stack (AD-23, one at a time), `test_readme_short_today.py` dataset-name test (AD-21).
**Integration ACs:** no service is introduced. **Consumes:** `Lists.DecisionList`/`Strip`, `Figures.CompareFigures`, `reset.sh`, `guide-route.ts`, `stack.ts`, `pdf-text.ts`. **Consumed-by:** none (Story 26.4 builds its own tier 2 base, DW-621).
**Ledger:** DW-653 addressed (Execution, first five rows).
**Footprint extensions (report):** `ci/install-tier/log.sh`, `web/browser/mcp-approve.spec.ts`, `web/browser/guide-route.ts` (if exported), `web/src/app/log/pack-list.component.{html,css}`, `web/src/app/log/pack-list.spec.ts`, `contract/decisions.json`, `ci/tests/contract-step-3.test.sh`, `ci/tier3/chase-overdue-shipments.test.sh` (none held).
**Time:** tier 2 +0 s and tier 3 +0 s (only texts change in existing ones). `--log` gains one install (96-130 s measured for own-stack installs) and the spec (inference: 5-7 min with three resets of about 12 s plus the wait), about +7-9 min in all; `full_plan_seconds=` measures it.

### Lead rulings (spec validation, 2026-12-13)
- R-10: reading A (decide). Today's failure notice with "Try again" is pinned; no held-file grant is asked. The 26.3 R-10 bullet in `epics.md` is amended to say so.
- Planning changes applied by the lead with markers: AC 1's "so no file states the order itself" -> "so the test reads no stated order"; UX-DR92 (`epics.md:553`), UX-DR154 (`epics.md:695`) and `EXPERIENCE.md:424` take the new overdue words. The done-story ACs (`epics.md:4420,6497,6557,6592`) are history and stay as written.
- Hosted time: `--log` gains the full-plan block. Print `full_plan_seconds=` and `log_seconds=`; the lead measures the whole `--log` run before the hosted run and, if twice the added time would not fit the install-probes job's limit, takes it to the orchestrator (`ci.yml` is held; never raise a limit).

## Verification

All from the working directory, each one foreground call with `timeout: 600000`; `S=<tmp>/claude-501/s/251290080426/scratchpad/e26`, `TMPDIR=$S OCD_STACK_ROOT=$S`; one stack at a time.

**Commands:**
- (loop) `cd python && python3.12 -B -m unittest tests.test_short_today_catalog tests.test_chase_overdue_shipments tests.test_readme_chase_overdue_shipments tests.test_readme_short_today tests.test_reference_figures tests.test_expected` -- expected: OK.
- (loop) `python3 -I ci/catalogs.py check && python3 -I ci/readme.py check && bash ci/tests/contract-step-3.test.sh && bash ci/tests/catalogs.test.sh && bash ci/tests/contract.test.sh` -- expected: exit 0.
- (loop) `grep -rni 'longer than any delivery' src python web ci contract docs expected` -- expected: only `KeyCellTest.cls` and `docs/handoff/ocudocket-bmad-handoff.md`.
- (loop) `cd web && OCD_ROOT="$PWD/.." npm run generate > $S/e26-gen263.log 2>&1 && OCD_ROOT="$PWD/.." npx ng test --watch=false --include src/app/log/pack-list.spec.ts && node tools/lint-screen.mjs && node --test tools/` -- expected: pass (as `ci/tests/web.test.sh:328` runs one spec).
- (loop) Stack `fp263`: `bash ci/stack.sh up --name fp263 --env 'OCUDOCKET_STEPS=1 2a 3' > $S/e26-up263.log 2>&1; echo rc=$?` (working tree; `OCD_STACK_CAP=8` only if refused); then `cd web && OCD_SCREEN_STACK=fp263 OCD_SCREEN_URL=<url of up, without api>/ OCD_SCREEN_USER=sam OCD_SCREEN_PASSWORD=<as log.sh, never printed> OCD_SCREEN_RESET_DIR=<dir of up> npx playwright test browser/full-plan.spec.ts > $S/e26-fp263.log 2>&1; echo rc=$?`; then `bash ci/stack.sh down --name fp263` -- expected: 4 passed, none skipped, `full_plan_seconds=` printed; no project left.
- (once) `OcuDocket.Test.Flow.ChaseOverdueShipmentsListTest` alone on a fresh stack (`up --name s263`, the class sets its steps, down after) -- expected: 3 of 3, 0 failed.
- (once) `OCD_TIER_ROOT="$PWD" bash ci/tier3/chase-overdue-shipments.test.sh > $S/e26-chase263.log 2>&1; echo rc=$?` then, in its own call, `OCD_TIER_ROOT="$PWD" bash ci/tier3/mcp-approve.test.sh > $S/e26-mcp263.log 2>&1; echo rc=$?` -- expected: `chase_overdue_fails=0`; mcp-approve PASS; no project left.
- (once) `bash ci/tests/python-unit.test.sh > $S/e26-pyunit263.log 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' $S/e26-pyunit263.log`, then `bash ci/static-checks.sh` -- expected: rc 0, nothing named.
- (once) every repository-scanning `ci/tests/*.test.sh`, each in its own call (skip `web.test.sh` (npm) and `linux-static.test.sh` (docker), and say so) -- expected: rc 0 each.
- (once) `cd web && npm test > $S/e26-web263.log 2>&1; echo rc=$?` and `npx ng build --configuration gallery && npx playwright test --config playwright.gallery.config.ts components/pack-list.spec.ts > $S/e26-gal263.log 2>&1; echo rc=$?` -- expected: rc 0.
- (once) `git diff --name-only | grep -xFf ~/git/contests/contest-50/OcuDocket/.worktrees/.coordination/epic-26-prompts/held-files.txt` and `git diff --stat -- expected python/ocudocket/engine src/OcuDocket/Api src/OcuDocket/Flow` -- expected: both empty.
- (once, the lead's) `ci/release-tree.sh` then `ci/install-tier.sh --tree <T> --log` -- expected: the three PASS lines, `log_seconds=` and `full_plan_seconds=` (longer than 10 min: the lead runs it).

**Shared surfaces:** the two `row.overdue` catalog texts (`ci/catalogs.py`, the tier 1/2/3 pins above, README 56's definition); `contract/decisions.json` example and `Row` description (`contract-step-3.test.sh`, `ci/contract.py` example validation); README 56 (`ci/readme.py`, its test); `pack-list.component` (its unit spec, the gallery's `components/pack-list.spec.ts`, `pack-list.spec.ts` and `decision-log.spec.ts` print tests in `--log`); `mcp-approve.spec.ts`'s target (tier 3 `mcp-approve.test.sh`); `ci/install-tier/log.sh` output lines and run time (the lead's hosted limit). `expected/`, `FigureGateTest`, the step 3 plug-in lists unchanged. Every test added or changed passes on a fresh environment, in either order.

**Mutations to demonstrate (Rule 19), one per AC:** DW-653 -- `short-today.row.overdue` back to the old words -> `test_short_today_catalog` red; the contract example back -> `contract-step-3.test.sh` red; README 56 "candy canes" back -> the new README test red. AC 2 (list) -- `deadlines.groups` sorts money at risk ascending -> test (1) red; `decisions.count.many` "decision" -> test (1) red. AC 2 (strip) -- `Lists.cls` `FixedJobs` with chase first -> test (1) red. AC 3 -- `NAMED_ITEM_ORDER` with move-suppliers before order-short-parts -> test (3) red. AC 4 -- `log.by.screen` without "Channel" -> test (2) red. AC 5 -- `reset.sh` exits 0 without writing the flag -> test (2) red after the reset. A-3 -- the `empty` class dropped -> the unit test and test (2)'s stacked check red. R-10 -- `Decisions.cls` answers 409 `not-open` for a left-out option -> test (4) red. F-8 -- drop `leave-as-is` from the labels of stop buying's `keep` and the shipping rule's `keep-21` -> `ci/tier3/mcp-approve.test.sh` red (no target), while the old amount pick would still find one.

**Mutations demonstrated (Rule 19, implement stage; each reverted with `git checkout -- <file>` or a byte copy, tree byte-identical after):**
- mutation: `ShortToday.cls` `short-today.row.overdue` back to "Longer than any delivery on record" -> `tests.test_short_today_catalog` red (1 failure). Reverted.
- mutation: `contract/decisions.json` example text back to the old words -> `ci/tests/contract-step-3.test.sh` red ("shipments-on-the-way holds the fixed overdue text cell"). Reverted.
- mutation: README 56 "Candy Canes (12 ct) as chased" back to "candy canes" -> `tests.test_readme_chase_overdue_shipments` red (1 failure). Reverted.
- mutation: `decisions.count.many` "decisions" -> "decision" -> full-plan test 1 red ("the Fixed count line": expected "5 decisions", received "5 decision"). Reverted.
- mutation: `Lists.cls` `FixedJobs` with chase-overdue-shipments first -> full-plan test 1 red (the strip's kinds out of order). Reverted.
- mutation: `Lists.cls` `DecisionList` serving each group's decisions in reverse (the engine's `deadlines.groups` order cannot be mutated: the installer's own figure check `step-2a-engine/decision-order.2` refuses the install first) -> full-plan test 1 red ("the decisions in the worked order"). Reverted with `git checkout -- src/OcuDocket/Flow/Lists.cls`.
- mutation: `part1-order.ts` `NAMED_ITEM_ORDER` with move-suppliers before order-short-parts -> full-plan test 3 red ("the guide names order-short-parts", received the move suppliers line). Reverted.
- mutation: `log.by.screen` without "Channel" -> full-plan test 2 red (the by-line "By Sam. Channel: Sam's screen." pinned word for word). Reverted. (Superseded by code review 1: the by-line is no longer typed; see the review's line below.)
- mutation: `pack-list.component.html` without the `empty` class -> `pack-list.spec.ts` "EMPTY CELL" red, and full-plan test 2 red (a cell with an empty value still draws its label and value). Reverted.
- mutation: `Decisions.cls` answers `not-open` (409) for a left-out option -> full-plan test 4 red (expected 400, received 409). Reverted.
- mutation: the stack's `reset.sh` replaced by `exit 0` -> full-plan test 2 red after the journey ("after reset.sh the stack did not list the full plan, its jobs and its warning open within 240 seconds"). Reverted (the stack's copy restored byte for byte).
- mutation: F-8, `leave-as-is` dropped from the labels of stop buying's `keep` (`stop_buying.py`) and the shipping rule's `keep-21` (`shipping_rule.py`) -> `ci/tier3/mcp-approve.test.sh` red (`mcp-approve.spec.ts did not pass 3 tests`, `mcp_approve_fails=1`), while the old amount-based pick would still have found a target. Reverted with `git checkout -- <both files>`.
- mutation: the `.line td.cell.empty` rule moved out of the container query in `pack-list.component.css` (the cell hidden at every width) -> full-plan test 2 red at the table-form check ("in the table form an empty cell stays a blank cell of its row"). Reverted from a byte copy.
- mutation: rework (CI, GONE OPTION): the Try again press removed from the test (the block's notice stays on screen) -> GONE OPTION red at "Try again leaves no failure notice in the decision's option area" (expected 0, received 1 after 30 s); observed again in the review pass on the patched file (stack `e26-rw263c`), reverted from a byte copy (`cmp` identical). The defect itself (the shell's notice counted page-wide while the status reads are held) was reproduced as the red at line 684 under a CPU limit (0.3 CPUs) before the fix and is green after it under the same limit. The option-block, radio and name checks that follow it are red when Try again does not re-read the decision: observed in code review 2 (the re-read aborted, below).
- hermeticity: the four tests were run alone, in reverse file order (GONE OPTION, UJ-1, GUIDE ORDER, FRESH LIST) on one stack, each passing; they also pass together in file order.

**Mutations observed again by QA (Rule 19, 2026-12-13; each red seen in this stage, each reverted: working-tree files by `git checkout -- <file>`, hot-loaded classes by the stack's own restore, and `git status --short` empty after; no test file was added or changed by QA).** Baseline first: `full-plan.spec.ts` 4 passed, none skipped, `full_plan_seconds=124` on a fresh stack from the clean tree.
- mutation: `ShortToday.cls` `short-today.row.overdue` -> "Longer than any delivery on record" -> `tests.test_short_today_catalog` red (1 failure). (QA)
- mutation: `ChaseOverdueShipments.cls` `chase-overdue-shipments.row.overdue` -> "longer than any delivery on record" -> `tests.test_chase_overdue_shipments` `test_the_two_fixed_texts_are_word_for_word` red (the chase catalog's own line, not recorded before). (QA)
- mutation: `contract/decisions.json` example text -> the old words -> `ci/tests/contract-step-3.test.sh` red ("shipments-on-the-way holds the fixed overdue text cell"). (QA)
- mutation: README 56 "Candy Canes (12 ct) as chased" -> "candy canes" -> `tests.test_readme_chase_overdue_shipments` red. (QA)
- mutation: `Text/Decisions.cls` `decisions.count.many` "decisions" -> "decision" -> full-plan test 1 red ("the Fixed count line": expected "5 decisions", received "5 decision"). (QA)
- mutation: `Flow/Lists.cls` `FixedJobs` with chase-overdue-shipments first -> full-plan test 1 red (the strip's kinds out of order). (QA)
- mutation: `Flow/Lists.cls` `DecisionList` serving each group's decisions in reverse -> full-plan test 1 red ("the decisions in the worked order"). (QA)
- mutation: `Text/Log.cls` `log.by.screen` without "Channel:" -> full-plan test 2 red at the log's by-lines (the typed word-for-word by-line against the served one). (QA) (Superseded by code review 1, below.)
- mutation: stack's `reset.sh` replaced by `exit 0` -> full-plan test 2 red ("after reset.sh the stack did not list the full plan, its jobs and its warning open within 240 seconds"). (QA)
- mutation: `part1-order.ts` `NAMED_ITEM_ORDER` with move-suppliers before order-short-parts -> full-plan test 3 red ("the guide names order-short-parts": received the move suppliers line). (QA)
- mutation: `Api/Decisions.cls` `Pressed` answers 409 `not-open` for an option the item does not offer -> full-plan test 4 red (expected 400, received 409). (QA)
- mutation: `pack-list.component.html` without the `empty` class binding -> `pack-list.spec.ts` "EMPTY CELL" red, and full-plan test 2 red ("a cell with an empty value is marked empty and draws neither its label nor its value"). (QA)
- mutation: `.line td.cell.empty { display: none }` moved out of the container query in `pack-list.component.css` -> full-plan test 2 red at "in the table form an empty cell stays a blank cell of its row" (the stacked-form check passes under it, so this line is the table form's own pin). (QA)
- mutation: F-8, `leave-as-is` dropped from the labels of stop buying's `keep` (`stop_buying.py`) and the shipping rule's `keep-21` (`shipping_rule.py`) -> `ci/tier3/mcp-approve.test.sh` red (`mcp-approve.spec.ts did not pass 3 tests`, "no decision with a leave-as-is option was listed", `mcp_approve_fails=1`), while the script's own amount-based setup check still passed. (QA)
- Checked, not changed (QA): "5 decisions" and "Data as of Friday, December 11, 2026" are in UX-DR154 (Fixed); "Channel: Sam's screen." is not in UX-DR154 or marked Fixed in EXPERIENCE, but the story's own AC and UX-DR102 quote it and `decision-log.spec.ts` pins it the same way; no amount, line or unit figure is typed in `full-plan.spec.ts` (172, 5,091, 1,766, the amounts and the shipment count come from `expected/`); the order is worked from the five kinds' files and `decision-order` is not read; the reset test checks orders, marks, the pack list's entry (the log), `CompareFigures` and the fresh list and strip.
- Test files created or changed by QA: none. Run: `bash ci/tests/python-unit.test.sh` rc 0 (1843 tests), `bash ci/static-checks.sh` rc 0.

**Code review 1 (2026-12-13; the tree byte-identical to the patched state after each run).**
- mutation: `OcuDocket.Api.Log` serves a screen entry's by-line from `log.by.api` (the channel `$Case` maps "screen" to "api"; a scratch copy loaded into the throwaway stack only, the repository file untouched) -> full-plan test 2 red at the log's by-lines (expected the catalog's `log.by.screen` filled with the account's full name, received "By Sam. Channel: API." four times). The test's closing `reset.sh` restored the saved copy, and UJ-1 alone then passed again (51 s). This is AC 4's by-line line now: since the by-line is no longer typed (AD-22, it is not Fixed), a catalog-only rewording of `log.by.screen` no longer turns the browser test red.
- Re-run after the patches: `full-plan.spec.ts` alone on a fresh stack `cr263` (`ci/stack.sh up --env 'OCUDOCKET_STEPS=1 2a 3'`, working tree): 4 passed, none skipped, `full_plan_seconds=121`. Stack down; `docker compose ls -a | grep ocd-epic-26` empty.
- `cd python && python3.12 -B -m unittest tests.test_readme_chase_overdue_shipments tests.test_short_today_catalog tests.test_chase_overdue_shipments tests.test_readme_short_today`: 70 OK. `ci/readme.py check` rc 0, `ci/catalogs.py check` ok, `ci/tests/readme.test.sh`, `ci/tests/shippable-readme.test.sh` and `ci/tests/catalogs.test.sh` rc 0.
- F-14: `bash ci/tests/python-unit.test.sh` rc 0 (1843 tests, none FAIL or ERROR; log `<tmp>/claude-501/s/808540221120/scratchpad/e26/e26-cr263-unit.log`); `bash ci/static-checks.sh` rc 0 (45 PASS).

**QA, rework 1 ([CI] item, GONE OPTION; 2026-12-14; stack `e26-qa263`, steps `1 2a 3`, from the clean tree at `16915523`; no test file added or changed).**
- Condition (4): the four full-plan tests in file order 4 passed, none skipped, `full_plan_seconds=123`; then each alone in reverse order on the same stack: GONE OPTION 17, GUIDE ORDER 53, UJ-1 52, FRESH LIST 1, each passed. GONE OPTION also passed alone with the stack's one container at 0.3 CPUs (`full_plan_seconds=42`).
- Condition (1), reproduction checked by QA: the pre-fix test (`git show 208eaf07:web/browser/full-plan.spec.ts`, run from a scratch spec file that was removed after) failed under the same 0.3 CPU limit at its old line 684 (expected 0, received 1; the locator resolved to 2 elements, then 1), so the implement stage's reproduction holds; the cause (the shell's notice counted page-wide while the reads are held) stays as the implement stage read it from `frame.ts`.
- Condition (2), in the Planner's order: after Try again the notice in the decision's option area (`ocu-option-block ocu-failure-notice`) is gone, 30 s, followed by the option, radio and name counts, 30 s; the status route is released AFTER the press, not before (the lead's ruling U-256, keep). Every earlier GONE OPTION assertion stands (400 `invalid-request`, the notice and its two sentences and the button text, no Approve, no approve notice, press count, log count, no order, decision open, offered ids = the first read's but the cautious one).
- mutation: the Try again press removed from the test -> GONE OPTION red at "Try again leaves no failure notice in the decision's option area" (expected 0, received 1; 44.7 s). (QA) Reverted by copy; the file's sha256 is identical to its start (8a732f09...) and `git status --short` is empty.
- mutation: the mid-test `releaseStatus()` dropped -> green on a fast stack (the shell's notice is not drawn when the reads were held for under about 6 s), red at "with the status answering, no failure notice stands on the screen" (expected 0, received 1) with the container at 0.3 CPUs. (QA) So the release and the page-wide check bite only under load, as the check is for; Try again's own effect is pinned by the first mutation. Reverted by copy, sha256 identical.
- `node tools/lint-screen.mjs` rc 0; `bash ci/static-checks.sh` rc 0. Stack down; `docker compose ls -a | grep ocd-epic-26` empty.

**Code review 2 (rework 1 re-review, 2026-12-14).** Throwaway stacks `e26-cr263`, then `e26-cr263b`; steps `1 2a 3`; built from the working tree. CPU limits were set with `docker update` on the stack's one container only. Each mutation and the probe was applied to `web/browser/full-plan.spec.ts`, run as GONE OPTION alone, then reverted from a byte copy (`cmp` identical).
- Load check before the patches (HEAD `63f8a514`, stack at 0.3 CPU): the four tests in file order passed, `full_plan_seconds=348`. UJ-1 took 2.4 min, with `guide_route_approve_seconds=15.5` against its 20 s bound. The hosted run took 208 s.
- mutation: (review) the decision's re-read aborted at Try again (`page.route` on `/v1/decisions/<uid>` -> abort, before the click) -> the option-area check passes, since nothing is drawn, and GONE OPTION goes red at the option-block count (expected 2, received 0, 30 s).
- mutation: (review) the click and the four checks before the new Approve check removed -> red at "Try again drops the press: Approve stands in the selected block" (expected 1, received 0, 30 s).
- mutation: (review) the mid-test `releaseStatus()` removed -> red at the status-answer wait (`page.waitForResponse` timeout 30 s) at full CPU.
- probe: (review; the deviation's evidence, not a test) the reads released first, with no click -> the decision reloaded 85 ms after the release. After 10 s: 0 failure notices, 0 Try again, 0 Approve, 2 blocks; then red at the Approve check (received 0).
- Condition (4) after the patches, fresh stack `e26-cr263b`:
  - the four tests in file order: 4 passed, none skipped, `full_plan_seconds=122`;
  - each alone in reverse file order: GONE OPTION 17, GUIDE ORDER 53, UJ-1 51, FRESH LIST 1, each passed;
  - GONE OPTION alone at 0.3 CPU passed (28 s).
  - Both stacks down; `docker compose ls -a | grep ocd-epic-26` empty.
- F-14: `bash ci/static-checks.sh` rc 0 (45 PASS); `node tools/lint-screen.mjs` rc 0; `bash ci/tests/python-unit.test.sh` rc 0 (1852 tests, none FAIL or ERROR).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** DW-653: both overdue cells, the contract example and `Row` description, README 56's definition and its dataset name (Candy Canes (12 ct)) and every pin now read "at least as long as the longest delivery on record". A-3: a pack-list cell with an empty served text gets class `empty` and is not drawn in the stacked form. F-8: `mcp-approve.spec.ts` picks the leave-as-is option by its label. New `web/browser/full-plan.spec.ts` (four tests: FRESH LIST and STRIP, UJ-1 with the real pack list and the reset, GUIDE ORDER, GONE OPTION, R-10 reading A), wired into `ci/install-tier/log.sh` on a second stack with steps `1 2a 3`.

**Files changed.** `src/OcuDocket/Text/{ShortToday,ChaseOverdueShipments}.cls` (the two cells); `src/OcuDocket/Test/Flow/ChaseOverdueShipmentsListTest.cls`, `python/tests/{test_short_today_catalog,test_chase_overdue_shipments,test_readme_chase_overdue_shipments}.py`, `ci/tier3/chase-overdue-shipments.test.sh`, `ci/tests/contract-step-3.test.sh` (pins); `contract/decisions.json`; `docs/readme/56-chase-overdue-shipments.md`; `web/src/app/log/pack-list.component.{html,css,ts}` and `pack-list.spec.ts`; `web/browser/mcp-approve.spec.ts`; `web/browser/full-plan.spec.ts` (new); `ci/install-tier/log.sh`. Footprint extensions as listed in Design Notes (none held).

**Review (implement stage).** 29 findings across the layers: 6 patched (three Verification gaps closed with new mutation runs and one new table-form check, `productState` digit guard, a dead assertion removed, the either-order run), 0 deferred, 23 rejected with reasons in the Review Triage Log. Follow-up review recommended: false (3 medium patches, all test-side; none high).

**Code review 1 (2026-12-13; supersedes the implement-stage review count and residual risks).** 16 root-cause entries from 41 rows: high 2, medium 3, low 11. Patched in the review (10): the UJ-1 by-line is now the catalog's `log.by.screen` with the full name, not a typed sentence (high, AD-22: the line is not Fixed); structural counts are derived, not typed (the options left, the log entries); GUIDE ORDER settles only by leave-as-is; GONE OPTION requires the recompute and reconcile `applied`; `approvePlain` waits `PRESS_LIMIT_MS`; two assertions that could not fail were deleted; UJ-1 now checks the log's choices, the notices' sentences and the Confirm effect line, and lets no 409 through; README 56 quotes its definition marker; the README name test catches "candy-cane". Deferred (5): DW-731 (`log.sh` is now held, contended with Epic 33's `1c246b98`: header text conflict at the second merge; escalated), DW-732 (`log.sh` does not check that the first stack is gone; held, escalated), DW-733 (the same non-Fixed by-line pin in `decision-log.spec.ts`; high, routed to the burn-down), DW-707 occurrence (UJ-1 uses `approve`'s 10 s notice limit), DW-734 (`confirmJob` copy; wontfix-accepted). 19 rejected (the review's Rejected list). No unresolved in-story high or medium. Files the review changed: `web/browser/full-plan.spec.ts`, `docs/readme/56-chase-overdue-shipments.md`, `python/tests/test_readme_chase_overdue_shipments.py` (and this spec).

**Measured.** No figure differed from the files. `full_plan_seconds=121` to `144` on a stack from the working tree (the `--log` run is the lead's); `chase_overdue_seconds=164`, `mcp_approve_seconds=183`.

**Verification performed.** python-unit 1843 tests OK; `ci/static-checks.sh` rc 0; every `ci/tests/*.test.sh` rc 0 (73 scripts, each its own process; skipped: `web.test.sh` (npm, ran `npm test` instead: 288 node tests and 1077 Angular tests pass), `linux-static.test.sh` (docker), `python-unit.test.sh` (run separately)); the loop commands (147 unit tests, catalogs, readme, contract-step-3, catalogs, contract, the old-words grep: only `KeyCellTest.cls` and the handoff doc); `ng test` for `pack-list.spec.ts` 12 passed; `lint-screen` and `node --test tools/` pass; `full-plan.spec.ts` 4 passed on stack `fp263` (and each alone in reverse order); `OcuDocket.Test.Flow.ChaseOverdueShipmentsListTest` 3 of 3 on a fresh stack; `ci/tier3/chase-overdue-shipments.test.sh` `chase_overdue_fails=0`; `ci/tier3/mcp-approve.test.sh` 3 passed, `mcp_approve_fails=0`; gallery `components/pack-list.spec.ts` 12 passed. Held-file diff empty; `expected/`, the engine, `Api` and `Flow` diffs empty; no stack left.

**Residual risks (after code review 1).** (1) `ci/install-tier/log.sh` is now held (DW-731): the 26.3 edit predates the hold, and its doc header conflicts as text with Epic 33's `1c246b98` at the second merge; the orchestrator rules. (2) The `log.sh` block has never run end to end with `--from <release tree>`; the full `--log` run and its hosted time are the lead's (`full_plan_seconds=121` locally, plus one install of about 2 to 2.5 min). If its first `down` fails, the second stack starts beside the first (DW-732). (3) UJ-1 presses stop buying through `guide-route.ts` `approve`, whose 10 s notice limit fails on hosted runners (DW-707), so the hosted `--log` run can meet that flake in test 2. (4) Only the UX-DR154 Fixed strings ("5 decisions", the as-of line) are typed in the browser spec; the by-line now follows the catalog, so a catalog rewording of it is caught by the catalog tests, not by this spec.

### Rework 1 (2026-12-14, trigger: hosted CI; covers this pass and its re-review, code review 2)

Status: done
Blocking condition: none

**Summary.**
- The failure: hosted run 49276244093 failed GONE OPTION at its page-wide check after "Try again".
- Reproduced locally at 0.3 CPU before the fix, by the implement stage and again by QA.
- The cause, read from `frame.ts`:
  - while the test holds the status reads, the read under way passes the 4 s limit and is counted once at each later 2 s poll;
  - after two counts, about 6 to 8 s, the shell draws its own `ocu-failure-notice` beside the block's;
  - Try again removes only the block's notice.
- The fix: the fix and the review's patches change only `web/browser/full-plan.spec.ts`.
  - Try again is pressed while the reads are held. This is U-256, the lead's veto ruling; reversing it is the Planner's call.
  - Then, all at 30 s while the reads are still held: the decision's option area holds no notice; the blocks, radios and names are the re-read's; and Approve stands in the selected block (added by the review).
  - Then the reads are released, a 200 status answer is awaited (added by the review), and no failure notice stands anywhere on the page.
  - Every assertion before Try again is unchanged.

**Why not release first (measured in the review).**
- Released before Try again, the screen reloads the decision by itself within 85 ms.
- The pressed block goes, and its notice and Try again go with it. Try again then has nothing to prove.
- The press is not dropped: no block offers Approve (0 after 10 s), because only `retry` clears the press (`approve-press.ts`, held).
- This cannot be reached on the supplied data, and it is outside this story. It is for the lead to route.
- It bears on U-256's premise, "what a real user's retry meets".

**Proof.**
- Fresh stack `e26-cr263b`, after the review's patches:
  - four tests in file order: 4 passed, `full_plan_seconds=122`;
  - each alone in reverse order passed: 17, 53, 51 and 1 s;
  - GONE OPTION alone at 0.3 CPU: passed, 28 s.
- The four unpatched tests at 0.3 CPU: all passed, 348 s, against 208 s hosted.
- The file holds no other held route and no other page-wide notice count.
- Mutations (Verification):
  - the Try again press removed: red at the option-area check;
  - the re-read aborted: red at the block count;
  - the press kept (no Try again): red at the Approve check;
  - the release dropped: red at the status-answer wait.
- Checks: python-unit rc 0 (1852 tests), `ci/static-checks.sh` rc 0, lint-screen rc 0. No stack left.

**Review.**
- Implement stage: 13 findings, 3 patched.
- Code review 2: 19 rows grouped into 13 entries (high 0, medium 0, low 12, false 1).
  - 3 patched in `web/browser/full-plan.spec.ts`;
  - 2 closed in the pass (a mutation and a probe, both recorded);
  - 1 noted for the lead (above);
  - 7 rejected.
  - No ledger entry.
- Residual risk: the second hosted `--log` run is still the only check of hosted timing.
