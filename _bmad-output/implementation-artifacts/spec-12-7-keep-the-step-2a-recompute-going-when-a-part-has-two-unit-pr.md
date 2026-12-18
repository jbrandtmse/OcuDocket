---
title: 'Story 12.7: Keep the step 2a recompute going when a part has two unit prices'
type: 'bugfix'
created: '2026-12-09'
status: 'done'
baseline_revision: 'b8430eeb9b4909d60bc19cd53770176c5443ffd6'
baseline_commit: 'b8430eeb9b4909d60bc19cd53770176c5443ffd6'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/ARCHITECTURE-SPINE.md (AD-1 L106-115, AD-4 L149-160, AD-27 L492-506 only)'
warnings: [oversized]
deferred:
  - summary: >-
      An order line the engine cannot read (no quantity or no value) still stops every step 2a plug-in that reads prices: stock.unit_prices raises naming the line, not a part, so this story's set-aside does not cover it.
    evidence: |-
      stock.py L79-82 raises for such a line; remove_expired_stock.py L50-66 already filters such rows for itself and its doc says "the plans of other jobs create such rows". Out of DW-494's wording (two prices, a lot with no price). (inference) A job plan that creates a line with an empty value would stop the recompute the same way.
    location: python/ocudocket/engine/stock.py:unit_prices
    severity: medium (unverified on a live plan)
---

<intent-contract>

## Intent

**Problem:** One part with two unit prices, or a lot of a part with no price, stops the whole step 2a recompute. `stock.unit_prices` raises and `plugins.detect` lets the error through, so every decision, job and warning stays stale. Measured on the supplied tables plus one purchase order line of PART011 at a second price: `pack-first-list`, `shipping-rule` and `stop-buying` raise, and the recompute fails with "the part PART011 has two prices, 6.25 and 7.25".

**Approach:** Set the part aside and name it. The engine finds each part that breaks the one-price rule. The plug-in calls (detect, candidate, plan) then run over the tables without that part's lots, purchase order lines and the supply shipment lines of those lines. The recompute's result names each part with a reason code. Over the supplied tables nothing is set aside, so every figure stays byte-identical.

## Boundaries & Constraints

**Always:**
- The price rule stays in the engine (AD-4). `stock.unit_prices` keeps every answer and message it has today, refusals included, and `plugins.figures` stays strict, so the install's figure compare still refuses a dataset that breaks the rule.
- A named part is set aside the same way in `plugins.detect`, `plugins.candidate` and `plugins.plan`. So a decision's rows and an Approve's plan come from the tables its candidate came from.
- Names are plain data, `{"part": <part id>, "reason": "two-prices" | "no-price"}`, sorted by part. The core writes no sentence and no log line (AD-1, AD-15).
- Over the supplied tables nothing is set aside, the tables reach every plug-in unchanged, and every `expected/` file and AC figure of Epics 9 to 15 and Story 12.1 stays byte-identical.
- A plug-in call with tables that lack the inventory or order line table works as today (tier 3's `DecisionFlowTest` calls `plugins.detect` with `{}`).
- The pinned `def` lines in `ci/seams.txt` stay unchanged (`plugins.scan/figures/detect/plan/candidate`, every pinned `stock` function, `recompute.rows`).
- ASCII-only source. Comments state the contract, never this story's history.

**Never:**
- Drop or isolate a whole plug-in on an error. Its open record would be withdrawn and would not come back before a restore (AD-27).
- Make up a price for the part (an average, the first line's price, 0).
- Edit `python/ocudocket/kinds/**`, `python/ocudocket/jobs/**`, `python/ocudocket/warnings/**`, any other engine module, `contract/**`, any `src/OcuDocket/**` class, `items.py`, catalogs or `docs/readme/**`. Edit no test file Epic 16 also edits. Edit no line of Epic 24's block in `epics.md`.
- Cover order lines the engine cannot read (see `deferred:`).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Supplied tables | supplied, as of 2026-12-11 and 2026-12-14 | `skipped` is `[]`; candidates equal today's (the four of `pack-first-list`, `remove-expired-stock`, `shipping-rule`, `stop-buying`) | none |
| Two prices | supplied plus one purchase order line of PART011, quantity 1, at the part's price plus 1 | same candidate uids as supplied; each candidate equals what detect gives over the tables with PART011's lots, purchase order lines and their supply shipment lines set aside; `skipped` = `[{"part": "PART011", "reason": "two-prices"}]` | no PluginError |
| Lot with no price | supplied plus one lot of PROD001 (a basket with no purchase order line), quantity 5 | every candidate byte-identical to supplied (measured); `skipped` = `[{"part": "PROD001", "reason": "no-price"}]` | no PluginError |
| Both at once | the line and the lot above together | both named, sorted by part | none |
| Same price twice | a second line of PART011 at its exact price | nothing set aside; candidates equal supplied | none |
| Zero-quantity line | a line of PART011 of quantity 0 at any value | not a price; nothing set aside | none |
| Rows and plan | `plugins.candidate` (the shipping rule) and `plugins.plan` (`relax-14`) over the two-price tables | the same answer as over the set-aside tables; no raise | none |
| No tables | `plugins.detect` with tables `{}` | each plug-in gets `{}` as today | as today |

</intent-contract>

## Code Map

- `python/ocudocket/engine/stock.py` -- granted. `unit_prices` L66-91 is the one price rule: lines of quantity at or below 0 are skipped L76-77, an unreadable line raises naming the line L79-82, a second price raises L85-86, and a lot of quantity above 0 with no price raises L88-90. `inventory_lots` L39-58 raises on a lot it cannot read. `INVENTORY` and `ORDER_LINES` are at L16-17. The module is pure and imports no engine module (`deliveries` imports `stock`, so `stock` cannot import `deliveries`).
- `python/ocudocket/plugins.py` -- the module is here, not under `engine/` (no `engine/plugins.py` exists). `detect` L200-225, `candidate` L228-240, `plan` L251-283 (passes `tables` to the module's plan, L275), `figures` L130-155 (stays strict), `_called` L158-169 (wraps any exception as `PluginError` naming the module). Imports L24-31.
- `python/ocudocket_io/recompute.py` -- `run` L36-48 returns `{"ran", "candidates"}`, with an early return L43-44 when no plug-in is on. `rows` L51-68 calls `plugins.candidate`. `plan` L71-96 calls `plugins.detect` then `plugins.plan` with the same tables. This file is the pending ruling (Design Notes).
- `python/ocudocket/engine/deliveries.py` L21 `LINES = "SC_Data.SupplyShipmentLine"`, rows keyed `OrderLineId` and `ProductId` (L53). Read-only: reuse the constant.
- `src/OcuDocket/Flow/CandidateWriter.cls` L71, L80 -- read-only. It reads only `result.ran` and `result.candidates`, so a third key changes nothing on IRIS.
- `src/OcuDocket/Test/Tier3/Flow/DecisionFlowTest.cls` L453 -- read-only. Calls `ocudocket.plugins:detect` with tables `{}`.
- `python/ocudocket/jobs/remove_expired_stock.py` L1-6, L43-66 -- contended, read-only. It already filters the rows it cannot read with `_reads`/`_readable`, and over two prices it returns `[]` (measured). Its doc relies on `unit_prices` refusing, which this story keeps.
- `python/ocudocket/jobs/pack_first_list.py` L89-93 -- contended, read-only. It prices only the listed parts.
- `ci/signature.py` L253-260, L343-345 -- the pinned seams. New functions are allowed; changed `def` lines of pinned ones are not.
- `python/tests/test_engine_stock.py` L255-281 -- pins `unit_prices`' refusals. It must stay green unchanged.
- `python/tests/test_recompute.py` L147, L153 -- assert the whole early-return dict `{"ran": [], "candidates": []}`. This is a shared surface under option A.
- `python/tests/test_stop_buying.py` L31-40 -- the pattern for loading the supplied tables (`csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())`) and a context (`asOf`, `horizon` from the manifest, `settings`).

## Tasks & Acceptance

**Execution:**
- `python/ocudocket/engine/stock.py` -- add `unpriced_parts(tables)`. It returns the sorted list of `{"part", "reason"}`: `two-prices` for a part with two readable lines of quantity above 0 at different exact prices, and `no-price` for a part with a readable lot of quantity above 0 and no such line. Rows the engine cannot read are not judged here: their refusal stays where it is today. A missing inventory or order line table counts as no rows. Share the line-price reading with `unit_prices` (one private helper, Rule 2), so both apply one rule. `unit_prices`' answers and messages stay unchanged. -- DW-494; AD-4.
- `python/ocudocket/plugins.py` -- add a public `unpriced(tables)` (returns `stock.unpriced_parts(tables)`) and a private set-aside. It takes the named parts' rows out of `stock.INVENTORY`, `stock.ORDER_LINES` and `deliveries.LINES` (by `ProductId`, and by `OrderLineId` of a removed line). It returns the very same `tables` object when nothing is named, and touches no other table. Apply it at the top of `detect`, `candidate` and `plan`, before any module is called. `figures` and `scan` stay as they are. Update the module doc and the three docstrings. -- DW-494.
- `python/ocudocket_io/recompute.py` -- (option A, ruled by the lead) `run` returns `{"ran", "candidates", "skipped"}`, with `skipped` = `plugins.unpriced(tables)`, and `[]` in the early return. Update its docstring and the module doc. -- DW-494, "named in the recompute's result".
- `python/tests/test_recompute.py` -- the two early-return assertions (L147, L153) expect `"skipped": []`. -- shared surface.
- `python/tests/test_unpriced_part.py` -- new tier 1 module over the supplied tables (pattern of `test_stop_buying.py` L31-40). It covers every I/O matrix row at both as-of dates. For the recompute rows it calls `recompute.run(dataset_cache.SUPPLIED, ["0", "1", "2a"], context, None)` with `ocudocket_io.recompute.tables_module.read` patched to return the changed tables (`unittest.mock.patch`). The oracle for "the other parts" is detect over the tables with the part's rows taken out by the test itself. -- AC 1 to 4.
- Story 24.2 note -- write nothing outside this spec. The lead routes the note in Design Notes. -- DW-494 ("tell Story 24.2 the one-price rule").

**Acceptance Criteria:**
- AC 1: Given the supplied tables plus one purchase order line of PART011 at a second unit price, when the step 2a recompute runs (`recompute.run`, both as-of dates), then it returns without error, lists the same candidate uids as over the supplied tables, each candidate equals detect over the tables with PART011's lots, purchase order lines and their supply shipment lines set aside, and `skipped` is `[{"part": "PART011", "reason": "two-prices"}]`.
- AC 2: Given the supplied tables plus a lot of PROD001 with no price, when the recompute runs, then every candidate is byte-identical to the supplied tables' and `skipped` is `[{"part": "PROD001", "reason": "no-price"}]`.
- AC 3: Given the supplied tables, when the recompute and the reference figures run, then `skipped` is `[]`, the candidates equal today's, `git diff --quiet -- expected docs` holds, and `bash ci/tests/python-unit.test.sh` passes with every earlier test unchanged except the two `test_recompute.py` lines.
- AC 4: Given the two-price tables, when a decision's rows (`plugins.candidate`) and an Approve's plan (`plugins.plan`, `shipping-rule` `relax-14`) are worked, then each equals its answer over the set-aside tables and nothing raises.
- AC 5: Given this story's tree, when `bash ci/tier.sh 2` runs, then it ends `PASS tier 2` with 0 failed methods, the method count equal to the source's, and every script rc=0.
- AC 6: Given Story 24.2's plan, when the lead routes this spec's "Story 24.2 note", then the note states the one-price rule and what a part that breaks it does to step 2a. No line of Epic 24's block is edited by this story.

### Review Findings

Code review 1, 2026-12-09 (full-opus; blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 35 raw findings: 21 group into 13 entries (medium 4, low 9); 14 are rejected (listed below with one sub-case of the lot entry).

- [x] [Review][Decision] The set-aside clears a part-shipped order's shipped fact, so stop buying lists another part's line on it as stoppable -- `stop_buying._worked` finds a shipped order only through an order line that has a supply shipment line, and `_set_aside` removes the named part's lines. Measured on the supplied tables, 2026-12-11: a second price on PART005 makes PART007's line `...3c4-20` stoppable, and on PART008 makes PART009's `...dfa-10` stoppable (both orders `PartialShip`); an Approve "cancel" would cancel it. PART011, the AC case, is unaffected: every other part's row is unchanged, only its own rows and the totals move. Resolved: medium, in-epic (the fix is in `kinds/stop_buying.py`, which this story may not edit) -- `routed` to 12-2 as DW-514, fix-risk med. Lead for the fix: on the supplied tables an order is not `Open` exactly when it has a shipped line (1360 of 1360), so reading the order status keeps every supplied figure.
- [x] [Review][Patch] A named part's unreadable lot was set aside with it, so its refusal vanished (Boundaries: "their refusal stays where it is today") [python/ocudocket/engine/stock.py:128] -- the part of a lot `_lot` cannot read now joins `unread`, as an order line's part does. fix-risk low.
- [x] [Review][Patch] `two - unread` unpinned: no test has a part with a second readable price and an unreadable line [python/tests/test_unpriced_part.py UnreadableRowTest]. fix-risk low.
- [x] [Review][Patch] The skip of an unreadable lot in `unpriced_parts` unpinned (remove-expired-stock's own tolerance through `plugins.candidate`) [python/tests/test_unpriced_part.py UnreadableRowTest]. fix-risk low.
- [x] [Review][Patch] `test_the_figure_compare_stays_strict` never called `plugins.figures` (Always: "`plugins.figures` stays strict"; AC 3) [python/tests/test_unpriced_part.py:128]. fix-risk low.
- [x] [Review][Patch] SuppliedTest compared the recompute with detect over the same object through the same set-aside, which cannot fail [python/tests/test_unpriced_part.py:123] -- the oracle is detect with the set-aside switched off. fix-risk low.
- [x] [Review][Patch] BothTest's oracle left the PROD001 lot for the code under test to remove [python/tests/test_unpriced_part.py:271]. fix-risk low.
- [x] [Review][Patch] "Same price twice" asserted only uids [python/tests/test_unpriced_part.py:187] -- the three plug-ins other than stop buying are now byte-identical to supplied (see Spec Change Log). fix-risk low.
- [x] [Review][Patch] `recompute.rows`, the path a decision's rows take on IRIS, never ran over the two-price tables [python/tests/test_unpriced_part.py TwoPricesTest]. fix-risk low.
- [x] [Review][Patch] `recompute.py`'s module doc was not updated (Execution task) [python/ocudocket_io/recompute.py:1]. fix-risk low.
- [x] [Review][Patch] `plugins.py`'s module doc omitted the shipment lines that name the part, and said the rows are not read [python/ocudocket/plugins.py:24]. fix-risk low.
- [x] [Review][Defer] The set-aside can withdraw a kind's open record for good (AD-27) when its whole condition rests on the named part [python/ocudocket/plugins.py:_set_aside] -- deferred: `by-design` DW-515. The set-aside is the ruled approach, and "not returned" is the kind's condition being false over the tables it gets. No priced part triggers it at either date (16 parts measured), and the demo reset restores. Not in the Residual risks above; recorded here.
- [x] [Review][Defer] The module docs of `jobs/remove_expired_stock.py` (L2-5) and `jobs/pack_first_list.py` (L22-24) still say two prices make plan or detect refuse; through `plugins` the part is now set aside [python/ocudocket/jobs/remove_expired_stock.py:2] -- deferred: `wontfix-accepted` DW-516 (contended, out of grant; `reopen_if` a story edits either file).
- Ledger note for the lot patch: an unreadable row still stops step 2a -- occurrence appended to DW-513 (escalated). Lots now follow the order-line rule, so the decision sheet decides both together.

**Rejected (14, plus one sub-case):**
- An inventory table without the order line table drops every lot (acceptance) -- low: no product path sends one (`run`, `rows` and `plan` read every manifest table); the Execution text rules "a missing table counts as no rows".
- `unpriced_parts` does more than the Execution text says (the unread exclusion) (acceptance) -- the fix edits the spec under review.
- The rule is written twice (acceptance) -- low: the row reading is shared; the remaining three lines are the two outcomes (raise and collect), and `unit_prices`' messages must stay.
- The QA test is not committed (acceptance) -- false: stages may not commit; the lead commits.
- `detect` could copy the tables after the set-aside unseen (blind) -- low: a shallow copy gives the modules the same rows; the candidate equalities pin the content.
- A raw KeyError for a row without a column (edge) -- low: `tables.read` gives every column under its CSV header, a NULL as "".
- A lot with a blank part is named "" (edge) -- low: needs a NULL part on a lot plus blank-part shipment lines of other parts' lines; neither is in the supplied data, and the fix adds a guard.
- A shipment line naming the named part but shipping another part's line is removed (edge) -- low: inconsistent data (every supplied shipment line names its line's part); the fix adds a branch.
- A named part's unreadable supply shipment line is removed unread (blind, edge) -- low: the part is already named and its rows count nowhere; refusing it here would copy `deliveries`' row reading (Rule 2).
- Nothing on IRIS reads `skipped` (edge) -- by design: lead ruling A.
- `decimal_of` rounds a non-terminating price (edge) -- low: the target is PART011 at 25/4 in the pinned dataset; a dataset change fails loudly.
- The "alone" subtest cannot fail under a change to the exclusion (gap) -- low: it pins the Never clause and goes red under a set-aside that drops unreadable rows; DW-513's fix is meant to update it.
- AC 5 and AC 6 have no `mutation:` line (gap) -- false: AC 5 is the tier 2 run itself and AC 6 a routing step, so neither has a pinning test.
- The tests need the dataset cache (gap) -- low: the same pattern as `test_stop_buying`; a cold cache fails loudly and `python-unit.test.sh` fetches first.
- The Verification loop commands use `-I` (gap) -- the fix edits the spec under review (measured and reported by the implement stage).

## Spec Change Log

- Plan halted `blocked` (intent gap: where to name the part). Lead ruling (decide, plan clarification round 1 of 3): option A. See Design Notes "Ruling".
- Code review 1 (clarification, the frozen row is not edited): the I/O row "Same price twice" says "candidates equal supplied". A second PART011 line at its exact price is a real line on order, so stop buying's value on order rises by its value (415894.50 to 415900.75; measured: only `stop-buying__all` differs, at both dates). The row's intent is "nothing set aside; the tables reach the plug-ins unchanged", which the test pins (nothing named, the same tables object, the same uids, and the other three candidates byte-identical to supplied).

## Review Triage Log

### 2026-12-09 — Review pass
- verdicts: 4 layers reported (blind 9, edge 9, verification-gap 7 groups, intent audit descriptive); grouped by root cause into the rows below — high 0, medium 2, low 12, false 0, maybe-false 0
- findings:
  - `[medium]` `[patch]` blind 1, edge 1 and 9, gap "other": a part with a lot and only an unreadable order line is named no-price and set aside, hiding the refusal the spec keeps — patched: `unpriced_parts` names no part that has an unreadable order line; test and mutation line added.
  - `[low]` `[patch]` blind 2 (a lot's validity depends on its expiry): same cause as the row above for lots; an unreadable lot is not judged by design, and the pricing pass is unchanged — no change beyond the patch above.
  - `[medium]` `[patch]` gap: the `ProductId` clause of the shipment-line set-aside is unpinned — patched: orphan shipment line added to the set-aside test; mutation line added.
  - `[low]` `[patch]` gap: the sort by part is not exercised — patched: `test_the_order_is_by_part_whatever_the_reason`; mutation line added.
  - `[low]` `[patch]` gap: `NoTablesTest` compares `{}` with `{}` — patched: `assertIs`.
  - `[low]` `[patch]` gap: mutation lines missing for the sort, the shipment clause and the unreadable row — patched: three lines added.
  - `[low]` `[patch]` edge 5 and gap (spec loop command `-I`): measured and reported; the loop was run without `-I` (the form `python-unit.test.sh` uses) — no code change.
  - `[low]` `[reject]` blind 3, intent: nothing on IRIS reads `skipped` — by design (lead ruling A: the key is the name; no Flow edit granted).
  - `[low]` `[reject]` blind 4: ObjectScript tests assert the old shape — `CandidateWriter` reads only `ran` and `candidates`; `RecomputeTest` runs in the verification loop on `s127`.
  - `[low]` `[reject]` blind 5, 7, 8 and style points; edge 2, 3, 4, 6, 7, 8; gap SuppliedTest and cold cache; intent readings and rule-twice note: theoretical or cosmetic (a row missing a column, a None part id, a blank order line id, the duplicated scan, an early return that reads no table, hardcoded columns), and each fix adds guards or branches; the intent audit is descriptive.
  - `[low]` `[reject]` edge 5 (order line table absent, inventory present): spec-bound ("a missing table counts as no rows"); closed by-design.

## Design Notes

**Ruling (lead, plan round 1, decide): option A.** `recompute.run` adds `"skipped"`. Checked: no file under `contract/**` defines the recompute's result; `python/ocudocket_io/recompute.py` is outside `engine/**`, `contract/**` and `Flow/**`, is not contended, and neither Epic 16 nor Epic 17 edits it (their branches checked 2026-12-09); the key is additive and `CandidateWriter` reads only `ran` and `candidates`. The AC allows the result ("in the recompute's result or log"), so the Flow grant that "A plus log" needs is not asked for (smaller is better). Rejected: A plus log (needs an ungranted Flow edit beyond the AC). The set-aside design (Decided in-stage 1-2) is confirmed. Both files are footprint extensions, reported.

**Clarification Needed (lead ruling; plan halted `blocked`).** Naming the part "in the recompute's result or log" needs something the grant does not cover. The brief says a new field in the recompute's result is a contract change to escalate. Measured: no existing channel can carry the name. The core may not log (AD-1: no `iris` import, no file). `Rules.Bridge` has no notice channel (`Call`, `Tool`, `Plugins` only). `plugins.detect` returns only the candidate list. The result `{"ran", "candidates"}` has no free field. A note on a decision would be new public text in contended kinds. Options:
- **A (recommended):** `python/ocudocket_io/recompute.py` `run` adds `"skipped": [{"part", "reason"}]`. This touches no contract file, no Flow class and no catalog. `CandidateWriter` reads only `ran` and `candidates` (L71, L80). The file is outside the footprint and uncontended (Rule 11(b): a footprint extension, reported), and two tier 1 assertions change. The name then lives in the result, which only tests read today.
- **A plus log:** additionally, `src/OcuDocket/Flow/Recompute.cls` `Apply` writes one `$$$LOGWARNING` per skipped part after the bridge call, so an operator sees it in the production's event log. This needs a Flow grant for `Recompute.cls` (12.7 has none) and a tier 2 test on a stack.
- Rejected: dropping the failing plug-in (AD-27, below); a made-up price; a catalog note.
On ruling A, this spec is ready as written: set `status: ready-for-dev`. On "A plus log", re-plan (`status: draft`) to add the Flow task and its tier 2 test.

**Governing ADs:** AD-4 (the price rule and the set-aside test live in the engine, and `stock` stays the one price rule), AD-27 (a plug-in "not returned" is withdrawn for good: its Prevents line is "a recompute of some kinds withdrawing the others"), AD-1 (pure core: names are data, no log from Python), AD-15 (reason codes, no sentences), AD-9 (an Approve's plan comes from the tables its candidate came from), AD-22 (tier 1 pins it, tier 2 stays green). F-13: no AD conflict with the recommended design. Per-plug-in isolation would conflict with AD-27, so it is not planned.

**Decided in-stage:**
1. Set the part aside rather than isolate a plug-in: AD-27, measured (three of five plug-ins fail on one bad line).
2. "Set aside" means the part's lots, its purchase order lines and the supply shipment lines of those lines. Its demand, sales and BOM rows stay. Measured on the supplied tables: with PART001, PART005 or PART011 at a second price, every plug-in still raises its candidate at both dates, and only candidates whose figures include the part differ. With a lot of PROD001, all four candidates are byte-identical. Dropping every row that names the part also worked for components. For a basket, though, it would remove the basket's demand and change other parts' need, so it is not planned. (inference) A later "order short parts" kind would see a two-price part as unsupplied. That kind is not built; the name in `skipped` is its signal.
3. No made-up price. `unit_prices` and `plugins.figures` stay strict: the refusal is the contract that `remove_expired_stock`'s doc and the install's figure compare rely on (DW-352 is the install-time form).
4. The grant names `python/ocudocket/engine/plugins.py`. The module is `python/ocudocket/plugins.py`, which is outside the shared `engine/**` and uncontended, so editing it is a footprint extension (reported).
5. The set-aside lives in `plugins.py` because it reads `deliveries.LINES`, and `stock` cannot import `deliveries`. The rule (`unpriced_parts`) lives in `stock`.

**Ledger inbox:** DW-494 is addressed by AC 1 to 6 and every Execution task.

**Integration / reuse (Rules 1, 2):** No new service. `stock.unpriced_parts` extends `unit_prices`' rule through a shared helper, not a copy. Consumed-by: `plugins.detect`, `plugins.candidate` and `plugins.plan` (this story); `recompute.run`'s `skipped` (this story, option A); Story 24.2 (the one-price rule). Integration AC: AC 1. The recompute (`recompute.run`, the call `Flow.Recompute.Apply` makes) reads it, and its result names the part while every candidate is still returned. Consumes: `deliveries.LINES`, `csv_files.read`, `dataset_cache`.

**Story 24.2 note (for the lead to route; one-price rule):** In a dataset, every purchase order line of quantity above 0 of one part has the same exact unit price (Value over Quantity), and every part with a lot of quantity above 0 has at least one such line. A purchase order line that Story 24.2 creates must carry its part's unit price. A part that breaks the rule is set aside at step 2a and named in the recompute's result (Story 12.7): its lots and purchase order lines then count in no decision or job. Separately, the install's figure compare refuses the dataset.

**Footprint extensions (report):** `python/ocudocket/plugins.py` (granted in intent), `python/ocudocket_io/recompute.py` (ruling A), `python/tests/test_recompute.py`, `python/tests/test_unpriced_part.py` (new).

## Verification

**Setup:** Every call exports `TMPDIR=<stage scratchpad>`. Tier 1 runs from `python/` as `PYTHONDONTWRITEBYTECODE=1 python3 -I -B -m unittest <modules>` (Python 3.12; `python3 -I ci/dataset.py fetch` first if the cache is cold). Stack `s127`, built from the working tree the way Story 12.6 did it: `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-127; bash ci/release-tree.sh --ref "$t" "$D"`, then `OCD_STACK_CAP=8 bash ci/stack.sh up --name s127 --from "$D" > "$TMPDIR/s127-up.log" 2>&1; echo rc=$?`. Down with `bash ci/stack.sh down --name s127`. One class per session call, as in Story 12.6 ("Class call C"). Never on slot A.

**Commands:**
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 python3 -I -B -m unittest tests.test_unpriced_part tests.test_plugins tests.test_recompute tests.test_recompute_plan tests.test_recompute_rows tests.test_engine_stock` -- expected: OK.
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 python3 -I -B -m unittest tests.test_stop_buying tests.test_shipping_rule tests.test_pack_first_list tests.test_remove_expired_stock tests.test_reference_figures` -- expected: OK, unchanged.
- (loop) `python3 -I ci/layers.py check && python3 -I ci/signature.py check && python3 -I ci/clock.py check && bash ci/static-checks.sh` -- expected: exit 0.
- (loop) `git diff --quiet -- expected docs contract src python/ocudocket/kinds python/ocudocket/jobs python/ocudocket/warnings && git status --short` -- expected: exit 0. Only `stock.py`, `plugins.py`, `recompute.py`, `test_recompute.py` and the new test are changed.
- (loop) On a fresh `s127`, one class per call: `OcuDocket.Test.Flow.RecomputeTest`, `OcuDocket.Test.Flow.StopBuyingListTest`, `OcuDocket.Test.Api.ShippingRuleTest`, `OcuDocket.Test.Flow.PackFirstListTest`, then `OcuDocket.Test.Ops.AfterInstallTest`. Expected: each passes its full count (`StopBuyingListTest` 3, `ShippingRuleTest` 6, `PackFirstListTest` 5, `AfterInstallTest` 15). Then `bash ci/stack.sh down --name s127`.
- (once) `bash ci/tests/python-unit.test.sh > "$TMPDIR/py.log" 2>&1; echo rc=$?` -- expected: rc=0, PASS.
- (once) With `s127` down: `OCD_STACK_CAP=8 bash ci/tier.sh 2 > "$TMPDIR/tier2.log" 2>&1; echo "rc=$?" >> "$TMPDIR/tier2.log"`. It runs about 21 minutes and moves to the background: poll `tail -n 3 "$TMPDIR/tier2.log"` with short foreground calls until the `rc=` line appears, and start nothing stateful meanwhile. Expected: `PASS tier 2: 91 classes, 900 methods, 15 scripts` (or the counts `bash ci/tier.sh 2 --list` prints) and `rc=0`.
- (once) `bash ci/stack.sh ls` -- expected: no `s127` and no `tier2` project of this worktree left.

**Shared surfaces:** the tables every plug-in receives through `plugins.detect`, `candidate` and `plan` (unchanged unless a part breaks the rule); the shape of `recompute.run`'s result (a third key `skipped`; `test_recompute.py` L147 and L153 assert the whole dict; on IRIS, `CandidateWriter` reads only `ran` and `candidates`). Every test added or changed passes on a fresh environment, in either order.

**Planned mutations (Rule 19).** Apply each to the working tree, observe red, restore with `git checkout -- <file>` (or `cp` from a scratchpad backup), and confirm `git status --short` and `git diff --stat` are unchanged:

| Mutation | Red |
| --- | --- |
| `plugins.detect` calls the modules with the raw tables (AC 1) | the two-price test: PluginError "two prices" |
| `unpriced_parts` skips the lot check (AC 2) | the no-price test: PluginError "no price" |
| the set-aside keeps the supply shipment lines of a removed line (AC 1) | the two-price test (inference: `deliveries.shipment_totals` raises "has no price" for PART011) |
| `plugins.plan` uses the raw tables (AC 4) | the rows-and-plan test |
| `recompute.run` leaves `skipped` out (AC 1, 2) | the naming assertions |
| the set-aside copies the tables when nothing is named (AC 3) | the identity assertion (`is`) over the supplied tables |

mutation: `plugins.detect` calls the modules with the raw tables (AC 1) -- red: `test_unpriced_part` BothTest and NoPriceTest raise PluginError "two prices" and "has a lot on hand and no price"; reverted, tree byte-identical.
mutation: `unpriced_parts` skips the lot check (AC 2) -- red: NoPriceTest `test_a_lot_with_no_price_is_named_and_every_candidate_is_the_supplied_one` and BothTest fail on `skipped`; reverted, tree byte-identical.
mutation: the set-aside keeps the supply shipment lines of a removed line (AC 1) -- red: TwoPricesTest `test_the_set_aside_takes_the_lots_the_lines_and_their_shipment_lines_and_nothing_else` (a shipment line of a removed order line that names another part); on the supplied tables alone it stays green, because every shipment line there names its line's part; reverted, tree byte-identical.
mutation: `plugins.plan` uses the raw tables (AC 4) -- red: ProbeTest `test_detect_candidate_and_plan_each_get_the_tables_without_the_part` (the shipping rule's plan reads no price, so the probe job's plan carries the proof); reverted, tree byte-identical.
mutation: `plugins.candidate` uses the raw tables (AC 4) -- red: ProbeTest and TwoPricesTest `test_the_rows_of_a_decision_and_the_plan_of_an_approve_come_from_the_set_aside_tables` raise; reverted, tree byte-identical.
mutation: `recompute.run` leaves `skipped` out (AC 1, 2) -- red: SuppliedTest, TwoPricesTest, NoPriceTest and BothTest (KeyError on `skipped`); reverted, tree byte-identical.
mutation: the set-aside copies the tables when nothing is named (AC 3) -- red: `test_the_tables_reach_every_plug_in_as_the_very_same_object` and the same-price and zero-quantity tests; reverted, tree byte-identical.
mutation: `unpriced_parts` returns its names unsorted (AC 1, 2) -- red: BothTest `test_the_order_is_by_part_whatever_the_reason`; reverted, tree byte-identical.
mutation: the set-aside keeps the shipment lines that name the part but whose order line is not removed (AC 1) -- red: TwoPricesTest `test_the_set_aside_takes_the_lots_the_lines_and_their_shipment_lines_and_nothing_else` (an orphan shipment line of the part); reverted, tree byte-identical.
mutation: `unpriced_parts` names a part whose only order line cannot be read as no-price (AC 1, 2: an unreadable row is not judged) -- red: UnreadableRowTest `test_a_part_with_a_lot_and_only_an_unreadable_line_is_not_named_so_its_refusal_stays`; reverted, tree byte-identical.

**QA stage (re-observed, one mutation per AC; each applied, red observed, restored; `git status --short` and `git diff --stat` unchanged and the two source files byte-identical to a scratchpad copy):**

mutation: (QA) `plugins.detect` no longer sets the part aside (AC 1) -- red: `test_unpriced_part` TwoPricesTest `test_the_part_is_named_and_every_candidate_is_the_set_aside_tables` and 11 more errors/failures (BothTest, NoPriceTest, ProbeTest); restored, tree unchanged.
mutation: (QA) `unpriced_parts` never names a lot with no price (AC 2) -- red: NoPriceTest `test_a_lot_with_no_price_is_named_and_every_candidate_is_the_supplied_one` and BothTest (2); restored, tree unchanged.
mutation: (QA) `_set_aside` copies the tables when nothing is named (AC 3) -- red: SuppliedTest `test_the_tables_reach_every_plug_in_as_the_very_same_object`, the same-price, zero-quantity, NoTables and new unreadable-line tests (6); restored, tree unchanged.
mutation: (QA) `plugins.plan` uses the raw tables (AC 4) -- red: ProbeTest `test_detect_candidate_and_plan_each_get_the_tables_without_the_part`; restored, tree unchanged.
mutation: (QA) `unpriced_parts` names a part that has an unreadable order line (the exclusion) -- red: UnreadableRowTest `test_a_part_with_a_lot_and_only_an_unreadable_line_is_not_named_so_its_refusal_stays` and the new `test_the_recompute_still_refuses_naming_the_line_and_sets_nothing_aside` (with a lot of its part); restored, tree unchanged.
AC 5 (tier 2) and AC 6 (the Story 24.2 note, routed by the lead) have no tier 1 test: AC 5 was run by the implement stage (PASS tier 2: 91 classes, 900 methods) and not re-run here.

Test files created or extended (QA): `python/tests/test_unpriced_part.py` (QA) -- one test added to `UnreadableRowTest` (`test_the_recompute_still_refuses_naming_the_line_and_sets_nothing_aside`: `recompute.run` over a line with an empty value, alone and with a lot of its part, still raises PluginError naming the line and `_set_aside` returns the very same tables). Final run: `bash ci/tests/python-unit.test.sh` PASS (1073 tests), `bash ci/static-checks.sh` PASS.

**Code review 1 (each applied, red observed, restored from a scratchpad copy; `git status --short` and `git diff --stat` unchanged):**

mutation: (CR) `unpriced_parts` names a two-price part that has an unreadable line (`two - unread` to `two`) -- red: UnreadableRowTest `test_a_part_with_two_prices_and_an_unreadable_line_is_not_named_so_the_recompute_still_refuses` and `test_an_unreadable_lot_is_not_judged_and_its_part_is_never_named`; restored, tree unchanged.
mutation: (CR) an unreadable lot does not keep its part from being named (the lot loop's `unread.add` removed) -- red: UnreadableRowTest `test_an_unreadable_lot_is_not_judged_and_its_part_is_never_named`; restored, tree unchanged.
mutation: (CR) `unpriced_parts` refuses an unreadable lot (no try around `_lot`) -- red: the same test (ValueError before remove-expired-stock is asked); restored, tree unchanged.
mutation: (CR) `plugins.figures` sets the part aside (AC 3, Always "figures stays strict") -- red: SuppliedTest `test_the_figure_compare_stays_strict` [two prices] and [no price]; restored, tree unchanged.
mutation: (CR) `_set_aside` takes PART011 out although nothing is named (AC 3) -- red: SuppliedTest `test_nothing_is_named_and_the_candidates_are_the_four_kinds_and_jobs` at the today-oracle assertion, both dates; restored, tree unchanged.
mutation: (CR) `plugins.candidate` uses the raw tables (AC 4) -- red: TwoPricesTest `test_the_rows_a_decision_shows_come_from_the_set_aside_tables` (both dates), `test_the_rows_of_a_decision_and_the_plan_of_an_approve_come_from_the_set_aside_tables` and ProbeTest; restored, tree unchanged.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** A part that breaks the one-price rule (two prices, or a lot with no price) is set aside and named, and the step 2a recompute goes on. `stock.unpriced_parts` finds the parts; `plugins.detect`, `candidate` and `plan` run over the tables without that part's lots, purchase order lines and the supply shipment lines of those lines; `recompute.run` returns `skipped` (lead ruling A). Over the supplied tables nothing is set aside and the very same tables object reaches every plug-in. `unit_prices` and `plugins.figures` stay strict.

**Files changed.**
- `python/ocudocket/engine/stock.py` -- `unpriced_parts`, shared `_line_price` and `_lot` helpers; a part with an unreadable order line is never named.
- `python/ocudocket/plugins.py` -- `unpriced`, the private `_set_aside`, applied first in `detect`, `candidate` and `plan`.
- `python/ocudocket_io/recompute.py` -- `run` returns `skipped`.
- `python/tests/test_recompute.py` -- the two early-return dicts.
- `python/tests/test_unpriced_part.py` -- new, 19 tests over every matrix row. The "Same price twice" row asserts nothing named, the same tables object and the same candidate uids (not equal figures: a second line at the same price adds to stop-buying's value on order, measured).

**Review.** Four layers. Patches applied: an unreadable order line made its part look unpriced (now never named); the shipment-line `ProductId` clause and the sort by part are pinned by new tests; `NoTablesTest` asserts identity; three mutation lines added. Deferred: none new. Rejected: the findings listed in the triage log, each with its reason.

**Follow-up review recommendation:** `followup_review_recommended: true`. Two medium entries were patched on this first pass. The unverified risk: the new unreadable-row exclusion in `unpriced_parts` was checked only by its own test and mutation, not by a second review.

**Verification.** Tier 1 loop lists (135 and 130 tests) OK; `ci/layers.py`, `ci/signature.py`, `ci/clock.py`, `ci/static-checks.sh` pass; `git diff --quiet -- expected docs contract src kinds jobs warnings` holds. On a fresh `s127`: RecomputeTest 14, StopBuyingListTest 3, ShippingRuleTest 6, PackFirstListTest 5, AfterInstallTest 15, all pass. `bash ci/tests/python-unit.test.sh` PASS (1072 tests). `bash ci/tier.sh 2`: PASS tier 2: 91 classes, 900 methods, 15 scripts, rc=0. `s127` is down and no stack of this worktree is left. The spec's `-I -B -m unittest tests.x` form fails with "No module named tests"; the loop ran without `-I`.

**Footprint extensions (report):** `python/ocudocket/plugins.py`, `python/ocudocket_io/recompute.py`, `python/tests/test_recompute.py`, `python/tests/test_unpriced_part.py`, plus the granted `python/ocudocket/engine/stock.py`.

**Residual risks.** A part named `no-price` or `two-prices` has its rows set aside for every plug-in, so a later "order short parts" kind would see it as unsupplied; the name in `skipped` is its signal. An unreadable order line still stops step 2a (see `deferred:`). Nothing on IRIS reads `skipped` yet.
