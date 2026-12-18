---
title: "Epic 21 burn-down: the second dataset's expected answers after Epic 26"
type: 'feature'
created: '2026-12-14'
status: 'done'
baseline_revision: 'aeb8dc8b405555110fa43c1d23a8c1797af75d88'
baseline_commit: 'aeb8dc8b405555110fa43c1d23a8c1797af75d88'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-21-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred:
  - summary: >-
      The first `--second` install-tier run of this story failed its browser check once (a 500 status in the task checks view); the identical rerun passed.
    evidence: |-
      First run: `FAIL browser: second-dataset.spec.ts` (test 2, `statuses` held one 500; the request is not recorded). Rerun on the same tree: rc=0, no FAIL, browser PASS. Which request answered 500 is unknown (a flake in the Epic 21 browser spec or a product call under the second dataset).
    location: >-
      web/browser/second-dataset.spec.ts:105
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** Epic 26 merged the step 3 job `chase-overdue-shipments`, which works 7 figures. `expected/second/2026-12-11/` has no file for it, so tier 1 fails 13 tests in `test_second_expected*.py` (the owner set, the bytes, the pins and the compare command). The review sheet tooling has no rule group for it (DW-740). The owner is reviewing the 10 existing files and the main sheet (S-7), so neither may change.

**Approach:** `second_expected files` writes the eleventh file. Its sha256 goes into `PINS`, and its name goes into `FigureSkipTest`'s file list. The `sheet` tooling is extended rather than copied:
- The main sheet is built from the 10 owners already with the owner only, so its bytes do not change, and a tier 1 test pins them.
- A delta mode writes a separate short sheet for every other owner, in the same format.
- The `--second` install-tier case is re-run: 205 figure lines and the in-instance agreement.

## Boundaries & Constraints

**Always:**
- The new file is written only by `cd python && python3.12 -B -m tests.second_expected files`, never by hand. Measured at planning: `files` into a scratch root gives 11 files, and the 10 committed ones are byte-identical.
  - The new file holds 7 figures, all 0 or empty: `listed.shipments` 0, `listed.units` 0, `listed.value` "0.00", `listed.order` "", `first.shipments` 0, `first.parts` "", `first.units` "".
  - Its sha256 was `975bc8f8...`. Paste the full value from `... second_expected pins`.
- **S-7 binding (1).** The 10 existing files stay byte-identical. Their 10 `PINS` lines stay unchanged; `PINS` gains one line.
- **S-7 binding (2).** `_bmad-output/implementation-artifacts/review-sheet-second-dataset.md` stays byte-identical to its committed bytes (sha256 `0e79a3b64c0dbc4c6601f5d920b785221fc6c339ab82e229253be3e48930acef` at 915088b5). It is never edited, regenerated in place or reformatted. The tests build it only in temporary roots.
- **S-7 binding (3).** No public text says the second dataset's figures are checked or reviewed. `NoClaim` stays unchanged. New helper and test lines must not match its pattern either: "second" or "generated" dataset together with "checked" or "reviewed" on one line.
- The delta sheet `_bmad-output/implementation-artifacts/review-sheet-second-dataset-delta-chase.md` is written only by the new delta mode of `second_expected sheet`. It has the main sheet's format:
  - the one compare command at the top;
  - each rule group with its one `Rule:` line, its `Figures in the group:` count, and 2 or 3 spot figures;
  - for each spot, `You see it:` (the screen place and the REST call with its field) and `Rows of data/second/<file>` (the column and the keys, derived from the data).
  The authored text holds no figure value.
- Each spot of a 0 or empty figure shows, from the CSV files and with the job's own rule (`deliveries.overdue_shipments`, `chase_overdue_shipments._flagged`), why nothing is listed. Its derivation measures the figure's value (`agrees`), as the main sheet's count spots do, or the sheet is not written.
- Every value comes from the files, the rules core or the data, so the test and helper files state no figure value.

**Never:**
- Edit any of the following: the 10 existing files or their `PINS` lines; the main sheet; `expected/supplied/**`; `data/**`; `release/steps`; `src/OcuDocket/Rules/**`; `src/OcuDocket/Ops/Figures.cls`; `python/ocudocket/**`; `python/ocudocket_io/**`; any held file (`held-files.txt`); the task checks; the README claim; or the Tableau paths.
- Merge the two sheets. That is for after S-7, and only if the owner asks.
- Take on DW-718, DW-719 or DW-724.
- Run `second_expected sheet` (main mode) against the checkout. It writes the main sheet.
- Run two throwaway stacks at once.
- If `files` changes any of the 10 files: STOP, set the spec `blocked` with `intent gap: S-7 files changed`, and name the figures. Never commit regenerated reviewed files.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Delta sheet generated | the 11 committed files | `sheet delta` writes the delta sheet: owners not in `SHEET_OWNERS` (`chase-overdue-shipments`), 1 group, 7 figures, 3 spots, one compare command. The main sheet is untouched. | A figure of a delta owner that no delta group takes stops the sheet, naming it |
| Main sheet regenerated in a temporary root | the same files | `sheet()` (main) built from `SHEET_OWNERS` only equals the committed main sheet byte for byte, and its sha256 equals `SHEET_PIN` | A changed main text fails both tests |
| A 0 figure whose rows do not give 0 | a copy with `listed.shipments` set to 1 | `spots(root, delta)` raises, naming `the rows of the spot chase-overdue-shipments/listed.shipments` | sheet not written |
| Install of `second` (`--second`, steps `1 2a second-dataset 3`) | release tree with the 11 files | 205 figure lines (the 7 chase lines included, an empty text as `... is , as ... says`), no skip line, `agree` PASS | A differing figure stops the install (`DifferDetail`); the case FAILs |
| A further owner after S-7 | a new plug-in file | it lands on the delta sheet, not the main sheet; `sheet delta` stops until a delta group takes it | Regenerating needs a new review |

</intent-contract>

## Code Map

- `python/tests/second_expected.py` -- the helper (21.5).
  - `files` (:106), `pins` (:123), `Data` (:138), `agrees` (:180).
  - The derivations. `longest_delivery` (:238) selects the delivered shipments with the longest delivery: reuse it. `GROUPS` (:448, 13 main groups).
  - The sheet path. `committed` (:713) reads all owners; `compare` and the clock test rely on that default. `grouped` (:723), `spots` (:738) and `sheet` (:771) give the main text: "(%d files, %d figures)" from its owners, "each of the %d rule groups" from `len(GROUPS)`. Then `write_sheet` (:825).
  - `compare` (:834) and `main` (:868, `sheet` takes no argument today). The docstring's regeneration recipe is at :25-28.
- `python/tests/test_second_expected.py` -- `PINS` (:34) and `owners_with_figures` (:52). `sheet_difference` (:108) compares with `writer.sheet(root)`.
  - The sheet tests: :215-307 for the main sheet; :223 counts `len(writer.committed())`, so it must count the main owners only. :247 checks the REST paths and :273 the row keys.
  - The compare tests (:319) count every committed figure: they pass with 205 once the file is there. `test_the_commands_write_the_committed_files_and_sheet` (:368) is at the end.
- `python/tests/test_second_expected_clock.py` -- computes its total from `writer.committed()`, with no literal 198, so it needs no edit. It is red today only because the file is missing.
- `python/ocudocket/jobs/chase_overdue_shipments.py` -- read only. `figures` (7 names), `_worked`, and `_flagged` (the short parts and the parts short today at the minimum days). On `data/second` the flagged parts are PART009 and PART011.
- `python/ocudocket/engine/deliveries.py` -- read only.
  - `longest_delivery_days` (:164), `on_the_way` (:172), `is_overdue` (:181): days on the way are the as-of date minus the ship date, and a shipment is overdue at the longest delivery or more. `overdue_shipments` (:190).
  - Measured on `data/second`: 20 shipments on the way, the most days on the way 9, the longest delivery 12 days (1 shipment), 29 lines on the way, and no line of a flagged part. The CSV files have no ChasedTime column.
- Places, read from the contract and the catalogs:
  - The job title "Chase overdue shipments" comes from `src/OcuDocket/Text/ChaseOverdueShipments.cls`. The job is absent from `GET /v1/strip` `jobs[]` (field `kind`; `contract/strip.json`) when `detect` lists nothing.
  - The KPI tile "Overdue shipments" is `OcuDocket.Ops.OverdueShipmentsKpi`, figure `step-1-engine/shipments.overdue.shipments`, the same overdue rule.
- `src/OcuDocket/Test/Ops/FigureSkipTest.cls:61-74` -- `TestTheSecondDatasetWithItsExpectedFolderGetsNoLine`. Line 71 lists the 10 names, comma-joined in `%File:FileSet` name order.
- `src/OcuDocket/Test/Ops/FigureGateTest.cls:20` -- pins `expected/supplied/<asOf>/` only. No edit; run it (F-15).
- `ci/install-tier/second.sh:84-101` -- `second_figure_lines` works the lines from the copy's folder through `expected.owners(plugins.scan(steps), steps)`. It picks up the new owner with no edit.
- Read only, unaffected (measured or read):
  - `ci/readme.py` walks `supplied` only.
  - `demo/expected-count.py` and `ci/tests/demo-outside-figures.test.sh` (held): second is not counted, and the chase file has no `.deadline`.
  - `docs/readme/12-second-dataset.md` states no count.
  - The `test_second_expected` scan with 11 owners finds nothing (measured).

## Tasks & Acceptance

**Execution:**
- `expected/second/2026-12-11/chase-overdue-shipments.json` (new) -- `cd python && python3.12 -B -m tests.second_expected files`. Then `git status --short expected/second` must show only this file as new (DW-740).
- `python/tests/second_expected.py` -- extend, don't copy:
  - (a) `SHEET_OWNERS`: the 10 owners of the main sheet, with a comment that it is with the owner (S-7) and that any other owner goes on the delta sheet. Add `DELTA_SHEET` (path) and `DELTA_GROUPS` (DW-740).
  - (b) `committed`, `grouped`, `spots`, `sheet` and `write_sheet` take a sheet selector, whose default keeps today's main behavior exactly:
    - the main sheet uses `GROUPS` and the owners in `SHEET_OWNERS`;
    - the delta uses `DELTA_GROUPS` and every committed owner not in `SHEET_OWNERS`;
    - `committed()` with no selector still gives every owner.
  - (c) The delta text, in the main sheet's section format. It has its own heading and opening lines, which:
    - say that it adds the owners not on `review-sheet-second-dataset.md` and name them;
    - give the delta's file and figure counts;
    - say that the one compare command lists every figure of the folder (the counts are generated).
    Then the as-of date, horizon and minimum days line.
  - (d) One `DELTA_GROUPS` entry, "Chase overdue shipments", with one plain rule line: the supplier shipments with no delivery date that have been on the way, from the ship date to the as-of date, at least as long as the longest delivery on record and are not chased (the CSV files carry no chased mark), with those that carry a short part or a part short today listed first (`jobs.chase_overdue_shipments`, `deliveries.overdue_shipments`). It has 3 spots:
    - `listed.shipments`. Place: "Jobs strip: no job \"Chase overdue shipments\"", because the job is listed only while an overdue shipment is not chased; REST `GET /v1/strip`, `jobs[]` holds no item of kind `chase-overdue-shipments`; the KPI tile "Overdue shipments" counts by the same rule (REST `GET /v1/kpis`, that item, field `figure.value`). Rows: `supplyShipments.csv` `ID` of the longest delivery (reuse `longest_delivery`), and of every shipment with no DeliveryDate. The generated text names the longest delivery's days, the most days any of them has been on the way at the as-of date, and how many reach it. Measured: the count of overdue, unchased shipments.
    - `listed.units`. Place: "The same job: its figures line ...", REST as above. Rows: `supplyShipmentLines.csv` `ID` of the lines of the shipments on the way. Measured: the Quantity of the lines on overdue shipments.
    - `first.shipments`. Place: "The same job: the shipments that carry a short part come first ...". Rows: `products.csv` `ID` of the flagged parts (`chase_overdue_shipments._flagged`), and the lines on the way that carry one (none, measured). Measured: the overdue shipments that carry a flagged part.
  - (e) `main`: `sheet` keeps writing the main sheet only. `sheet delta` writes the delta sheet. The usage line says so.
  - (f) The docstring's regeneration recipe: `files`; `pins` (into `PINS`); `FigureSkipTest`'s names; a `DELTA_GROUPS` entry for a new owner; `sheet delta`; `compare`. While S-7 is open, the main `sheet` is not run.
- `_bmad-output/implementation-artifacts/review-sheet-second-dataset-delta-chase.md` (new) -- written by `cd python && python3.12 -B -m tests.second_expected sheet delta`.
- `python/tests/test_second_expected.py` -- change these:
  - `PINS` gains the chase line (pasted from `pins`); the other 10 lines are unchanged.
  - Add `SHEET_PIN`, the sha256 above, with a test that the committed main sheet's sha256 equals it (S-7 binding 2).
  - Restate :223 to count the main owners' figures.
  - New tests:
    - (i) `SHEET_OWNERS` holds 10 owners, each in `PINS`. The delta owners (every owner with figures that is not in it) are exactly `["chase-overdue-shipments"]`.
    - (ii) The committed delta sheet equals `sheet(delta)` byte for byte.
    - (iii) The delta sheet lists exactly the delta owners' figures. Every item line names a delta owner, and the group counts add up to that owner's 7 figures. The main sheet's item lines name only `SHEET_OWNERS`.
    - (iv) The delta sheet has the compare command once, before `## 1.`, and 2 or 3 spots per group.
    - (v) The delta spots' row keys exist in their CSV files, and their REST paths are contract paths. Extend the tests at :247 and :273 over both sheets.
    - (vi) A copy whose `listed.shipments` is 1 makes `spots(root, delta)` raise, naming the spot.
  - `test_the_commands_write_the_committed_files_and_sheet` also writes the delta sheet in its temporary root and compares it.
- `src/OcuDocket/Test/Ops/FigureSkipTest.cls:71` -- the list becomes the 11 names, `chase-overdue-shipments.json` first, with the message "exactly the eleven files". Update the doc comment of the method (:60) if it counts. Read the pre-write checklist first.

**Acceptance Criteria:**
- Given the merged tree and `data/second`, when `second_expected files` runs, then `expected/second/2026-12-11/` holds 11 files, the 10 existing ones byte-identical to their unchanged `PINS` lines and `chase-overdue-shipments.json` equal to its new pin; `test_second_expected*.py` passes; and `cd python && python3.12 -B -m tests.second_expected compare` prints every figure with both values and `205 of 205 match`, exit 0 (DW-740).
- Given the committed files, when `test_second_expected` runs, then the committed main sheet's sha256 equals `SHEET_PIN` and equals `sheet()` (built from `SHEET_OWNERS` only), and the committed delta sheet equals `sheet(delta)` and lists exactly the chase owner's 7 figures in one group with 3 spots. Each spot gives its screen or REST place and CSV row keys that exist and that show, by the job's rule, why nothing is listed. The compare command stands once at its top.
- Given a stack with this tree, when `OcuDocket.Test.Ops.FigureSkipTest` runs, then 10 of 10 pass with the 11 names, and `FigureGateTest` passes 3 of 3 unchanged.
- Given a release tree of this story, when `ci/install-tier.sh --second` runs, then the case passes with 205 figure lines (7 of `chase-overdue-shipments/`) and no skip line, and `agree` passes. (Integration: the consumer `OcuDocket.Ops.Figures.CompareFigures` reads the new file and writes its 7 `CHECK` lines.)
- Given the repository after this story, when `NoClaim` and `test_readme_second_dataset` run, then they pass unchanged, and no new line claims a check or review of the second dataset's figures.

### Review Findings

Code review 1 (2026-12-14; full mode, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 32 raw findings, 10 entries kept (1 high, 1 medium, 8 low), all patched in this pass; 0 deferred; the rest rejected (appendix).

- [x] [Review][Patch] (high, Rule 6, AD-21) Test (vi) states the committed value of `listed.shipments` (it replaces the literal `"listed.shipments": 0`), so a test file states an expected figure; read the value from the file and add 1, as the 21.5 sibling does [python/tests/test_second_expected.py:330]
- [x] [Review][Patch] (medium) `sheet` (main) rewrites the owner's main sheet with exit 0 whenever the text built now differs (a later code, figure or wording change); only tier 1 notices afterwards. `write_sheet` must never change an existing main sheet [python/tests/second_expected.py:986]
- [x] [Review][Patch] (low) The `listed.units` and `first.shipments` places send the reviewer to the job's figures line and its rows, which do not exist while no job is listed (the first spot); say so, and where the 0 shows [python/tests/second_expected.py:806]
- [x] [Review][Patch] (low) The `first.shipments` place says "carry a short part"; the rule line says a short part or a part short today [python/tests/second_expected.py:814]
- [x] [Review][Patch] (low) The derivations restate the job's rule: days on the way, the overdue test behind "reach the longest delivery", the units sum and the flagged-part test; call `deliveries._days_on_the_way`, `deliveries.overdue_shipments`, `deliveries.shipment_totals` and `chase_overdue_shipments._short_part` [python/tests/second_expected.py:729]
- [x] [Review][Patch] (low) No test asserts the delta sheet's generated opening: the owners it names, its file and figure counts, and the folder's counts [python/tests/test_second_expected.py:270]
- [x] [Review][Patch] (low, Rule 19) AC 2 "CSV row keys that exist" over the delta spots has no observed mutation line [spec ## Verification]
- [x] [Review][Patch] (low) The QA places test's docstring says the job kind is "a job the strip serves" and that its catalog prefix names the kind; the test reads `FixedJobs` (the kinds the strip puts first) and only checks that the catalog file exists [python/tests/test_second_expected_places.py:7]
- [x] [Review][Patch] (low) The regeneration recipe covers only a new owner; it does not say what a change to a main-sheet owner's file needs (the owner's new review, the main sheet, `SHEET_PIN`) [python/tests/second_expected.py:27]
- [x] [Review][Patch] (low) Docstring: "For 2 or 3 spot figures of each group it gives" has no subject after "The sheets" [python/tests/second_expected.py:13]

Rejected (verdict and reason):
- `low` Edge: a dataset with no delivered shipment prints "None days": `data/second` is committed and never regenerated (it has a 12-day longest delivery); the fix adds a branch.
- `false` Edge: `_flagged` runs although nothing is overdue and could raise: on `data/second` it runs (PART009, PART011) and the sheet is written; the same engine calls work the step 2a figures.
- `low` Edge: `fixed_jobs` gives an AttributeError, not a named failure, if the parameter moves: the test still goes red at that line; the fix adds a guard.
- `low` Edge: some assertions in the `SHEETS` loops sit outside `subTest`, so a main-sheet failure hides the delta checks in that run: still red; the fix restructures three tests.
- `low` Edge, verification-gap, blind: two `spawn_at` values in the cycle log disagree with the `stage_spawned` lines: the lead's log, which this stage does not write (reported to the lead).
- `low` Edge, blind, auditor: the Auto Run Result says 35 tests (the file has 33), omits the QA file from "Files changed" and gives the implement-time unit count: the fix edits the spec under review (reported to the lead).
- `false` Verification-gap: the QA file is untracked and missing from the loop list: QA files stay uncommitted by stage design and the lead commits them; the loop list is the plan's.
- `low` Verification-gap: in the fields test, `jobs` and `figures` are true by the schema selection: a missing field still errors the test (`next()` finds no schema); following the `$ref`s is more than a direct correction.
- `low` Verification-gap: the `first.shipments` agreement compares two empty sets: spec-bound (Decided in-stage 4 chose the spot; no line on the way carries a flagged part, and the auditor found 0 at three other as-of dates too).
- `low` Blind: the places test's quoted names are not tied to one catalog key and its fields table is fixed: a direct correction would not do; the REST path and quoted-name tests carry observed mutations.
- `false` Blind: the delta sheet does not link the main-sheet figures it repeats: no wrong text; the format ruling keeps the sheet short.
- `false` Blind: the DW-775 body names DW-598 and DW-503: the lead's harvest record, routed to 30-3; this stage was told not to chase it.
- `low` Blind: `test_the_commands_write_the_committed_files_and_sheet` now writes both sheets but keeps its name: the mutation lines name it; renaming adds churn for no harm.
- `false` Auditor: "the CSV files carry no chased mark" is fixed text: the CSV reader has no ChasedTime column (`chase_overdue_shipments` module doc) and the layout of `data/second` is fixed, so the clause holds for every input of the sheet.
- `false` Auditor: the delta compare command is not the first paragraph: it stands in the opening block before `## 1.`, after the "adds the owners" line that Execution (c) puts first.
- `low` Auditor: a mutation line quotes a claim-shaped probe sentence: `_bmad-output/` is NoClaim's skip, the line describes a mutation, and the spec's own S-7 line uses the same words.
- `low` Auditor: DW-740 has no closing trailer: the lead's `ledger_adjudicated` gate writes it after this review.

## Spec Change Log

- 2026-12-15 U-257 (owner answer at=2026-12-15T02:42:53Z#795, KEEP with the retro's E21R-6 scope made true): the public sentence is now "Its expected figures were checked against the CSV files: most by an independent recompute, and the week-by-week simulation's results by a review." It supersedes the wording allowed above ("were checked against the CSV files by an independent recompute and a review"), which the tests now refuse everywhere. Story 21.7's rework carries it (README part 12, NoClaim).

- 2026-12-14 S-7 RECORDED (lead, from the orchestrator's relay): APPROVED. S-7 was decided by the Contest Planner on the owner's explicit instruction. The owner's words (chat, 2026-12-14): "Review the sheets and make a judgement call for me." Both sheets are approved: the main 198-figure sheet `review-sheet-second-dataset.md` (as at a678ddda) and the 7-figure chase delta sheet `review-sheet-second-dataset-delta-chase.md` (as at 22189351). The Planner's basis, all independent of the rules core: its own scripts recomputed the figures from `data/second`'s CSV files. Earlier: 46 figures plus the expired, expiring-21, pack-first and PART011 key lists. Then the 7 chase figures and their reason. On 2026-12-14, the money and need figures: unit prices; on-hand value 232614.60; expired 4424.80; packaging left-out 448.50; revenue for all 8 baskets, total 160740.91; covered on-order 75 lines, 20400 units, 86445.50; stoppable 69, 18550, 79259.50; after.value 7186.00; move-all 25, 8345, 32137.00; forecast need 3392 baskets; PART009 6631.80, PART011 2516.40, cautious 1026.00; money-at-risk 27633.55 + 24461.51. Every one matches, and the internal sums hold. Not independently recomputed: the week-by-week simulation outputs (consistent with the above). For the record (no action): PROD001 and PROD006 have identical ordered revenue (14676.33); both are $39.99 baskets with 367 units ordered, a quirk of the generated data, not an engine fault. Public wording allowed from now on: the expected figures "were checked against the CSV files by an independent recompute and a review"; never "by hand". The files and both sheets are not regenerated without a new review.

- 2026-12-14 (lead, after review): the Auto Run Result's count of 35 tests in `test_second_expected.py` is a miscount (33 at a97294a7, 34 after the review); QA added `python/tests/test_second_expected_places.py` (3 tests), which the Auto Run Result's file list omits. Smoke: `--second` case rc=0, 205 figure lines, agree PASS, 145 s.

## Review Triage Log

### 2026-12-14 — Review pass
- verdicts: 25 findings — high 0, medium 0, low 25, false 0, maybe-false 0 (6 patched, 19 rejected, 0 deferred)
- findings:
  - `[low]` `[reject]` Blind: every chase figure is 0 or empty, so only the empty case is pinned (also verification-gap, intent-alignment) — by design: the spec states the 7 figures are all 0 or empty on data/second; the listed and ordered cases are pinned by Epic 26's `test_chase_overdue_shipments.py` (40 tests, green).
  - `[low]` `[reject]` Blind: the `first.shipments` spot rows (PART009, PART011) are computed although the job skips the flagged parts when nothing is overdue — the spot text names the job's own `_flagged` rule as the spec requires; the rows are true under that rule.
  - `[low]` `[patch]` Blind: the "Overdue shipments" KPI does not skip chased shipments, so "counts by the same rule" over-claims — verified in `engine/figures.py` (`shipments.overdue` has no chased filter); the place text now says "by the same days rule, without the chased mark"; delta sheet regenerated by `sheet delta`.
  - `[low]` `[patch]` Blind: "each of the 1 rule groups" — the delta text now reads "the one rule group says"; the main sheet's bytes are unchanged (13 groups; `SHEET_PIN` test green).
  - `[low]` `[reject]` Blind: `DELTA_SHEET` has a fixed chase-named path — the spec fixes that path (`review-sheet-second-dataset-delta-chase.md`); a later owner needs the lead's decision then.
  - `[low]` `[reject]` Blind: tests hard-code 10 owners, 7 figures and the one delta owner — spec tests (i) and (iii) state these literals; they are the S-7 set.
  - `[low]` `[patch]` Blind: the `SHEET_PIN` generator assertion has no message — a message now says the code that builds the main sheet gives other bytes.
  - `[low]` `[patch]` Blind and verification-gap: the `sheet delta` branch of `main` is untested — new test `test_the_sheet_command_writes_the_main_sheet_and_sheet_delta_writes_the_delta_sheet` (patches `write_sheet`, writes nothing); mutation line added.
  - `[low]` `[reject]` Blind: spec `Status:` line reads ready-for-dev beside `in-review` — written at finalize.
  - `[low]` `[patch]` Blind: one mutation line was vague ("14 names listed") — it now names the tests.
  - `[low]` `[reject]` Blind and verification-gap: AC 4 has no mutation of its own — the builder is unchanged and the real `--second` install run is the evidence.
  - `[low]` `[reject]` Edge: an empty delta owner list writes an empty sheet — theoretical: the delta owner set is the committed chase file.
  - `[low]` `[reject]` Edge: the sheet test reads only the first group's count and the literal 7 — one group today (spec test iii); a later owner changes the test.
  - `[low]` `[reject]` Edge: the text says no chased mark while a ChasedTime column could appear — theoretical: no such column exists; a new column needs a new review.
  - `[low]` `[reject]` Edge: spec status line — see above.
  - `[low]` `[reject]` Verification-gap: AC 5 and parts of AC 2 (compare command once, spot counts, REST paths) have no mutation line — AC 5 rests on the unchanged `NoClaim` and README tests; the AC 2 sub-tests are covered by the generated-equals-committed mutations.
  - `[low]` `[patch]` Verification-gap: the last assertion of the unclaimed-owner test cannot fail — replaced with a check that the stray owner is not on the main sheet's figures.
  - `[low]` `[reject]` Verification-gap: `reaching` in the row text is computed apart from the figure — both are 0 here and come from the same rule; text only.
  - `[low]` `[reject]` Verification-gap: `FigureSkipTest`'s 11 names are not cross-checked at tier 1 — existing design (21.5); the tier 2 run covers it and the mutation shows it red.
  - `[low]` `[reject]` Intent: instance surface not exercised by the diff — the `--second` install-tier case runs as a (once) verification line and is recorded in the Auto Run Result.
  - `[low]` `[reject]` Intent: the place texts are not tested against the running app — the spec fixes the places; REST paths are checked against the contract.
  - `[low]` `[reject]` Intent: `first.shipments` is measured over the already empty overdue set — spec-bound (spot 3 as specified).
  - `[low]` `[reject]` Intent: the delta sheet has no byte pin — the spec pins only the main sheet; the delta sheet is checked as the generated view.
  - `[low]` `[reject]` Intent: tier 1 green and compare printing 205 of 205 is a Python surface — covered by the install run (see above).
  - `[low]` `[reject]` Intent: spec bookkeeping — see above.

## Design Notes

**Governing ADs.**
- AD-21: check (c), the agreement, and one place per expected figure. The sheets are generated views in `_bmad-output/`, pinned to the files.
- AD-12: the install compares the files of its dataset and as-of date.
- AD-4: one owner per figure, one file per owner.
- AD-1: no core change; the helper is in `python/tests`.
- AD-22: tiers 1 and 2 and the install tier.
- AD-23: steps through `OCUDOCKET_STEPS`; `release/steps` is untouched.

No AC contradicts an AD.

**Integration (Rules 1 and 2).** The consumer `Figures.CompareFigures` (through `expected.compare_steps`) reads `chase-overdue-shipments.json` on the `--second` install and writes its `CHECK` lines, and `second.sh` checks them.
- Consumes: Epic 26's `jobs.chase_overdue_shipments.figures`, and 21.5's `second_expected`, `PINS`, `FigureSkipTest` and `second.sh`.
- Consumed-by: the lead's S-7 review of the delta sheet, and Story 30.1's bonus row (it says "checked" only after the review).

**Extend, don't copy (Rule 2).**
- The delta sheet is a mode of `sheet`, `grouped`, `spots` and `write_sheet`, not a second writer.
- The new derivations reuse `longest_delivery`'s selection and the engine's own `deliveries.overdue_shipments` and `_flagged`.
- `second.sh` and the clock test need no change: both work from the folder.

**Decided in-stage.**
1. The main/delta split is a constant, `SHEET_OWNERS` (the 10 owners S-7 covers). Every other owner goes on the delta sheet. This is the lead's suggested "delta mode for the owners not in the S-7 set". `PINS` cannot be the set, because it gains the 11th line.
2. `sheet` keeps writing only the main sheet, and `sheet delta` writes the delta (safety default: the command behind the owner's sheet keeps its output).
3. A sha256 pin of the main sheet (`SHEET_PIN`) is added beside `sheet_difference`. This means a change to the sheet code that rewrote the main sheet in step would still fail.
4. The spots are `listed.shipments`, `listed.units` and `first.shipments`, each a count measured by the job's rule. The other 4 figures are the same group's and are covered by the compare command.
5. There is no edit to `second.sh`, `test_second_expected_clock.py`, `FigureGateTest`, `ci/readme.py` or the README part: each computes from the folder or reads `supplied` only (read at planning).

**Held files.** None needed. `demo-outside-figures.test.sh` is held and unaffected: run it once to confirm.

**Footprint extensions (not held).** Existing files edited (all edited by 21.5 already): `python/tests/second_expected.py`, `python/tests/test_second_expected.py` and `src/OcuDocket/Test/Ops/FigureSkipTest.cls`. The new files are in the footprint: the expected file and the delta sheet.

**Ledger inbox.** DW-740 is addressed by the Execution items marked DW-740 and AC 1.

**For the lead.**
- (i) The empty-text figure lines are new on an install. The host-worked line is `<figure> is , as <file> says`, and the install's `FigureLine` with an empty value must give the same.
  - If the `--second` case differs only on those lines, fix the host builder in `second.sh` (Epic 21's own) to match what `Figures.cls` writes.
  - If `Figures.cls` itself writes a wrong line, set the spec `blocked`: `Figures.cls` is outside this story.
- (ii) DW-663: `second_seconds` grows by 7 lines.

## Verification

Run each command in its own foreground call with `timeout: 600000`.
- `SCRATCH` is the session scratchpad. Files are named `e21-6-*`, and ci scripts run with `TMPDIR=$SCRATCH`.
- `PY` is `python3.12`.
- At most one `ocd-epic-21` project is up at a time: `docker compose ls -a | grep ocd-epic-21` must be empty before each start and at the end.
- No `rm -r`, and no `rm` or `docker rm` on a computed path.

**Commands:**
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 $PY -I -B -m unittest discover -s tests -t . -p '<file>'`, one call each -- expected: OK. The files:
  - `test_second_expected.py`
  - `test_second_expected_clock.py`
  - `test_second_dataset.py`
  - `test_readme_second_dataset.py`
  - `test_reference_figures.py`
  - `test_agreement.py`
  - `test_expected.py`
  - `test_chase_overdue_shipments.py`
  - `test_readme_chase_overdue_shipments.py`
- (loop) `cd python && $PY -B -m tests.second_expected compare > "$SCRATCH/e21-6-compare.txt"; echo rc=$?; tail -1 "$SCRATCH/e21-6-compare.txt"` -- expected: rc=0 and `205 of 205 match`.
- (loop) `git status --short expected/second _bmad-output/implementation-artifacts/review-sheet-second-dataset.md; git diff -U0 HEAD -- python/tests/test_second_expected.py | grep -E '^-    "'` -- expected: only `?? expected/second/2026-12-11/chase-overdue-shipments.json` (before the commit), and no removed `PINS` line.
- (loop) `python3 -I ci/readme.py check; echo rc=$?` -- expected: rc=0.
- (once) `bash ci/tests/demo-outside-figures.test.sh` and `bash ci/tests/readme.test.sh`, one call each -- expected: no FAIL.
- (once) Tier 2 on one stack: `TMPDIR=$SCRATCH OCD_STACK_ROOT=$SCRATCH bash ci/stack.sh up --name e216`. Add `OCD_STACK_CAP=8` only on a cap refusal.
  - Run one class per call: `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")\n' | bash ci/stack.sh session --name e216 SC`.
  - `OcuDocket.Test.Ops.FigureSkipTest` -- expected: 10 of 10.
  - `OcuDocket.Test.Ops.FigureGateTest` -- expected: 3 of 3.
  - Then `bash ci/stack.sh down --name e216`.
- (once) Release tree: use a temporary `GIT_INDEX_FILE` under `$SCRATCH`, then `git add -A` and `T=$(git write-tree)`. Then `TMPDIR=$SCRATCH bash ci/release-tree.sh "$SCRATCH/e21-6-tree" --ref "$T" > "$SCRATCH/e21-6-tree.log" 2>&1; echo rc=$?` -- expected: rc=0 and `release-check: ok`.
- (once) `TMPDIR=$SCRATCH bash ci/install-tier.sh --tree "$SCRATCH/e21-6-tree" --second > "$SCRATCH/e21-6-second.log" 2>&1; echo rc=$?` -- expected: rc=0, no FAIL, install PASS (205 figure lines), `agree` PASS. Record `second_seconds=`.
- (once) `bash ci/tests/python-unit.test.sh > "$SCRATCH/e21-6-python-unit.log" 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' "$SCRATCH/e21-6-python-unit.log"` -- expected: PASS. Name a DW-578 flake; do not fix it.
- (once) `bash ci/static-checks.sh > "$SCRATCH/e21-6-static.log" 2>&1; echo rc=$?`, then `bash ci/tests/static-checks.test.sh` -- expected: rc=0, no FAIL.
- (once) `git diff --stat HEAD -- expected/supplied data release/steps src/OcuDocket/Rules src/OcuDocket/Ops/Figures.cls python/ocudocket python/ocudocket_io _bmad-output/implementation-artifacts/review-sheet-second-dataset.md` -- expected: empty.

**Shared surfaces:**
- The `expected/second/2026-12-11/` folder: owner-set, pins, compare and clock tests; `FigureSkipTest`'s name list; the `--second` figure lines.
- The main sheet: its bytes, now pinned.
- The new delta sheet.
- `FigureGateTest` (supplied only, unchanged).
- `ci/readme.py` (supplied only).
- `demo-outside-figures.test.sh` (held, unaffected).
- Standing criterion: every test added or changed passes on a fresh environment, in either order. The tier 1 tests write only to their own temporary roots. `FigureSkipTest` restores `^OcuDocket.Config` and its folders after each test. Destructive checks run on the throwaway stack `e216` and the install tier's own copy, never on slot B.

**Planned mutations (Rule 19).** Back up to `$SCRATCH`, restore with `cp` or `git checkout --`, and confirm that `git status --short` is unchanged.
- AC 1: a space appended to the chase file -> `test_each_file_equals_its_pin` red naming `chase-overdue-shipments`.
- AC 1: the chase file moved out -> the owner-set test red.
- AC 2: a byte appended to the main sheet -> the `SHEET_PIN` test and `test_the_committed_sheet_is_the_generated_one` red.
- AC 2: `SHEET_OWNERS` gains `chase-overdue-shipments` -> the main sheet differs, so the pin, generated and owner-set tests are red.
- AC 2: one value changed on the delta sheet -> the delta generated test red.
- AC 2: the `listed.shipments` derivation counts on-the-way shipments rather than overdue ones -> `spots(delta)` raises, and the delta tests error.
- AC 3: the HEAD `FigureSkipTest` with its 10 names, run on the stack with 11 files -> `TestTheSecondDatasetWithItsExpectedFolderGetsNoLine` red. The edited class is green.
- AC 4: covered by 21.5's `second.sh` mutations (the builder is unchanged). The real run is the evidence.

**Observed mutations (Rule 19), each reverted with the tree byte-identical:**
- mutation: AC 1, a space appended to the chase file -> `test_each_file_equals_its_pin` red (owner='chase-overdue-shipments'), plus the changed-figure, dropped-figure, rules-core and commands tests.
- mutation: AC 1, the chase file moved out -> `test_each_file_equals_its_pin`, the owner-set tests (`test_a_dropped_file_fails_the_owner_set`) and the delta sheet tests red or erroring.
- mutation: AC 2, a space appended to the main sheet -> `test_the_main_sheet_stays_the_bytes_the_owner_is_reviewing`, `test_the_committed_sheets_are_the_generated_ones` (delta=False) and `test_the_commands_write_the_committed_files_and_sheet` red.
- mutation: AC 2, `SHEET_OWNERS` gains `chase-overdue-shipments` -> `test_the_main_sheet_stays_the_bytes_the_owner_is_reviewing`, `test_the_committed_sheets_are_the_generated_ones` (both sheets), `test_each_sheet_lists_the_figures_of_its_owners_only`, `test_the_main_sheet_owners_are_the_ten_pinned_ones_and_the_delta_owners_are_the_rest` and the delta spot tests red or erroring.
- mutation: AC 2, one value changed on the delta sheet (`listed.units` 0 to 1) -> `test_the_committed_sheets_are_the_generated_ones` (delta=True), `test_each_spot_figure_is_on_its_sheet_once_with_its_value_its_place_and_its_rows` and the commands test red.
- mutation: AC 2, the `listed.shipments` derivation returns the on-the-way count instead of the overdue count -> `spots(delta)` raises, and 5 delta tests error.
- mutation: AC 2, `main` runs `write_sheet()` for `sheet delta` -> `test_the_sheet_command_writes_the_main_sheet_and_sheet_delta_writes_the_delta_sheet` red.
- mutation: AC 3, the HEAD `FigureSkipTest` (10 names) on the stack with 11 files -> `TestTheSecondDatasetWithItsExpectedFolderGetsNoLine` red ("exactly the ten files"); the edited class is 10 of 10.

**QA pass (Rule 19), each reverted with `git checkout --` or `cp`, the tree checked after:**
- `python/tests/test_second_expected_places.py` (QA, new): the delta sheet's place names are real on this product (3 tests).
  - Quoted names are catalog texts of `src/OcuDocket/Text`; a job kind is in `OcuDocket.Flow.Lists` `FixedJobs` and has its catalog class.
  - The fields (`jobs[]`, `figures`, the KPI item `name` and `figure.value`, `rows[]`) are properties of the contract schemas.
- mutation: AC 2, the compare command written twice on the delta sheet -> `test_the_sheets_name_the_compare_command_once_at_their_top_before_any_group` (delta=True), `test_the_committed_sheets_are_the_generated_ones` (delta=True) and the commands test red.
- mutation: AC 2, the delta place's REST path `GET /v1/kpis` changed to `/v1/kpiz` -> `test_every_rest_path_a_spot_names_is_a_path_of_the_contract` red (figure `chase-overdue-shipments/listed.shipments`).
- mutation: AC 2, the KPI tile name in the delta place changed to "Overdue shipment" -> `test_every_quoted_name_of_a_delta_place_is_a_text_the_screen_shows` red.
- mutation: AC 2, the job kind in the delta place changed to `chase-overdue-shipment` -> `test_every_job_kind_a_delta_place_names_is_a_job_the_strip_serves_with_its_own_catalog` red.
- mutation: AC 4, `listed.units` set to 1 in the chase file of a release tree -> `ci/install-tier.sh --second` rc=1, `FAIL install`, the install stops naming `chase-overdue-shipments/listed.units` (works out 0, the file says 1); the instance reads the new file. The stack was torn down.
- mutation: AC 5, a line "the second dataset figures are checked by the owner" added to `python/tests/second_expected.py` -> `NoClaim.test_no_text_calls_the_second_or_generated_dataset_checked_or_reviewed` red (`python/tests/second_expected.py:1045`).

**Code review 1 (Rule 19), each reverted with `cp` or `git checkout --`, the tree checked identical after:**
- mutation: AC 2 (row keys that exist), `chase_first` cites the flagged parts in `deliveries.LINES` instead of `stop_buying.PRODUCT` -> `test_every_row_key_the_sheets_name_exists_in_the_csv_file_it_names` red (`first.shipments`, `supplyShipmentLines.csv`: `PART009`, `PART011` absent), plus the spot, generated-sheet and commands tests.
- mutation: AC 2 (main sheet kept), the guard in `write_sheet` disabled (`if False:`) -> `test_the_sheet_command_never_changes_an_existing_main_sheet_and_rewrites_the_delta_sheet` red (ValueError not raised).
- mutation: AC 2 (delta opening), `everything = committed(root, delta)` and the delta sheet regenerated by `sheet delta` -> only `test_each_sheet_lists_the_figures_of_its_owners_only` red (the sheet said `(1 files, 7 figures in all)`); the equality tests stayed green, as the verification-gap layer predicted.
- mutation: AC 2 (a 0 figure whose rows do not give 0), the agreement check in `spots` disabled -> `test_a_delta_spot_whose_figure_is_not_what_the_rows_give_stops_the_delta_sheet` red (test (vi) now reads its value from the file), and the 21.5 sibling red.
- mutation: the places test, the job's catalog keys renamed away from the kind prefix in `src/OcuDocket/Text/ChaseOverdueShipments.cls` -> `test_every_job_kind_a_delta_place_names_is_a_job_the_strip_serves_with_its_own_catalog` red.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `second_expected files` wrote `expected/second/2026-12-11/chase-overdue-shipments.json` (7 figures, all 0 or empty; sha256 975bc8f8...). The 10 S-7 files, their PINS lines and the main sheet are byte-identical (main sheet sha256 0e79a3b6...). The helper gained `SHEET_OWNERS`, `DELTA_SHEET`, `DELTA_GROUPS` and a `delta` selector on `committed`, `grouped`, `spots`, `sheet` and `write_sheet`; `sheet delta` wrote `review-sheet-second-dataset-delta-chase.md` (1 group, 7 figures, 3 spots). `FigureSkipTest` lists 11 names.

**Files changed.**
- `expected/second/2026-12-11/chase-overdue-shipments.json` (new): the eleventh expected file.
- `_bmad-output/implementation-artifacts/review-sheet-second-dataset-delta-chase.md` (new): the delta sheet.
- `python/tests/second_expected.py`: the delta mode of the helper, the docstring recipe.
- `python/tests/test_second_expected.py`: the chase PINS line, `SHEET_PIN`, the owner split, both sheets' tests, the `sheet delta` command test.
- `src/OcuDocket/Test/Ops/FigureSkipTest.cls`: the 11 names.

**Review.** 25 findings, all low: 6 patched (KPI place text, singular group text, `SHEET_PIN` message, `sheet delta` command test, a vague mutation line, a vacuous assertion), 19 rejected with reasons in the Review Triage Log, 0 deferred from review. Follow-up review recommended: false (no high, no medium patched). One item in `deferred:` is from verification: a one-off browser 500 on the first `--second` run.

**Verification.**
- Tier 1: the nine files all OK (`test_second_expected.py` 35 tests after the patches); compare rc=0 `205 of 205 match`; `ci/readme.py check` rc=0; `demo-outside-figures.test.sh` and `readme.test.sh` no FAIL.
- Tier 2 on stack `e216`: `FigureSkipTest` 10 of 10, `FigureGateTest` 3 of 3; the stack was torn down.
- Release tree: rc=0, `release-check: ok`.
- `ci/install-tier.sh --second`: the first run had 205 figure lines, no skip line, `agree` PASS, and one FAIL (browser, a 500 in the task checks); the rerun on the same tree rc=0, no FAIL, 205 figure lines, `agree` PASS, browser PASS, `second_seconds=143` (the first run 126).
- `ci/tests/python-unit.test.sh` PASS (2004 tests); `ci/static-checks.sh` rc=0; `ci/tests/static-checks.test.sh` 0 FAIL.
- The protected-path diff (`expected/supplied`, `data`, `release/steps`, Rules, `Figures.cls`, `python/ocudocket`, `python/ocudocket_io`, the main sheet) is empty.
- Observed mutations are in `## Verification`.

**Residual risks.** The browser 500 on the first install run is unexplained (deferred, unverified). No `second.sh` change was needed: the empty-text figure lines matched on the install.
