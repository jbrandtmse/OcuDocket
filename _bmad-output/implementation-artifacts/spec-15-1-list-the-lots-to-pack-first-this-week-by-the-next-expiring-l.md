---
title: 'List the lots to pack first this week, by the next-expiring-lot rule'
type: 'feature'
created: '2026-12-07'
status: 'done'
baseline_revision: '886b85ad30ac1ccea332056ebd617e74c4c208fb'
baseline_commit: '886b85ad30ac1ccea332056ebd617e74c4c208fb'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-15-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** Sam cannot see which lots leave shippable stock this week. The strip, the Confirm refusal for a job with no plan and the screen row (Epics 10 and 11) are built, but there is no `pack-first-list` plug-in, catalog, issue KPI, expected answers or README part.

**Approach:** Add the jobs module `python/ocudocket/jobs/pack_first_list.py` (`KIND = "pack-first-list"`, `STEP = "2a"`, `detect`, `figures`, no `plan`). It composes the engine's functions and adds no rule of its own. Add its catalog class, its issue KPI declaration, the `expected/` files for both dates, a `docs/readme/` part, and tier 1, tier 2 and tier 3 tests.

## Boundaries & Constraints

**Always:**
- **Which lots.** A lot is on the list when it is stock and can ship on the as-of date at the current minimum days, and cannot ship on as-of + 7. Its last day to ship is the latest of the 7 days on which `stock.can_ship` holds, found by asking `can_ship` day by day. There is no inverse formula. Rows are ordered by that day, then by `stock._order`. The current minimum days is the context's `settings["minimum-days"]` (whole-number text), else `stock.DEFAULT_MINIMUM_DAYS`.
- **Need uses.** `used` is the listed units, less what `supply.simulate` leaves unused or unpacked. The simulation runs over the listed lots only, with no arrivals, from the as-of date through `context["horizon"]`, at the current minimum days, and with `need.need(tables, asOf, horizon)["parts"]`. It is rounded half up to whole units (Design Notes).
- **The candidate.** `detect` always returns exactly one candidate, subject `all` (uid `pack-first-list__all`), even with no lot. Its item has `amount: None`, no `effect`, `facts: []`, and the params `lots` (count), `units` (count), `value` (money, a two-place Decimal string) and `used` (number). Its rows have the columns part, last day, units and value, with `main` the value column. The total row comes first: count lots, empty text, count units, money. Then one row per lot: part name (text), last day (date), count units, money.
- **No floats.** Money is `Decimal` or a two-place string. The module reads no clock, file or environment value.
- **Figures and text.** `figures(tables, context)` returns the expected names (Design Notes), at the context's minimum days and at 14. Every test reads the figures from `expected/` at run time and states none. Catalog texts use placeholders only.
- **Text is checked.** `ci/catalogs.py`, `ci/steps.py` (pairing rule) and `ci/readme.py` pass.

**Never:**
- Edit an existing engine module (`python/ocudocket/engine/**`), a `contract/**` file, `web/**`, `OcuDocket.Api.*`, a contended path, `release/steps` or `README.md`.
- Edit an existing `src/OcuDocket/Flow/**` class beyond the ONE change the Blocking condition asks to be granted.
- Add a `plan` or a log record.
- Write a README code block that carries a `ci-run` marker.
- Add a NOT_CONSTANT entry.
- Use any IRIS instance other than slot D or the story's throwaway stack.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Friday list | Supplied dataset, as of 2026-12-11, minimum days "21" | One candidate `pack-first-list__all`, in last-day order. Lots, units, value, used and order equal `expected/supplied/2026-12-11/pack-first-list.json` | None expected |
| Monday list | As of 2026-12-14 | The same, against the 2026-12-14 file | None expected |
| 14 days | Context minimum days "14" (tier 1), or set to 14 by a plan through the executor and then a recompute (tier 2) | The `pack-first-list.14.*` figures | None expected |
| Same rule as the API | Each part on the list, at 21 and at 14, on both dates | Its first lot on the list is `stock.next_expiring_lot(lots, part, asOf, m)["lot"]["uid"]` | None expected |
| No lot qualifies | Minimum days "60" on 2026-12-11 (measured: 0 lots) | Still one candidate: the total row only, lots 0. Detail has no `used` param. The strip row stays (not withdrawn): figures render 0 lots, `sentence` null, rows link served | None expected |
| Confirm | POST `/v1/strip/pack-first-list__all/confirm` | 409 `not-open`. No press record, no log entry, inventory unchanged | Existing refusal (`Api/Strip.cls:73`, `Flow/Confirm.cls:53`) |
| Bad setting | `minimum-days` not a whole number | `ValueError` naming the setting, which surfaces as a `PluginError` | Recompute answers its error. Nothing is written |
| Consumer: strip | 2a on, the record listed | `Lists.Strip` serves `list: true`, `confirm: false`, `amount: null`, `asksFirst: false`, the title and figures from the catalog. `Lists.Rows` gives the total row first | None expected |

</intent-contract>

## Code Map

- `python/ocudocket/plugins.py` -- the scan contract (docstring). `detect` passes jobs items through `items.fields(acts=False)`. Optional `figures(tables, context)` (L135-165).
- `python/ocudocket/items.py` -- `JOB_KEYS`. Typed values `count`, `money`, `number`, `date` and `text` (row cells only). The `rows` rules: the total first, and the cell at `main` is checked only when `amount` is not None.
- `python/ocudocket/engine/stock.py` -- the reused functions: `inventory_lots` (L39), `unit_prices` (L67), `value_of` (L97), `can_ship` (L115), `_order` (L171), `next_expiring_lot` (L176) and `DEFAULT_MINIMUM_DAYS`.
- `python/ocudocket/engine/need.py` -- `need(tables, as_of, horizon)` (L175): `["parts"]`.
- `python/ocudocket/engine/supply.py` -- `simulate(lots, need_parts, arriving, as_of, horizon, minimum_days)` (L111): `expiresUnused` and `days[horizon]["stock"]`. `supply.py` already uses `stock._order` and `stock._expired`, so a jobs module may use `stock._order`.
- `python/ocudocket/engine/figures_2a.py` -- `_units` (half up), which is the rounding to match. It is NOT edited.
- `python/ocudocket_io/recompute.py` -- `run` (L36) and `rows` (L51), which call `detect` with `context = {dataset, asOf, horizon, settings}` (`Core/Context.cls` `Plain()` L80).
- `python/ocudocket_io/expected.py` -- `read`, `check` and `compare_steps` (L150). Plug-in owners compare exactly.
- `src/OcuDocket/Ops/CandidateKpiDeclaration.cls` -- the base class. Its doc lists the catalog keys a kind needs. A subclass sets only `Step` and `KindId`. The KPI name comes out as `OcuPackFirstList` (inference). Worked example: `Test/Product/CandidateKpiFixture.cls` `JobDeclarationSource` (L109) and `JobCatalogSource` (L119).
- `src/OcuDocket/Text/StormWarning.cls` -- the catalog to model on. `"allow": ["issue"]` is needed on `.issue.name`.
- `src/OcuDocket/Flow/Shape.cls` -- `JobOf` (L584-639) gives `list = 'acts`. The sentence is at L607-611 (the requested grant). `RowsOf` (L493).
- `src/OcuDocket/Flow/Lists.cls` -- `FixedJobs` already puts the list second. `Listed` (L272) needs `listedAt` and the kind in `Bridge.Features()`. `Rows` (L236).
- `src/OcuDocket/Api/Strip.cls:73` and `Flow/Confirm.cls:53` -- the no-plan refusal, pinned by `StripAreaTest` L222 and `ConfirmTest` L307.
- Tier 2 siblings: `Test/Flow/RecomputeTest.cls` (switch 2a on in `OnBeforeAllTests` L153-178 and `TearDown` L190, `Run` L413, `Settle` L312), `Test/Flow/ExecutorTest.cls` `Apply` (L151), `Test/Flow/ChangesTest.cls` (save and restore `minimum-days`, L197 and L249), `Test/Api/ListsCase.cls` (`Features` L91, `ListNow` L200, `Get` L191, `AssertRefused` in `StripAreaTest` L167), `Test/BI/Reference.cls` (reading `expected/` through the bridge).
- Tier 3 sibling: `Test/Tier3/Flow/DecisionFlowTest.cls` L209 and L313 (one issue, one analysis, no option, no task, listed).
- README: `docs/readme/52-lots.md` (marker style), `ci/readme.py` (the `<!-- expected: supplied/<as-of>/<owner>/<figure> -->` marker; numbers of 3 or more significant digits of a loaded owner need one), `python/tests/test_readme_lots.py` `ReadmeLotsMarkers` (L230; write `release/steps` = `0\n1\n2a\n`).
- CI pins: `ci/tests/package-files.test.sh` L436-459 (the sum of `tier3_*` terms) and `.github/workflows/ci.yml` (the tier3 `timeout-minutes` and its comment).

## Tasks & Acceptance

**Execution:**
- `python/ocudocket/jobs/pack_first_list.py` -- create it: `KIND`, `STEP`, `SUBJECT = "all"`, `detect(tables, context, readings)`, `figures(tables, context)` and one internal `listed(tables, as_of, horizon, minimum)`. `detect` and `figures` both use `listed`. Docstring: the contract (what it returns and needs). Part names come from `tables["SC_Data.Product"]` `ID` → `Name`. A lot with a fractional quantity raises `ValueError`. -- the list, the need it uses, and the figures, from engine functions only.
- `expected/supplied/2026-12-11/pack-first-list.json`, `expected/supplied/2026-12-14/pack-first-list.json` -- create them: `pack-first-list.lots|units|value|used|order` and `pack-first-list.14.lots|units|value|used|order`. The values are worked by `figures` and checked against the addendum and the plan-time measurement (Design Notes). -- the expected answers (AD-21).
- `src/OcuDocket/Text/PackFirstList.cls` -- create it: `Prefix = "pack-first-list"`, `Step = "2a"`, keys `.issue.name|counted|text`, `.job.title|figures|sentence`, `.rows.label|hide`, `.col.part|last-day|units|value`, `.lots.one|many`, `.units.one|many`. The texts are under Design Notes. -- the server writes every sentence (AD-15).
- `src/OcuDocket/Ops/PackFirstListKpi.cls` -- create it: extends `OcuDocket.Ops.CandidateKpiDeclaration`, `Step = "2a"`, `KindId = "pack-first-list"`. -- the issue KPI (AD-6, AD-19). It satisfies the `ci/steps.py` pairing rule.
- `src/OcuDocket/Flow/Shape.cls` and `src/OcuDocket/Text/Renderer.cls` (+ `ci/seams.txt` catalog line) -- GRANTED by the orchestrator (ruling 2026-12-08, option A; see Design Notes), JobOf only:
  - Add a public `Renderer.Names(key)`, which gives the `{name}` placeholders of an entry.
  - In `JobOf`, render `<kind>.job.sentence` only when params hold every name. Otherwise serve null.
  - Add a `ShapeTest` method that pins it: a job without the parameter gets `sentence` null, and one with it gets the sentence. -- hides the sentence of an empty list.
- `python/tests/test_pack_first_list.py` -- create it (tier 1, data from `dataset_cache`). It covers:
  - the scan lists the module at step 2a with no plan;
  - every I/O row, Python side;
  - `figures` equals both files (through `expected.check`/`compare_steps` with `listed` = the module);
  - the next-expiring agreement for every part, both dates, 21 and 14;
  - the empty list keeps one candidate whose rows are the total row only, and its detail has no `used`;
  - no float anywhere in the candidate;
  - a bad setting raises. -- the main consequence (AD-22).
- `docs/readme/54-pack-first.md` -- create it:
  - Describe the list and its rule in prose only (no code block).
  - Say it uses the same can-ship rule as the next-expiring-lot API (FR-25).
  - Give the figures for both dates, each behind its `<!-- expected: supplied/<as-of>/pack-first-list/<figure> -->` marker. -- the README part (AD-2).
- `python/tests/test_readme_pack_first.py` -- create it, modeled on `test_readme_lots.py`:
  - the part names the API rule;
  - `ci/readme.py check` on a copy with steps `0 1 2a` passes with every marker counted. -- the README check.
- `src/OcuDocket/Test/Flow/PackFirstListTest.cls` -- create it (tier 2). Switch 2a on and record the features with `pack-first-list` (sibling `RecomputeTest`/`ListsCase`), recompute through the gate, and list the record. Then test that:
  - (a) the strip item is a list with no Confirm, its rows' total equals the 2026-12-11 file, and the rows run in last-day order;
  - (b) after a plan through the executor sets `minimum-days` to "14" and a recompute, the totals equal `pack-first-list.14.*`;
  - (c) at "60", the record is still open (not withdrawn), its figures render 0 lots, and its rows are the total row only;
  - (d) a Confirm gets 409 `not-open`, with no press record, no log entry and the same inventory units.
  - Teardown restores the setting, removes the records it wrote and merges the configuration back. -- the strip as consumer (Rule 1).
- `src/OcuDocket/Test/Tier3/Flow/PackFirstListFlowTest.cls` -- create it (tier 3, sibling `DecisionFlowTest` L209/L313). With 2a on, a recompute and reconcile give:
  - one issue of `OcuPackFirstList` for `pack-first-list__all`;
  - an analysis with no option and no task, and `listedAt` set;
  - after a second recompute, still one issue and the same uid. -- backed by one product issue (FR-18, AD-19).
- `ci/tests/package-files.test.sh`, `.github/workflows/ci.yml` -- add a `tier3_packfirst` term: the class's local minutes, doubled and rounded up. Add the same to the tier3 `timeout-minutes` and its comment. -- tier3 timeout discipline. No browser or install case is added, so the `install-probes` timeout is unchanged (DW-121 n/a).
- Existing tier 2 and tier 3 classes that switch step 2a on and recompute now also detect `pack-first-list__all`. Run each one. Where an assertion counts every candidate, issue or KPI, narrow it to the test's own kinds. List each edit. -- shared surface (Rule 19).

**Acceptance Criteria:**
- Given the supplied dataset as of 2026-12-11, when `detect` runs, then it returns `pack-first-list__all` with the lots, units, value, used and order of `expected/supplied/2026-12-11/pack-first-list.json`, and it says how many units this week's need uses.
- Given any part on the list, when a tier 1 test compares the list with `stock.next_expiring_lot` at the current minimum days, then the part's first lot on the list is that function's lot.
- Given a recompute where no lot qualifies, when `detect` runs, then it still returns the list with no rows, and the strip serves it with figures of 0 lots and no sentence.
- Given the list in the strip, when a caller reads it or presses Confirm, then it has no Confirm, the Confirm is refused `not-open`, no stock changes and no log entry is written.
- Given the list, when the issue flow runs, then it is backed by one product issue raised by `OcuPackFirstList`, with an analysis and no task.
- Given the minimum days set to 14 by a plan in a tier 2 test, when the list is read, then it holds the `pack-first-list.14.*` lots and figures.
- Given the Monday date, when the tier 1 test runs as of 2026-12-14, then the list equals the 2026-12-14 file.
- Given `docs/readme/54-pack-first.md`, when the README check runs with 2a on, then it describes the list and its rule, says it uses the next-expiring-lot API's rule, and its figures equal `expected/`.

### Review Findings

Code review 2026-12-08 (bmad-code-review, full mode, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; diff `886b85ad` to the working tree less `_bmad-output`). 44 rows, 32 entries after grouping: high 0, medium 4 (one unverified), low 24, false 4. 15 patched, 2 deferred (ledger), 15 rejected. Each entry: severity / fix-risk / footprint / disposition.

- [x] [Review][Patch] Part names keyed on the product table's row id: on an installed instance every lot row's Part cell showed the product uid, not its name (medium / low / in-story / fixed) [python/ocudocket/jobs/pack_first_list.py:67] — `SC_Data.Product` is read with `SELECT *`, where `ID` is the row id (bigint, IDKEY) and the part is `uid` (checked on slot D). `_names` now keys on `uid` when the row has it, else `ID` (the CSV shape, and Epic 14's mapped shape). The tier 1 instance fixture modeled `ID = uid` and hid it; it now models the real row. Tier 2 (a) now asserts each row's part cell equals the product's name; with the original module on stack s151c all 5 rows went red.
- [x] [Review][Patch] A product with a NULL name would make `items.text(None)` raise and stop the recompute (low / low / in-story / fixed) [python/ocudocket/jobs/pack_first_list.py:128] — the row's name is `names.get(part) or part`.
- [x] [Review][Patch] `_HALF`/`_half_up` copied `figures_2a._HALF`/`_units` line for line (Rule 2, AD-4; medium / low / in-story / fixed) [python/ocudocket/jobs/pack_first_list.py:106] — `used` now rounds with `figures_2a._units`, the rounding the spec names.
- [x] [Review][Patch] DecisionFlowTest's choice test read the state version while the pack-first list could still be listed by the reconcile that follows the Approve (medium / med / in-story / fixed) [src/OcuDocket/Test/Tier3/Flow/DecisionFlowTest.cls:363] — it now waits for the list's analysis before the reconcile that lists the decision, and asserts the list is listed before the version is read.
- [x] [Review][Patch] DecisionFlowTest wiped the list after `Reset` rebuilt the head cube, so the cube kept an open pack-first record while its KPI was live (low / low / in-story / fixed) [src/OcuDocket/Test/Tier3/Flow/DecisionFlowTest.cls:60] — `Wipe` now runs before `Reset` in both hooks.
- [x] [Review][Patch] CandidateReconcileTest lost its check that the decision kind is among the failing kinds, and three doc comments still named the decision kind as first (low / low / in-story / fixed) [src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls:473] — both methods assert the decision kind is in `Failing(DecisionCube)` (as L716 does); the two method docs and the class doc name the pack-first list's place.
- [x] [Review][Patch] Tier 3 timeout term sized from the new class alone (66 s), not the measured tier growth (2718 s to 2942 s) (low / low / in-story / fixed) [.github/workflows/ci.yml:129] — term 8 (224 s doubled, rounded up), timeout 109, `tier3_packfirst = 8` and the mutant anchors in `ci/tests/package-files.test.sh`.
- [x] [Review][Patch] PackFirstListTest's doc said it stops before any change on any other instance; on a non-supplied dataset it runs (low / low / in-story / fixed) [src/OcuDocket/Test/Flow/PackFirstListTest.cls:8] — doc corrected.
- [x] [Review][Patch] Tier 2 (b) checked no 14-day sentence (low / low / in-story / fixed) [src/OcuDocket/Test/Flow/PackFirstListTest.cls:260] — asserts the sentence with `pack-first-list.14.used`.
- [x] [Review][Patch] The scan test's name promised a recorded strip feature it never asserted (low / low / in-story / fixed) [src/OcuDocket/Test/Flow/PackFirstListTest.cls:218] — clears the features, runs `Bridge.RecordFeatures()` and asserts `pack-first-list` is recorded.
- [x] [Review][Patch] The tier 1 test "the 14 names do not follow the context" could not fail at context 14 (low / low / in-story / fixed) [python/tests/test_pack_first_list.py:188] — also checks the 14-day names at context "60".
- [x] [Review][Patch] The catalog contract still called `<kind>.job.sentence` simply optional (low / low / in-story / fixed) [src/OcuDocket/Ops/CandidateKpiDeclaration.cls:12] — states it is served only when the params hold each placeholder.
- [x] [Review][Patch] README: "has no Confirm" then "Pressing a Confirm for it is refused" (low / low / in-story / fixed) [docs/readme/54-pack-first.md:3] — "A Confirm sent for it to the API is refused".
- [x] [Review][Patch] README: "in the same step" collides with "Step 2a" (low / low / in-story / fixed) [docs/readme/54-pack-first.md:14] — "changes the list at once".
- [x] [Review][Patch] ShapeTest's fixture used 308, the Friday `used` reference figure (AD-21 appearance; low / low / in-story / fixed) [src/OcuDocket/Test/Flow/ShapeTest.cls:850] — 7.
- [x] [Review][Defer] Other tier 3 classes on CandidateKpiFixture leave the list's record, issue, analysis and KPI behind (medium, unverified / med / out-of-footprint / routed owner=burndown, DW-467) [src/OcuDocket/Test/Product/CandidateKpiFixture.cls:791] — deferred: no order-dependent red was shown (tier 3 green in its order); settle by running tier 3 in reverse order; the fix is in the shared fixture.
- [x] [Review][Defer] The README part names features not on this branch (the remove-expired-stock job, the shipping-rule decision, Settings) (low / low / in-story / wontfix-accepted, DW-468) [docs/readme/54-pack-first.md:3] — deferred: true once Epics 12 to 14 and 16 merge; the README ships only from a release tree; reopen_if in the ledger.

Rejected:
- low: row values rounded one by one may differ by cents from the total — the total is the expected figure (`stock.value_of` over the listed lots); equality holds on both dates at 21 and 14.
- low: an empty list accepts a horizon before the as-of date — not reachable: the context's horizon is the manifest's.
- false: a horizon before as-of + 6 undercounts `used` — the context's horizon is the manifest's (2027-01-31).
- low: `Renderer.Names` raises SUBSCRIPT on `{}` — `Fill` refuses `{}` too, so both fail loudly; only a malformed catalog reaches it.
- low: Shape now hides a sentence with a missing placeholder for every job kind — the orchestrator's grant (option A); now documented in the catalog contract.
- low: an executor throw while restoring the setting skips `##super` — throwaway stacks only; the sibling ListsCase classes have the same shape.
- low: `AssertItem(..Served())` raises INVALID OREF instead of an assertion failure — still a loud red.
- low: `Kpis.Remove` in the two classes would remove an install's own KPI once an install ships with 2a on — theoretical: `release/steps` ships step 0, and tier 3 runs on throwaway stacks.
- false: PackFirstListFlowTest acts before the queued reconcile settles — the gate runs one command at a time (AD-10), so the queued reconcile runs before the test's own.
- low: the issue title claims lots at 0 lots — Design Notes (6) text and the always-one-candidate rule (spec-bound; in the lead's veto filing).
- low: `_prices` filters the order lines to the listed parts — `stock.unit_prices` stays the one price rule; listed parts' prices are identical, and the filter is documented and tested.
- low: the Design Notes footprint list omits `ci/signature.py` and `FigureGateTest` — the fix edits the spec; both are in the Auto Run Result and in this review's report.
- false: the 14-day figures have no independent source — recomputed from the raw CSVs with no ocudocket import: all four rows' lots, units and value match.
- low: tier 2 assumes the install's minimum days is 21 — stacks install the declared default; a different value gives a loud red.
- false: AC4's "no stock change" and AC5's "no task" clauses have no own mutation — Rule 19 asks one demonstrated mutation per AC; both ACs have theirs.

## Spec Change Log

- 2026-12-08, lead (Epic 15 runner): the plan halted on an intent gap (the empty list's sentence needs `Flow/Shape.cls` `JobOf` to serve null). The orchestrator ruled option (A) on 2026-12-08 and granted the edit (Design Notes, "Orchestrator grant"). Status reset from `blocked` to `ready-for-dev`; nothing else in the plan changed.
- 2026-12-08, lead (Epic 15 runner, re-dispatch): the implement stage died (API 401) after its review pass and before its finalize commit. Planner ruling: keep its tree, run the three missing Rule 19 mutations (done: see Verification), then resume build-auto at review. Status set from `done` to `in-review`; the source stays uncommitted for that review.

## Review Triage Log

### 2026-12-08 — Review pass
- verdicts: 35 rows (findings of one root cause share a row) — high 0, medium 2 (one root cause, patched), low 23, false 10, maybe-false 0
- findings:
  - Intent alignment (6 divergences, descriptive):
    - `[false]` `[reject]` expected files and module share a source — the figures were also measured at plan time against the addendum's four-figure rows (Design Notes), so the files are not circular.
    - `[low]` `[reject]` API agreement is tested on `stock.next_expiring_lot` — the AC names that function; the shipped API calls it too.
    - `[false]` `[reject]` `used` dropped from params for an empty list, and the Shape/Renderer edits — both are the Orchestrator grant in Design Notes.
    - `[false]` `[reject]` other tests and CI files edited — listed in Shared surfaces and Footprint extensions.
    - `[false]` `[reject]` README markers skipped in the shipped check — Decided in-stage (4); the test forces 2a on in a copy.
    - `[false]` `[reject]` Confirm refusal is existing machinery — correct; the AC pins it for this kind.
  - Blind Hunter (9):
    - `[false]` `[reject]` other tier 3 classes may see the list's record — the full tier 3 run (11 classes, 72 methods) passed on the final tree.
    - `[low]` `[reject]` issue text for an empty list — the always-one-candidate rule and the text are spec decisions (Design Notes (6)).
    - `[low]` `[reject]` Shape serves null for a missing placeholder — the granted behavior.
    - `[low]` `[reject]` Renderer.Names repeats Fill's scan — fix touches Fill, outside the grant.
    - `[low]` `[reject]` tier 3 budget counts one class — recorded as the spec's rule; the hosted run re-measures.
    - `[low]` `[reject]` `used` has no independent unit test — pinned by the addendum figures and the plan-time measurement.
    - `[low]` `[reject]` `stock._order` private use and `__floor__` — the spec names `stock._order` for jobs modules; style only.
    - `[low]` `[reject]` README thin — prose is the spec's decided part.
    - `[low]` `[reject]` `used` absent versus 0 not asserted together — the empty-list test pins both separately.
  - Edge Case Hunter (15):
    - `[low]` `[reject]` three teardown and setup guards in `PackFirstListTest` — follow the sibling classes' pattern; no failure shown.
    - `[low]` `[reject]` priming recompute outcome not asserted in `DecisionFlowTest` — a failure there already fails a later assertion.
    - `[false]` `[reject]` other tier 3 classes unedited — they ran green.
    - `[false]` `[reject]` empty list and a bad horizon — not reachable: the context's horizon is the manifest's.
    - `[low]` `[reject]` product table without a name column — the CSV and the instance shapes are the only two.
    - `[false]` `[reject]` as-of date overflow — not reachable with a dataset date.
    - `[low]` `[reject]` null-valued typed param and a typo'd param name serve a null sentence — the granted behavior.
    - `[low]` `[reject]` Names copies Fill — as above.
    - `[medium]` `[patch]` the date and value cells of each row are never compared with the lots — grouped with the verification-gap finding of the same root cause (fixed below).
    - `[low]` `[reject]` part name falls back to the part id — an unnamed part is shown by its id on purpose.
    - `[low]` `[reject]` the bad-setting row's "nothing is written" half — Recompute's existing refusal path (`RecomputeTest`) writes nothing on a PluginError.
    - `[false]` `[reject]` claim that every affected class was narrowed — the full tier 2 and tier 3 runs are green.
  - Verification gap (8):
    - `[medium]` `[patch]` row date and value cells never asserted against the lots — `check` in `test_pack_first_list.py` now compares each row's date cell with its lot's last day and its money cell with the lot's value; the mutation "date cell from the expiry" went red in 4 tests, reverted.
    - `[low]` `[patch]` AC5 has no mutation line — the mutation run could not be made: the throwaway stack would not start (Docker answered 500 and hung under machine load, four attempts over about 2 hours); recorded as open under Auto Run Result, residual risks.
    - `[low]` `[patch]` the sentence guard has no mutation line — the mutation run could not be made: the throwaway stack would not start (Docker answered 500 and hung under machine load, four attempts over about 2 hours); recorded as open under Auto Run Result, residual risks.
    - `[low]` `[patch]` AC4 (d) attribution of the add-`plan` mutation — the mutation run could not be made: the throwaway stack would not start (Docker answered 500 and hung under machine load, four attempts over about 2 hours); recorded as open under Auto Run Result, residual risks.
    - `[low]` `[reject]` `CandidateReconcileTest` lost its explicit decision-kind assertion — the kind's own methods in the class assert it.
    - `[low]` `[reject]` the tier 2 figures assume the install's minimum days of 21 — the class guards on a ready install and the Prepare hook sets the value it needs.
    - `[low]` `[reject]` `Settle` ends silently after 20 seconds — the sibling's helper, and a late reconcile fails the assertions that follow.
    - `[low]` `[reject]` `DecisionFlowTest` priming outcome — as above.

### 2026-12-08 — Review pass (re-dispatch)
- verdicts: 35 findings — high 0, medium 0, low 27, false 8, maybe-false 0
- context: resumed at review on the uncommitted tree; four layers (blind-hunter, edge-case-hunter, verification-gap, intent-alignment) read `baseline_revision..tree` less `_bmad-output`; each finding judged afresh on the code, `carried` marks a claim already logged in the previous pass that still reads as logged. No source was patched, so no stack was started.
- U-138 confirmed: both `expected/supplied/2026-12-11/pack-first-list.json` and `expected/supplied/2026-12-14/pack-first-list.json` hold `pack-first-list.lots|units|value|used|order` and `pack-first-list.14.lots|units|value|used|order`, and the tier 1 figures test (`python/tests/test_pack_first_list.py`, the `compare_steps` test) compares `figures` with both files and asserts the 14-day names.
- findings:
  - Intent alignment (descriptive, 5 divergences):
    - `[low]` `[reject]` the strip, Confirm and 60-day rows run on an instance for 2026-12-11 only; Monday is tier 1 only — the Monday figures are the same module and the same strip code; a Monday instance run adds a dataset date, not a path.
    - `[low]` `[reject]` `carried` the API rule is checked against `stock.next_expiring_lot`, not the HTTP route — the AC names that function.
    - `[low]` `[reject]` `carried` a bad setting is not sent through an instance recompute — `RecomputeTest` owns the existing refusal path.
    - `[false]` `[reject]` `carried` the expected files come from the module that the tests check — the plan-time measurement against the addendum's four-figure rows reproduces them (Design Notes), and the order, agreement and README checks are independent of the totals.
    - `[false]` `[reject]` `carried` edits to existing tests and CI files beyond the grant — listed under Shared surfaces and Footprint extensions.
  - Blind Hunter (12):
    - `[low]` `[reject]` `carried` issue wording at 0 lots — Design Notes (6) fixes the text and the always-one-candidate rule.
    - `[low]` `[reject]` `carried` Shape serves a null sentence for any missing placeholder — the granted behavior, pinned by `ShapeTest`.
    - `[low]` `[reject]` `Renderer.Names` has no unit test of its own and `{}` raises a subscript error — it is pinned through `ShapeTest`; a catalog with `{}` is not reachable (`ci/catalogs.py` runs on every catalog) and the fix would add a guard to granted code for a malformed catalog only.
    - `[low]` `[reject]` `carried` tier 3 time budget counts one class — the hosted run re-measures.
    - `[false]` `[reject]` `carried` other tier 3 classes leave the list's record behind — the full tier 3 run (11 classes, 72 methods) was green on this tree.
    - `[low]` `[reject]` `carried` `DecisionFlowTest` priming recompute outcome is not asserted — a failure shows in the assertions that follow.
    - `[low]` `[reject]` row values may not add to the total — the total is `stock.value_of` over all listed lots, as the addendum's figures are; per-row rounding is display only and the two agree on both dates.
    - `[low]` `[reject]` one fractional lot makes `detect` raise — the Tasks line decides it (a fractional quantity raises `ValueError` naming the lot); a silent round would misstate stock.
    - `[low]` `[reject]` `carried` `stock._order`, `__floor__` and the duplicate `Wipe` — style only; the spec names `stock._order` for jobs modules and the sibling test classes keep their own `Wipe`.
    - `[low]` `[reject]` "this week" names a rolling 7-day window — the title and sentence are UX-specified (Design Notes (6)); the README states the 7-day rule.
    - `[low]` `[reject]` Monday not run on an instance, the date cell not compared in tier 2, `Prepare` may throw before `##super` — tier 1 pins the cells and both dates; the cleanup order follows the sibling classes.
    - `[false]` `[reject]` the tier 3 header says the install's `^OcuDocket.Config` is put back — `OnAfterAllTests` calls the fixture's `Unload`, which detaches and restores it; the class ran green and left the stack as it found it.
  - Edge Case Hunter (11):
    - `[low]` `[reject]` a null product name would make `items.text` raise — an unnamed part is shown by its id on purpose and the CSV and instance readers give text.
    - `[low]` `[reject]` row values against the total — same root cause as the Blind Hunter row on rounding; same verdict.
    - `[false]` `[reject]` `carried` a bad horizon with an empty list is accepted — not reachable: the context's horizon is the manifest's.
    - `[low]` `[reject]` `carried` Shape serves null for any missing placeholder — the granted behavior.
    - `[low]` `[reject]` `Renderer.Names` and a `{}` or nested placeholder — same verdict as the Blind Hunter row on `Names`.
    - `[low]` `[reject]` `PackFirstListFlowTest.Reconcile` with a non-object outcome — `ReconcileOutcome` is the sibling helper used the same way by `CandidateReconcileTest`; a failure is a loud error, not a false pass.
    - `[low]` `[reject]` `PackFirstListTest` Confirm answer not an object — `Post` is the sibling `StripAreaTest` helper and always answers JSON; a failure there is a loud error.
    - `[low]` `[reject]` `carried` `CandidateReconcileTest` lost its explicit decision-kind assertion — the kind's own methods in the class assert it.
    - `[false]` `[reject]` README says the list sits second after "Remove expired stock" — `Lists.FixedJobs` puts `pack-first-list` second after `remove-expired-stock`.
    - `[false]` `[reject]` `carried` other 2a classes unedited — the full tier 2 and tier 3 runs were green.
    - `[low]` `[reject]` `carried` the "nothing is written" half of the bad-setting row — Recompute's existing refusal path writes nothing on a `PluginError`.
  - Verification gap (7):
    - `[low]` `[reject]` AC5's only mutation line goes red at class start (`KindId`) — the declaration is what the AC names (issue raised by `OcuPackFirstList`), the class is the pinning test and it went red without the declaration; a second in-method mutation needs a stack for a path the full tier 3 run already exercised, and no source is changed in this pass.
    - `[low]` `[reject]` `carried` tier 3 recompute is followed at once by a reconcile, no settle — the gate serializes the commands, `DecisionFlowTest` (the sibling) does the same, and the class was green in the full run.
    - `[low]` `[reject]` tier 2 assumes the install's minimum days is 21 — the install passes the declared default 21, the class runs on a throwaway stack only and `OnAfterAllTests` writes the original back; the earlier wording ("Prepare sets the value it needs") was loose, the verdict stands on this reason.
    - `[low]` `[reject]` tier 2 rows are compared by units and date order only — tier 1 pins every row cell of the module; `Shape.RowsOf` is shared code pinned by its own tests.
    - `[low]` `[reject]` no mutation line for `Renderer.Names` alone or for the edits to existing test classes — the `Shape` mutation in `## Verification` goes red in `ShapeTest`, which is the pinning test of `Names`; the narrowed classes carry no new AC.
    - `[low]` `[reject]` `carried` `CandidateReconcileTest` expectation derived from the scan it tests — the class still asserts one warning per failing kind and the error of the first kind.
    - `[false]` `[reject]` `PackFirstListFlowTest` has no `RecordPluginFeatures` — `CandidateKpiFixture.Attach` switches the steps on (`^OcuDocket.Config("steps")`) and the class raises the list's issue in the green run.

## Design Notes

**Architecture decisions governing this story:** AD-1 (a pure core), AD-2 (found by convention: module, catalog, declaration, expected file, README part), AD-3 (one context; the minimum days from the context), AD-4 (one implementation per quantity: `can_ship`, `need.need` and `supply.simulate`; the same function as the next-expiring-lot call), AD-6 and AD-7 (the candidate, and the KPI raises the issue), AD-15 (the server writes every sentence), AD-19 (a job with no `plan`, no Confirm), AD-21 (`expected/` is the only home of a figure), AD-22 (tiers), AD-27 (uid `pack-first-list__all`, returned on every recompute so never withdrawn), AD-28 (a kind story adds no `contract/`, `Api` or `web/` file). No AC contradicts an AD.

**Need uses, and why it adds no rule.**
- In `supply.simulate`, lots are packed first-expiring-first (`stock._order`) before any received goods. A lot is dropped once `can_ship` fails.
- Every shippable lot of a part that expires before a listed lot is itself listed. So the listed lots are each part's first packed lots, and their use does not depend on the other lots or on deliveries.
- After the list's lots run out, owed need cannot reach them again.
- So the units the full simulation takes from them equal what `simulate` takes when given only them.
- The context horizon (not as-of + 6) keeps `need.need`'s Monday-to-Sunday spreading identical to the engine's.
- Measured at plan time: 308.05 → 308 and 3,424.17 → 3,424, the addendum's figures.

**Measured at plan time** (`supplied`, horizon 2027-01-31, engine functions only). Both of the addendum's four-figure rows reproduce exactly. The next-expiring agreement held for every part.

| Date | Minimum days | Lots | Units | Value | Used |
|---|---|---|---|---|---|
| 2026-12-11 | 21 | 5 | 4,457 | $28,178.00 | 308 |
| 2026-12-14 | 21 | 14 | 12,897 | $86,743.00 | 3,424 |
| 2026-12-11 | 14 | 13 | 17,125 | $95,169.25 | 2,649 |
| 2026-12-14 | 14 | 11 | 11,632 | $76,542.25 | 1,154 |

The 14-day rows are this story's to record in `expected/` once reviewed.

**Decided in-stage:**
- (1) The expected names (above). `order` is the lot uids separated by spaces. The plain names use the context's minimum days. The install passes the declared defaults, so 21.
- (2) Part names are read in the module. No engine function names parts on this branch, so there is no sibling to extend. If a concurrent epic adds one, the merge unifies them.
- (3) `minimum-days` that is not a whole number raises. It never silently defaults.
- (4) The README part is prose with markers and no `ci-run` block, because step 2a is off in the shipped `release/steps`.
- (5) Names: `54-pack-first.md`, `PackFirstListKpi`, `Text.PackFirstList`.
- (6) **Public text (veto window; the lead reports it).** UX-specified, used as is: title "Pack these lots first this week"; sentence "This week's need is expected to use {used} of these units."; "See the lots"; figures "{lots} · {units} · {value}" (`·`). Decided here:
  - `.rows.hide` "Hide the lots";
  - columns "Part", "Last day to ship", "Units", "Value";
  - `.lots.one|many` "lot"/"lots", `.units.one|many` "unit"/"units";
  - `.issue.name` "Pack-first list issues: the list of lots to pack first this week, one issue." (allow issue);
  - `.issue.counted` "Some lots leave shippable stock this week: pack them first." (at most 128 characters, pinned by `CandidateKpiTest` L71);
  - `.issue.text` "The pack-first list names the lots whose last day to ship under the minimum days falls this week. It is a list to work from and changes no stock.";
  - the README part's prose.

**Reuse (Rule 2).**
- The module extends nothing. It calls `stock`, `need`, `supply`, `items` and `plugins`.
- The declaration and the catalog follow `CandidateKpiFixture`'s job templates and `StormWarning`/`StormWarningKpi`.
- The tests follow `RecomputeTest`, `ListsCase`, `DecisionFlowTest` and `test_readme_lots.py`.

**Integration (Rule 1/2).**
- Consumes: `engine.stock|need|supply`, `plugins`, `items`, `Flow.Recompute|Lists|Shape`, `Api.Strip`, `Ops.CandidateKpiDeclaration`.
- Consumed-by:
  - the strip (Epic 11, live now; tier 2 row (a));
  - Story 13.x, the shipping rule's tier 3 14-day check, which reads `pack-first-list.14.*`;
  - Epic 16, Settings, which moves the list;
  - Epic 19, the guide route, which needs it merged.

**Orchestrator grant (ruling 2026-12-08, option (A), decided; valid until Epic 15 merges).** Granted to Story 15.1 only:
- `src/OcuDocket/Flow/Shape.cls`, `JobOf` ONLY: render `<kind>.job.sentence` only when the item's params hold every placeholder of that entry; otherwise serve null. No other line of Shape.cls and no other Flow class may change.
- A public `OcuDocket.Text.Renderer.Names(key)`, plus its `ci/seams.txt` catalog line in the same change (the seams convention amended for U-129: a story that adds a public member to an open seam adds its line in the same change).
- One new `ShapeTest` method pinning both cases (a job without the parameter gets `sentence` null; one with it gets the sentence).
- The pack-first module leaves `used` out of its params when it lists no lot.
- No other open epic holds Shape.cls or Renderer.cls (Epic 12 holds Reconcile, Action, Executor, Recompute and Feed; Epic 14 holds the one Lists.cls statement). The lead lists these edits under footprint_extensions with "grant 2026-12-08".

**Ledger inbox (Rule 17):** none.

**Footprint extensions (report):** `src/OcuDocket/Text/PackFirstList.cls`, `src/OcuDocket/Ops/PackFirstListKpi.cls`, `src/OcuDocket/Test/Flow/PackFirstListTest.cls`, `src/OcuDocket/Test/Tier3/Flow/PackFirstListFlowTest.cls`, `python/tests/test_pack_first_list.py`, `python/tests/test_readme_pack_first.py`, `ci/tests/package-files.test.sh`, `.github/workflows/ci.yml` (tier3 timeout), existing test classes narrowed under Shared surfaces, and, granted 2026-12-08, `src/OcuDocket/Flow/Shape.cls`, `src/OcuDocket/Text/Renderer.cls`, `ci/seams.txt`, `src/OcuDocket/Test/Flow/ShapeTest.cls`.

## Verification

**Setup:**
- Every call exports `TMPDIR=<tmp>/claude-501/s/851417473519/scratchpad`.
- Destructive checks run only on the throwaway stack `s151`, never on slot D. Slot D (`ocudocket-slot-d`, namespace `SC`, after `iris_server_info` shows 2026.1 on web port 52863) is for compiling only.
- Fresh tree: `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-151; bash ci/release-tree.sh --ref "$t" "$D"`.
- Class call (C is the class): `printf '%s\n' 'Set ^UnitTestRoot="/tmp/ocd-unit"' 'Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")' 'Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","C","/nodelete")' Halt | bash ci/stack.sh session --name s151 SC > "$TMPDIR/C.log" 2>&1`.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/clock.py check && python3 -I ci/catalogs.py check && python3 -I ci/steps.py check && python3 -I ci/readme.py check && bash ci/static-checks.sh` -- expected: exit 0.
- (loop) `bash ci/tests/python-unit.test.sh > "$TMPDIR/py.log" 2>&1; echo rc=$?` -- expected: rc=0, including `test_pack_first_list` and `test_readme_pack_first`.
- (loop) Slot D, compile only: `iris_doc_load` and `iris_doc_compile` of each new or changed class -- expected: clean.
- (loop) `bash ci/stack.sh up --name s151 --from "$D" > "$TMPDIR/s151.log" 2>&1; echo rc=$?` -- expected: rc=0.
- (loop) On `s151`, one class per call: `OcuDocket.Test.Flow.PackFirstListTest`, `OcuDocket.Test.Flow.CandidateKpiTest`, `OcuDocket.Test.Flow.RecomputeTest`, `OcuDocket.Test.Api.StripAreaTest`, `OcuDocket.Test.Flow.ShapeTest` -- expected: each total equals its `Test` methods, with 0 failed.
- (loop) On `s151`, one class per call: `OcuDocket.Test.Tier3.Flow.PackFirstListFlowTest`, `OcuDocket.Test.Tier3.Flow.DecisionFlowTest`, `OcuDocket.Test.Tier3.Flow.CandidateReconcileTest` -- expected: 0 failed. Record the minutes of each.
- (loop) `bash ci/stack.sh down --name s151` -- expected: gone, and `docker compose ls -a | grep ocd-epic-15` shows no stack of this story.
- (loop) `bash ci/tests/package-files.test.sh && bash ci/tests/readme.test.sh && bash ci/tests/addendum.test.sh` -- expected: rc=0.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: rc=0. It may move to the background; wait for it.
- (once) `bash ci/tier.sh 3 --from "$D" > "$TMPDIR/tier3.log" 2>&1; echo rc=$?` -- expected: rc=0. Wait for it.
- (once) `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done`, then the same for `[n-z]*` -- expected: no RED line.

**Shared surfaces:**
- The set of plug-ins detected when step 2a is on: every tier 2 or tier 3 class that switches 2a on and recomputes now also writes `pack-first-list__all` and, in tier 3, its issue. This covers `RecomputeTest`, `ChangesTest`, `ConfirmTest`, `ApproveTest`, `ReconcilerTest`, `ReconcileRulesTest`, `ListsCase` subclasses, `DecisionFlowTest`, `CandidateReconcileTest` L799, `ConfirmFlowTest`, `WithdrawTest` and `FailTest`.
- Python tests that run `recompute.run` or `plugins.detect` over the real groups with 2a on.
- The loaded `CandidateKpiDeclaration` subclasses (`CandidateKpiTest`).
- The catalogs (`ci/catalogs.py`).
- The README parts (`ci/readme.py`, `readme.test.sh`).
- The tier3 timeout pin (`package-files.test.sh`).
- Granted: a job's served `sentence` (`ShapeTest`, `StripAreaTest`).

Every test added or changed passes on a fresh environment, in either order.

**Planned mutations (Rule 19)** (apply, observe red, revert, then check that `git status --short` is unchanged):

| Mutation | Red test |
| --- | --- |
| Window of 8 days (`as-of + 8`) | `test_pack_first_list` Friday and Monday figures |
| Sort by expiry text only, dropping the last day | the order figure |
| Skip `can_ship`; list by `expiry <= as-of + minimum + 7` | the next-expiring agreement or the Monday figures |
| `detect` returns `[]` when no lot qualifies | the empty-list test, and tier 2 (c) withdrawn |
| Add `def plan` returning no operations | tier 2 (d): Confirm is no longer refused |
| `used` taken over as-of..as-of+6 (cut weeks) | the `used` figure |
| Ignore `settings["minimum-days"]` | the 14-day tests (tier 1 and tier 2 (b)) |
| Change one figure in a README marker | `test_readme_pack_first` |

**Mutations run (Rule 19)** (each applied to a copy, observed red, and reverted with a copy so the tree is byte-identical; the tier 2 ones on a throwaway stack):

- mutation: window of 8 days (cutoff as-of + 8) -> red: `test_pack_first_list` Friday, Monday and 14-day lists, the figures comparison.
- mutation: sort by last day only (drop the `stock._order` tie-break) -> red: `ListTest` order check and the figures comparison (the order figure). Sorting by expiry only is the same order as sorting by last day (the last day is the expiry less the minimum days less 1, within the window), so that variant stays green by construction.
- mutation: skip `can_ship` (list by `expiry <= as-of + minimum + 7`) -> red: `AgreementTest` (next-expiring agreement) and the figures.
- mutation: `detect` returns `[]` when no lot qualifies -> red: `EmptyListTest` (tier 1) and `PackFirstListTest` "the record is not withdrawn" (tier 2).
- mutation: add `def plan` returning no operations -> red: `ScanTest` and the list tests (the item acts), and on the stack the strip is no longer served as a list (tier 2).
- mutation: `used` taken over as-of..as-of + 6 -> red: the used figure in the Friday, 14-day and comparison tests.
- mutation: ignore `settings["minimum-days"]` -> red: the 14-day tests (tier 1) and `PackFirstListTest` 14-day method (tier 2).
- mutation: one figure of a README marker changed (4,457 to 4,458) -> red: `test_readme_pack_first` (`readme.py` figure check).
- mutation: the date cell of each row taken from the lot's expiry instead of its last day -> red: 4 tests of `test_pack_first_list` (the Friday, Monday and 14-day lists, which now compare each row's date and value cells with the lot's), reverted from a copy.
- mutation: a wrong `KindId` in `Ops/PackFirstListKpi.cls` (`pack-first-lizt`) -> red: `OcuDocket.Test.Tier3.Flow.PackFirstListFlowTest` as a class (`OnBeforeAllTests`: the declaration `OcuDocket.Ops.PackFirstListKpi` failed, `no catalog for pack-first-lizt.issue.name`, so no method ran) (class file loaded into the stack's SC namespace, reverted by loading the original; stack s151).
- mutation: `Flow/Shape.cls` `JobOf` renders `<kind>.job.sentence` unconditionally again (the every-placeholder check made a no-op) -> red: `OcuDocket.Test.Flow.ShapeTest.TestAJobSentenceWithAPlaceholderIsServedOnlyWhenTheItemHoldsThatParameter` (`no parameter used for zz-test-plain.job.sentence`) and `OcuDocket.Test.Flow.PackFirstListTest.TestWithNoLotToPackTheRecordStaysOpenAndTheStripReadsZeroLots` (`the strip is served` failed: the empty list's render raised) (class file loaded into the stack's SC namespace, reverted by loading the original; stack s151).
- mutation: a `plan` returning no operations added to `jobs/pack_first_list.py` -> red: `OcuDocket.Test.Flow.PackFirstListTest.TestAConfirmOfTheListIsRefusedNotOpenAndChangesNothing` (`the Confirm is refused not-open` failed; the recompute, the open record and the other methods of the class failed too, as the item now acts) (the mutated module copied over the stack's installed module in the container, reverted by copying the original back and checking it equals the package copy; stack s151).

- (QA) AC5, second recompute: mutation: the module's `detect` returns subject `all-2` from its second call on (a changed uid; the installed module copied over in the container, the Changes item restarted so the bridge reloads it, then reverted by copying the package copy back and `cmp` equal; stack s151q) -> red: `OcuDocket.Test.Tier3.Flow.PackFirstListFlowTest.TestASecondRecomputeAndReconcileLeaveOneIssueTheSameOne` (`after a second recompute the KPI still holds one issue` and `the record is open` failed).
- (QA) AC5, no option: mutation: `Product/Analysis.cls` gives a job's analysis one option (`addScenario` in the Else branch; class loaded into the stack's SC namespace, reverted by loading the original, stack s151q) -> red: `OcuDocket.Test.Tier3.Flow.PackFirstListFlowTest.TestTheListIsBackedByOneIssueWithAnAnalysisWithNoOptionAndNoTaskAndIsListed` (`it holds no option` failed). A mutation that only adds a `plan` to the module stays green in this class (a job's analysis ends before any option whatever its plan), so the Confirm refusal is pinned by `PackFirstListTest`, not here.
- (QA) No test file was created or changed by the QA stage; the class `PackFirstListFlowTest` was green on the stack before and after the mutations (2 methods).
- (CR) mutation: `_names` keyed on the row's `ID` again (the original module) -> red: `test_pack_first_list` `InstanceTablesTest` (tier 1, the instance row now has `ID` = row id and `uid` = part), and on stack s151c, with the original module copied over the imported one in the container and the item OcuDocket Changes restarted, `OcuDocket.Test.Flow.PackFirstListTest.TestTheStripItemIsAListWithNoConfirmAndItsRowsAreTheFilesInLastDayOrder` ("row N names the part of its lot by the product's name", rows 1 to 5); reverted by copying the package copy back (`cmp` equal) and restarting the item, then green again.
- (CR) mutation: the 14-day names worked at the context's minimum days -> red: `test_pack_first_list` `FiguresTest` (both dates) and `test_the_plain_names_follow_the_contexts_minimum_days_and_the_14_names_do_not` (the context "60" check); reverted from a copy, `shasum` equal.
- (CR) Stack s151c (release tree of the reviewed working tree), one class per call: `PackFirstListTest` 5/5, `ShapeTest` 31/31, `PackFirstListFlowTest` 2/2 (89 s), `DecisionFlowTest` 5/5 (241 s), `CandidateReconcileTest` 17/17 (31 s), 0 failed; torn down.

## Auto Run Result

Status: done
Blocking condition: none

Summary: Story 15.1 adds the `pack-first-list` kind at step 2a: the jobs module `python/ocudocket/jobs/pack_first_list.py` (detect and figures, no plan), its catalog `Text.PackFirstList`, its issue KPI `Ops.PackFirstListKpi`, the two `expected/` files, the README part `54-pack-first.md`, and tier 1, 2 and 3 tests. The orchestrator-granted edits are in: `Flow/Shape.cls` `JobOf` (a sentence is served only when the item holds every placeholder), a public `Text.Renderer.Names` with its `ci/seams.txt` line, and one `ShapeTest` method. No Design Notes (6) text was changed.

Files changed (new): `python/ocudocket/jobs/pack_first_list.py`, `src/OcuDocket/Text/PackFirstList.cls`, `src/OcuDocket/Ops/PackFirstListKpi.cls`, `expected/supplied/2026-12-11/pack-first-list.json`, `expected/supplied/2026-12-14/pack-first-list.json`, `docs/readme/54-pack-first.md`, `python/tests/test_pack_first_list.py`, `python/tests/test_readme_pack_first.py`, `src/OcuDocket/Test/Flow/PackFirstListTest.cls`, `src/OcuDocket/Test/Tier3/Flow/PackFirstListFlowTest.cls`.
Files changed (existing): `src/OcuDocket/Flow/Shape.cls`, `src/OcuDocket/Text/Renderer.cls`, `src/OcuDocket/Test/Flow/ShapeTest.cls`, `ci/seams.txt` (the grant); footprint extensions: `ci/signature.py` (Names in the Renderer members), `ci/tests/package-files.test.sh` and `.github/workflows/ci.yml` (tier3 term 3, timeout 101 to 104), `src/OcuDocket/Test/Ops/FigureGateTest.cls` (the expected-file list), `src/OcuDocket/Test/Tier3/Flow/DecisionFlowTest.cls` and `src/OcuDocket/Test/Tier3/Flow/CandidateReconcileTest.cls` (narrowed to their own kinds; Shared surfaces).

Review: this final pass was a re-dispatch at review (the earlier implement stage died before its finalize commit; its tree was kept and its three missing Rule 19 mutations were run first). The first pass logged 35 rows (1 root cause patched, a medium: the row date and value cells were never compared with the lots) and this re-dispatch logged 35 more (high 0, medium 0, low 27, false 8): nothing patched, nothing deferred, every row rejected with its reason in the Review Triage Log. U-138 confirmed: both `expected/` files name `pack-first-list.lots|units|value|used|order` and the `pack-first-list.14.*` figures, and the tier 1 figures test equals both files. Follow-up review recommended: false (this pass patched 0 high, 0 medium).

Verification (final tree, re-run in the re-dispatch): `ci/layers.py`, `signature.py`, `clock.py`, `catalogs.py`, `steps.py`, `readme.py` and `static-checks.sh` exit 0; `python-unit.test.sh` rc=0 (904 tests); `package-files`, `readme` and `addendum` shell tests rc=0. This pass changed no source, so no stack was started and `ci/tier.sh 2` and `3` were not repeated. They ran green on this same source in the implementation pass on the stack `s151`: `PackFirstListTest`, `CandidateKpiTest`, `RecomputeTest`, `StripAreaTest`, `ShapeTest`, `PackFirstListFlowTest`, `DecisionFlowTest` and `CandidateReconcileTest` with 0 failed; `ci/tier.sh 2` rc=0 (86 classes, 838 methods); `ci/tier.sh 3` rc=0 (11 classes, 72 methods, 2942 s); the `ci/tests` sweep showed no RED. The only edit after those runs is the tier 1 test `python/tests/test_pack_first_list.py` (run green above) and this spec.

Residual risks: (1) the three Rule 19 mutations named under Verification were demonstrated on 2026-12-08 by the re-dispatched runner's mutation step, each red in the named class and green again after the revert. (2) Tier 3 took 2942 s against 2718 s before, more than the new class alone explains because the other flow classes now also raise the list's issue; the timeout term of 3 follows the spec's rule and the first hosted run re-measures it. (3) The review layers did not run an instance test in this re-dispatch; AC5 (the issue flow) rests on the class-start mutation and the green full tier 3 run.
