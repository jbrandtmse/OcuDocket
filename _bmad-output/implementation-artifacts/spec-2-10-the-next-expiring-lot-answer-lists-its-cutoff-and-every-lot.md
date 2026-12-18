---
title: 'Story 2.10: The next-expiring-lot answer lists its cutoff and every lot it skipped'
type: 'feature'
created: '2026-12-03'
status: 'done'
baseline_revision: '6f5d46ddca425790832506d14d390bc9044efebf'
baseline_commit: '6f5d46ddca425790832506d14d390bc9044efebf'
review_loop_iteration: 0
followup_review_recommended: false
context: []
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Story 2.1's `next_expiring_lot` answers with the chosen lot and only the counts of the lots it skipped, so Task 2's answer cannot show why a lot was or was not chosen (owner instruction U-41, items 2 and 3). `expected/` records neither the cutoff, nor the skipped lots, nor the cutoff boundary (a lot expiring exactly on the as-of date plus the minimum days), nor the expiring-within-21-days share with expired stock included.

**Approach:** Extend Story 2.1's function in place: every answer also gives the cutoff date and a list of each skipped lot of the part with its expiry date, quantity and reason, beside the existing counts. Extend `figures.worked` so a `step-1-engine` file can name any number of next-expiring cases, and add one share figure to `figures()`. Then add the measured cutoff, skipped lots, three boundary cases and the new share to the two existing `expected/` files, and pin them with tier 1 tests that state no figure.

## Boundaries & Constraints

**Always:** Extend `stock.next_expiring_lot`, `figures.figures` and `figures.worked`; never add a second next-expiring or can-ship implementation (AD-4). The answer keeps every key it has today (`lot`, `asOf`, `minimumDays`, `skipped` with `expired`, `tooSoon`, `empty`) with unchanged values. A lot expiring on the cutoff date is too soon to ship; `can_ship` stays "expiry later than the cutoff". The engine stays pure (AD-1): standard library, no clock, file or setting; units `Decimal`; dates `YYYY-MM-DD`; reasons are keys, never prose (AD-15). Every reference figure is measured by running the engine over the host cache and lives only in `expected/supplied/<as-of>/step-1-engine.json` (AD-21); no test or source file states one. The skipped list's order depends on no reader's row order. Stacks for tier 2 and install checks come from `ci/stack.sh` / `ci/install-tier.sh`, never slot A.

**Never:** Edit `prd.md`, the PRD addendum, `epics.md` or the spine (a difference from the owner's figures goes to the lead under Design Notes). Write the contract (`contract/**`, Story 2.4) or edit `ci/seams.txt`. Touch `demo/**` or the Epic 18 worktree. Put a reason word as a string value in an expected file (the stated-figure scan would then flag every source line holding that word). Change the meaning of an existing figure name.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Found, default (Candy Canes) | `found` case of the 2026-12-11 file, no minimum days | Lot as today; `cutoff` = as-of + 21; `skippedLots` holds the part's one lot of quantity 0 with reason `empty`; counts unchanged; all equal the file | A difference names `step-1-engine/<name>` and the file |
| No lot qualifies | `none` case of the 2026-12-14 file (part, minimum days from the file) | `lot` None; `cutoff` = as-of + the file's minimum days; one `skippedLots` entry per counted lot, reasons `expired` and `tooSoon`; equal to the file | Same |
| Cutoff boundary | as-of 2026-12-11, minimum days 21, each part with a lot of quantity > 0 expiring on 2027-01-01 (`cutoff-1` to `cutoff-3`) | The lot on the cutoff is in `skippedLots` as `tooSoon`; the chosen lot expires after the cutoff; equal to the file | Same |
| Synthetic boundary | Lots expiring on cutoff and cutoff + 1, minimum days 0 and 21 | Cutoff lot `tooSoon`; next day's lot chosen; at 0 the cutoff is the as-of date | None |
| List shape | Mixed lots of the part and of another part, given in two row orders | Only the part's lots; sorted by expiry date, whole expiry text, uid; count of each reason equals its `skipped` count; a qualifying lot that was not chosen is not listed | None |
| Share with expired | Both dates | `stock.expiring.<N>.share-with-expired` = (expired units + expiring-within-N units) / on-hand units, one place half up; the 21-day value equals the file | None when on-hand is 0 (left out) |
| Bad minimum days | -1, 1.5, "21", True | `ValueError`, as today | Raised |

</intent-contract>

## Code Map

- `python/ocudocket/engine/stock.py` -- `next_expiring_lot` L131-L158 (the loop classifies empty, then expired, then too soon; the candidate order key L151 `(expiry, expiryText or expiry, uid)`); `can_ship` L77-L79; `_expired` L82-L85; `_minimum` L25-L29; `share` L124-L128. Module docstring L1-L7 states the rules.
- `python/ocudocket/engine/figures.py` -- `figures()` L62-L84 (the expiring loop works `share(total.units, on_hand.units)`); `worked()` L87-L110 handles only the `found` and `none` kinds (the `found` case runs with no minimum days, the `none` case reads `next-expiring.none.minimum-days`); `_count` refuses fractional units.
- `expected/supplied/2026-12-11/step-1-engine.json`, `expected/supplied/2026-12-14/step-1-engine.json` -- flat `{"figures": {name: int|str}}`; names must match `plugins.FIGURE_NAME`; no lists, no floats (`ocudocket_io/expected.py` `_parse` L53-L72).
- `python/tests/test_reference_figures.py` -- the harness `difference()` (L27-L38) works `figures.worked(tables, ctx, file)`, so every new name in a file is compared with no harness change; `stated_figures` (L51-L82) watches integers of 4+ digits, decimals of 3+ significant digits and every string value that is not a number or a date (uids, part ids); `test_each_file_holds_...` L92-L115 pins the files' name sets.
- `python/tests/test_engine_stock.py` -- synthetic `lot()` helper L13-L17, `plain()` L35-L46 (accepts lists of dicts), next-expiring tests L62-L160, the one-function scan L200-L211.
- `python/tests/test_engine_stock_boundaries.py` -- `dataset_lots()`, `plus(as_of, n)`; the "worked again by a plain loop, not typed" pattern of `DatasetBoundaryTest` L73-L119 to copy for the boundary-parts test.
- `python/tests/test_engine_deliveries.py` -- `test_worked_adds_only_the_cases_the_file_names` L246-L252 and the fractional-units refusal L254-L257: the `worked` tests to extend.
- `python/ocudocket_io/agreement.py` `_figures` L49-L62 and `expected.compare_steps` L141-L155 -- both call `figures.worked` with the file's figures, so the new names reach tier 2 reader agreement (`src/OcuDocket/Test/Rules/ReadersTest.cls`) and the install comparison (`ci/install-tier/ipm.sh` `--ipm loaded` prints one `CHECK step-1-engine/<name>` per file name, read from the tree copy) with no change to either. Read only.
- Measured at planning from the host cache (`PYTHONPATH=python python3` over `csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())`): see Design Notes item 6. The implement stage re-measures and generates the file entries from the engine.

## Tasks & Acceptance

**Execution:**
- `python/ocudocket/engine/stock.py` -- add `cutoff(day, minimum_days)` -> `YYYY-MM-DD` (day plus the whole minimum days) and make `can_ship` compare the expiry with it (one rule). Extract the candidate order key into one `_order(lot)` helper. `next_expiring_lot` also returns `cutoff` and `skippedLots`: one `{uid, units, expiry, reason}` per skipped lot of the part, `reason` the `skipped` key it was counted under (`expired`, `tooSoon`, `empty`), sorted by `_order`. Update the module and function docstrings -- U-41 item 2, AD-4.
- `python/ocudocket/engine/figures.py` -- `figures()`: for each N in `EXPIRING_DAYS` add `stock.expiring.<N>.share-with-expired` = `share(expired.units + expiring_N.units, on_hand.units)` (left out when None). `worked()`: work every case `<case>` for which the file names `next-expiring.<case>.part` (`<case>` one segment, `[a-z0-9]+(-[a-z0-9]+)*`); `found` runs with no minimum days, any other case with the file's `next-expiring.<case>.minimum-days` (none when absent). Each case puts `.part`, `.as-of`, `.minimum-days`, `.cutoff`, the lot's `.uid`/`.units`/`.expiry` when one qualifies, the three `.skipped-<expired|too-soon|empty>` counts, and for the i-th skipped lot of a reason (1-based, in `skippedLots` order) `.skipped-<reason>.<i>.uid`, `.units` (via `_count`) and `.expiry`. Update the docstrings with the name grammar -- U-41 items 2 and 3.
- `expected/supplied/2026-12-11/step-1-engine.json` -- generated from the engine (scratch script, not committed): add `stock.expiring.21.share-with-expired` right after `stock.expiring.21.share`; to the `found` case add `.cutoff`, the three skipped counts and its skipped-lot entries; add cases `cutoff-1`, `cutoff-2`, `cutoff-3` (parts in id order, `minimum-days` 21) with every output name. Existing names and values unchanged -- U-41 items 2 and 3.
- `expected/supplied/2026-12-14/step-1-engine.json` -- same generation: `stock.expiring.21.share-with-expired` after `stock.expiring.21.share`; the `none` case's `.cutoff` and skipped-lot entries.
- `python/tests/test_engine_stock.py` -- synthetic tests: cutoff on both sides at 0 and 21 (cutoff lot `tooSoon`, next day chosen); `cutoff` returned when no lot qualifies; `skippedLots` holds only the part's lots, in `_order` whatever the input order, each reason's length equal to its count, and no qualifying unchosen lot; `can_ship(e, d, m)` equals `e > cutoff(d, m)` on both sides; the answer stays plain data.
- `python/tests/test_engine_deliveries.py` -- extend the `worked` tests: a file naming a case `cutoff-1` with a minimum days gets that case's names (minimum days echoed, `cutoff` and skipped-lot names present); a file naming no case gets none.
- `python/tests/test_reference_figures.py` -- extend `test_each_file_holds_...`: the 2026-12-11 file holds `found.cutoff`, a `found.skipped-empty.1.uid`, the three `cutoff-<n>` cases and `stock.expiring.21.share-with-expired`; the 2026-12-14 file holds `none.cutoff`, its skipped-lot names and the share. Add a test that, for each case of each file, the number of `.skipped-<reason>.<i>.uid` names equals the file's `.skipped-<reason>` count, and `.cutoff` equals as-of plus `.minimum-days` (worked by date arithmetic, not typed).
- `python/tests/test_engine_stock_boundaries.py` -- add: the parts of the 2026-12-11 file's `cutoff-<n>` cases are exactly the parts with a lot of quantity > 0 expiring on that file's cutoff (found by a plain loop over `dataset_lots()`); in each, that lot is listed `tooSoon` and the chosen lot expires after the cutoff. Add: the file's `share-with-expired` equals `share` of its `stock.expired.units` plus `stock.expiring.21.units` over `stock.on-hand.units` (read from the file).

**Acceptance Criteria:**
- Given a part, an as-of date and a minimum days, when `next_expiring_lot` runs, then its answer states the cutoff and lists each skipped lot of that part with its expiry date, quantity and reason, whether or not a lot qualifies, beside the unchanged counts.
- Given the supplied dataset through the CSV reader, when `bash ci/tests/python-unit.test.sh` runs, then the harness passes on both dates with the new names, and a changed skipped-lot or cutoff value fails naming the figure and its file.
- Given a tier 2 stack with the supplied dataset installed, when `ReadersTest` runs, then the CSV and tables readers give the same value for every new name on both dates (consumer: `agreement.differences`).
- Given a release-tree copy with step 1 on, when `--ipm loaded` runs, then the install prints and passes a `CHECK step-1-engine/<name>` line for every new name (consumer: the installer through `expected.compare_steps`).
- Given the engine and test code, when `bash ci/static-checks.sh` and the stated-figure scan run, then AD-1, the clock check and the scan pass.

### Review Findings

Code review, 2026-12-03 (first review; tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 21 raw findings, 5 entries after grouping (medium 1, low 4): 0 decision-needed, 5 patch, 0 defer, 13 rows rejected.

- [x] [Review][Patch] `_order`'s expiry-text key is pinned by no test: with it dropped every tier 1 test stays green, and same-day lots are numbered (and the lot chosen) by uid instead of by time (verification-gap; medium; fix-risk low, test data only; in-story) [python/tests/test_engine_stock.py:165, python/tests/test_engine_stock.py:122]
- [x] [Review][Patch] `cutoff` raises `OverflowError`, not the documented `ValueError`, for a minimum days that passes the last date, and `next_expiring_lot` now raises it for every part, one with no lots included; the triage row that rejected this misread the baseline (blind-hunter+edge-case-hunter; low; fix-risk low, one guard and its test; in-story) [python/ocudocket/engine/stock.py:78]
- [x] [Review][Patch] No test ties `figures.REASON_NAMES` to the engine's `skipped` keys, and the per-case count test types the three words although Decided at implement says tests read it: a new reason would drop out of the worked figures unnoticed (edge-case-hunter+blind-hunter; low; fix-risk low, test only; in-story) [python/tests/test_reference_figures.py:144, python/tests/test_engine_stock.py:202]
- [x] [Review][Patch] Rule 19 record: the AC3 line cites a mutation under which `agreement.differences` cannot go red (both readers leave out the same names); the input-order mutation already turns its tier 1 test red (verification-gap+blind-hunter; low; fix-risk low, record only) [## Verification]
- [x] [Review][Patch] Rule 19 record: no `mutation:` line for AC2's changed cutoff or skipped-lot value, the Bad minimum days row, the share left out at no stock, the stated-figure scan or AD-1, although the QA line says every row has one (blind-hunter+verification-gap; low; fix-risk low, record only) [## Verification]

Rejected:
- Edge: a lot of negative quantity is listed as empty with negative units -- low: the supplied data has none, the `<= 0` rule is Story 2.1's, and refusing one adds a guard (theoretical).
- Edge: an as-of text in another ISO form is echoed beside a `YYYY-MM-DD` cutoff -- low: every caller passes `YYYY-MM-DD` (the expected folders are checked by `expected.DATE`; Story 2.4 gives an invalid date its own code), and normalizing adds a branch.
- Blind: `expiring_within` adds its days itself instead of calling `cutoff`, and no test ties on hand to expired + expiring + shippable -- low: one expression of a different quantity; calling `cutoff` changes its error text or adds a parameter, and the owner defines the share from its two counts.
- Blind, Acceptance, Gap: the Auto Run Result's residual-risk line still calls AC4 inference -- low: the fix edits the spec outside `## Verification`; the review's mutation lines below state AC3 and AC4 as they stand.
- Blind, Acceptance: the Auto Run Result's "129 CHECK lines" -- low: the 2026-12-11 file holds 128 names and `engine_lines` passes only with one line per name, so the count is a slip in the record; the fix edits the spec outside `## Verification`.
- Blind: the triage tallies (6 patched, 14 rejected) do not match the rows -- low: a record count; the fix edits the spec outside `## Verification`.
- Acceptance: the spec's front matter says `done` while the story is in review -- false: `status:` is build-auto's machine state; the story's state is its sprint key, `review`.
- Acceptance: `reason` spells `tooSoon` while the contract's enum values so far are kebab-case -- low: spec-bound (the Design Notes leave enum spelling to the contract) and the value is its `skipped` key; passed to the lead for Story 2.4.
- Acceptance: a skipped lot has no `part`, and its `units` is a Decimal -- false: every listed lot is the asked part's, and Decimal units are the engine's convention, as for `lot.units`; the contract converts both.
- Acceptance: a synthetic test types 2027-01-01, now a file value, and repeats Story 2.1's boundary loop -- low: it is the synthetic day plus 21 (dates are outside the stated-figure scan by design), not a measured figure; the shared part is a three-line setup with different assertions.

## Spec Change Log

## Review Triage Log

### 2026-12-03 — Review pass
- verdicts: 20 findings (blind 9, edge 6, verification gap 5; two share a row) — high 0, medium 0, low 20, false 0, maybe-false 0; 6 patched, 14 rejected
- findings:
  - `[low]` `[reject]` Blind: the boundary-parts test reads only the first date -- the spec places the `cutoff-<n>` cases in the 2026-12-11 file only; the second date's cutoff is checked by the harness and the date-arithmetic test.
  - `[low]` `[reject]` Blind: the empty-first classification is not caught by the harness -- the dataset has no quantity-0 lot that is also expired or too soon; the synthetic zero-lot and list-shape tests catch it, recorded in the mutation results.
  - `[low]` `[reject]` Blind: the skipped list's order has no dataset coverage -- the dataset's row order already matches; the synthetic reversed-order test pins it.
  - `[low]` `[reject]` Blind: the skipped list is unbounded -- the answer lists every lot of one part, as the intent says; no user-reachable failure.
  - `[low]` `[reject]` Blind: `can_ship` formats and re-parses the cutoff per lot -- negligible cost, and one rule is the point of the intent.
  - `[low]` `[patch]` Blind: a `found` case ignores a file minimum days with no test -- added to `test_worked_runs_every_named_case_with_its_own_minimum_days_and_lists_its_skipped_lots`, with mutation line.
  - `[low]` `[patch]` Blind: no test that a bad minimum days in a named case fails -- the same test now asserts `ValueError` for -1.
  - `[low]` `[reject]` Blind: the share boundary test checks consistency, not the value -- the value is pinned by the harness and the synthetic `FiguresTest` figures.
  - `[low]` `[patch]` Blind and Edge: `TypeError` when a boundary part has no chosen lot -- `assertIsNotNone(found["lot"])` added before the comparison.
  - `[low]` `[reject]` Edge: `OverflowError` for a cutoff past the last date -- unreachable with dataset dates; the same addition existed in `can_ship` before.
  - `[low]` `[reject]` Edge: a non-string or unknown part in a file case gives no error -- the files are generated by the engine and a wrong part shows as a harness difference.
  - `[low]` `[reject]` Edge: `cutoff-10` sorts before `cutoff-2` -- three cases exist; theoretical.
  - `[low]` `[reject]` Edge: the boundary test covers one date only -- same as the first row.
  - `[low]` `[reject]` Edge: the Auto Run Result still holds the planning text -- rewritten at finalize.
  - `[low]` `[patch]` Gap: a file `found.minimum-days` other than 21 is not pinned -- see the sixth row.
  - `[low]` `[patch]` Gap: the uid tie-break of `skippedLots` is not pinned -- `test_skipped_lots_of_one_expiry_and_text_are_ordered_by_uid_whatever_the_input_order` added, with mutation line.
  - `[low]` `[patch]` Gap (Rule 19): no `mutation:` lines for AC3 to AC5 and for four added tests -- five file or code mutations run and recorded, AC5 mutated with a clock read, AC3 and AC4 recorded as inference.
  - `[low]` `[reject]` Gap: fractional units of a skipped lot now raise in `worked` -- by design, the spec says units go through `_count`; the dataset has none.
  - `[low]` `[reject]` Gap: the dataset-reading tests rely on the host cache -- the existing pattern; the cache fetch fails loudly.
  - Intent alignment (descriptive, 8 notes): readings A (engine and expected files, tier 1) implemented; tier 2 and install consumers pass by inheritance and were run on throwaway stacks; no user-facing route is in scope. Recorded without a verdict.

## Design Notes

**Governing ADs:** AD-1 (pure core), AD-3 (no clock; the as-of date is an argument), AD-4 (one implementation; the next-expiring call and the pack-first list share it; the zero lot), AD-15 (keys and numbers, no prose), AD-21 (expected answers only in `expected/`; both readers agree; check a), AD-22/AD-23 (tier 1 in seconds; tier 2 and install on throwaway stacks). No AD is contradicted; the spine's "Expected answers" convention (flat `{"figures": {...}}`) is kept.

**The answer, for Story 2.4's `lots/next-expiring` contract** (engine names; the contract chooses its own JSON and enum spelling):
```
{"lot": {uid, part, units, expiry} | None,   # unchanged
 "asOf": "YYYY-MM-DD", "minimumDays": int,   # unchanged
 "cutoff": "YYYY-MM-DD",                     # asOf + minimumDays; a lot ships only if expiry > cutoff
 "skipped": {"expired": n, "tooSoon": n, "empty": n},   # unchanged
 "skippedLots": [{"uid", "units": Decimal, "expiry": "YYYY-MM-DD", "reason": "expired"|"tooSoon"|"empty"}]}
```
`skippedLots` is sorted by expiry date, whole expiry text, uid (the order the function already uses for candidates). `reason` is the `skipped` key the lot was counted under: `empty` (quantity 0, whatever its expiry), else `expired` (expiry before the as-of date), else `tooSoon` (expiry on or before the cutoff).

**Decided in-stage:**
1. *Reasons live in figure names, not values.* The expected format allows only flat integers and strings, and `stated_figures` flags every source line containing a string figure's text; a value of `expired` or `empty` would flag the engine itself. So a skipped lot is `next-expiring.<case>.skipped-<expired|too-soon|empty>.<i>.<uid|units|expiry>`, `i` from 1 in `skippedLots` order. Each lot's uid is recorded so a reordering or a swapped lot is caught.
2. *Cases are named, not fixed to `found`/`none`.* `worked` runs every `next-expiring.<case>.part` in the file. `found` keeps the default (no minimum days, so the file's `found.minimum-days` still pins 21); every other case passes its file's `minimum-days`. Existing names keep their meaning; the boundary cases are `cutoff-1`, `cutoff-2`, `cutoff-3` (not named by part, so no name embeds a part id).
3. *The found case also records its three skipped counts*, so its listed lots are checked against a count as the `none` case's are.
4. *Share name and dates.* `stock.expiring.<N>.share-with-expired` is worked for every N (as the plain share is), and the file records the 21-day one on both dates, beside `stock.expiring.21.share`. Its two counts are already in each file.
5. *Only skipped lots are listed.* A lot that qualifies but expires after the chosen lot is not skipped and is not listed; the AC's three reasons cover only skipped lots.
6. *Measured at planning (for the lead; the files are generated again at implement).* The owner's figures hold, with no difference: as-of 2026-12-11 and minimum days 21 give cutoff 2027-01-01; the lots of quantity > 0 expiring that day are exactly PART004 (70 units), PART007 (2,900) and PART011 (410), each listed too soon to ship, while PART004's chosen lot expires 2027-01-04, PART007's 2027-01-11 and PART011's 2027-01-06. The share with expired stock included is (5,091 + 64,569) / 122,783 = 56.7% at 2026-12-11 (59.5% at 2026-12-14). Candy Canes skips one lot, the quantity-0 lot (reason empty); the `none` case (PART010, 2026-12-14, minimum days 41, cutoff 2027-01-24) lists one expired and five too-soon lots. No new number is 4+ digits or a 3-significant-digit decimal already stated in `python/` or `src/OcuDocket/` (grep at planning).

**Integration ACs (Rule 1):** in-story consumers: the installer's figure comparison (`expected.compare_steps` -> `--ipm loaded` CHECK lines for the new names) and tier 2 reader agreement (`ReadersTest` -> `agreement.differences`). Both read the files through `figures.worked`; neither needs a change.

**Consumed-by:** Story 2.4 (`lots/next-expiring` contract mirrors `cutoff` and `skippedLots`; pins the engine seams, DW-99); Epic 6 (the `Lots` area fills the route from `next_expiring_lot`); Epic 4 (task check 2's row reads the `step-1-engine` names); Epic 23 (the pack-first list calls the same function).

**Consumes:** Story 2.1 (`stock.py`, `figures.py`, the expected files, the harness and its stated-figure scan); Story 2.2 (`agreement.py`, `expected.compare_steps`, `ReadersTest`, the `--ipm loaded` engine rows).

**Rule 2 (extend, don't copy):** `next_expiring_lot`, `can_ship`, `figures` and `worked` are extended in place; `cutoff` is the one date `can_ship` compares with; `_order` is the one sort key for candidates and skipped lots; the new tests extend the existing test modules.

**Ledger inbox:** none.

**Footprint extensions (outside Epic 2's footprint, story-required):** `python/tests/test_engine_stock.py`, `test_engine_deliveries.py`, `test_engine_stock_boundaries.py`, `test_reference_figures.py`. None under `demo/**`.

## Verification

Export `TMPDIR` as the stage's session scratchpad; temporary folders come from `mktemp -d "$TMPDIR/ocd.XXXXXX"` and are never removed (Rule 22). Restore a mutated file with `cp` from a scratchpad copy or `git checkout --`, then check `git status --short`. Fresh tree for an install-tier call (no commit needed):
```
idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-210-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"
```

**Commands** (each in its own foreground call, `timeout: 600000`; one test-runner call at a time; long runs to a log under the scratchpad):
- (loop) `bash ci/tests/python-unit.test.sh` -- expected: PASS in seconds, the new and extended tests among them.
- (loop) `bash ci/static-checks.sh` -- expected: exit 0 (AD-1 scan, clock check, seams unchanged).
- (loop) `bash ci/stack.sh up --name r210 > "$TMPDIR/r210.log" 2>&1; echo rc=$?`, then one `ci/stack.sh session --name r210 SC` with `Set ^UnitTestRoot = "/tmp/ocd-unit"`, `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test", "OcuDocket.Test.Rules.ReadersTest", "/nodelete")` -- expected: passes; then `bash ci/stack.sh down --name r210`, and `ci/stack.sh ls` lists no `r210`.
- (loop) On a fresh tree: `bash ci/install-tier.sh --tree "$D" --ipm loaded > "$TMPDIR/ipm-loaded.log" 2>&1; echo rc=$?` -- expected: rc=0, a CHECK line for each new name, no stack left.
- (once) `bash ci/tier.sh 2 > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: PASS, methods equal to `Test` methods.
- (once) the other tier 1 files in two calls: `for t in ci/tests/[a-m]*.test.sh; do bash "$t" >/dev/null 2>&1 || echo "RED $t"; done` and the same for `[n-z]*` -- expected: no RED.

**Mutations (Rule 19; apply, observe red, restore, compare byte for byte; record each as `mutation: ... -> ...`):**
- `can_ship` with `>=` against the cutoff -> the synthetic cutoff test and the harness (`cutoff-<n>` cases) red.
- `cutoff` off by one day -> the cutoff tests and the harness `.cutoff` names red.
- An empty lot classified by expiry first -> the list-shape test and the found case's `skipped-empty.1.uid` red.
- `skippedLots` left in input order -> the reversed-order synthetic test red (and the harness if the dataset's order differs).
- `worked` back to the fixed `found`/`none` kinds -> the `cutoff-<n>` names unworked: harness red naming `step-1-engine/next-expiring.cutoff-1.part`.
- `share-with-expired` without the expired units -> the harness and the boundaries share test red.
- A boundary part's lot removed from a temp copy of the file's cases -> the plain-loop boundary-parts test red.

**Mutation results (Rule 19; each applied from a scratchpad backup, run with the whole tier 1 unittest discovery, restored, and the full `git diff` compared byte for byte):**
- mutation: `can_ship` with `>=` against the cutoff -> red: `test_can_ship_on_both_sides_of_the_boundary_at_0_and_21`, `test_the_cutoff_is_the_day_plus_the_minimum_days_and_a_lot_on_it_is_too_soon`, `test_can_ship_is_an_expiry_later_than_the_cutoff_on_both_sides`, the harness on both dates (first name `step-1-engine/stock.shippable.21.lots`), and `test_the_cutoff_cases_of_the_file_are_exactly_the_parts_with_a_stock_lot_on_the_cutoff` for PART004, PART007 and PART011.
- mutation: `cutoff` adds one day -> red: `test_the_cutoff_is_the_day_plus_the_minimum_days_and_a_lot_on_it_is_too_soon`, `test_the_default_minimum_days_is_21_and_is_reported`, the boundary-parts test, `test_worked_runs_every_named_case_with_its_own_minimum_days_and_lists_its_skipped_lots`, and the harness on both dates (the harness names the first differing figure, `stock.shippable.21.lots`, before the `.cutoff` names).
- mutation: an empty lot classified by expiry first -> red: `test_a_zero_lot_that_is_expired_or_too_soon_is_counted_as_empty_and_nothing_else` and the list-shape test. The harness stays green under this one: the dataset's quantity-0 lot of the found case expires after the cutoff, so expiry-first classification gives it the same reason. A second mutation, `skippedLots` leaving out its `empty` entries, turns the harness red naming `step-1-engine/next-expiring.found.skipped-empty.1.uid` (plus the list-shape and `worked` tests).
- mutation: `skippedLots` left in input order -> red: `test_the_skipped_lots_are_the_parts_own_in_expiry_order_whatever_the_input_order` and `test_the_order_of_the_rows_does_not_matter` (the dataset's order matches, so the harness stays green).
- mutation: `worked` back to the fixed `found`/`none` kinds -> red: the harness for 2026-12-11 naming `step-1-engine/next-expiring.cutoff-1.part`, and the `worked` case test.
- mutation: `share-with-expired` without the expired units -> red: the harness on both dates naming `step-1-engine/stock.expiring.21.share-with-expired`, `test_the_figures_of_a_small_stock`.
- mutation: the `cutoff-3` names removed from the 2026-12-11 file -> red: `test_the_cutoff_cases_of_the_file_are_exactly_the_parts_with_a_stock_lot_on_the_cutoff` and `test_each_file_holds_stock_delivery_figures_and_the_next_expiring_case_of_its_date`.
- mutation: `worked` lets the found case take the file's minimum days -> red: `test_worked_runs_every_named_case_with_its_own_minimum_days_and_lists_its_skipped_lots`.
- mutation: `skippedLots` sorted by expiry date and text only (no uid) -> red: `test_skipped_lots_of_one_expiry_and_text_are_ordered_by_uid_whatever_the_input_order`.
- mutation: `stock.expiring.21.share-with-expired` of the 2026-12-11 file changed to a wrong value -> red: `test_the_share_with_expired_stock_is_the_expired_and_expiring_units_over_the_units_on_hand` and the harness for 2026-12-11.
- mutation: `next-expiring.found.skipped-empty.1.uid` removed from the 2026-12-11 file -> red: `test_each_case_lists_as_many_skipped_lots_as_it_counts_and_its_cutoff_is_the_date_plus_the_minimum_days` (case `found`) and `test_each_file_holds_stock_delivery_figures_and_the_next_expiring_case_of_its_date`.
- mutation: `next-expiring.cutoff-1.skipped-too-soon.4.uid` removed from the 2026-12-11 file -> red: `test_each_case_lists_as_many_skipped_lots_as_it_counts_and_its_cutoff_is_the_date_plus_the_minimum_days` (case `cutoff-1`).
- mutation (AC5): `stock.py` gains a `date.today()` call -> red: `bash ci/static-checks.sh` prints `FAIL ci/clock.py check fails ... AD-3 (b)` naming `python/ocudocket/engine/stock.py`.
- mutation (AC3, code review): `skippedLots` left in input order -> red: `test_agreement.test_the_order_of_the_rows_does_not_matter`, the tier 1 run of `agreement.differences` (the function `ReadersTest` calls) with the tables reader's rows reversed, naming `2026-12-11 next-expiring.cutoff-1.skipped-too-soon.1.uid`. The fixed `found`/`none` mutation cannot turn it red: both readers leave out the same names.
- mutation (AC4, run on a stack by QA): `next-expiring.found.cutoff` of the 2026-12-11 file in a release-tree copy changed from 2027-01-01 to 2027-01-02 -> red: `ci/install-tier.sh --ipm loaded` rc=1, the install stopped with "the first figure that differs is step-1-engine/next-expiring.found.cutoff" and the loaded case failed; the stack was removed by `--down`, the working file restored from a scratchpad copy, `git status --short` empty.
- QA (no test file added): every AC and I/O row has a pinning tier 1 test; the tier 1 run on the QA tree passes (241 tests).

**Mutation results, code review (each applied from a scratchpad backup, run, restored with `cp`, and `git diff -- python expected` compared by hash):**
- mutation (List shape row): `_order` without the expiry text -> red: `test_the_earliest_lot_wins_and_ties_go_by_the_whole_expiry_text_then_uid` and `test_the_skipped_lots_are_the_parts_own_in_expiry_order_whatever_the_input_order` (their same-day lots now order one way by text and the other by uid).
- mutation (AC2): `next-expiring.found.cutoff` of the 2026-12-11 file and `next-expiring.none.skipped-too-soon.1.expiry` of the 2026-12-14 file changed to 1999-01-01 -> red: `test_the_engine_equals_the_expected_file_of_each_date` naming `step-1-engine/next-expiring.found.cutoff` with `expected/supplied/2026-12-11/step-1-engine.json says 1999-01-01`, and the 2026-12-14 name with its file; also `test_each_case_lists_as_many_skipped_lots_as_it_counts_and_its_cutoff_is_the_date_plus_the_minimum_days` (case `found`) and `test_a_changed_value_fails_naming_the_figure_and_the_file`.
- mutation (Bad minimum days row): `cutoff` without its whole-days check -> red: `test_can_ship_is_an_expiry_later_than_the_cutoff_on_both_sides` and `test_a_minimum_days_that_is_not_a_whole_number_of_0_or_more_is_refused` (its `can_ship` calls).
- mutation (Bad minimum days row): `cutoff` lets the `OverflowError` of a date past the last one through -> red (error): `test_can_ship_is_an_expiry_later_than_the_cutoff_on_both_sides`.
- mutation (Share with expired row, nothing on hand): `share-with-expired` written as 0.0 instead of left out -> red: `test_no_stock_leaves_the_shares_out_and_a_fraction_of_a_unit_is_refused`.
- mutation: `figures.REASON_NAMES` without `empty` -> red: `test_the_answer_with_its_cutoff_and_skipped_lots_is_plain_data`, the harness on both dates (`step-1-engine/next-expiring.found.skipped-empty`, `...none.skipped-empty`) and `test_a_changed_value_fails_naming_the_figure_and_the_file`.
- mutation (AC5, scan): the file's `next-expiring.cutoff-3.skipped-too-soon.5.uid` written in a comment of `stock.py` -> red: `test_no_source_file_states_a_figure_of_the_expected_files` naming `python/ocudocket/engine/stock.py:12`.
- mutation (AC5, AD-1): `stock.py` imports `requests` -> red: `bash ci/static-checks.sh` rc=1, `FAIL ci/layers.py check ... AD-1 (a) ... stock.py:11 imports requests`.

**Decided at implement:** `figures.CASE_PART` (the case-name grammar) and `figures.REASON_NAMES` are module names the tests read; the found case is recognized by its name, as the spec says, so a file's `found` case never takes a file minimum days.

**Shared surfaces:** the two `step-1-engine` expected files (read by the tier 1 harness and scan, `test_agreement`, `ReadersTest`, the `--ipm loaded` CHECK lines and their count, `FigureGateTest`'s file presence); the return shape of `next_expiring_lot` (tests asserting whole answers); the stated-figure scan's watch set grows with the new uids and 4-digit units. Standing criterion: every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

Summary: `stock.next_expiring_lot` now also returns `cutoff` and `skippedLots` (uid, units, expiry, reason, in expiry order); `can_ship` compares with the one `cutoff`; `figures.worked` works any number of named next-expiring cases and writes the cutoff and each skipped lot; `figures()` adds `stock.expiring.<N>.share-with-expired`. Both `step-1-engine` files are generated from the engine over the supplied dataset (cutoff 2027-01-01 and the three boundary cases, the share 56.7 and 59.5, the none case's six skipped lots). The owner's figures hold with no difference.

Files changed: `python/ocudocket/engine/stock.py`, `python/ocudocket/engine/figures.py`, `expected/supplied/2026-12-11/step-1-engine.json`, `expected/supplied/2026-12-14/step-1-engine.json`, and the tests in `python/tests/test_engine_stock.py`, `test_engine_deliveries.py`, `test_engine_stock_boundaries.py`, `test_reference_figures.py`. Footprint extensions: the four test modules, none under `demo/**`.

Review: 20 findings (blind 9, edge 6, verification gap 5) plus the intent audit's descriptive notes. Patches applied: 6 (all low): a non-null lot assert in the boundary test, a bad-minimum-days and a found-case-minimum-days assertion, a uid tie-break test, and the missing mutation lines. Deferred: 0. Rejected: 14, each with its reason in the triage log. Follow-up review recommended: false (no high, no medium patched).

Verification: `bash ci/tests/python-unit.test.sh` PASS (241 tests); `bash ci/static-checks.sh` rc=0; `ReadersTest` All PASSED on throwaway stack `r210`, torn down; `ci/install-tier.sh --ipm loaded` rc=0 with 129 `CHECK step-1-engine/` lines, no stack left; `ci/tier.sh 2` PASS (38 classes, 302 methods, 1 script); the other tier 1 files, no RED. Mutations: all recorded under `## Verification`, each red then restored byte for byte.

Residual risks: the harness alone does not catch an empty-first classification or an input-order `skippedLots` (the dataset's rows already agree); the synthetic tests do. AC3 and AC4 mutations are inference, not run on a stack.
