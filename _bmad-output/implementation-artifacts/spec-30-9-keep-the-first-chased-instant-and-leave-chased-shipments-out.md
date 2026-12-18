---
title: 'Story 30.9: Keep the first chased instant and leave chased shipments out of short today'
type: 'bugfix'
created: '2026-12-14'
status: 'done'
baseline_revision: 'ce34d5fcdf50e0dee796772ff78f0d17c1f55946'
baseline_commit: 'ce34d5fcdf50e0dee796772ff78f0d17c1f55946'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Short today's plan sets `ocuChasedTime` to `@now` on every overdue shipment of its part, chased or not, so a short today Approve after the chase job's Confirm moves each chased instant to its own time, and its option's `chased` count and result sentence ("N shipments are marked as chased.") count shipments that were already chased (DW-764, Epic 26 retro F-1). Separately, the overdue cell is "At least ..." in short today's rows but "at least ..." in the chase job's rows and in the contract example, and tier 3 hides it with `.lower()` (retro F-8).

**Approach:** Short today asks the chase job's one reader of the mark (`chase_overdue_shipments.chased_times`: a non-empty ChasedTime is chased) and chases only overdue shipments of the part that are not chased yet. Its plan, the option's `chased` count (and so the result sentence) and the `chased.*` figures use that set; the rows and the `overdue.*` figures stay as they are. The chase job's overdue cell, the contract example and the README 56 definition take short today's casing, and tier 3 compares the cell exactly.

## Boundaries & Constraints

**Always:** The "already chased" test is the chase job's own (`chased_times`, any non-empty ChasedTime; F-3 accepted), so the job and short today never disagree. On a fresh install (no mark) every served value and every figure is the same as today: no file under `expected/` changes. The overdue cell's words stay the same; only the first letter of the chase job's cell and of the contract copies changes. Red first (Rule 19): the new tier 1 tests are seen red on today's `short_today.py` before the fix, and the new tier 3 step is seen red on today's code once. Every `mutation:` line is recorded. Unit and tier 2 classes run on ONE throwaway `ci/stack.sh` stack (`e309`), one class per call; the tier 3 script runs on its own stack with nothing else of this lane up; never on slot C.

**Never:** Edit a held file (`~/git/contests/contest-50/OcuDocket/.worktrees/.coordination/epic-30-prompts/held-files.txt`; for this story notably `docs/readme/38-short-today.md`, `python/tests/test_readme_short_today.py`, `expected/second/**`, `contract/codes.json`, `ci/readme.py`, `ci/seams.txt`, `.github/workflows/ci.yml`), any file under `expected/`, planning artifacts or `README.md`. No new catalog key and no new public sentence (the 0 case uses today's pattern). No change to `chase_overdue_shipments.py`'s behavior, to `items.py`, to the engine or to `web/`. Do not touch Stories 30.8 or 30.10 (DW-751, DW-765 to DW-767). Never "undo" in any text.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Fresh install (no mark) | supplied tables, Dec 11 / Dec 14; no ChasedTime | plan, `chased` param, result sentence and every figure exactly as today (Dec 11: 1 set op; `chased.*` = `overdue.*`) | — |
| Chase first, every overdue shipment of the part chased (DW-764) | the job's Confirm marked all listed shipments, then short today Approve (either option) | plan holds no set op, only the pack list; `chased` count 0; sentence ends "0 shipments are marked as chased."; every mark keeps the Confirm's instant; the row still shows the overdue cell and `chasedAt` | executor runs a plan with 0 ops and a record, as `ShortTodayPlanTest` record-only already proves |
| Some chased (DW-764) | Dec 14, one of the part's 4 overdue shipments carries a mark | plan sets `@now` on the other 3 only, in row order; `chased.shipments` = `overdue.shipments` - 1; `chased.units` = `overdue.units` - that shipment's units of the part; `overdue.*` unchanged | — |
| Mark that is not an instant | ChasedTime "yesterday" on an overdue shipment of the part | left out of plan and count (the job's test); its row serves no `chasedAt` (as today) | — |
| Overdue cell (F-8) | any overdue row of either list; contract example `shipments-on-the-way` | text "At least as long as the longest delivery on record" in both lists and in the example (text and value) | — |

</intent-contract>

## Code Map

- `python/ocudocket/kinds/short_today.py:39-41,47-48` -- module doc: the operations and `chased.*` figures; restate as "overdue and not chased yet". `:58` already imports `chase_overdue_shipments`. `:132-154` `_shipments` (one per part, has `tables`). `:209-237` `_rows` reads `chased_times` once for `chasedAt` (keep). `:240-243` `_overdue` (rows and `overdue.*`: keep). `:246-249` `_option` `chased` = `len(_overdue(one))`. `:360-362` plan ops over `_overdue`. `:380,395-398` figures `overdue.*` and `chased.*`.
- `python/ocudocket/jobs/chase_overdue_shipments.py:72-80` -- `chased_times(tables)` (public, the one reader of the mark; `_chased` is its private set), `:25-26` doc "a kind that serves a shipment's chased time asks it" (extend to "or leaves a chased shipment out"). `:30` cell key `row.overdue`. Behavior unchanged.
- `python/ocudocket_io/tables.py:7-9,18,49` -- ChasedTime is OPTIONAL: dataset CSVs (supplied and second) carry none, so the CSV reader and a fresh install give "" for every shipment: the expected-figure argument.
- `src/OcuDocket/Flow/Approve.cls:82-86` -- the answer's sentence is `Shape.ResultSentence` over the STORED record's params (from the last recompute), read before `Execute`; the Confirm's own recompute refreshes short today's stored params (CandidateWriter updates open records). `Shape.cls:361-393`. `Text/Formatter.cls:38-41` `Count`: 0 renders "0 " + plural, so `chased` 0 gives "0 shipments are marked as chased." (today's pattern for a part with no overdue shipment).
- `src/OcuDocket/Text/ShortToday.cls:1-7` class doc (result = how many shipments are marked: say "this Approve marks"), `:40,47` the two `result` sentences (unchanged), `:55` `short-today.row.overdue` "At least ..." (unchanged). `src/OcuDocket/Text/ChaseOverdueShipments.cls:30` `row.overdue` "at least ..." -> "At least ...".
- `contract/decisions.json:720-721` -- example `shipments-on-the-way` cell text and value; `:1366` `Row` description quotes the cell; both -> "At least ...". Only `Row.required` is a seam (`ci/signature.py:293`).
- `docs/readme/56-chase-overdue-shipments.md:5` -- definition marker `chase-overdue-shipments.row.overdue` (compared exactly with the catalog by `ci/readme.py`); text -> "At least ...". Not held.
- Pins of the old casing (git grep -i, all NOT held): `python/tests/test_chase_overdue_shipments.py:554`, `src/OcuDocket/Test/Flow/ChaseOverdueShipmentsListTest.cls:65,67`, `ci/tests/contract-step-3.test.sh:179,184,285` (pin, description pin, mutant's edit literal), `ci/tier3/chase-overdue-shipments.test.sh:265` (`.lower()`). Already "At least": `python/tests/test_short_today_catalog.py:218`. Prose copies that are not the cell and stay: `chase-overdue-shipments.issue.text`, `docs/readme/38-short-today.md:22` (held), `docs/readme/58-warehouse-kpis.md:41`, `deliveries.py`, `BI/SupplyShipments.cls`, `Ops/OverdueShipmentsKpi.cls`, `Text/Warehouse.cls:43`. `src/OcuDocket/Test/Flow/KeyCellTest.cls:22` is a test key with other words. No copy in `web/`.
- `python/tests/test_short_today_chased_rows.py:20-26` -- `marked(uids, value)`: the sibling helper for marked tables (import it, Rule 2); `MARK` from `test_chase_overdue_shipments.py:37`. `python/tests/test_short_today_chase.py:23-48` -- `listed`, `flagged(as_of, data)` (overdue uids in row order), `FRIDAY`/`MONDAY` uids. `test_short_today_plan.py:31-40` -- `planned`, `OPTIONS`. `test_short_today.py:49-58` -- `named`, `candidate`, `the_part`, `context`, `tables`.
- `ci/tier3/chase-overdue-shipments.test.sh` -- the sibling to extend: header checks list `:11-25`; check 7 `:253-275` (short today's rows after the Confirm; keeps `entry_at`, `found`, `short_uid`, `$scratch/catalog.json`); check 8 restore `:277`; check 9 by-revenue approve `:306-345` (settled poll, `approvedAt`). `marks()` `:114-120`.
- Unchanged, run once: `src/OcuDocket/Test/Flow/ShortTodayPlanTest.cls:271-292,408-423` (unmarked stack; record-only oldest-first proves a 0-op plan), `ShortTodayChaseTest.cls`, `ChaseOverdueShipmentsListTest.cls`, `OcuDocket.Test.Ops.FigureGateTest`, `OcuDocket.Test.Text.CatalogTest`.

## Tasks & Acceptance

**Execution:**
1. New `python/tests/test_short_today_chased_first.py` (tier 1, CSV reader, imports `marked`, `flagged`, `planned`, `named`, `candidate`, `OPTIONS`; no figure copied, uids from `flagged`) -- red first, before any product change: (a) Dec 11, the part's one overdue shipment marked `MARK`: for each option `planned(...)["operations"] == []`, the option's `params.chased.count == 0`, `figures` gives `chased.shipments` 0 and `chased.units` 0 while `overdue.*` equal `named(...)`, and the marked row still holds the overdue key and `chasedAt == MARK`; (b) Dec 14, the first of `flagged` marked: the operations' uids are the other flagged uids in row order, `chased.count` and `chased.shipments` = `named("overdue.shipments") - 1`, `chased.units` = `named("overdue.units")` minus its units of the part (from `short_today._shipments`); (c) Dec 11, mark "yesterday" (not an instant): left out of the plan and the count, as `chase_overdue_shipments.figures` leaves it out of `listed.order`; (d) Dec 11 unmarked: every op and the count as `flagged` and `named("chased.shipments")` say. Run it; (a)-(c) red, (d) green; record `red-first:` -- DW-764, Rule 19.
2. `ci/tier3/chase-overdue-shipments.test.sh` -- new check "chase first" between check 7 and the reset (renumber 8-9 to 9-10; header list and messages): POST `/v1/decisions/$short_uid/approve` `{"optionId":"oldest-first","amountShown":null}` -> 200 `applied`; the settled decision (poll as check 9) validates `getDecision`; `marks` reads exactly as `found` of check 5 (the job's listed shipments, each at `entry_at`, SQL and data API); the answer's sentence ends with "<n> <short-today.chased.one|many> marked as chased.", n = overdue rows of `short-rows.json` that lack `chasedAt` (0 here: no literal); check 7's comparison becomes exact against the literal "At least as long as the longest delivery on record" (no `.lower()`). Run it once on today's product code (step new, fix not yet in): red only at the new check; record `red-first:` -- DW-764.
3. `python/ocudocket/kinds/short_today.py` -- `_shipments` marks each shipment `chased` from `chase_overdue_shipments.chased_times(tables)` (`uid in chased_times`); a new `_to_chase(one)` = `_overdue(one)` without the chased ones; `_option`'s `chased`, `plan`'s operations and figures `chased.shipments`/`chased.units` use `_to_chase`; `_rows` and `overdue.*` keep `_overdue`; module doc (`:39-41`, `:47-48`) says so -- DW-764.
4. `python/ocudocket/jobs/chase_overdue_shipments.py:25-26` -- doc only: short today also asks `chased_times` to leave a chased shipment out. `src/OcuDocket/Text/ShortToday.cls:1-7` -- doc only: the result counts the shipments this Approve marks.
5. `src/OcuDocket/Text/ChaseOverdueShipments.cls:30` -- "At least as long as the longest delivery on record"; `contract/decisions.json:720-721` and the `Row` description quote at `:1366` -- same text; `docs/readme/56-chase-overdue-shipments.md:5` -- the definition's text the same -- F-8.
6. Pins of the old casing: `python/tests/test_chase_overdue_shipments.py:554`, `src/OcuDocket/Test/Flow/ChaseOverdueShipmentsListTest.cls:65,67` (literal and message), `ci/tests/contract-step-3.test.sh:179,184,285` -> "At least ..."; then `git grep -n -i 'at least as long as the longest delivery on record'` shows the lowercase form only in the prose copies the Code Map names -- F-8.
7. Run Verification; record every `mutation:` line and the expected-figure finding; list footprint extensions.

**Acceptance Criteria:**
- Given a shipment of the part already chased by the chase job's Confirm, when a later short today Approve runs (either option), then it sets no chased time on that shipment, its instant stays the Confirm's, and the option's count and the answer's sentence name only shipments this Approve marks (DW-764; tier 1 task 1, tier 3 task 2).
- Given a fresh install of either dataset, when the figures are worked, then every `expected/` figure is unchanged (`chased.*` = `overdue.*` with no mark), the install's figure comparison passes with step 3 on, and `git diff --stat -- expected` is empty.
- Given the overdue cell, when shown in short today's rows, the chase job's rows or the contract example, then it reads "At least as long as the longest delivery on record" in each, and tier 3 compares it exactly (F-8).
- Given the whole tree, when the Verification commands run, then each passes (tier 2's `MoveSuppliersPlanTest` red is inherited, U-249, and not run).

### Review Findings

Code review 2026-12-14 (stage code-review, tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor all ran, none failed). 22 raw findings: 0 decision-needed, 9 patch entries (all low, fix-risk low, in-story or in-epic, spec-clear), 0 defer, 9 rejected entries. Binding questions: DW-764 holds in both orders and for both options, and "already chased" is `chased_times` alone (one reader, Rule 2). No `expected/` file changed. The second dataset was reasoned from `OCD-epic21:data/second/supplyShipments.csv`, which has no ChasedTime header, so `chased.*` = `overdue.*` = 0 there. F-8 holds in both lists, the contract example, `Row` and README 56, and no held file was touched. The served 0 sentence ("... 0 shipments are marked as chased.", tier 3 run `ocd-e262-chase.wS1Dok/p-first.json`) is true. Tier 3 check 8 is hermetic: it runs before the reset, and check 10 fails loudly if the decision is not reopened.

- [x] [Review][Patch] `NotAnInstantTest` runs on Dec 11, where the part has one overdue shipment, so its plan check compares `[]` with `[]` and cannot tell "leave the marked one out" from "chase nothing"; move it to Dec 14 (4 overdue) with a guard [python/tests/test_short_today_chased_first.py:139]
- [x] [Review][Patch] `NotAnInstantTest` is named "as the job leaves it out" but never asserts the job's side; assert the chase job's `listed.order` leaves the same shipment out on the same tables (task 1 (c), Rule 2: the two lists never disagree) [python/tests/test_short_today_chased_first.py:142]
- [x] [Review][Patch] Doc lines this diff made over-long or ragged (the module wraps at about 132): `short_today.py:50` (175), `chase_overdue_shipments.py:25-28`, `ShortToday.cls:6` (161), `test_short_today_chased_first.py:85,132` [python/ocudocket/kinds/short_today.py:50]
- [x] [Review][Patch] Three sibling test docs state the old rule as the decision's rule ("the chase ... is the set of shipments its rows flag overdue"); now true only with no shipment chased yet, which is what they test [python/tests/test_short_today_chase.py:1, python/tests/test_short_today_plan.py:3, src/OcuDocket/Test/Flow/ShortTodayChaseTest.cls:1]
- [x] [Review][Patch] QA's "AC 1 sentence" `mutation:` line says the 3 new sentence tests went red; only 2 can (the no-mark one is the same with or without the mutation): rerun and correct, and pin the no-mark sentence test with its own mutation [spec ## Verification]
- [x] [Review][Patch] `ResultSentenceTest`'s 0-case has no guard of its own that the part has an overdue shipment (an empty `flagged` would also say "0 shipments"); the guard sits in another class [python/tests/test_short_today_chased_first.py:120]
- [x] [Review][Patch] `ResultSentenceTest`'s docstring narrates where the test came from ("QA: ...", Rule 14); state what it pins [python/tests/test_short_today_chased_first.py:106]
- [x] [Review][Patch] AC 3's "tier 3 compares it exactly" has no recorded red run; demonstrate it on served rows without a new tier 3 run and record the line [ci/tier3/chase-overdue-shipments.test.sh:267]
- [x] [Review][Patch] No recorded mutation on the README 56 side of the definition pin (only the catalog side was mutated); run it and record the line [docs/readme/56-chase-overdue-shipments.md:5]

**Rejected:**
- `low` (wontfix-theoretical, edge+blind) The answer's sentence is the stored record's (`Shape.ResultSentence`), the plan is live, and the `chased` count now depends on the marks. If the recompute after a Confirm fails, the sentence could count a shipment the plan no longer marks. It is not reachable in normal flow: Confirm and Approve recompute in the request (`Confirm.cls:88`, `Approve.cls:106`), every feed recomputes (`Feed.cls:79`), and AD-4 makes the answer the candidate's stated effect. Taking the live count would add a branch against AD-4. Ledgered as DW-780 (`wontfix-theoretical`, reopen probe in its note).
- `false` (edge) The commit subject "leave chased shipments out of short today" against rows that keep them. The epics AC defines "out" as the plan and the count, and Design Notes (b) keeps the rows and `overdue.*`.
- `false` (acceptance) `ResultSentenceTest` pins the literal sentence. The sibling catalog tests pin sentences literally (`test_short_today_catalog.py:173-189`), and the AC names this public sentence. `%d` without digit grouping is unreachable: the counts are 1 and 4.
- `false` (acceptance) The by-revenue 0-op Approve is not run on an instance. `Approve.Run` applies a plan that has a record through `Action.Execute` whatever the option (`nothing` is 0 when the record is an object), and `Execute` has no branch on the option. Tier 3 check 8 ran the same path with 0 ops.
- `low` (acceptance+blind) The Auto Run Result says python-unit was "1861 OK twice" and "tier 1 167". The fix would edit the spec. This review's own F-14 runs are recorded in its Decisions.
- `low` (acceptance) README 38 line 22 is now untrue in the chase-first order. The file is held and the fix is already DW-778, routed to Story 30.1, so it is not re-filed. The release must not ship before 30.1 lands.
- `low` (blind) Check 9 does not assert that short today is open again. Check 10 fails loudly if it is not (it prints the Approve's 409 `not-open` body), and an extra condition would cost a tier 3 rerun.
- `low` (blind) The spec's Code Map, Golden text and "Mutations to record" still predict that `ci/readme.py check` goes red. The fix would edit the spec, and the recorded run already says what happened. Its mutation sub-point is the README 56 patch above.
- `low` (blind) The cycle log records two `story_base` values for 30.9 (`1e4060f2` at the implement spawn, `6d46af39` at dev_complete). That is the lead's bookkeeping, reported to the lead, not edited here.

## Spec Change Log

## Review Triage Log

### 2026-12-14 — Review pass
- verdicts: 13 findings — high 0, medium 1, low 11, false 1, maybe-false 0
- findings:
  - `[low]` `[reject]` blind: `_rows` and `_shipments` both call `chased_times` — the spec keeps `_real_instant` for serving `chasedAt` only (Design Notes a); one extra dict read, no wrong output.
  - `[low]` `[reject]` blind and edge: a mark that is not an instant leaves the row without `chasedAt` but out of the plan — F-3, accepted in the spec (Design Notes a), pinned by test (c).
  - `[low]` `[reject]` blind and edge and intent-alignment: README 38 line 22 is stale after the fix — held file, recorded under Design Notes "Needs README change (held, routed to Story 30.1)".
  - `[low]` `[patch]` blind: over-long and stranded docstring lines — rewrapped in `chase_overdue_shipments.py` and `short_today.py`; test module docstring reworded.
  - `[low]` `[reject]` blind: tier 3 failure message shows little, and `marks` is read once after the poll — the settled poll runs first and the message names the marks and the sentence; not worth more branches.
  - `[low]` `[reject]` blind: no tier 2 test with a pre-chased shipment — the spec pins tier 1 plus tier 3 (task 1, 2); the instance path is covered by the tier 3 chase-first run.
  - `[low]` `[patch]` blind: test docstring unclear — reworded; the `figure()` recompute cost is negligible (tests run in about 1 s) and stays.
  - `[false]` `[reject]` edge: tier 3 expected count could differ from the Approve count on a non-instant mark — that script never writes a malformed mark, so the case is not reachable there.
  - `[medium]` `[patch]` verification-gap: tier 3 sentence conjunct never seen red — mutation run (`_option` count back to `_overdue`): tier 3 red at the sentence; `mutation:` line recorded.
  - `[low]` `[patch]` verification-gap: AC 3 mutations missing for `ShortToday.cls:55`, the `Row` description quote and the README definition pin — all three run and red; lines recorded; the spec line that named the wrong pin for the README definition is corrected.
  - `[low]` `[patch]` verification-gap: no non-vacuity guard in `EveryOverdueShipmentChasedTest.setUp` — assertions added that `flagged` is non-empty and equals `overdue.shipments`.
  - `[low]` `[reject]` verification-gap: the marked-row test has no mutation line — it guards unchanged behavior and was green on today's code by design; no AC rests on it.
  - `[low]` `[reject]` verification-gap: the tier 3 step could pass with an empty `found` — check 5 asserts the 18 marks and fails the run first.
  - intent-alignment layer (descriptive, 4 notes): diff implements R1 with R2 at the tier 3 level and C2; readings R3 (the stored option text after a Confirm) and the live partial-chase mix are not tested on the instance — the tier 3 step ran green with the sentence taken from the stored record after the Confirm, so R3 holds in the covered state; partial mix stays tier 1 (spec task 1). No finding.

## Design Notes

**Decided in-stage:**
- (a) *Already chased* = the chase job's test: `chased_times(tables)` holds the uid (any non-empty ChasedTime). One reader (Rule 2, extend, don't copy; Story 26.2 Decided 4); a malformed mark hides the shipment from both the job and short today's chase alike (F-3, accepted). `_real_instant` stays only for serving `chasedAt`.
- (b) `overdue.shipments`/`overdue.units` stay: they count the shipments whose rows show the overdue cell, and a chased shipment is still overdue and still shows that cell (the rows are unchanged). Only the plan, the `chased` param and `chased.*` change.
- (c) Every overdue shipment already chased: the sentence keeps today's pattern, `Formatter.Count` "0 shipments are", so "... 0 shipments are marked as chased." It is true, needs no new key, and is what a part with no overdue shipment already says. The plan then holds only the pack list; oldest-first is not "nothing changed" (it has a record), and by-revenue goes through the executor with 0 ops, as record-only oldest-first already does on a stack.
- (d) F-8 casing: "At least ..." in both lists. The other text cells of both lists start with a capital (supplier and product names; long dates "Monday, December 14, 2026" in short today), and the product's other phrase cells are sentence case ("Left out", "Set at install"). The words stay; the Fixed list quotes words, not position casing (precedent: Fixed "pack until expiry" is served "Pack until expiry" as a name). The `Row` description quotes the served cell, so it follows; its pin `contract-step-3.test.sh:184` follows.
- (e) Tier 3 step uses oldest-first (check 10, after the reset, already approves by-revenue), so the script covers both options; tier 1 covers both on marked tables. The new step comes before the reset, which restores every mark and the decision.
- (f) README 56 gains no sentence on the chase-first order; only its definition's casing changes. The short today behavior is README 38's (held, below).
- (g) Tier 3 time: one more Approve (~10-20 s). The tier 3 timeout pins are in held files (`ci.yml`); report `chase_overdue_seconds=` and do not edit them.

**Expected figures (binding check):** unchanged on both datasets. Every figure is worked on a fresh install or the CSV reader; ChasedTime is OPTIONAL in `tables.py` and no dataset file (supplied, or the second dataset's generator output) carries it, so `chased_times` is empty, `_to_chase == _overdue`, and `chased.*` keep their values (supplied: Dec 11 1/440, Dec 14 4/1,047). `expected/second/**` (held, Epic 21) is reasoned from the generator, not read. A repeat install over a used instance already compares the chase job's `listed.*` against marks (inference: pre-existing, not changed here). If any figure differs in Verification, HALT `blocked` `intent gap: expected figure change` with key, old, new.

**Golden text (public; veto window; no new string):**
- `chase-overdue-shipments.row.overdue`: "at least as long as the longest delivery on record" -> "At least as long as the longest delivery on record". Evidence: `ChaseOverdueShipments.cls:30`; matches short today's `ShortToday.cls:55` and its list's capitalized cells (`chase_overdue_shipments.py:148-161`).
- `contract/decisions.json:720-721` example cell and `:1366` `Row` description quote: same change. Evidence: what short today serves (`ShortToday.cls:55`, `short_today.py:227`).
- `docs/readme/56-chase-overdue-shipments.md:5` definition text: same change (it must equal the catalog entry, `ci/readme.py:40`).
- Behavior change in a served sentence, no wording change: after a chase, short today's result says "0 shipments are marked as chased." (or the newly marked count) where today it counted every overdue shipment. Evidence: `Formatter.cls:38-41`, `ShortToday.cls:40,47`.

**Needs README change (held, routed to Story 30.1):** `docs/readme/38-short-today.md:22` -- replace the line's first two sentences ("Approving either option also marks as chased ... The mark is the time of the approval.") with: "Approving either option also marks as chased each shipment on the way that carries the part, is overdue and is not chased yet. Overdue means on the way at least as long as the longest delivery on record, the same shipments its rows mark as overdue. The mark is the time of the approval. A shipment already chased, for example by the job "Chase overdue shipments", keeps the time it was first chased, and the approval does not count it." The rest of the line (from "As of Friday" on, its expected markers and figures) stays as it is; no figure is added. The phrases `test_readme_short_today.py:93-94` pins ("marks as chased each shipment on the way", "the same shipments its rows mark as overdue") are kept.

**Needs planning change (not blocking):** none required; EXPERIENCE.md, epics.md:695 (UX-DR154) and prd.md:502 quote the words in lowercase inside sentences, which the served text keeps.

**Governing ADs:** AD-1 (no clock in `plan`; `@now`), AD-3, AD-4 (the overdue set is the engine's; no new quantity), AD-11 (executor only; a plan with 0 ops and a record), AD-13 (one writer of `ocuChasedTime`), AD-15 (catalog words; the count rendered by the formatter), AD-22 (tiers; Fixed wording compared exactly), AD-23 (tier 3 on its own stack, step 3 by `--env`), AD-28 (contract example text only, no shape change). No AC contradicts an AD.

**Rule 2:** the plan extends `chase_overdue_shipments.chased_times` (no second reader); tests extend `test_short_today_chased_rows.marked` and `test_short_today_chase.flagged`; the tier 3 step extends `chase-overdue-shipments.test.sh` (its check 9 approve-and-poll pattern), no new script.

**Integration ACs:** no new service. Consumes: `chase_overdue_shipments.chased_times`, `deliveries.is_overdue` (through `_shipments`), `Shape.ResultSentence`, `Formatter.Count`, the executor. Consumed-by: the Approve answer and log entry (sentence), MCP approve (passes the sentence through), tier 3 chase-first step (real stack, real HTTP).

**Ledger inbox:** DW-764 addressed (tasks 1-3; AC 1). None declined. F-8 addressed (tasks 2, 5, 6; AC 3).

**Footprint extensions (planned, none held):** `python/ocudocket/jobs/chase_overdue_shipments.py` (doc only), `docs/readme/56-chase-overdue-shipments.md`, `python/tests/test_chase_overdue_shipments.py`, `src/OcuDocket/Test/Flow/ChaseOverdueShipmentsListTest.cls`, `ci/tests/contract-step-3.test.sh`, new `python/tests/test_short_today_chased_first.py`.

## Verification

**Setup:** `SCRATCH=<tmp>/claude-501/s/808540221120/scratchpad`; files there start with `e30-`. Every `ci/` call runs with `TMPDIR="$SCRATCH" OCD_STACK_ROOT="$SCRATCH/ocd-stacks"`. Each command is its own foreground call with `timeout: 600000`; a call the harness moves to the background is waited for, never started twice. One stack at a time: `docker compose ls -a | grep ocd-epic-30` prints nothing before any `up` and after the last `down`. A class run is `bash ~/git/contests/contest-50/OcuDocket/.worktrees/.coordination/epic-30-prompts/one.sh e309 <class>`; compare its passed count with the class's `Test` methods.

**Commands:**
1. (loop) Red first (task 1 only): `cd python && python3.12 -B -m unittest tests.test_short_today_chased_first > "$SCRATCH/e30-309-red.log" 2>&1; echo rc=$?` -- rc≠0, red only in (a)-(c).
2. (once) Red first (task 2 only, product unchanged): `OCD_TIER_ROOT="$PWD" bash ci/tier3/chase-overdue-shipments.test.sh > "$SCRATCH/e30-309-t3-red.log" 2>&1; echo rc=$?` -- `chase_overdue_fails=1`, the chase-first check only (mark moved to the approval, sentence "1 shipment is marked as chased.").
3. (loop) `cd python && python3.12 -B -m unittest tests.test_short_today_chased_first tests.test_short_today_chased_rows tests.test_short_today_chase tests.test_short_today_plan tests.test_short_today tests.test_short_today_catalog tests.test_chase_overdue_shipments tests.test_readme_chase_overdue_shipments` -- OK.
4. (loop, one per call) `python3 -I ci/catalogs.py check`; `bash ci/tests/catalogs.test.sh`; `python3 -I ci/contract.py check`; `bash ci/tests/contract-step-3.test.sh`; `python3 -I ci/readme.py check`; `bash ci/tests/wording-readme.test.sh` -- each exit 0.
5. (once) `cd python && python3.12 -B -m unittest tests.test_expected tests.test_reference_figures tests.test_items tests.test_plugins tests.test_recompute tests.test_readme_short_today` -- OK. Then `git diff --stat -- expected` -- empty.
6. (once) `bash ci/stack.sh up --name e309 > "$SCRATCH/e30-309-up.log" 2>&1; echo rc=$?`, then one per call: `one.sh e309 OcuDocket.Test.Text.CatalogTest`, `OcuDocket.Test.Flow.ChaseOverdueShipmentsListTest`, `OcuDocket.Test.Flow.ShortTodayPlanTest`, `OcuDocket.Test.Flow.ShortTodayChaseTest`, `OcuDocket.Test.Ops.FigureGateTest` -- every Test method passes; then `bash ci/stack.sh down --name e309` and the compose listing is empty.
7. (once, after the fix, nothing else up) `OCD_TIER_ROOT="$PWD" bash ci/tier3/chase-overdue-shipments.test.sh > "$SCRATCH/e30-309-t3.log" 2>&1; echo rc=$?` -- `chase_overdue_fails=0`; its install (steps `1 2a 3`) passed the figure comparison, which covers `short-today.part001.chased.*`; no `ocd-epic-30` project left.
8. (once) `bash ci/static-checks.sh > "$SCRATCH/e30-309-static.log" 2>&1; echo rc=$?` -- rc 0.
9. (once) `bash ci/tests/python-unit.test.sh > "$SCRATCH/e30-309-pyunit.log" 2>&1; echo rc=$?; grep -E '^(FAIL|ERROR):' "$SCRATCH/e30-309-pyunit.log"` -- rc 0, nothing (a "host cache has no verified ... .part" failure: rerun that module).
10. (once) `git diff --name-only | grep -xFf ~/git/contests/contest-50/OcuDocket/.worktrees/.coordination/epic-30-prompts/held-files.txt` -- empty.

**Mutations to record (Rule 19; restore with `cp` or `git checkout -- <file>`, then `git status --short` and `git diff --stat` unchanged):**
- AC 1 plan: `_to_chase` returns `_overdue(one)` -> task 1 (a)-(c) red; tier 3 chase-first check red (covered by command 2).
- AC 1 count: `_option`'s `chased` back to `len(_overdue(one))` -> task 1 count rows red.
- AC 1 figures/(b): `chased.*` from `_overdue` -> task 1 figure rows red; `overdue.*` from `_to_chase` -> task 1 "overdue figures unchanged" rows red.
- (a) the job's test: the filter keeps only `items._real_instant` marks -> task 1 (c) red.
- AC 2: `_shipments` sets `chased` true on every shipment (as if every one were marked) -> `tests.test_short_today` `test_every_figure_of_the_kind_equals_the_expected_file` red (`chased.*` 0 against the file: the figure guard pins the fresh-install values).
- AC 3: `ChaseOverdueShipments.cls:30` back to "at least" -> `test_chase_overdue_shipments` fixed-text test and `ci/readme.py check` red; the contract example back to "at least" -> `contract-step-3.test.sh` pin red; `ShortToday.cls:55` to "at least" -> tier 3 check 7 red (only if a tier 3 run is spent on it; else `test_short_today_catalog` red).

**Shared surfaces:** short today's plan, its `chased` option param and its `chased.*` figures (tier 1 short today tests, `ShortTodayPlanTest`, `ShortTodayChaseTest`, `ci/tier3/short-today.test.sh`, `web/browser/full-plan.spec.ts` UJ-1: all start with no mark, unchanged); the chase job's `row.overdue` text (`test_chase_overdue_shipments.py`, `ChaseOverdueShipmentsListTest`, README 56 definition, `ci/readme.py`); the contract example `shipments-on-the-way` and the `Row` description (`contract-step-3.test.sh`, `ci/contract.py`); the tier 3 script's check numbering. Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Recorded runs (Tasks 1 to 6, tier 1):**
- red-first: `python/tests/test_short_today_chased_first.py` on today's `short_today.py` (Verification command 1): rc=1, 9 tests, 12 failures, all in (a) every overdue shipment chased (plan held 1 set op, `chased` count 1, `chased.*` 1 against 0), (b) some chased (plan held all 4, count 4 against 3, `chased.*` 4 against 3) and (c) a mark that is not an instant (plan and count kept the shipment); (d) unmarked and the marked-row test green. Log `<tmp>/claude-501/s/808540221120/scratchpad/e30-309-red.log`. DW-764, Rule 19.
- red-first: `ci/tier3/chase-overdue-shipments.test.sh` on today's product code (command 2): rc=1, `chase_overdue_fails=1`, only the new "chase first" check failed (the mark of the chased shipment moved off the Confirm's instant after the oldest-first Approve); every other check passed. Log `<tmp>/claude-501/s/808540221120/scratchpad/e30-309-t3-red.log`. DW-764.
- green: command 3 after the fix: 167 tests OK (log `<tmp>/claude-501/s/808540221120/scratchpad/e30-309-green.log`).
- mutation: `_to_chase` returns `_overdue(one)` -> `test_short_today_chased_first` red, 12 failures (plan, count and figure rows). Log `<tmp>/claude-501/s/808540221120/scratchpad/e30-mut-plan.log`. Restored with `cp`.
- mutation: `_option`'s `chased` back to `len(_overdue(one))` -> 6 failures (count rows and the not-an-instant rows). Log `<tmp>/claude-501/s/808540221120/scratchpad/e30-mut-count.log`. Restored.
- mutation: `chased.shipments` from `overdue` -> 2 figure rows red (`e30-mut-figchased.log`); `chased.units` from `overdue` -> 2 red (`e30-mut-figunits.log`); `overdue.shipments` from `to_chase` -> 2 red (`e30-mut-figoverdue.log`); `overdue.units` from `to_chase` -> 2 red (`e30-mut-figoverdueunits.log`). Each restored.
- mutation: the job's test replaced by `items._real_instant` marks (`"chased": items._real_instant(marked.get(uid))`) -> (c) red, 2 failures (`e30-mut-realinstant.log`). Restored.
- mutation: `_shipments` sets `chased` true on every shipment -> `tests.test_short_today` `test_every_figure_of_the_kind_equals_the_expected_file` red in both as-of dates (`e30-mut-allchased.log`). Restored.
- finding: no expected figure changed in tier 1 (`git diff --stat -- expected` empty; unmarked `chased.*` equal the expected files for both dates, `NoMarkTest`). Held-file diff check: empty.
- footprint extensions made: as planned (`python/ocudocket/jobs/chase_overdue_shipments.py` doc only, `docs/readme/56-chase-overdue-shipments.md`, `python/tests/test_chase_overdue_shipments.py`, `src/OcuDocket/Test/Flow/ChaseOverdueShipmentsListTest.cls`, `ci/tests/contract-step-3.test.sh`, new `python/tests/test_short_today_chased_first.py`); none held. Commands 4 to 10 and the AC 3 mutations are left to the spawning agent.

- mutation (AC 3): `ChaseOverdueShipments.cls:30` back to "at least" -> `tests.test_chase_overdue_shipments` fixed-text test red (1 failure); `tests.test_readme_chase_overdue_shipments` (readme.py with step 3 on) red (1 failure); plain `ci/readme.py check` stays green on this checkout because its definition comparison is skipped while step 3 is off. The contract example (`decisions.json:720-721`) back to "at least" -> `contract-step-3.test.sh` pin "shipments-on-the-way holds the fixed overdue text cell" red. Both restored with `cp`; `git diff --stat` identical.
- mutation (AC 3, more): `ShortToday.cls:55` to "at least" -> `tests.test_short_today_catalog` red (1 failure); the `Row` description quote (`decisions.json:1366`) to "at least" -> `contract-step-3.test.sh` pin "the Row description names the date cell, the fixed text cell and chasedAt" red. Restored with `cp`.
- mutation (AC 1, tier 3 sentence): `_option`'s `chased` back to `len(_overdue(one))` with `_to_chase` kept in the plan -> tier 3 "chase first" check red (`chase_overdue_fails=1`, the answer's sentence ends "1 shipment is marked as chased." where the check wants "0 shipments are marked as chased."; log `e30-309-t3-mut.log`). Restored with `cp`; `git diff --stat` identical.
- green: commands 3 to 10: tier 1 (167, 228 tests OK; python-unit 1861 with the one host-cache `test_readers` failure from a concurrent fetch, its module rerun 12 OK), catalogs, contract, contract-step-3, readme, wording-readme, static checks rc 0; stack `e309`: CatalogTest 3, ChaseOverdueShipmentsListTest 3, ShortTodayPlanTest 8, ShortTodayChaseTest 2, FigureGateTest 3, all passed, stack down; tier 3 `chase-overdue-shipments.test.sh` rc 0, `chase_overdue_fails=0`, `chase_overdue_seconds=147`, new "chase first" check PASS (log `e30-309-t3.log`).
- finding: expected figures unchanged on both datasets (`git diff --stat -- expected` empty; install figure comparison in tier 3 passed). Second dataset: ChasedTime is not in the generator's output, so `chased_times` is empty and `chased.*` = `overdue.*` there too (reasoned, `expected/second/**` not read or edited). Held-file diff check: empty.

**QA (stage qa, 2026-12-14):**
- (QA) `python/tests/test_short_today_chased_first.py` extended (no new file): `ResultSentenceTest` (3 tests) renders each option's result sentence from the option's params over marked tables with the catalog words: every overdue shipment chased -> "... 0 shipments are marked as chased." (both options), some chased -> "(overdue.shipments - 1) shipments are marked as chased." (both options), no mark -> `chased.shipments`. This closes the gap that the 0 sentence was reached only by tier 3. The module is 12 tests, OK. Both options of AC 1 on marked tables were already covered by the `OPTIONS` loops.
- mutation (QA, AC 1 plan/count/figures): `_to_chase` returns `_overdue(one)` -> `test_short_today_chased_first` red, 16 failures (plan, count, figure, not-an-instant and sentence rows). Restored with `cp`.
- mutation (QA, AC 1 sentence; corrected in review): `_option`'s `chased` back to `len(_overdue(one))` -> 10 failures, 4 of them in 2 of the 3 sentence tests (`ResultSentenceTest` 0 and some-chased rows, 2 options each); the no-mark sentence test is the same with or without this mutation (its own line is under Review below). Restored.
- mutation (QA, AC 2): `_shipments` sets `chased` true on every shipment -> `tests.test_short_today` `test_every_figure_of_the_kind_equals_the_expected_file` red (2 dates). Restored.
- mutation (QA, AC 3): `ShortToday.cls` `short-today.row.overdue` to "at least" -> `tests.test_short_today_catalog` `test_the_facts_state_the_figures_of_the_files` red (1 failure). Restored with `cp`; `git diff --quiet` on both files against HEAD clean.
- green (QA): spec command 3 modules 170 tests OK; `ci/tests/catalogs.test.sh`, `ci/tests/contract-step-3.test.sh`, `ci/static-checks.sh` rc 0 (logs `e30-309-qa-*.log`). No ObjectScript class touched, so no stack was started; tier 3 not changed, not rerun. `git grep -i` of the old casing: lowercase only in the prose copies the Code Map names.

**Review (stage code-review, 2026-12-14):** the test changes are `NotAnInstantTest` (now on Dec 14, with a guard and the job's side asserted) and a guard on `ResultSentenceTest`'s 0 case. Each mutation was applied with a `cp` backup in the scratchpad and restored with `cp`. `git status --short` and `git diff --stat` were byte-identical before and after.
- mutation (review, AC 1 count and sentence): `_option`'s `chased` back to `len(_overdue(one))` -> `test_short_today_chased_first` red, 10 failures: the count rows (4), `NotAnInstantTest` (2), and the `ResultSentenceTest` 0 and some-chased rows (4). Log `e30-309cr-mut-count.log`.
- mutation (review, AC 2 and the no-mark sentence): `_shipments` sets `chased` true on every shipment -> 14 failures, including `test_with_no_mark_the_sentence_counts_every_overdue_shipment` (both options) and `NoMarkTest`. Log `e30-309cr-mut-allchased.log`.
- mutation (review, the job's test, short today side): `_shipments` marks `chased` only for `items._real_instant` marks -> `NotAnInstantTest` red, 2 failures (plan and count of both options, now on Dec 14 with 3 other overdue shipments). Log `e30-309cr-mut-realinstant.log`.
- mutation (review, the job's test, job side, Rule 2): `chase_overdue_shipments.chased_times` keeps only `items._real_instant` marks -> `NotAnInstantTest` red, 3 failures, including "unexpectedly found" for the job's `listed.order`. Log `e30-309cr-mut-jobreader.log`.
- mutation (review, AC 3, README 56 side): the definition text in `docs/readme/56-chase-overdue-shipments.md:5` back to "at least" -> `tests.test_readme_chase_overdue_shipments` red, 1 failure (`test_with_steps_0_1_2a_and_3_on_readme_py_reads_every_marker_...`). Log `e30-309cr-mut-readme56.log`.
- mutation (review, AC 3, "tier 3 compares it exactly"; an input mutation, so no tier 3 run was spent): check 7's Python, taken verbatim from `ci/tier3/chase-overdue-shipments.test.sh` (`e30-309cr-check7.py`), was run over the rows the green tier 3 run served (`ocd-e262-chase.wS1Dok/short-rows.json`) -> `ok`. The same rows with the overdue cell lowercased, which is what a lowercase `ShortToday.cls:55` would serve -> red, "1 rows carry chasedAt and 0 are overdue". The same green run's answer (`p-first.json`) reads "... 0 shipments are marked as chased."; the mutation run's (`ocd-e262-chase.RugJCO`) reads "... 1 shipment is marked as chased.".

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Short today's Approve now asks the chase job's one reader of the mark (`chased_times`) and chases only overdue shipments of the part that are not chased yet. Its plan, the option's `chased` count (and so the answer's sentence) and the `chased.*` figures use that set; rows and `overdue.*` are unchanged. The chase job's overdue cell, the contract example, the `Row` description and the README 56 definition now read "At least as long as the longest delivery on record", and tier 3 compares the cell exactly. No expected figure changed.

**Files changed.** `python/ocudocket/kinds/short_today.py` (the fix), `python/tests/test_short_today_chased_first.py` (new tier 1), `ci/tier3/chase-overdue-shipments.test.sh` (chase-first check, exact comparison), `src/OcuDocket/Text/ChaseOverdueShipments.cls`, `contract/decisions.json`, `docs/readme/56-chase-overdue-shipments.md`, `python/tests/test_chase_overdue_shipments.py`, `src/OcuDocket/Test/Flow/ChaseOverdueShipmentsListTest.cls`, `ci/tests/contract-step-3.test.sh` (casing pins), `python/ocudocket/jobs/chase_overdue_shipments.py` and `src/OcuDocket/Text/ShortToday.cls` (doc only).

**Review.** 5 patches (1 medium, 4 low), 0 deferred, rejected findings as logged above. `followup_review_recommended: false`.

**Verification.** Commands 1 to 10 passed (tier 1 167 and 228 OK, full python-unit 1861 OK twice, catalogs, contract, contract-step-3, readme, wording-readme and static checks rc 0; stack `e309` classes CatalogTest 3, ChaseOverdueShipmentsListTest 3, ShortTodayPlanTest 8, ShortTodayChaseTest 2, FigureGateTest 3 passed and the stack is down; tier 3 `chase_overdue_fails=0`, `chase_overdue_seconds=147`). Red-first and mutation lines are in `## Verification`. Held-file diff empty; `git diff --stat -- expected` empty.

**Residual risks.** `ci/readme.py check` does not compare the README 56 definition on a checkout with step 3 off (the tier 1 readme test does). Tier 3 now takes one more Approve; the `ci.yml` timeout pins are held and unchanged. Needs README change (held, routed to Story 30.1): `docs/readme/38-short-today.md:22`, as written under Design Notes.
