---
title: 'Story 30.13: Apply the README wording rulings, the short-today sentences and the demo deploy dataset refusal'
type: 'chore'
created: '2026-12-15'
status: 'done'
baseline_revision: 'a73bbbaa8c87ff1f3a5679db4f8d46fe73a52b14'
baseline_commit: 'a73bbbaa8c87ff1f3a5679db4f8d46fe73a52b14'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
warnings: ['multiple-goals', 'oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** Three README sentences say more or other than the product does: the limit sentence in `36-no-undo.md:9` and the tour's first lead bullet say a late-committed write "can leave one order or line changed", but short today writes a shipment and the shipping rule a setting (DW-794); the tour's due-date sentence ends with ", which carry no information" (U-263); `38-short-today.md:22` says Approve marks every overdue shipment, but since Story 30.9 a shipment already chased keeps its first time and is not counted (DW-778). `38-short-today.md` also lacks the due-date sentence's README half. Separately, `demo/deploy.sh` accepts `OCUDOCKET_DATASET=second`, which the demo's daily install cannot fetch (DW-724).

**Approach:** Place the Planner's ruled words (Golden texts below) in `02-tour.md`, `36-no-undo.md` and `38-short-today.md`, keep `39-move-suppliers.md` as it is, leave `50-what-the-data-supports.md` unchanged (DW-755, reason in Design Notes), and add one `die` line to `demo/deploy.sh`'s config checks. Every change is pinned first in the sibling tests and shown red before the edit.

## Boundaries & Constraints

**Always:** Golden texts word for word. No new figure and no new or moved `expected`/`definition` marker; `38-short-today.md` keeps its 22 lines, with the chase-first clause on line 22. US spelling, no "only"/"first"/"undo"/comparison in any new sentence. Red first (Rule 19): every new or changed assertion is run red before its text/script edit, and each AC's mutation is recorded under `## Verification`. Temporary files in the session scratchpad; `TMPDIR` set to it for `ci/` scripts.

**Never:** Edit `README.md`, `install.sh`, `docker-compose.yml`, `.env.example`, anything under `expected/`, `ci/readme.py`, `ci/static-checks.sh`, `docs/architecture.md` (already says "one row"), `docs/readme/39-move-suppliers.md`, `docs/readme/50-what-the-data-supports.md`, `demo/dataset.py`, `demo/deploy-host.sh`, planning artifacts, the owner-approved snapshot or any Tableau/Superset path. No product code change. Do not touch Story 30.1's items (version pin, DW-446 check, DW-718, DW-768, DW-777, DW-790) or Story 30.2's four-tasks table. No stack is needed: none is started.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| DW-724 refusal | `bash demo/deploy.sh --config <c> --from <tree> update` (or `up`) with `OCUDOCKET_DATASET=second` | exit 1, one stderr line `deploy: ` + Golden T6, no ssh call | `die` before any host call |
| Other ids still pass | `OCUDOCKET_DATASET=other` / `supplied` / empty | config checks pass as today (`demo-deploy-dataset.test.sh` "another dataset id" case stays green) | n/a |
| Malformed id | `OCUDOCKET_DATASET=-x` | unchanged: "OCUDOCKET_DATASET is a plain name." | unchanged |

</intent-contract>

## Code Map

- `docs/readme/02-tour.md:5` -- lead bullet 1: "...can leave one order or line changed." -> T1. `:14` -- step 1's due-date tail -> T3.
- `docs/readme/36-no-undo.md:9` -- limit sentence -> T2. Lines 3 (two statements pinned by `ci/static-checks.sh:171` and `wording-readme.test.sh:278-280`) untouched.
- `docs/readme/38-short-today.md:7` -- "### The rule" paragraph; T4 is appended after its first sentence, on the same line (no new line, so line 22 stays line 22). `:22` -- first two sentences replaced by T5; from "As of Friday" on unchanged (4 markers).
- `docs/readme/39-move-suppliers.md:29` -- keeps "one order or line changed" (true: move suppliers writes only `PurchaseOrder` and `PurchaseOrderLine`, `move_suppliers.py:513,519`); pinned by `python/tests/test_readme_move_suppliers.py:142`.
- `docs/readme/50-what-the-data-supports.md` -- unchanged (DW-755 decision). Its no-digit rule: `ci/tests/wording-readme.test.sh:93`, mutant "a figure added" `:252`.
- Executor evidence (DW-794 "one row"): `src/OcuDocket/Flow/Executor.cls:10-24` (one write call per plan row; on row k's failure it re-reads row k and puts back k..1 or k-1..1), `:292-338` `WriteRow` (one `Call` at `:328` per row), `:420-428` `Call` (one `Update`/`Delete`/`Create` of one path and uid), `:40-42` (a write of one row leaves every other row's own fields; ExecutorTest pins it), `:108` `RowKChanged`. AD-11: "An order and its lines are separate rows". So a write that times out, reads unchanged at the re-read and commits late leaves exactly that one row changed.
- Rows each decision kind writes (no kind plans a `delete`): stop buying `PurchaseOrderLine` set (`python/ocudocket/kinds/stop_buying.py:280`); order short parts `PurchaseOrder` create + `PurchaseOrderLine` create, the order's values hold no lines (`order_short_parts.py:517-523,550-551`); move suppliers `PurchaseOrder` set + `PurchaseOrderLine` set (`move_suppliers.py:513,519`); short today `SupplyShipment` set of `ocuChasedTime` (`short_today.py:369-371`); shipping rule `OcuSetting` set (`shipping_rule.py:229`). The last two are why "one order or line" was wrong.
- Due-date evidence: `python/ocudocket/engine/sales.py:52-62` (`sales_orders`, "the one place that knows the columns of the sales order table", reads `RequestShipDate`, never `CommittedShipDate`, which the dataset carries: `data/second/salesOrders.csv:1`); PRD glossary `prds/prd-OcuDocket-2026-11-28/prd.md:115`; addendum `addendum.md:139` (2.26 = the committed date's back-test error, the worst row).
- DW-778 evidence: `python/ocudocket/kinds/short_today.py:39-41` (chases only shipments the overdue rule marks and that `chase_overdue_shipments.chased_times` holds no mark for), `:362-371` (both options build the same operations); job title `src/OcuDocket/Text/ChaseOverdueShipments.cls:22` ("Chase overdue shipments"). T5 is spec-30-9 Design Notes line 139, verbatim.
- `demo/deploy.sh:260` -- the `OCUDOCKET_DATASET` plain-name check inside the `up`/`update` config block (`:233-265`); `die` at `:92-95`; header config doc `:56-61`. New line goes right after `:260`.
- DW-724 evidence: `demo/deploy-host.sh:486-495` (`step_dataset` runs `demo/dataset.py fetch` then `check`); `python/ocudocket_io/dataset_fetch.py:87-89` refuses a manifest with no `source`; `data/second/manifest.json` has `generator`, no `source`. Run here: `python3 -I demo/dataset.py check second` -> `FAIL second: The dataset manifest cannot be fetched from: it has no source`, rc 1.
- `demo/deploy.conf.example:45` -- comment "The dataset's name. supplied when empty." gains T7.
- Tests to extend (Rule 2): `python/tests/test_readme_whole_entry.py` (`DUE_DATE` `:32-35`, `LIMIT` `:36`, `EDITED_PARTS` `:62`, `check_due` `:499-501`, `check_limit` `:570-574`, `test_h` `:770-772`, `test_the_limit_sentence...` `:809-812`); `python/tests/test_readme_short_today.py` (`:85-105` phrases, the `words()`/`readme()` helpers); `ci/tests/demo-deploy-update.test.sh:352-357` (the `for bad in` config-refusal loop; header pins `:24-27`).

## Tasks & Acceptance

**Execution:**
1. `python/tests/test_readme_whole_entry.py` -- RED FIRST. `DUE_DATE` becomes T3's clause ending "...does not use the dataset's committed dates." (period included). `LIMIT` becomes "a write that times out and that the product commits late can leave one row changed"; add `MOVE_LIMIT` = the old "one order or line" sentence. `check_due` (DW-794/U-263, due-date half): the tour holds `DUE_DATE`; `38-short-today.md` holds it with a capital "An"; neither holds "carry no information". `check_limit`: `36-no-undo.md` holds "Approve has one limit: LIMIT.", `02-tour.md` holds "This has one limit: LIMIT.", `39-move-suppliers.md` holds "This has one limit: MOVE_LIMIT.". Add `38-short-today.md` to `EDITED_PARTS`. Replace `test_h`'s mutant (its old text disappears) with: tour "committed dates." -> "committed dates, which carry no information."; 38 sentence removed; 38 "An order counts" -> "A line counts". Add limit mutants: tour "one row changed" -> "one order or line changed"; 39 "one order or line changed" -> "one row changed". Update the module docstring's list.
2. `python/tests/test_readme_short_today.py` -- RED FIRST. New test: line 22 of the file (`readme().split("\n")[21]`) starts "Approving either option also marks as chased each shipment on the way that carries the part, is overdue and is not chased yet." and holds "keeps the time it was first chased, and the approval does not count it" (Story 30.2's claims check reads line 22, U-258); the file has 22 lines. Add T5's four sentences to the phrase list of `test_the_part_states_the_rule_both_options_the_plan_and_the_chase`. Update the docstring.
3. `ci/tests/demo-deploy-update.test.sh` -- RED FIRST (DW-724). Add `'OCUDOCKET_DATASET=second|OCUDOCKET_DATASET is second, which the demo does not take'` to the `for bad in` loop at `:352`; add one header line naming the refusal.
4. `docs/readme/02-tour.md` -- `:5` T1, `:14` T3. Nothing else.
5. `docs/readme/36-no-undo.md` -- `:9` T2.
6. `docs/readme/38-short-today.md` -- `:7` append T4 after "...on or before the as-of date."; `:22` replace the first two sentences with T5.
7. `demo/deploy.sh` -- after `:260`: `if [ "$(cfg OCUDOCKET_DATASET)" = second ]; then die "<T6>"; fi`. Add T6's rule in one sentence to the header config doc (`:56-61`).
8. `demo/deploy.conf.example` -- `:45` comment gains T7.

**Acceptance Criteria:**
- Given the Planner's DW-794 ruling, when `36-no-undo.md` and the tour are read, then both say a late-committed write "can leave one row changed" (T1, T2), `39-move-suppliers.md` keeps "one order or line changed", and `check_limit` fails on either reverted. (DW-794)
- Given U-263, when the tour's step 1 is read, then its due-date sentence ends "...and does not use the dataset's committed dates." and holds no "carry no information".
- Given `38-short-today.md`, when it is read, then "### The rule" holds T4, the same sentence as the tour's with a capital "An", with no figure; line 22 starts with T5 and keeps its four markers and figures; `ci/readme.py` reads the same marker count as before. (DW-778, U-258)
- Given DW-755, when `50-what-the-data-supports.md` is checked, then it is unchanged and digit-free, and the reason is in Design Notes. (DW-755)
- Given a demo config with `OCUDOCKET_DATASET=second`, when `demo/deploy.sh ... update` runs, then it exits 1 with the one line T6 before any ssh call; `other` and `supplied` still pass. (DW-724)
- Given every sentence above, when the public-text checks run, then `check_public` (38 now in `EDITED_PARTS`), `wording-readme.test.sh` and `ci/readme.py check` pass.

### Review Findings

Code review 2026-12-16 (bmad-code-review, full tier, every layer on the session's model: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 20 raw rows, grouped into 13 entries: 9 kept (high 0, medium 4, low 5), 1 false, 3 rejected. The lead's five questions hold: "one row" is true for every kind's and job's late-committed write (one call on one record per plan row, no shipped plan has a `delete`); the due-date sentence matches the tour's, and `sales.py` reads only `RequestShipDate` (no product code reads a committed date); line 22 is spec-30-9's words exactly, with the tail byte-identical (4 markers, 23 expected + 1 definition in the file, 22 lines); the refusal fires only for `second`, inside the `up`/`update` config block before `ssh_base` exists (the config is sent only by `up`/`update`), and its reason matches `dataset_fetch.validate` and `data/second/manifest.json`; red first and one mutation per AC are recorded under `## Verification`.

- [x] [Review][Decision] Line 22's "that is 1 shipment" can be read as counting the already-chased shipment that the approval leaves out — resolved `decision-pending` (DW-808, owner burndown). The text is true, but the antecedent is ambiguous. The fix is a Planner wording call, because spec-30-9 and this spec keep the tail from "As of Friday" unchanged. Recommendation: "that is" -> "the approval marks", with markers and figures unchanged. [docs/readme/38-short-today.md:22] (medium; blind-hunter+acceptance-auditor)
- [x] [Review][Decision] T4 leaves out addendum 2.26's reason, which the epic AC names — resolved `by-design`. Decided in-stage 2 records the choice. It follows U-263's reason for the tour's cut (a claim about the data that the README does not show), and T4 is a veto item that names the alternative clause. [docs/readme/38-short-today.md:7] (low; acceptance-auditor+blind-hunter)
- [x] [Review][Decision] T5's "it was first chased" against the no-"first" rule — resolved `by-design`. The epic AC requires DW-778's exact words, and "first" there is a time, not a ranking claim. 38 holds no "only", "undo" or comparison (checked). Applying `check_public`'s new-part rules to 38 would need an exception for the mandated words, so it was not done. [docs/readme/38-short-today.md:22] (low; acceptance-auditor+blind-hunter)
- [x] [Review][Patch] T6's reason clause was not pinned: the `update` loop and the `up` case matched only its opening words. T6 is now held whole in `t6`: the loop matches it, and the `up` case compares the whole line `deploy: $t6`. [ci/tests/demo-deploy-update.test.sh:356-378] (medium; acceptance-auditor+blind-hunter+verification-gap)
- [x] [Review][Patch] AC 3's four markers on line 22 were not pinned. The line-22 test now asserts `lines[21].count("<!-- expected: ") == 4`, and the module docstring says so. [python/tests/test_readme_short_today.py:117] (medium; acceptance-auditor+verification-gap)
- [x] [Review][Patch] `check_assembled_wording` counted only "committed dates, which carry no information" while its docstring says "nowhere". The needle is now "carry no information". [python/tests/test_readme_whole_entry.py:491] (low; edge-case-hunter)
- [x] [Review][Patch] `check_due`'s "the tour lacks" branch had no mutant of its own. `test_h` gains the tour mutant "as the promise to the store" -> "as the target". [python/tests/test_readme_whole_entry.py:818] (low; verification-gap)
- [x] [Review][Patch] The update test's header was stale after QA. Its Story 30.13 bullet now names `update` and `up`, the whole refusal text, the exact-id passes and the two text pins. [ci/tests/demo-deploy-update.test.sh:27-29] (low; acceptance-auditor+blind-hunter)
- [x] [Review][Defer] Part 56 says Confirm's marks are "written all together or not at all: if one fails, none stays", with no commits-late limit, against U-166's condition (DW-526) [docs/readme/56-chase-overdue-shipments.md:11] — deferred: pre-existing and outside this story's files. An occurrence is appended to DW-526, which is resolved-by 30-6, with the 26-2 occurrence noting U-232's keep; re-opening it is the lead's call. (medium; blind-hunter)

Rejected:
- false (blind-hunter): "the listing is never handed 'one row'". The owner-approved snapshot's listing Approve bullet already says "can leave one row changed" (snapshot line 54), and Story 30.5 places the listing.
- low (blind-hunter): the Auto Run Result and the triage log predate QA's 37 tests and 123 PASS. The Auto Run Result covers the implement pass (Rule 14), QA's gates are in its own section, and the fix would edit the spec under review.
- low (blind-hunter): `demo/deploy.conf.example:45` is 172 characters long. This is cosmetic: other `demo/` files hold longer lines (`demo/deploy.sh:151` is 231), and no harm is named.
- low (blind-hunter): `qa_complete` records `tests_added=2`. That cycle-log line is the lead's bookkeeping and counts files; it has no effect on the product or the tests.

## Spec Change Log

## Review Triage Log

### 2026-12-15 — Review pass
- verdicts: 17 findings — high 0, medium 2, low 15, false 0, maybe-false 0 (5 rows patched, 12 rejected; the last two rows are the intent auditor's descriptive points)
- findings:
  - `[low]` `[reject]` blind: "that is" on line 22 can point at the already-chased shipment — T5 is the Planner's ruled text word for word; the fix edits a Golden text.
  - `[low]` `[reject]` blind: the refusal is client-side only (host .env already holding second) — spec places it in `demo/deploy.sh` and holds `deploy-host.sh` out of scope; a host `.env` of `second` is not a state the deploy writes.
  - `[low]` `[patch]` blind: update test header over-claims "another id still passes" — header reworded to say `demo-deploy-dataset.test.sh` holds that case.
  - `[low]` `[reject]` blind: `up` has no `second` case — the refusal sits in the one `up`/`update` block (`demo/deploy.sh:233`); a case for `up` is not a direct correction and the existing loop is the spec's named place.
  - `[low]` `[patch]` blind: line-22 test mixes `split("\n")` and `splitlines()` — now one `splitlines()` list; the heading-anchored form is rejected: the spec pins line 22 (Story 30.2's claims check reads it).
  - `[low]` `[reject]` blind: due-date reason restates the rule — T4 is the spec's Golden text, placed word for word.
  - `[low]` `[reject]` blind: spec Auto Run Result stale and scratchpad paths in evidence — finalize writes the result; the paths are the spec's own convention (its Verification header names the scratchpad).
  - `[low]` `[reject]` blind: `demo/.env.example` line 51 not updated — a host-side description outside the spec's footprint; the refusal is stated in `deploy.conf.example`, the config the operator edits.
  - `[low]` `[reject]` edge: `Second`/`SECOND` pass the refusal — dataset ids name folders (case-sensitive on the host), no such dataset exists; a case guard adds complexity for no reachable failure.
  - `[low]` `[reject]` edge: host `.env` of `second` with no config line — same as the second blind row.
  - `[low]` `[reject]` edge: "carries no information" / "carry little information" pass `check_due` — the check pins the ruled cut (U-263); a pattern guard is speculative hardening.
  - `[low]` `[patch]` edge: count and index use different splitters — same fix as the blind row.
  - `[low]` `[reject]` edge: "first chased" against the no-"first" boundary — the boundary is about ranking claims; T5 is the Planner's ruled text and says "first chased" as a time; no comparison with other entries.
  - `[medium]` `[patch]` gap: 38 in `EDITED_PARTS` has no mutant — `test_e` gained a British-spelling mutant on 38; mutation line recorded.
  - `[medium]` `[patch]` gap: AC 1 36-reverted and 38 "carry no information" have no mutant — one mutant each added to `check_limit` and `check_due` tests; mutation lines recorded.
  - `[low]` `[reject]` descriptive (intent audit): tests pin strings, not product behavior — the behavior is pinned by Story 30.9's `test_short_today_chased_first.py` and the Executor tests; this story places text.
  - `[low]` `[reject]` descriptive (intent audit): `up` and "other id passes" rows covered by construction and by `demo-deploy-dataset.test.sh` — matrix satisfied; no divergence from the intent.

## Design Notes

**ADs:** AD-11 (one executor; an order and its lines are separate rows: the "one row" evidence), AD-4 and DW-446's rule (no new figure; figures only behind `expected` markers), AD-15 (the server writes every screen sentence: no screen text changes here), AD-24 (the demo owns `demo/`; T6 is demo tooling, not README text), AD-22 (tier 1 only; no stack). No AD is amended.

**Golden texts (veto window: T4, T5, T6, T7 are new public text; T1-T3 are the Planner's ruled words):**
- T1, `02-tour.md:5`, old "...can leave one order or line changed." new "This has one limit: a write that times out and that the product commits late can leave one row changed." (rest of the bullet unchanged). Evidence: Executor rows above; matches `docs/architecture.md:82`.
- T2, `36-no-undo.md:9`, new "Approve has one limit: a write that times out and that the product commits late can leave one row changed." Same evidence.
- T3, `02-tour.md:14` tail, old "...does not use the dataset's committed dates, which carry no information." new "...does not use the dataset's committed dates." (U-263's one cut).
- T4, `38-short-today.md:7`, NEW: "An order counts as due on the date the store requested, because OcuDocket takes the requested dates as the promise to the store and does not use the dataset's committed dates." Evidence: `sales.py:52-62`; `prd.md:115`.
- T5, `38-short-today.md:22`, old "Approving either option also marks as chased each shipment on the way that carries the part and is overdue: on the way at least as long as the longest delivery on record, the same shipments its rows mark as overdue. The mark is the time of the approval." new "Approving either option also marks as chased each shipment on the way that carries the part, is overdue and is not chased yet. Overdue means on the way at least as long as the longest delivery on record, the same shipments its rows mark as overdue. The mark is the time of the approval. A shipment already chased, for example by the job "Chase overdue shipments", keeps the time it was first chased, and the approval does not count it." Evidence: `short_today.py:39-41,362-371`; `ChaseOverdueShipments.cls:22`; spec-30-9 Design Notes line 139.
- T6, `demo/deploy.sh` refusal, NEW: "OCUDOCKET_DATASET is second, which the demo does not take: the demo fetches its dataset from the source its manifest names, and the second dataset's manifest names none." Evidence: `deploy-host.sh:486-495`; `dataset_fetch.py:87-89`; `data/second/manifest.json`; the `dataset.py check second` run above.
- T7, `demo/deploy.conf.example:45`, new comment: "# The dataset's name. supplied when empty. second is refused: the demo fetches its dataset from the source its manifest names, and the second dataset's manifest names none."

**Decided in-stage:**
1. "One row" holds for every decision kind's late-committed write (Code Map): each plan row is one call on one record, no kind plans a delete (the one op whose put-back touches a purchase order's lines), and the order-short-parts create sends no nested lines. Confirm (jobs) also uses the executor and writes one row per call; the sentence names Approve only.
2. T4 is the tour's sentence, word for word, with a capital "An". Its reason is the glossary's (the requested dates are the promise to the store). Addendum 2.26 is the evidence behind not using the committed dates; U-263 cut its plain-words form ("which carry no information") from the tour, so "matching the tour's" leaves it out of T4 too. Stating 2.26 any other way would need its figure, which the published back-test (`70-back-test.md`) does not show, so a juror could not check it. If the Planner wants 2.26's point in words, the smallest true form is a second clause after "committed dates" in both parts; not written here.
3. T4 goes on line 7, appended to the rule paragraph after its first sentence (the sentence that defines "due today"), so the file keeps 22 lines and the chase-first clause stays on line 22 (Story 30.2's claims check).
4. DW-755: left out. (a) The ratio: no `expected/` key carries a forecast-to-open-orders ratio; the PRD's "about ten times" is hand-worked (`addendum.md:152` says "about 11 to 1"), so DW-446 forbids it. Its two counts are keys (`step-2a-engine/need.forecast.baskets` 10,152, `need.open-orders.baskets` 916, `expected/supplied/2026-12-11/step-2a-engine.json:27-28`) and are already stated behind markers in `docs/readme/39-order-short-parts.md:21`; adding them to part 50 would break Story 30.6's deliberate no-digit rule (`wording-readme.test.sh:93`). (b) The candy-canes-this-week clause: no key carries "no open sales order is at risk from a late supplier, apart from candy canes this week"; the nearest, `move-suppliers.lateness.new-short` = 0, is already behind part 50's "small as a cause" (checked by `wording-readme.test.sh` check 2) and stated in `39-move-suppliers.md:23`. The clause is also bound to one as-of week. A key for either would be product work. The existing no-digit pin and its "a figure added" mutant keep the decision pinned.
5. DW-724: refuse the literal `second` (smallest change; other ids such as the test id `other` must still pass). The refusal is demo tooling, not README text; T6 follows the "NAME is X: reason" shape of the other config refusals.
6. 38 joins `EDITED_PARTS` so its new sentences get the US-spelling and banned-word checks.

**Ledger inbox:** DW-794 -> Tasks 1, 4, 5 and AC 1. DW-778 -> Tasks 2, 6 and AC 3. DW-755 -> decided in-stage 4 and AC 4 (left out with the reason). DW-724 -> Tasks 3, 7, 8 and AC 5.

**Integration ACs:** no service or shared component is introduced. Consumes: Story 30.9's chase-first behavior (`short_today.py`), Story 30.11's whole-entry test. Consumed-by: Story 30.2 (claims check reads `38-short-today.md:22` and the tour), Story 30.5 (the candidate's demo deploy, which T6 guards).

**Rule 2:** extends `test_readme_whole_entry.py` (`check_due`, `check_limit`), `test_readme_short_today.py` and `demo-deploy-update.test.sh`'s refusal loop; no new test file.

**Needs Planner decision:** none. **Held files:** none. **Footprint extensions:** `demo/deploy.sh`, `demo/deploy.conf.example`, `ci/tests/demo-deploy-update.test.sh`, `python/tests/test_readme_whole_entry.py`, `python/tests/test_readme_short_today.py` (none held, none contended).

## Verification

Run from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-30` with `export TMPDIR=<tmp>/claude-501/s/808540221120/scratchpad`; logs as `$TMPDIR/e30-313-*.log`.

**Commands:**
- (loop) `cd python && python3.12 -B -m unittest tests.test_readme_whole_entry tests.test_readme_short_today tests.test_readme_move_suppliers` -- expected: OK (35 tests before; more after).
- (loop) `bash ci/tests/demo-deploy-update.test.sh > $TMPDIR/e30-313-update.log 2>&1; echo rc=$?` -- expected: rc=0, no `FAIL` line, the new `OCUDOCKET_DATASET=second` case PASS.
- (once) `python3 ci/readme.py check` -- expected: `PASS readme`, same marker count as before the story (240 skipped on this checkout).
- (once) `bash ci/tests/wording-readme.test.sh` -- expected: rc 0, no FAIL.
- (once) `bash ci/tests/readme.test.sh` -- expected: rc 0.
- (once) `bash ci/tests/demo-deploy-dataset.test.sh > $TMPDIR/e30-313-dataset.log 2>&1; echo rc=$?` -- expected: rc 0 (the `other` id case still passes).
- (once) `bash ci/tests/demo-deploy.test.sh > $TMPDIR/e30-313-deploy.log 2>&1; echo rc=$?` and `bash ci/tests/demo-files.test.sh > $TMPDIR/e30-313-files.log 2>&1; echo rc=$?` -- expected: rc 0 each.
- (once) `bash ci/static-checks.sh > $TMPDIR/e30-313-static.log 2>&1; echo rc=$?` -- expected: rc 0.
- (once) `bash ci/tests/python-unit.test.sh > $TMPDIR/e30-313-tier1.log 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' $TMPDIR/e30-313-tier1.log` -- expected: rc 0, no line (a host-cache `.part` failure: rerun that one module).
- (once) `git diff --stat -- expected README.md docs/architecture.md docs/readme/39-move-suppliers.md docs/readme/50-what-the-data-supports.md` -- expected: empty.

**Red first:** after Tasks 1-3 and before Tasks 4-8, the two Python modules and the update test are red (`check_due`, `check_limit`, the line-22 test, the `second` case); record the failing test names.

**Mutations to record (one per AC; restore with `cp`, confirm `git status --short` unchanged):**
- AC 1: tour T1 back to "one order or line" -> `test_the_limit_sentence_is_in_the_no_undo_part` red.
- AC 2: tour tail ", which carry no information" restored -> `test_h_...` red.
- AC 3: a blank line inserted before `### The chased shipment` (line 22 moves to 23) -> the new line-22 test red; T4 removed from 38 -> `test_h_...` red.
- AC 4: already pinned: `wording-readme.test.sh` mutant "a figure added" on part 50 (record its PASS line).
- AC 5: the new `die` line commented out -> `demo-deploy-update.test.sh` `OCUDOCKET_DATASET=second` case FAIL.

**Shared surfaces:** the texts of `02-tour.md` (lead bullets `LEAD_KEYS`, `TOUR_STEPS`), `36-no-undo.md` (`ci/static-checks.sh:171` statements, `wording-readme.test.sh:278-280` mutants on line 3), `38-short-today.md` (`test_readme_short_today.py` phrases and marker counts, `ci/readme.py` marker count), and `demo/deploy.sh`'s config-refusal list (`demo-deploy-update.test.sh`, `demo-deploy-dataset.test.sh`). Every test added or changed passes on a fresh environment, in either order.

**Evidence (Story 30.13 run):**
- red-first: `test_h_the_tour_says_why_an_order_is_due_on_the_requested_date` (tests.test_readme_whole_entry), the tour still held ", which carry no information" and 38 lacked the sentence, `<tmp>/claude-501/s/808540221120/scratchpad/e30-313-red-py.log`
- red-first: `test_the_limit_sentence_is_in_the_no_undo_part` (tests.test_readme_whole_entry), 36, the tour and 39 did not match the new LIMIT / MOVE_LIMIT, `<tmp>/claude-501/s/808540221120/scratchpad/e30-313-red-py.log`
- red-first: `test_the_part_states_the_rule_both_options_the_plan_and_the_chase` (tests.test_readme_short_today), the four new T4/T5 phrases absent, `<tmp>/claude-501/s/808540221120/scratchpad/e30-313-red-py.log`
- red-first: `test_line_22_starts_with_the_chase_sentence_and_keeps_the_first_chased_time` (tests.test_readme_short_today), line 22 did not start with T5 (the first red run stopped on a faulty line-count assertion, `split("\n")` counts the trailing newline; the assertion was changed to `splitlines()` and the test re-run red against the old 38 restored from git, then green), `<tmp>/claude-501/s/808540221120/scratchpad/e30-313-red2-short.log`
- red-first: demo-deploy-update.test.sh case "a config with OCUDOCKET_DATASET=second: exit 1 with one line, before any call to the host", FAIL before the `die` line, `<tmp>/claude-501/s/808540221120/scratchpad/e30-313-red-update.log`
- mutation: tour "can leave one row changed" -> "can leave one order or line changed" -> `test_the_limit_sentence_is_in_the_no_undo_part` red (`<tmp>/claude-501/s/808540221120/scratchpad/e30-313-mut1.log`)
- mutation: tour "committed dates." -> "committed dates, which carry no information." -> `test_h_the_tour_says_why_an_order_is_due_on_the_requested_date` red (`<tmp>/claude-501/s/808540221120/scratchpad/e30-313-mut2.log`)
- mutation: a blank line before "### The chased shipment" in 38 (line 22 moves to 23) -> `test_line_22_starts_with_the_chase_sentence_and_keeps_the_first_chased_time` red (`<tmp>/claude-501/s/808540221120/scratchpad/e30-313-mut3a.log`)
- mutation: T4 removed from 38 -> `test_h_the_tour_says_why_an_order_is_due_on_the_requested_date` red (`<tmp>/claude-501/s/808540221120/scratchpad/e30-313-mut3b.log`)
- mutation: AC 4, `wording-readme.test.sh` "PASS data mutant (a figure added): fails (50-what-the-data-supports.md holds a digit)" (`<tmp>/claude-501/s/808540221120/scratchpad/e30-313-wording.log`)
- mutation: the new `die` line in demo/deploy.sh commented out -> demo-deploy-update.test.sh "a config with OCUDOCKET_DATASET=second" FAIL (`<tmp>/claude-501/s/808540221120/scratchpad/e30-313-mut5.log`)
- mutation (review pass): 36-no-undo.md "one row changed" -> "one order or line changed" -> `test_the_limit_sentence_is_in_the_no_undo_part` red on `36-no-undo.md` (the `self.red` mutant in that test)
- mutation (review pass): 38-short-today.md T4 given the tail ", which carry no information" -> `test_h_the_tour_says_why_an_order_is_due_on_the_requested_date` red on `38-short-today.md says`
- mutation (review pass): 38-short-today.md "No stock record changes." -> "No stock record colour changes." -> `test_e_the_public_text_rules_hold` red on `British` (38 is read by `check_public`)
- Every mutated file was restored with `cp` from a scratchpad backup and `git status --short` was checked as before.
- Green after the edits: the three Python modules OK (36 tests, 35 before plus the line-22 test); demo-deploy-update rc=0 with the `second` case PASS; `ci/readme.py check` PASS (240 skipped, as before); wording-readme.test.sh, readme.test.sh, demo-deploy-dataset, demo-deploy, demo-files, static-checks rc=0; python-unit rc=0 (2063 tests, no FAIL/ERROR); `git diff --stat` on expected, README.md, docs/architecture.md, 39 and 50: empty.

**QA pass (2026-12-15), tests added or extended (QA):**
- (QA) `ci/tests/demo-deploy-update.test.sh`: `deploy up` takes the same one-line refusal as `update` for `OCUDOCKET_DATASET=second`; `other`, `supplied` and `secondary` are not refused (exact-id refusal); `demo/deploy.conf.example` (T7) and the header of `demo/deploy.sh` (T6 rule) carry the refusal.
- (QA) `python/tests/test_readme_whole_entry.py`: `check_assembled_wording` and `test_n_the_assembled_readme_carries_the_rulings_where_a_reader_meets_them` (Rule 3: it joins the parts the way `ci/release-tree.sh` does, C-locale name order, and counts the rulings in that text: "one row" twice, "one order or line" once, the due-date sentence twice, no "carry no information", the chase-first clause once). The story's other checks (`check_due`, `check_limit`, the short-today tests) read the parts the assembly joins.
- mutation (QA): the `die` line commented out in `demo/deploy.sh` -> `demo-deploy-update.test.sh` FAIL on the `second` update case and on the new `up` case (`e30-313-qa-mut1.log`)
- mutation (QA): T7 removed from `demo/deploy.conf.example` -> FAIL "demo/deploy.conf.example and the header of demo/deploy.sh both say that second is refused" (`e30-313-qa-mut2.log`)
- mutation (QA): the refusal widened to `second*` -> FAIL "OCUDOCKET_DATASET=secondary is not refused ..." (`e30-313-qa-mut3.log`)
- mutation (QA): `39-move-suppliers.md` "one order or line changed" -> "one row changed" -> `test_n_...` red, `test_the_limit_sentence_is_in_the_no_undo_part` red and the move suppliers module red (AC 1)
- mutation (QA): `38-short-today.md` line 22 loses the chase-first clause -> `test_n_...`, `test_line_22_starts_with_the_chase_sentence_and_keeps_the_first_chased_time` and `test_the_part_states_the_rule_both_options_the_plan_and_the_chase` red (AC 3)
- mutation (QA): T4 in 38 given a figure tail -> `test_h_...` and `test_n_...` red (AC 3)
- Every mutated file was restored with `cp` from a scratchpad backup; `git status --short` showed only the two QA test files modified.

**Code review pass (2026-12-16), pins added and their mutations:**
- mutation (code review): a fifth `expected` marker added on line 22 of `38-short-today.md` -> `test_line_22_starts_with_the_chase_sentence_and_keeps_the_first_chased_time` red ("5 != 4"; AC 3, the line's four markers) (`e30-cr-30-13-mutA.log`)
- mutation (code review): the `die` text in `demo/deploy.sh` cut to "OCUDOCKET_DATASET is second, which the demo does not take." -> `demo-deploy-update.test.sh` FAIL on the `second` update case and the `up` case (AC 5, the whole T6 line) (`e30-cr-30-13-mutB.log`)
- mutation (code review): `check_due`'s "the tour lacks the due-date sentence" branch deleted -> `test_h_the_tour_says_why_an_order_is_due_on_the_requested_date` red on the new tour mutant "as the promise to the store" -> "as the target" (AC 2) (`e30-cr-30-13-mutC.log`)
- mutation (code review): "The committed dates carry no information." appended to `36-no-undo.md` -> `test_n_the_assembled_readme_carries_the_rulings_where_a_reader_meets_them` red ("'carry no information' 1 times, not 0") (`e30-cr-30-13-mutD.log`)
- Each mutated file was restored with `cp` from a scratchpad backup; `git status --short` and `git diff --stat` matched the pre-mutation snapshot each time.

## Auto Run Result

Status: done
Blocking condition: none

Summary: the README limit sentence says "one row" (tour, No Undo), the tour's due-date sentence ends at "committed dates.", short today holds the due-date sentence (line 7) and the chase-first sentences (line 22, still 22 lines, same four markers), and `demo/deploy.sh` refuses `OCUDOCKET_DATASET=second` with one line before any host call. 39-move-suppliers.md and 50-what-the-data-supports.md are unchanged (DW-755 reason in Design Notes).

Files changed: `docs/readme/02-tour.md`, `docs/readme/36-no-undo.md`, `docs/readme/38-short-today.md` (the Golden texts T1-T5); `demo/deploy.sh` (the `die` line and header doc, T6); `demo/deploy.conf.example` (T7); `python/tests/test_readme_whole_entry.py`, `python/tests/test_readme_short_today.py`, `ci/tests/demo-deploy-update.test.sh` (pinning tests, red first); this spec.

Review: patches applied 5 rows (three added mutants: 36 reverted, 38 "carry no information", 38 in `EDITED_PARTS`; the splitter and header-comment cleanups), deferred 0, rejected 12 with the reasons in the triage log. Follow-up review recommended: false (two medium test gaps patched, no high).

Verification: the three Python modules OK (36 tests); `demo-deploy-update.test.sh` rc 0 (118 PASS, the `second` case PASS); `ci/readme.py check` PASS (240 skipped, same as before); `wording-readme.test.sh`, `readme.test.sh`, `static-checks.sh` rc 0 after the patches; `demo-deploy-dataset`, `demo-deploy`, `demo-files` rc 0 (implement pass); `python-unit.test.sh` rc 0 (2063 tests, no FAIL/ERROR) after the patches; `git diff --stat` on `expected`, `README.md`, `docs/architecture.md`, 39 and 50 empty.

Residual risks: the refusal is exact-match on `second` in the deploy config only. New public text for the veto window: T4, T5 (T5 is the spec-30-9 Design Notes sentence), T6, T7 (evidence in Design Notes). Footprint extensions: `demo/deploy.sh`, `demo/deploy.conf.example`, `ci/tests/demo-deploy-update.test.sh`, `python/tests/test_readme_whole_entry.py`, `python/tests/test_readme_short_today.py`.
