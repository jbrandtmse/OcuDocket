---
title: 'Story 3.5: Epic 2 deferred cleanup, part 3: small engine fixes, the CI time limits and the records of the hosted runs'
type: 'bugfix'
created: '2026-12-04'
status: 'done'
baseline_revision: 'f2e9b9d21f8330356d39a2b8406f42250cc41357'
baseline_commit: 'f2e9b9d21f8330356d39a2b8406f42250cc41357'
review_loop_iteration: 0
followup_review_recommended: false
context: []
warnings: ['multiple-goals', 'oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** Five small defects from the Epic 2 retrospective sit in the engine and the seams: the `found` case of the figure comparison ignores a file's minimum days (F-2), money divides before it multiplies and rounds half cents down (R-5), an empty order-line quantity or value fails without naming the row (R-6), a plug-in module `step_1_engine` takes the engine owner's id (R-8), and three bridge-called functions are not pinned seams (R-13). CI's `static`, `install-probes` and `install-refusals` caps would not survive the slow Chromium mirror that cancelled run 2 (A-3, F-12, DW-121), and the addendum and the spine still say no workflow has run (A-2, F-4).

**Approach:** Fix each item with the fewest lines, each pinned by a tier 1 test: honor a file's `next-expiring.found.minimum-days`, keep prices exact until one rounding, guard the two order-line conversions, refuse plug-in ids of the engine owner's form, and add the three functions to `ci/signature.py`'s table. Raise the three caps from the hosted runs' measured minutes. Record the hosted runs in the addendum's E-126 and take the stale "pending" text out of the addendum and the spine.

## Boundaries & Constraints

**Always:** `ocudocket` stays standard-library only and reads no file (AD-1); the default minimum days is read in Python only from `stock.DEFAULT_MINIMUM_DAYS`. Every value the engine returns stays a `Decimal`, `int`, `str` or `None`; no exact-rational value leaves `stock.py`/`deliveries.py`. The supplied dataset's frozen figures still match (`test_reference_figures`). The new caps follow Design Notes' formula exactly: `static` 30, `install-probes` 38, `install-refusals` 33. Every number written into the addendum is one of the measured values listed in Design Notes. Touch only the lines each item needs (Epic 6 may edit `python/ocudocket/engine/` too; Epics 4 and 18 edit `expected.py`, `seams.txt`, the spine and the addendum elsewhere).

**Never:** No edit under `expected/` or any other contended path, `src/`, `contract/`, `web/`, `README.md`, `release/steps` or `epics.md`. No workflow run and no push to a `ci-check/` branch. No new seam name (the count stays 33). No as-built detail (minutes, seconds) in the spine (AD-26). No new addendum row number (E-132 is taken on Epic 18's branch): the hosted runs go into E-126. No IRIS instance, slot or stack is used.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Half cent (R-5, DW-128) | order line Quantity `6`, Value `0.11`; one lot of 3 units of that part | `stock.on-hand.value` is `"0.06"` (was `"0.05"`) | none |
| Half cent over two lots | the same line; lots of 1 and 2 units | `"0.06"` | none |
| Half cent in shipments | the same line; an on-the-way shipment line of 3 units | `shipments.on-the-way.value` `"0.06"` | none |
| Clean price | Quantity `10`, Value `20` | `unit_prices` still answers 2 for the part; frozen figures unchanged | none |
| Empty quantity or value (R-6, DW-129) | an order line with Quantity `""` (or Value `""`, or a non-number) and quantity above 0 | `ValueError` whose text names the line's `ID` | raised, no figure |
| Zero-quantity line | Quantity `0`, Value `""` | skipped as today; no error | none |
| Found case with its own minimum days (F-2, DW-127) | file gives `next-expiring.found.part` and `next-expiring.found.minimum-days` 3 | the case runs at 3 (`minimum-days` 3, cutoff day + 3) | none |
| Found case without it | file gives only `next-expiring.found.part` | runs at `stock.DEFAULT_MINIMUM_DAYS` | none |
| Engine-owner id (R-8, DW-130) | a plug-in module `step_1_engine` (or `step_health_view_engine`) whose step is on | `PluginError` naming the module, saying the id is the engine owner's form | scan stops |
| Other ids | `step_1_engines`, `zz_step_1_engine` | listed as today | none |

</intent-contract>

## Code Map

- `python/ocudocket/engine/stock.py` -- L12 `DEFAULT_MINIMUM_DAYS = 21`. L37-L56 `inventory_lots`: the sibling guard to copy for R-6 (try `Decimal`, except `(ArithmeticError, TypeError, ValueError)`, `is_finite`, message names the uid). L59-L75 `unit_prices`: L64 and L67 unguarded `Decimal(row["Quantity"])`/`Decimal(row["Value"])`; L67 divides first. L104-L110 `_total` multiplies `units * prices[part]`. Order-line columns: `ID`, `ProductId`, `Quantity`, `Value` (E-129).
- `python/ocudocket/engine/deliveries.py` L117-L128 -- `shipment_totals` also does `line["units"] * prices[part]` (L127); it must use the same exact-value helper as `_total`.
- `python/ocudocket/engine/figures.py` L30-L31 `_money` (the one rounding, `ROUND_HALF_UP` to 0.01). L95-L101 `worked` doc comment and L109 `minimum = None if kind == "found" else ...` (F-2).
- `python/ocudocket/plugins.py` L31 `PLUGIN_ID`; L79-L83 `_check`'s name rule, where the R-8 refusal goes. Steps (AD-23): `0`, `1`, `2a`, `health-view`, `second-dataset`, `3`, `soft-goods`, `back-test`; `ocudocket_io.expected.engine_owner(step)` (L130) gives `step-<step>-engine`. `plugins.py` must not import `ocudocket_io`.
- `src/OcuDocket/Ops/MinimumDaysSetting.cls` L9 `Parameter Default = 21` -- read only.
- `expected/supplied/2026-12-11/step-1-engine.json` L26 `"next-expiring.found.minimum-days": 21` -- read only (contended).
- `python/tests/test_engine_stock.py` -- L102-L106 `test_the_default_equals_the_setting_declarations_default` (ties stock.py to the .cls); L254-L270 the unit-price test (expects `{"PART-A": Decimal(2)}`; an exact rational equal to 2 compares equal); `table_rows` helper L23.
- `python/tests/test_reference_figures.py` L116 -- ties the file's found `minimum-days` to `stock.DEFAULT_MINIMUM_DAYS`. L51-L87 `stated_figures` scans `python/**` (tests included): a new test number must not equal an expected figure of 3+ significant digits.
- `python/tests/test_engine_deliveries.py` L254-L287 `test_worked_runs_every_named_case_with_its_own_minimum_days_and_lists_its_skipped_lots` -- L282-L285 pin the old behavior (found case ignores 3); they flip.
- `python/tests/test_plugins.py` L136-L148 -- the name-rule tests (`assertBreach`, `self.write`) to extend.
- `ci/signature.py` L254 -- `("plugin", "python/ocudocket_io/expected.py", Py("read", "compare", "same", "check"))`. Bridge targets: `Ops/Figures.cls` L51 `ocudocket_io.expected:owners`, L91 `:compare_steps`; `Test/Rules/ReadersTest.cls` L26 `ocudocket_io.agreement:differences` (`python/ocudocket_io/agreement.py` L67). `ci/seams.txt` L125-L128 hold the plugin seam's `expected.py` lines.
- `ci/tests/signature.test.sh` -- L67 pins `PASS signature: 33 seams`; L115-L125 the plugin-seam mutants to copy (`mutant "<name>" "<expected FAIL text>" "edit <file> '<old>' '<new>'"`).
- `.github/workflows/ci.yml` -- L17 `static` 15, L189 `install-probes` 20, L232 `install-refusals` 20; L148-L152 the install job's cap comment (the pattern for the new comments).
- `ci/tests/package-files.test.sh` -- L18-L30 header; L272-L274 exact caps (`install` 35, others 20); L428-L431 the `cut-timeout` and `cut-install-timeout` mutants (the first matches `install-refusals`' `timeout-minutes: 20`; the second asserts `timeout-minutes: 35` occurs once).
- Addendum `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- L244 E-126 ("No workflow has run yet ... DW-1 ... up to twice these times would still fit the 20 minute cap"); section 3 L253, L255, L263, L264 (x64 install, IPM on x64, restore on a runner, no-bash on the default port: all "pending the first workflow run"); section 6 intro L330 and x64 row L334.
- Spine `.../ARCHITECTURE-SPINE.md` -- L10 `updated:`; L788 the Confirm intro ("pending: DW-1 for the x64 install and CI-runner restore times"); L792 the x64 Confirm row; L805 the "CI runners" Deferred row ("The first workflow run on `main` gives ... (DW-1)").
- `ci/tests/addendum.test.sh` -- L49-L54 header on DW-1; L209 `has(126, ...)` needles (keep "DW-1" and "20 minutes"); L246-L251 section 3's DW-1 checks; L282-L283 section 6 x64 row must say `pending, DW-1`; L300-L304 the DW-63 check (a settled section 6 row must leave the spine's Confirm table); mutants L449 (x64 line without DW-1), L454 (x64 row dropped from section 6, needs the spine row), L457 (x64 row without its owner id).
- Lint: `uv run --no-cache .claude/skills/bmad-architecture/scripts/lint_spine.py --workspace <spine folder>`.

## Tasks & Acceptance

**Execution:**
1. `python/ocudocket/engine/stock.py` -- `unit_prices` reads each line's quantity and value with the `inventory_lots` guard: a missing, empty or non-finite one raises `ValueError` naming the line's `ID` (wording in the sibling's family, e.g. "the order line %s has a quantity or a value that is not valid"); a line of quantity 0 or less is skipped before its value is read. Each price is kept exact (value over quantity as a `fractions.Fraction`), the two-price check compares exactly, and the doc comment says so. Add one helper that turns a sum of units times exact prices into a `Decimal` with a single division at the end; `_total` uses it. (R-5, R-6; DW-128, DW-129)
2. `python/ocudocket/engine/deliveries.py` -- `shipment_totals` uses that helper for its value (L127 only). (R-5)
3. `python/ocudocket/engine/figures.py` -- `worked` takes every case's minimum days from `given` (the found case too; none given means the default); rewrite the doc comment's found-case sentence. (F-2; DW-127)
4. `python/ocudocket/plugins.py` -- `_check` refuses a plug-in id that starts with `step-` and ends with `-engine` (the form of `engine_owner`), with a `PluginError` reason naming it as the engine owner's id; the module docstring's id rule says so. (R-8; DW-130)
5. `ci/signature.py` + `ci/seams.txt` -- add `"owners", "compare_steps"` to the plugin seam's `expected.py` `Py(...)`, and a new entry `("plugin", "python/ocudocket_io/agreement.py", Py("differences"))`. Regenerate `ci/seams.txt` with `python3 -I ci/signature.py print > ci/seams.txt` and confirm the diff adds exactly those three `def` lines. (R-13; DW-131)
6. `ci/tests/signature.test.sh` -- three mutants in the L115-L125 style: `expected.owners` renamed, `expected.compare_steps` renamed, `agreement.differences` renamed, each expecting `seam plugin: <file>: expected def <name>(...), found missing`; the count stays `33 seams`; update the header's mutant list.
7. `python/tests/test_engine_stock.py` -- add tests for the matrix's half-cent rows (one lot, two lots), the clean price, the empty quantity, the empty value, the non-number value and the zero-quantity line; each error test asserts `ValueError` and the line `ID` in its text.
8. `python/tests/test_engine_deliveries.py` -- add the half-cent shipment case (via `figures.figures` or `shipment_totals` with `unit_prices`); flip L282-L285 so the found case with `minimum-days` 3 reports 3 and the cutoff at 3, and add the found case without it at the default.
9. `python/tests/test_plugins.py` -- `step_1_engine` and `step_health_view_engine` are breaches naming the module and "engine"; `step_1_engines` and `zz_step_1_engine` are listed; for each AD-23 step, `expected.engine_owner(step)` is an id the rule refuses (this ties the rule to `engine_owner` without an import in `plugins.py`).
10. `.github/workflows/ci.yml` -- `static` 30, `install-probes` 38, `install-refusals` 33, each with a two-to-four-line comment above it in the install job's style: run 47199467924's (and the other recorded runs') largest minutes for the job, plus 8.25 for run 2's slow Chromium step, times 35/24.5 and plus 10.5 (the install job's headroom), rounded up. (A-3, F-12; DW-121)
11. `ci/tests/package-files.test.sh` -- pin `static` 30, `install-probes` 38, `install-refusals` 33 and `install` 35 exactly; update `cut-timeout` to match `install-refusals`' new `timeout-minutes: 33`; add mutants "static back at 15" and "install-probes back at 20"; update the header's cap sentence.
12. Addendum (E-126, section 3, section 6) -- in E-126 replace "No workflow has run yet ... and the tier jobs)." with a sentence that these are the Mac's times and the hosted x64 runs follow, keeping the words `x64`, `DW-1` and `20 minutes`; append the hosted runs: run 1 47052248928 (failed: static, install), run 2 47193208895, run 3 47199467924 and Epic 2's final run 47256506112, each with its date, result and per-job minutes, the Chromium step's 8.25 minutes, `install_seconds` 86 to 103, `reset_seconds` 11 to 17, `ipm_clean_seconds` 45 to 57, `tier_seconds` 208 to 218, the no-bash start passing on the runner's default port, and the caps now in force with their basis. Delete section 3's lines L253, L255, L263 and L264. Section 6: the intro names only DW-11 as an owner-run; the x64 row's result becomes "E-78 (the Mac) and E-126 (the hosted x64 runs)". (A-2, F-4)
13. Spine -- `updated: '2026-12-04'`; L788: drop "DW-1 for the x64 install and CI-runner restore times, " and tag `[AMENDED 2026-12-04, Story 3.5]`; delete the L792 x64 Confirm row (settled, addendum section 6); L805 "CI runners" row: "Why it can wait" says the jobs have hosted x64 run times (addendum E-126), "Revisit when" becomes "A hosted run comes near a job's cap (the caps and their basis are in `.github/workflows/ci.yml`)", tagged `[AMENDED 2026-12-04, Story 3.5]`. Then run `lint_spine.py` and require `"ok": true`. (A-2, F-4)
14. `ci/tests/addendum.test.sh` -- `has(126, ...)` adds `47193208895`, `47199467924`, `47256506112`, `8.25`, `` `install_seconds` 86 to 103 `` and `` `reset_seconds` 11 to 17 ``; fail when the addendum holds "No workflow has run" or "pending the first workflow run", or the spine holds "first workflow run" or "pending: DW-1"; section 3's DW-1 checks become "section 3 still lists the x64 install / the restore time on a runner (E-126)"; section 6's x64 row must name `E-126`. Mutants: E-126 without `47199467924`; the old "No workflow has run yet" sentence back; the x64 section 3 line back; the x64 row without `E-126`; the x64 Confirm row put back into a spine copy ("the Confirm table still holds the settled row 'The install on an x64 Linux machine"); retarget L454's dropped-row mutant to the 36-hour row. Update the header (L49-L54).

**Acceptance Criteria:**
- Given the default minimum days, when the engine, the figure comparison and the setting declaration each need it, then `test_the_default_equals_the_setting_declarations_default` and `test_reference_figures`' found-case assertion fail when the three disagree, and the `found` case uses a file's own minimum days when it gives one (DW-127).
- Given an order line whose value does not divide evenly by its quantity, when the engine works its value times units, then value 0.11 over quantity 6 for three units gives `"0.06"` in the stock and shipment figures, pinned by tier 1 (DW-128).
- Given an order line with an empty quantity or value, when the engine reads it, then it raises a `ValueError` naming the line's `ID` (DW-129).
- Given a plug-in module whose id is the engine owner's form, when plug-ins are found, then the scan refuses it naming the module (DW-130).
- Given `expected.owners`, `expected.compare_steps` and `agreement.differences`, when one is renamed, then `ci/signature.py check` fails naming it, and `ci/tests/signature.test.sh` shows it (DW-131).
- Given the workflow, when `package-files.test.sh` reads it, then `static` is 30, `install-probes` 38 and `install-refusals` 33, each at least run 47199467924's job minutes plus 8.25 with the install job's headroom (DW-121).
- Given the addendum and the spine, when a reader looks for what hosted CI measured, then E-126 names runs 2, 3 and Epic 2's final run with their ids and per-job minutes, the spine points to E-126, and neither says that no workflow has run, pinned by `addendum.test.sh`.

### Review Findings

Code review 2026-12-04 (bmad-code-review, full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, all completed). 36 rows, 10 entries after grouping (high 0, medium 1, low 9), 17 rejected. Every entry is in-story with low fix-risk.

- [x] [Review][Patch] (medium; fix-risk low: one sentence and one guard line) The skeleton install's intro still says "The x64 Linux times are in section 3", and this story removed every x64 line from section 3, so a reader looking for the hosted times (AC 7) is sent to nothing; no check catches it [addendum.md:153] (acceptance-auditor+blind-hunter+edge-case-hunter)
- [x] [Review][Patch] (low; fix-risk low) The addendum's "no workflow has run" guard misses the deleted section 3 IPM line ("the `ipm-install` job's first workflow run is pending"), which the expected hand merge with Epic 18 could bring back, and no mutant exercises that branch [ci/tests/addendum.test.sh:258] (blind-hunter+verification-gap+edge-case-hunter)
- [x] [Review][Patch] (low; fix-risk low) Section 6's check still accepts `pending, DW-1` as an owner-run for any row, though DW-1 is settled and the section's intro names only DW-11 [ci/tests/addendum.test.sh:289] (acceptance-auditor+verification-gap+edge-case-hunter)
- [x] [Review][Patch] (low; fix-risk low) E-126's caps sentence says "Each" cap in force follows the headroom rule, but `install`'s 35 comes from run 2's step times (the rule gives 41 from 20.3), and the "unchanged" list leaves out `release-tree` [addendum.md:244] (acceptance-auditor+blind-hunter+edge-case-hunter)
- [x] [Review][Patch] (low; fix-risk low) Two new cap comments run to 169 and 156 columns against the file's 130, and "that run's slow Chromium step" reads as the job's own step, though the 8.25 min was in run 2's install job [.github/workflows/ci.yml:193] (acceptance-auditor+blind-hunter)
- [x] [Review][Patch] (low; fix-risk low) `stock.py`'s module docstring still says money is Decimal, though `unit_prices` now gives exact Fraction prices, and `unit_prices` says a value "rounds once, in value_of", where `value_of` divides once and `_money` rounds [python/ocudocket/engine/stock.py:3] (acceptance-auditor+blind-hunter+edge-case-hunter)
- [x] [Review][Patch] (low; fix-risk low) `unit_prices`' docstring speaks of "a line of quantity above 0 whose quantity is missing" and says every line of 0 or less is skipped, while `-Infinity` raises "not a number" [python/ocudocket/engine/stock.py:66] (blind-hunter+edge-case-hunter)
- [x] [Review][Patch] (low; fix-risk low) Section 3's "IPM cases on an x64 Linux machine" line is deleted while E-126 never says the IPM cases passed on x64 (run 3 and the final run passed in every job) [addendum.md:244] (blind-hunter)
- [x] [Review][Patch] (low; fix-risk low) E-126 says run 1's "minutes were kept" by no one (they are only not recorded here), and does not say the runs were on `ci-check/` branches at 40b7bb2, 12b7b3f and 9117c61 rather than `main` [addendum.md:244] (acceptance-auditor+blind-hunter)
- [x] [Review][Defer] (low; fix-risk low) The addendum's front matter keeps `updated: 2026-12-02` while E-126 now holds facts of 2026-12-03 and 2026-12-04 [addendum.md:5] — deferred: by-design, the spec's "touch only the lines each item needs" (Epic 18 edits the addendum beside this story), and no earlier story bumped it either (blind-hunter); ledger DW-159 `by-design`

All nine patches were applied in the review pass: the addendum's skeleton-install intro now points to E-126; E-126's run 1 wording, the branches and commits of the hosted runs, the IPM cases' pass on x64 and the caps sentence (the `install` cap's own basis, `release-tree` among the unchanged) are corrected; `addendum.test.sh` refuses "first workflow run" and the section 3 pointer anywhere in the addendum and takes only `pending, DW-11` in section 6, with three new mutants; the three cap comments in `ci.yml` are wrapped at the file's width and place the slow step in run 2's install job; `stock.py`'s module and `unit_prices` docstrings describe the exact prices and the skip rule as the code does. After them: `python-unit.test.sh` PASS (289 tests), `addendum.test.sh` rc=0 (137 PASS, no FAIL), `package-files.test.sh` rc=0, `static-checks.sh` rc=0, the seams diff empty, `lint_spine.py` `"ok": true`.

Rejected:
- false: the reviewed `ci/tests/addendum.test.sh` change is uncommitted (acceptance-auditor) — QA stages may not commit; the lead's next commit carries it with this review's patches.
- low: run 1 has no date (acceptance-auditor+blind-hunter) — the spec's recorded facts give none, and the spec limits the addendum's numbers to those facts; adding one needs a new measurement outside this story.
- false: the install comment's 8.3 against the new comments' 8.25 (blind-hunter) — 8.3 is the same 8.25 at one decimal.
- false: nothing stops the half-cent rounding from coming back (blind-hunter) — prices are Fractions, and `Decimal * Fraction` raises TypeError (probed), so a new direct multiply fails loudly; adding `value_of` to the seam list would break Task 5's "exactly those three def lines".
- false: DW-1 and retro item A-1 are left with no closer (blind-hunter) — DW-1 is closed `dropped note=action_item:epic-1-retro-item-1-a-1-...`; A-1 is the owner's action item in `sprint-status.yaml`, which the owner closes.
- low: an order-line value with a huge exponent makes `Fraction` build a huge integer (edge-case-hunter) — only a malformed dataset reaches it; the fix is a new guard (wontfix-theoretical in the implement review too).
- low: lot or shipment units with a huge exponent, the same (edge-case-hunter) — same reason.
- low: an order line with no `ID` key turns the error into a KeyError (edge-case-hunter) — every order-line row carries `ID` (E-129's map, the CSV header); the fix is a fallback branch.
- low: two prices that differ only past 28 digits print alike (edge-case-hunter) — no dataset value has that many digits.
- low: a negative order-line value gives a negative price (edge-case-hunter) — the code before this story accepted it too; not this change.
- low: `_decimal` divides under the ambient decimal context (edge-case-hunter) — the code before this story did too, and nothing lowers the precision.
- low: `value_of` with a NaN or infinite Decimal price names no part (edge-case-hunter) — prices come only from `unit_prices`, which refuses non-finite values.
- false: `Fraction(2) == Decimal(2)` hides the Fraction prices from the tests (edge-case-hunter) — `test_two_lines_of_one_part_must_have_the_same_exact_price` asserts `Fraction(11, 600)`, which a 28-digit Decimal cannot equal, and the clean-price test asserts a Decimal result.
- low: the spine check misses other wordings such as "DW-1 is pending" (edge-case-hunter) — the wordings are unbounded; the check covers the text this story removed.
- low: E-126's caps are not compared with `ci.yml`'s (edge-case-hunter) — a new cross-file check; the spine points to `ci.yml` for the caps in force.
- low: the Chromium install step has no step timeout (edge-case-hunter) — the job caps bound it, which is the spec's chosen mechanism.
- low: "no exact-rational value leaves `stock.py`" against Fraction prices (acceptance-auditor) — Task 1 prescribes Fraction prices, which reach only `figures.py` inside the engine; the docstring part is patched above.

## Spec Change Log

## Review Triage Log

### 2026-12-04 — Review pass
- verdicts: 25 findings — high 0, medium 2, low 23, false 0, maybe-false 0 (8 patched, 17 rejected)
- findings:
  - `[low]` `[patch]` blind: install-probes and install-refusals cap comments name one rule, but 33 comes from the "greater of" rule — comments now state "the greater of 35/24.5 times it and 10.5 min more".
  - `[low]` `[reject]` blind: the 35/24.5 ratio and 10.5 min are not explained where the caps are justified — the spec's Design Notes fixed the formula and the install job's own comment holds its basis; not worth more text.
  - `[low]` `[patch]` blind: E-126 still says the static job's cap "is 15 minutes" — now "was 15 minutes then".
  - `[low]` `[patch]` blind: E-126 counts runs inconsistently ("the three runs") — now names runs 2, 3 and the final run.
  - `[low]` `[reject]` blind: IPM cases' pass not written when section 3's line goes — the spec's measured facts record the `ipm-install` minutes and seconds only; a claim of pass would go beyond them.
  - `[medium]` `[patch]` blind and verification-gap: the exact two-price comparison has no test — added `test_two_lines_of_one_part_must_have_the_same_exact_price` (equal ratios accepted, near-equal refused); mutation recorded.
  - `[low]` `[reject]` blind: `test_a_price_is_kept_exact...` name promises more than it checks — the half-cent tests pin exactness; a rename is cosmetic.
  - `[low]` `[patch]` blind and edge: `step_engine` (id `step-engine`) is refused though it is not `step-<step>-engine` — rule now needs a step between the prefix and suffix; test added.
  - `[low]` `[reject]` blind and edge: the refusal does not apply while the plug-in's step is off — the matrix row says "whose step is on"; the scan checks only modules that are on, as for every name rule.
  - `[low]` `[reject]` blind: the test's step list is copied into the test — the spec names "each AD-23 step"; the engine owner of each is read from `expected.engine_owner`.
  - `[low]` `[reject]` edge: a huge exponent makes Fraction build a huge integer — only a malformed dataset reaches it; no user-reachable path (wontfix-theoretical).
  - `[low]` `[patch]` edge and verification-gap: a row with no Quantity or Value key raises a bare KeyError — `KeyError` joins the guard's `except`; test added.
  - `[low]` `[reject]` edge: `value_of` with a NaN or infinite unit or price — prices come from `unit_prices` and units from `inventory_lots`, both finite-guarded (wontfix-theoretical).
  - `[low]` `[reject]` edge: the test's `finally: os.remove` could mask a failure if the file was never written — `assertBreach` writes the file first; same pattern as the sibling tests.
  - `[low]` `[reject]` edge: the 28-digit division then `_money` rounds twice — needs a total within 1e-28 below a half cent; prices and quantities are short decimals, so no reachable case (wontfix-theoretical).
  - `[low]` `[reject]` edge: E-126's stale static cap — same as the patched finding above.
  - `[low]` `[reject]` edge: `unit_prices` returns Fractions, a pinned seam — the spec prescribes exact Fraction prices and the only callers are `figures.py` and tests (by-design).
  - `[low]` `[reject]` edge: "rounds once, in value_of" claim and double rounding — same as the 28-digit finding (wontfix-theoretical).
  - `[medium]` `[patch]` verification-gap: the R-8 tests assert "engine", which every module name contains, so a changed reason text stays green — tests now assert "engine owner"; mutation recorded.
  - `[low]` `[patch]` verification-gap: no `mutation:` lines in `## Verification` — written by the lead.
  - `[low]` `[reject]` verification-gap: the `unit_prices` docstring says "missing" but a missing key raised KeyError — same as the KeyError finding (patched).
  - `[low]` `[reject]` verification-gap: `step_engine` over-refusal — same as the patched finding.
  - `[low]` `[reject]` verification-gap: the F-2 echo means the found-case comparison cannot fail on the install — by design: the spec ties the default to the file by tier 1 tests, and AD-21 says the file's value is used.
  - `[low]` `[reject]` intent-alignment: descriptive, no divergence from a defensible reading; the criteria are stated at the tier 1 and static-test surface, which the spec's Verification names.
  - `[low]` `[reject]` intent-alignment: run 1 has no minutes — the spec's recorded facts give none for run 1.

## Design Notes

**Governing ADs:** AD-1 (`ocudocket` standard library only, reads no file: `fractions` is allowed; `plugins.py` does not import `ocudocket_io`), AD-4 (one implementation of each quantity: the money helper is shared by `stock` and `deliveries`), AD-21 (the files under `expected/` hold the answers; the found case's file value is used, not overridden), AD-2 and AD-23 (plug-ins by convention, the step names, the signature test pins the seams), AD-22 (tiers; the install job timed on x64), AD-26 (no as-built detail in the spine). No AC contradicts an AD; see the AD-26 reading below.

**Hosted run facts (measured 2026-12-04 by the plan stage with read-only `gh run view`/`gh api`; minutes = completed minus started, one decimal):**

| Job | run 2 47193208895 (2026-12-03, sha 40b7bb2, cancelled) | run 3 47199467924 (2026-12-03, 12b7b3f, success) | final 47256506112 (2026-12-04, 9117c61, success on attempt 2) |
| --- | --- | --- | --- |
| static | 10.2 | 10.7 | 9.8 |
| release-tree | 0.6 | 0.7 | 0.5 |
| tier2 | 4.8 | 4.8 | 5.0 (attempt 1 5.3, red on the DW-25 flake) |
| tier3 | 0.2 | 0.1 | 0.1 |
| install | 20.3 (cancelled by its 20 min cap) | 12.4 | 12.7 |
| install-probes | 14.4 | 17.7 | 17.8 |
| install-refusals | 14.0 | 12.8 | 10.1 |
| ipm-install | 10.9 | 15.5 | 13.5 |

Chromium step: 8.25 min in run 2's install job (0.62 to 0.88 in its other jobs); 0.37 to 1.07 elsewhere. Printed seconds (runs 2, 3, final): `install_seconds` 103, 95, 86; `reset_seconds` 17, 11, 17; `stack_up_seconds` -, 84, 72; `ipm_clean_seconds` 45, 49, 57; `tier_seconds` 218, 209, 208. `--no-bash` passed in all three (status call 200 on the default port). Run 1 47052248928 failed (static, install). Branches `ci-check/epic2-run-2`, `-3`, `-4`.

**Caps (decided in-stage):** "the headroom the install job got" is read both ways and both are met: the install job's comment gives a slow case of 24.5 min under its 35 cap, so a ratio of 35/24.5 and 10.5 min. For each job: slow = its largest recorded minutes + 8.25; cap = ceil(max(slow x 35/24.5, slow + 10.5)). static 10.7 -> 30; install-probes 17.8 -> 38; install-refusals 14.0 -> 33. Each is also at least run 47199467924's minutes plus 8.25 with that headroom (the AC). Caps cost nothing unless reached.

**Decided in-stage:**
- F-2: the three copies are already tied by tier 1 tests (stock.py to the .cls since Story 2.1; stock.py to the file's found case in `test_reference_figures`), so "one source, or a test" holds by test; the code change is the found case. Honoring the file's value removes no tie, because `test_reference_figures` reads the file's value directly.
- R-5: exact rational prices with one division per total (multiplying before dividing for every lot and line), rather than a (value, quantity) pair per call site; it also keeps two lots of one part exact.
- R-6: only the engine is changed (the AC names the engine); `agreement.differences`' CSV side is not. A line of quantity 0 is still skipped before its value is read.
- R-8: refuse the form `step-...-engine` rather than only `step-1-engine`, so every step's owner is covered without importing `ocudocket_io`.
- R-13: the three functions join the existing `plugin` seam, so the seam count stays 33. Other bridge targets (`recompute:run`, `candidates:match`, `dataset_fetch:fetch`) are outside this AC and are not added.
- A-2/F-4 and AD-26: the AC's "they name the hosted runs ... with their ids and per-job minutes" is met by the addendum, which the spine now points to; the spine gets no minutes (AD-26 forbids as-built detail) and stops saying "pending". This matches the retro's A-2, which records the runs in the addendum and replaces the spine's pending lines. The settled x64 Confirm row leaves the spine, as `addendum.test.sh`'s DW-63 check requires.
- The new error and refusal texts (R-6, R-8) are developer-facing reasons in existing families (the engine's `ValueError` texts, `PluginError` reasons), reachable only with a malformed dataset or plug-in; the lead may classify them.

**For the lead:** the spine and addendum edits make `epic-3-context.md` older than the planning artifacts: re-run the pre-warm before Stories 3.2 and 3.3 are re-planned. The spine's `updated:` line and the "CI runners" Deferred row neighbor Epic 18's edits (it deletes the row above), so that hunk will need a hand merge. No memlog entry: no decision is recorded, only facts. Footprint extensions (none contended): `python/ocudocket/engine/`, `python/ocudocket/plugins.py`, `python/tests/`, `ci/signature.py`, `ci/seams.txt`, `ci/tests/`, `.github/workflows/ci.yml`, the addendum and the spine.

**Ledger inbox:** DW-121 Tasks 10-11; DW-127 Tasks 3, 8; DW-128 Tasks 1-2, 7-8; DW-129 Tasks 1, 7; DW-130 Tasks 4, 9; DW-131 Tasks 5-6.

**Extend, don't copy (Rule 2):** the R-6 guard follows `inventory_lots`' guard; the money helper is one function used by `stock._total` and `deliveries.shipment_totals`; new tests reuse `table_rows`, `assertBreach`/`self.write`, the `mutant` and `workflow_mutant` helpers.

**Integration ACs (Rule 1/2):** no service is introduced. Consumed-by: `ocudocket_io.expected.compare_steps` and `agreement.differences` (they call `figures.worked`; the install's `CompareFigures` and `ReadersTest` reach them through the bridge), the hosted CI workflow. Consumes: Stories 2.1 (stock), 2.2 (deliveries, agreement), 2.5 (the plug-in name rule), 2.8 (the workflow and its install cap), 1.15 (E-126, section 6).

## Verification

Export `TMPDIR` as the session scratchpad; write each log under it and delete nothing (Rule 22). Run each command in its own foreground call with `timeout: 600000`; when the harness moves one to the background, wait for it and never start it again. No instance, slot or stack is used, and no workflow is run.

**Commands:**
- (loop) `bash ci/tests/python-unit.test.sh` -- PASS, the count up by the new tests.
- (loop) `bash ci/static-checks.sh` -- exit 0; `python3 -I ci/signature.py print | diff - ci/seams.txt` prints nothing.
- (loop) `bash ci/tests/signature.test.sh` -- exit 0, `33 seams`, the three new mutants PASS.
- (loop) `bash ci/tests/package-files.test.sh > "$TMPDIR/pf.log" 2>&1; echo rc=$?` -- rc=0.
- (loop) `bash ci/tests/addendum.test.sh` -- exit 0, every new mutant PASS.
- (loop) `uv run --no-cache .claude/skills/bmad-architecture/scripts/lint_spine.py --workspace _bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29` -- `"ok": true`, no finding.
- (once) `status=0; for t in ci/tests/[a-o]*.test.sh; do bash "$t" || status=1; done > "$TMPDIR/t1-a.log" 2>&1; echo status=$status` -- status=0.
- (once) the same for `ci/tests/[p-s]*.test.sh` (`t1-b.log`) and `ci/tests/[t-z]*.test.sh` (`t1-c.log`) -- status=0 each.

Tier 2 and the install tier are not run: no ObjectScript changes, and the Python changes are covered over both readers' value forms by tier 1 (`test_agreement`, `test_readers` with the fake instance, `test_reference_figures`).

**Shared surfaces:** the workflow's caps (`package-files.test.sh`); the `plugin` seam's lines in `ci/seams.txt` (`signature.test.sh`; the seam count stays 33); E-126, section 3 and section 6 of the addendum and the spine's Confirm and Deferred rows (`addendum.test.sh`); the found case's behavior (`test_engine_deliveries` L282-L285 flip); the Python test count. Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; apply, observe red, restore with `git checkout --` or `cp`, then check `git status --short`):**
- AC 1: the found case back to `None if kind == "found"` -> the flipped `test_engine_deliveries` case red; `DEFAULT_MINIMUM_DAYS = 22` -> `test_the_default_equals_the_setting_declarations_default` and `test_reference_figures` red.
- AC 2: the price as `Decimal(value) / quantity` again -> the half-cent tests red.
- AC 3: the order-line guard removed -> the empty quantity and value tests red (an `InvalidOperation` with no `ID`).
- AC 4: the engine-owner refusal removed -> the `step_1_engine` test red.
- AC 5: `"owners"` dropped from `signature.py`'s table (and its `seams.txt` line) -> the `expected.owners renamed` mutant red.
- AC 6: `install-probes` back to 20 in `ci.yml` -> `package-files.test.sh` red.
- AC 7: `47199467924` removed from E-126 -> `addendum.test.sh` red.

Observed by the implement stage and the lead (each applied, red seen, restored, tree identical):
- mutation: AC 1, found case back to `None if kind == "found"` -> the flipped `test_engine_deliveries` found-case test red; `DEFAULT_MINIMUM_DAYS = 22` -> `test_the_default_equals_the_setting_declarations_default` and `test_reference_figures` red.
- mutation: AC 2, price as `Decimal(value) / quantity` again -> the half-cent stock and shipment tests red.
- mutation: AC 3, order-line guard removed -> the empty quantity and value tests red.
- mutation: AC 3, `KeyError` dropped from the guard's `except` -> `test_an_order_line_with_no_value_column_raises_naming_its_id` red.
- mutation: AC 2, the two-price check compares `_decimal(...)` values instead of the exact Fractions -> `test_two_lines_of_one_part_must_have_the_same_exact_price` red.
- mutation: AC 4, engine-owner refusal removed -> the `step_1_engine`, `step_health_view_engine` and every-step tests red; the refusal text without "engine owner" -> the same tests red; the `len(kind) > len("step--engine")` guard removed -> `test_a_name_near_the_engine_owners_form_is_listed` red.
- mutation: AC 5, `owners` dropped from `signature.py`'s table and `seams.txt` -> the `expected.owners renamed` mutant red.
- mutation: AC 6, `install-probes` back to 20 in `ci.yml` -> `package-files.test.sh` red (and `static` back at 15, the "static back at 15" mutant).
- mutation: AC 7, `47199467924` removed from E-126 -> `addendum.test.sh` red.

QA stage (2026-12-04): the implement stage's tests pin every AC; the gap was AC 7 (E-126's per-job minutes, printed seconds and caps in force, and the spine's pointer to E-126 were not pinned). Added to `ci/tests/addendum.test.sh` (QA); the three AC 5 mutants (`owners`, `compare_steps`, `differences`) were re-run and are red in `ci/tests/signature.test.sh`.
- mutation: AC 7, run 3's `install-probes` minutes 17.7 -> 17.9 in E-126 -> `addendum.test.sh` "run 3's install-probes minutes changed" red (E-126 lacks the run 3 sentence).
- mutation: AC 7, `install-refusals` 33 -> 20 in E-126's caps sentence -> `addendum.test.sh` "the caps in force changed" red.
- mutation: AC 7, `tier_seconds` 208 to 218 -> 208 to 230 in E-126 -> `addendum.test.sh` "the printed tier seconds changed" red.
- mutation: AC 7, the spine's "(addendum E-126)" -> "(the addendum)" in a spine copy -> `addendum.test.sh` "the spine's CI runners row without E-126" red.
- mutation: AC 5, `expected.compare_steps` renamed -> `signature.test.sh` "expected.compare_steps renamed" red; `agreement.differences` renamed -> "agreement.differences renamed" red (the `owners` one is above).

Code review (2026-12-04), for the checks it added to `ci/tests/addendum.test.sh`:
- mutation: AC 7, the skeleton install's intro in the addendum back to "The x64 Linux times are in section 3." -> `addendum.test.sh` "the addendum still says 'The x64 Linux times are in section 3'" red (rc=1); restored with `cp`, tree identical. The section 3 IPM x64 line put back and a section 6 row at `pending, DW-1` are red as the test's own mutants.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The found case honors a file's own `next-expiring.found.minimum-days` (F-2). Order-line prices are exact Fractions with one division per total in the shared `stock.value_of`, used by `stock._total` and `deliveries.shipment_totals`, so 0.11 over 6 for 3 units is `"0.06"` (R-5). `unit_prices` raises a `ValueError` naming the line's `ID` for a missing, empty or non-finite quantity or value, and skips quantity 0 or less before reading the value (R-6). The plug-in scan refuses an id of the form `step-<step>-engine` (R-8). `owners`, `compare_steps` and `agreement.differences` join the `plugin` seam (R-13; still 33 seams). The caps are `static` 30, `install-probes` 38, `install-refusals` 33 (A-3). E-126 records the hosted runs, and the "pending" text is gone from the addendum and the spine (A-2, F-4).

**Files changed.**
- `python/ocudocket/engine/stock.py`, `deliveries.py`, `figures.py`: R-5, R-6, F-2.
- `python/ocudocket/plugins.py`: R-8.
- `ci/signature.py`, `ci/seams.txt`: the three seam functions.
- `.github/workflows/ci.yml`: the three caps with their basis.
- `python/tests/test_engine_stock.py`, `test_engine_deliveries.py`, `test_plugins.py`: tier 1 tests.
- `ci/tests/signature.test.sh`, `package-files.test.sh`, `addendum.test.sh`: mutants and pins.
- The addendum (E-126, sections 3 and 6) and the spine (`updated:`, Confirm intro and table, "CI runners" Deferred row).

**Review.** 25 findings: 8 patched (two medium: the exact two-price pin and the vacuous "engine" assertion; six low), 17 rejected with reasons in the log, none deferred.

**Follow-up review recommended: false.** Patched counts: high 0, medium 2, low 6; every patch carries an observed mutation, so no unverified risk is named.

**Verification.** `ci/tests/python-unit.test.sh` PASS (289 tests); `ci/static-checks.sh` exit 0 and the seams diff empty; `signature.test.sh` 33 seams, no FAIL; `package-files.test.sh` rc=0; `addendum.test.sh` no FAIL; `lint_spine.py` `"ok": true`; the `[a-o]`, `[p-s]` and `[t-z]` sweeps of `ci/tests` status=0 with no FAIL line. No instance, slot, stack or workflow was used.

**Residual risks.** The spine's `updated:` line and "CI runners" Deferred row neighbor Epic 18's edits (hand merge). `epic-3-context.md` is older than the planning artifacts: re-run the pre-warm before Stories 3.2 and 3.3 are re-planned. Footprint extensions (none contended): `python/ocudocket/engine/`, `python/ocudocket/plugins.py`, `python/tests/`, `ci/`, `.github/workflows/ci.yml`, the addendum and the spine.
