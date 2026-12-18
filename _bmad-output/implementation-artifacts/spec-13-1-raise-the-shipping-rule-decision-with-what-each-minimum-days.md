---
title: 'Raise the shipping rule decision with what each minimum days saves'
type: 'feature'
created: '2026-12-07'
status: 'done'
baseline_revision: '7f7f75d7c0d47078f4053be46be21bd0e3792e3f'
baseline_commit: '7f7f75d7c0d47078f4053be46be21bd0e3792e3f'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-13-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred:
  - summary: >-
      OcuDocket.Test.Api.ShippingRuleTest assumes the stack's installed minimum days is 21 and its dataset is the supplied one.
    evidence: |-
      The class sets the as-of date and the steps but not the minimum days; on a stack installed with another value its assertions would depend on the install. It passed 3 of 3 on the throwaway stack.
    location: >-
      src/OcuDocket/Test/Api/ShippingRuleTest.cls
    severity: low
---

<intent-contract>

## Intent

**Problem:** Step 2a has no `shipping-rule` decision. Sam cannot see the stock that expires within the 3-week rule, or what relaxing the rule to 14, 7 or 0 days would save and the shelf life each leaves stores.

**Approach:** Add the kind as a plug-in, following the contract in the `python/ocudocket/plugins.py` docstring and Epic 10's test-only kind exactly. It has the module `python/ocudocket/kinds/shipping_rule.py` (`KIND`, `STEP`, `detect`, `figures`), the catalog `OcuDocket.Text.ShippingRule`, the issue KPI `OcuDocket.Ops.ShippingRuleKpi`, the expected file `shipping-rule.json` for both dates, the README part `docs/readme/55-shipping-rule.md` and the tests. Every quantity comes from the step 1 and step 2a engine. `plan` is Story 13.2's.

## Boundaries & Constraints

**Always:**
- **One candidate.** The candidate is `shipping-rule__all`; the subject is always `all` (AD-27).
- **Engine only.** Every quantity comes from the existing engine functions: `stock.inventory_lots`, `unit_prices`, `stock_on_hand`, `expired_stock`, `expiring_within`, `can_ship`, `share`, and the step 2a figures of `figures_2a.worked`. A function the kind needs that is not an engine quantity lives in the module.
- **Plain data.** Money is a two-place decimal string. There are no floats. A `text` value appears only in a row cell.
- **Settings.** The minimum days comes from `context["settings"]["minimum-days"]`, as text. A missing or non-integer value raises `ValueError` naming the key, as in the storm warning.
- **Text.**
  - Every displayed word is in the kind's catalog. Keys are `shipping-rule.<thing>.<part>` or `shipping-rule.option.<id>.<name>`. The catalog is ASCII, with `…` for the ellipsis. Entries containing "issue" carry `allow: ["issue"]`.
  - Text that the ACs, the UX or the `contract/decisions.json` shipping-rule examples quote is used verbatim.
  - Tests read every stated figure from `expected/`. No figure appears as a literal in Python, ObjectScript or a catalog; `test_reference_figures` scans for them.

**Granted exception (orchestrator ruling 2026-12-08, option (a)):** in `python/ocudocket/items.py` ONLY, `_Check.rows` checks the total row's main cell against moneyAtRisk only when that cell is a money value (a count is the kind's own main number, AD-28); `_build` keeps `main = detail["moneyAtRisk"]`; the docstring sentence is updated; one `python/tests/test_items.py` case is added (a count main cell passes; a differing money main cell is still refused). Nothing else in `items.py` changes. Epic 11's rows view (Story 11.3) must render the count total unchanged; if it needs any change, HALT with an intent gap.

**Never:**
- Edit a contended path: any existing `python/ocudocket/engine/**` module, `contract/**`, `src/OcuDocket/Flow/**`, `python/ocudocket/{plugins,items,candidates,plain,marks}.py`, `CandidateKpiDeclaration.cls`, `MinimumDaysSetting.cls`, `Api/Decisions*`, `Store/**`, or another epic's kind or job files.
- Add an engine function, a second rows mechanism, or a `plan`.
- Edit `README.md`, `web/` or `OcuDocket.Api`.
- Restate in the kind's own expected file a figure that another owner's file already states. Keep the savings and the money at risk out of it: it compares exactly, and those are whole-dollar figures.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Friday | Supplied dataset, as of 2026-12-11, minimum days "21" | One candidate, `shipping-rule__all`. Facts: 54 lots, 64,569 units, share 52.6% (counts 64,569 of 122,783), and the with-expired fact 56.7% (counts 5,091 + 64,569 of 122,783). Deadline 2026-12-12. moneyAtRisk = `supply.saves.0.value`. Options keep-21, relax-14, relax-7, relax-0 with saves and shelf life from step-2a-engine.json. All figures from `expected/`; money is within 1 for the ROUNDED names | none |
| Monday | As of 2026-12-14, minimum days "21" | 55 lots, 65,426 units, 53.3%. relax-14 saves 5,776 units and $31,636 (within 1). Deadline = `shipping-rule.deadline` of the 12-14 file | none |
| Nothing saved | Tables where no lot expires unused at 21, or no lower value saves a unit | `[]` (condition false) | none |
| Rule already relaxed | Minimum days "14", "7" or "0" | `[]` (see Design Notes, decided in-stage) | none |
| Bad setting | `minimum-days` missing, empty or "abc" | — | `ValueError` naming `minimum-days`; through `plugins.detect` it is a `PluginError` naming the module |
| Interface | The candidate through `plugins.detect` with step 2a listed | `items.fields` accepts it; the detail is ≤ `DETAIL_LENGTH`; `acts` is false (no `plan` yet) | A breach is a `PluginError` |
| Rows | `items.rows("shipping-rule","kinds",candidate)` | Total row first: 54 lots, 64,569 units, $344,561.00 (`stock.expiring.21.*`). Then one row per lot: plain part name, units, value, expiry date. The rows add up to the total. `changedBy` is relax-14/7/0 on each lot that a lower value would let ship again (see Design Notes) | **BLOCKED**: `items.py` refuses a decision whose total main cell is not its moneyAtRisk (see Auto Run Result) |

</intent-contract>

## Code Map

- `python/ocudocket/plugins.py` -- READ ONLY. The plug-in contract docstring: STEP literal, KIND, `detect(tables, context, readings)`, `figures(tables, context)` (int or str values), a uid of at most 50 characters, and `candidate()` (the rows path).
- `python/ocudocket/items.py` -- contended; ONE granted edit (Design Notes, ruling 2026-12-08), otherwise read only. The decision interface. Facts take `key`, `params`, `figure`, `counts` and `notes`; options take `id`, `productNumber`, `labels`, `params`, `effect`, `amount` and `notes`.
  - Docstring L10-13: the sentence "The cell of the total row at main is the item's main money: ..." (granted edit).
  - `_Check.rows` L357-401; the check is L399-400 (granted edit). `_build` L404-428 passes `ids` (empty for a job, never empty for a decision: `_Check.options` L286-287 refuses an empty list) and `main = detail["moneyAtRisk"]` (L421). `_build` is NOT edited.
- `python/tests/test_items.py` -- `BreachTest` L444-456 pins the main-cell rule: L445 (a differing money cell), L447 (`main=0`, a text cell, must stay a breach), L450-456 (jobs). `decision()` L39-63 and `job()` L66-80 are the fixtures; `breach()` L124-136 and `write_kind`/`detect` L109-118 are the helpers.
- `web/src/app/shell/figure-rows.component.{ts,html}`, `web/src/app/decisions/decision-detail.component.{ts,html}`, `contract/decisions.json` L1245-1270, `src/OcuDocket/Flow/Shape.cls` L493-522 and L788-806 -- READ ONLY. Evidence that the rows view needs no change (Design Notes, "Grant condition").
- `python/ocudocket/engine/stock.py` -- READ ONLY. It provides `inventory_lots`, `unit_prices`, `stock_on_hand`, `expired_stock`, `expiring_within(lots, prices, as_of, days)`, `can_ship`, `cutoff`, `share` and `_order`.
- `python/ocudocket/engine/figures_2a.py` -- READ ONLY.
  - `worked(tables, context, {"supply.x": 0})` returns every `supply.expires-unused.<M>.*`, `supply.saves.<M>.*`, `supply.store-delivery.longest-days` and `supply.shelf-life-left.<M>`. Units and dollars are already rounded half up to whole values, at DEFAULT_MINIMUM_DAYS 21.
  - `ROUNDED` (L104) matches `supply.(expires-unused|saves).<M>.(units|value)`.
- `python/ocudocket/engine/supply.py` -- READ ONLY. `supply`, `savings` and `shelf_life_left`, the functions behind those figures.
- `python/ocudocket_io/expected.py` -- READ ONLY. `read`, `check` and `same`. ±1 applies only to engine owners' ROUNDED names. A listed plug-in's own file must be fully worked by its `figures()`, or the install stops (`NotWorkedDetail`).
- `python/ocudocket_io/tables.py` -- `COLUMNS` maps instance columns to CSV headers. `SC_Data.Product` is not in it, so the CSV reader gives `ID`/`Name` and the instance reader gives its own column names. See Design Notes, "Part names".
- `python/ocudocket/warnings/storm_warning.py` and `python/tests/test_storm_warning.py`, `test_storm_warning_catalog.py` -- the worked pattern for reading settings, the scan test and the catalog-dump test.
- `python/tests/test_next_expiring_answer.py`, `test_readme_lots.py` -- the pattern for the supplied dataset (`dataset_cache`, `csv_files.read`, `expected.read`, "No expected figure is copied into this file") and for the README marker test.
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls` -- the worked example of a step 2a kind. Its catalog key set (L48-97), its item (L151-298: an option's amount repeated in its `params` for the agree label) and its declaration (L99-106).
- `src/OcuDocket/Flow/Shape.cls` -- READ ONLY.
  - Header L44-66 lists the keys a decision needs: `.decision.title`, `.rows.label` (`.rows.hide` optional); for each option `.name`, `.agree`, `.progress` and `.record`; for the recommended option `.short` and `.reason`; and every fact, note, effect, column and unit (`.one`/`.many`) key the item names.
  - A missing key makes the item `internal`.
  - asksFirst: an amount ≥ large amount, and not leave-as-is.
- `src/OcuDocket/Core/Context.cls` -- READ ONLY. `Plain()` is `{dataset, asOf, horizon, settings{uid: text}}`.
- `src/OcuDocket/Test/Flow/CandidateKpiTest.cls` -- it iterates every loaded `CandidateKpiDeclaration` and pins label and description ≤128 and the KPI over `OcuCandidateHeads`, which already has its `<listing>`. It covers the new KPI once step 2a is on.
- `ci/steps.py` -- the pairing rule: exactly one concrete `CandidateKpiDeclaration` with `KindId = "shipping-rule"` and `Step = "2a"`.
- `ci/catalogs.py`, `ci/readme.py` -- the catalog lint and the README markers `<!-- expected: supplied/<date>/<owner>/<name> -->`.
- `contract/decisions.json` L78-90, L292-420 -- the shipping-rule examples. They give the option ids, names, agree, progress, notes, the reason and the shelf-life fact sentence.
- `expected/supplied/2026-12-11/step-1-engine.json`, `step-2a-engine.json` (and 12-14) -- hold every AC figure except the deadline. The 12-14 step-2a file has no shelf-life figures, and no AC needs them.

## Tasks & Acceptance

**Execution:**
- `python/ocudocket/items.py` -- GRANTED EDIT (ruling 2026-12-08), first, because the kind's rows depend on it. Two changes only:
  - In `_Check.rows` L399, refuse the total row's main cell only when it differs from `{"money": main}` AND it is not a decision's count: skip the refusal when `option_ids` is non-empty (a decision) and the cell has a `"count"` key. A money cell that differs, and a text, number or date cell, are still refused with the same field and message. Jobs are unchanged.
  - The docstring sentence (L11-12) becomes: "The cell of the total row at main is the item's main number: for a decision, its moneyAtRisk as money, or a count that the kind names as its main number; for a job, its amount (when it has one)."
  - Nothing else in the file changes: no other line of `_Check`, no line of `_build`, no constant, no signature (`ci/signature.py` L303 pins names only).
- `python/tests/test_items.py` -- ONE new case in `BreachTest`, after L448: `test_a_decision_total_row_main_cell_may_be_a_count_and_a_differing_money_or_a_job_count_is_still_a_breach`.
  - A `decision()` whose total row's main cell is `items.count(48640, KIND + ".unit")` goes through `write_kind` + `detect` with no breach.
  - The same decision with `items.money("1.00")` there is a breach naming `rows.rows[0].cells[1]`.
  - A `job()` with an amount and `items.count(7, JOB + ".lot")` at main is a breach naming `rows.rows[0].cells[0]`.
  - No existing test is edited.
- `python/ocudocket/kinds/shipping_rule.py` -- NEW.
  - Declares `STEP = "2a"` and `KIND = "shipping-rule"`.
  - `detect` works the condition, facts, deadline, money at risk, options and rows described in Design Notes. `figures(tables, context)` returns `{"shipping-rule.deadline": "YYYY-MM-DD"}`.
  - Reuses the engine functions and adds no engine function. Only the deadline rule and the rows assembly are its own.
- `src/OcuDocket/Text/ShippingRule.cls` -- NEW. A catalog with `Prefix = "shipping-rule"` and `Step = "2a"`, holding every key in Design Notes "Catalog". The class doc comment says where the expired-stock note lives.
- `src/OcuDocket/Ops/ShippingRuleKpi.cls` -- NEW. Extends `OcuDocket.Ops.CandidateKpiDeclaration` with `Step = "2a"` and `KindId = "shipping-rule"`, nothing else, following the fixture's `DeclarationSource`.
- `expected/supplied/2026-12-11/shipping-rule.json`, `expected/supplied/2026-12-14/shipping-rule.json` -- NEW. `{"figures": {"shipping-rule.deadline": "2026-12-12"}}` and `"2026-12-15"`. The Monday value was measured on the supplied dataset with `stock.shippable_stock` and has been checked once by a person.
- `docs/readme/55-shipping-rule.md` -- NEW.
  - Describes the decision and its figures with `expected:` markers pointing at step-1-engine, step-2a-engine and shipping-rule names.
  - Says that the savings and the money at risk are whole dollars, and that the screen can show one dollar more than the stated figure.
  - Has no unmarked number equal to a figure.
- `python/tests/test_shipping_rule.py` -- NEW, tier 1, supplied dataset, both dates. It covers every matrix row, plus:
  - the condition, the uid and the subject;
  - the facts against `stock.*` figures and the deadline against `shipping-rule.deadline`;
  - money at risk and option amounts or units against step-2a-engine through `expected.check` restricted to those names, so ROUNDED gives ±1;
  - shelf life;
  - labels and productNumbers;
  - `plugins.detect` with the scan listing it;
  - `items.fields` accepting the item;
  - the Rows matrix row: `items.rows("shipping-rule", "kinds", candidate)` returns with no error; `main` is 1; the total row comes first, and its lots, units (a count, the main cell) and value equal `stock.expiring.21.lots`, `.units` and `.value` from `expected/`; the lot rows add up to the total; `changedBy` holds only relax options;
  - `figures()` against the kind's file through `expected.check`.
- `python/tests/test_shipping_rule_catalog.py` -- NEW, after `test_storm_warning_catalog.py`.
  - The catalog dump holds every key the Friday item names.
  - Placeholders equal the item's params for each key.
  - The issue name and counted text are ≤128 and the analysis text is ≤512.
  - `ci/catalogs.py check` passes.
- `python/tests/test_shipping_rule_readme.py` -- NEW, after `ReadmeLotsMarkers`. Its `release/steps` is `0\n1\n2a\n`, and it asserts `ci/readme.py check` PASS with this part's marker count and 0 skipped.
- `src/OcuDocket/Test/Api/ShippingRuleTest.cls` -- NEW, tier 2, run on a throwaway stack.
  - Setup: step 2a on (`^OcuDocket.Config("steps")`), the kind recorded as a plug-in feature (`Config.RecordPluginFeatures`) and a recompute.
  - The integration AC: the decision list and `GET /v1/decisions/shipping-rule__all` serve the title "Keep or relax the 3-week shipping rule", deadlineText "Saturday, December 12", the four options with agree labels whose amount is the served amount, asksFirst true for the three lower options and false for keep, and `GET /v1/decisions/shipping-rule__all/rows` answering 200 with the total row first, whose units cell is a count whose value is the sum of the lot rows' units values (the main number through the real route, past the granted `items.py` check).
  - It restores everything it changed.

**Acceptance Criteria:**
- Given step 2a is on and the supplied dataset is as of December 11 with minimum days 21, when the recompute runs, then the decision list holds "Keep or relax the 3-week shipping rule" in "This week" after stop buying. Consumer: the `/v1/decisions` route through `Flow.Shape`, checked in `ShippingRuleTest`.
- Given the expected files, when the ROUNDED test runs, then `supply.saves.14.value` and `supply.saves.0.value` (and `supply.saves.7.value`, `supply.expires-unused.0.value`) are in both dates' step-2a-engine.json, match `figures_2a.ROUNDED`, and are absent from `shipping-rule.json` (DW-281, U-100).
- Given `docs/readme/55-shipping-rule.md`, when `ci/readme.py check` runs with step 2a on, then every marked figure equals `expected/` and the part says the savings are whole dollars (DW-281).
- Given a decision item whose total row's main cell is a count, when `items.fields` and `items.rows` check it, then it passes; a money main cell that differs from moneyAtRisk, a text main cell, and a job's count main cell beside an amount are still refused (granted `items.py` edit; `test_items.py` and `test_shipping_rule.py`).
- Given the decision is open, when its options are served, then the longest agree label is at most 34 characters and the longest effect line is "Minimum days" with "21 days" before and "14 days" after (Epic 10 retro A-4, measured).

### Review Findings

Code review 2026-12-08 (bmad-code-review, full mode, layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; baseline 7f7f75d7 plus the QA working tree). Each entry: severity | fix-risk | footprint | spec-status.

- [x] [Review][Patch] `_rows` raises `min() iterable argument is empty` when a lower minimum days saves units but no lot is held back on the as-of date (every lot expires after as-of + 21: saves 5,423 / 9,645 / 14,674 units, then a PluginError fails the whole recompute) [python/ocudocket/kinds/shipping_rule.py:_rows] — medium | low (one guard and a test) | in-story | clear. Sources: blind-hunter+edge-case-hunter.
- [x] [Review][Patch] The "no lot can ship on the as-of date" guard of `detect` has no test: `test_no_lot_that_can_ship_raises_no_decision_and_works_no_deadline` makes every lot expired, so savings are 0 and `detect` returns before the guard; the module doc does not name this exit [python/tests/test_shipping_rule.py:ConditionTest; python/ocudocket/kinds/shipping_rule.py:detect] — medium | low | in-story | clear. Sources: verification-gap+blind-hunter+acceptance-auditor.
- [x] [Review][Patch] The relax options' progress text serves "Changing the minimum days to 14 days…" where `contract/decisions.json` (L357, L384, L411) and UX-DR107 say "Changing the minimum days to 14…"; the frozen Boundaries say contract-quoted text is used verbatim [src/OcuDocket/Text/ShippingRule.cls:option.relax-*.progress; python/ocudocket/kinds/shipping_rule.py:_options] — medium | low (a number param, as `left7` already does) | in-story | clear (frozen intent over the Design Notes template). Sources: acceptance-auditor+blind-hunter.
- [x] [Review][Patch] No test compares the rendered option and fact sentences with the contract's shipping-rule example, so the progress text drift went unseen [python/tests/test_shipping_rule_catalog.py] — low | low | in-story | clear. Source: blind-hunter.
- [x] [Review][Patch] AC 1's "after stop buying" has no pinning test, and `step-2a-engine.json` (2026-12-11) states `decision-order.shipping-rule.deadline` and `.money-at-risk`, the list-order inputs, with nothing tying them to what the kind works: they can drift apart. The kind's own `shipping-rule.deadline` stays (Decided in-stage (1): the kind owns its worked deadline), now tied to the order inputs by a test [python/tests/test_shipping_rule.py; expected/supplied/2026-12-11/step-2a-engine.json:12-13] — medium | low | in-story | clear. Sources: acceptance-auditor+blind-hunter+verification-gap.
- [x] [Review][Patch] `ShippingRuleTest.Restore` removes the `OcuShippingRule` KPI whether or not it was there before the class ran; on a stack installed with step 2a on it deletes the install's KPI, leaving a loaded declaration with no product KPI (DeclaredKpis and StormKpiFixture keep a KPI they did not create) [src/OcuDocket/Test/Api/ShippingRuleTest.cls:Restore] — medium | low | in-story | clear (Rule 19 hermeticity). Sources: blind-hunter+acceptance-auditor+verification-gap.
- [x] [Review][Patch] `TestWithStepTwoAOffNothingOfTheKindIsLoadedAndNoRecordIsWritten` ends on `AssertStatusNotOK(CandidateWriter.Records(...))`, which errors whenever step 2a is off (OcuCandidate is a step 2a object), so "no record is written" is never observed [src/OcuDocket/Test/Api/ShippingRuleTest.cls:TestWithStepTwoAOff...] — medium | low | in-story | clear (Rule 19 falsifiability). Source: verification-gap.
- [x] [Review][Patch] `OnBeforeAllTests` saves the steps after `##super()`, when `CandidateKpiFixture.Attach` has already set them, so the `^||OcuDocketShippingFresh` branch can never run and the doc credits the class with restoring the install's steps (IssueKpiFixture.UnloadHeads does that) [src/OcuDocket/Test/Api/ShippingRuleTest.cls:OnBeforeAllTests, Restore] — low | low (a deletion and a doc line) | in-story | clear. Sources: blind-hunter+acceptance-auditor.
- [x] [Review][Patch] When `SetMinimum` updates the setting but the read-back differs, `OnBeforeAllTests` does not record the value it found, so `Restore` cannot put it back [src/OcuDocket/Test/Api/ShippingRuleTest.cls:OnBeforeAllTests] — low | low | in-story | clear. Sources: edge-case-hunter+acceptance-auditor.
- [x] [Review][Patch] `test_a_money_value_is_a_two_place_decimal_string` accepts an amount with no cents (`(\.[0-9]{2})?`), hides the type with `str()`, and skips `moneyAtRisk` and the money params [python/tests/test_shipping_rule_qa.py:PlainDataTest] — low | low | in-story | clear. Source: blind-hunter.
- [x] [Review][Patch] `fact.expiring` reads "1 lot holding N units are not expired…" when one lot is held back (plural verb) [src/OcuDocket/Text/ShippingRule.cls:shipping-rule.fact.expiring] — low | low (one catalog string) | in-story | clear (new public text, U-134). Source: edge-case-hunter.
- [x] [Review][Patch] The README says each lower minimum days "is worked against the demand forecast"; the engine's need is the forecast and the open sales order lines (`engine/need.py`) [docs/readme/55-shipping-rule.md:21] — low | low | in-story | clear. Source: acceptance-auditor.
- [x] [Review][Patch] `_rows` restates the engine's choice of expiring lots (`_stock`, `_expired`, `can_ship`) instead of asking `stock.expiring_within`, and uses the private `stock._expired` (Rule 2, AD-4) [python/ocudocket/kinds/shipping_rule.py:_rows] — low | low (ask the engine per lot) | in-story | clear. Source: acceptance-auditor.
- [x] [Review][Patch] AC 4's job clause (a job's count main cell beside an amount is still refused) is pinned by the new `test_items` case but has no `mutation:` line [spec ## Verification] — low | low | in-story | clear (Rule 19 tracking line). Source: verification-gap.
- [x] [Review][Patch] AC 5's effect-line clause ("Minimum days", "21 days" before, "14 days" after) is pinned in `test_shipping_rule_catalog` but has no `mutation:` line [spec ## Verification] — low | low | in-story | clear (Rule 19 tracking line). Source: verification-gap.
- [x] [Review][Patch] "Savings are worked to the whole dollar." (catalog note and README) is project jargon; "rounded to the nearest dollar" says the same plainly (figures_2a rounds half up to a whole dollar) [src/OcuDocket/Text/ShippingRule.cls:note.whole-dollars; docs/readme/55-shipping-rule.md:26] — low | low | in-story | clear (new public text, U-134). Source: review lead (context point 4).

Rejected:
- false | edge-case-hunter: any count passes the main-cell check for every decision kind. The grant (ruling 2026-12-08) makes a count the kind's own main number (AD-28: the module names it); the check reads a typed cell (`_Check.typed` returns a fresh `{"count", "unit"}` or `{"text"}` dict), so a text cell holding the word "count" cannot pass (`test_a_text_cell_that_holds_the_word_count_is_refused_like_any_other_text_cell`).
- low | edge-case-hunter: a relax option that saves $0.00, or negative savings. The contract fixes the four options in order; negative savings need a minimum days that ships less, which the engine never gives on either dataset date; a guard adds a branch.
- low | edge-case-hunter: per-lot rounding of value can leave the rows a cent off the total when prices have fractions of a cent. The supplied data adds up exactly (pinned both dates); fixing needs a rounding allocation.
- low | edge-case-hunter+acceptance-auditor: fractional lot quantities are rounded per lot and per total (`_whole`). The step 1 engine refuses a quantity that is not whole (`figures._count`), so such data fails earlier; theoretical.
- false | edge-case-hunter: an agree label over 34 characters when savings reach $100,000. 34 is the measured length Epic 10 retro A-4 asked for, not a limit the product enforces.
- low | edge-case-hunter: a negative longest delivery (delivered before shipped) makes `items.count` raise. Bad source data; a guard adds a branch.
- low | edge-case-hunter: "Shelf life left for stores: 0 days" when the longest delivery is 7 days or more. Not on the supplied data (4 days); a branch per option.
- low | edge-case-hunter: tier 2 errors with INVALID OREF rather than failing an assertion when an answer is not 200. The method still goes red; guards add branches.
- low | acceptance-auditor: product names are read from both column forms instead of the planned `tables.COLUMNS` entry. Recorded as an intent gap in the Implementation Notes; the entry needs a `Flow/Lists.cls` grant; both forms are tested.
- low | acceptance-auditor: `Clean` deletes `shipping-rule__all` whether or not the install wrote it. On a step 2a install the next recompute writes it again; a snapshot and restore of the record is more than a correction.
- low | acceptance-auditor: tier 2 asserts the literal "Saturday, December 12". The spec's tier 2 task names it; the fix would edit the spec.
- low | acceptance-auditor+verification-gap: the spec's frontmatter `deferred` entry and the Auto Run Result's "3 of 3" predate the QA change (5 of 5, minimum days set). The fix would edit the spec under review; noted for the lead (DW-444).
- low | blind-hunter+acceptance-auditor+verification-gap: the decision is withheld when every lot is already held back (no deadline can be stated) or no delivery is on record. Choosing a deadline for that case is a product call, and no realistic dataset holds every lot within 21 days of its as-of date; the module doc now names the exit and a test pins it (entry 2).
- low | verification-gap: the QA step-off test runs every step 0 and 1 plug-in with `readings=None`. It is what "with step 2a off" means; no failure today.
- low | verification-gap: the QA files are uncommitted. The lead commits a review stage's work.
- low | acceptance-auditor: the Code Map says the step files hold every AC figure except the deadline. The fix would edit the spec; entry 5 covers the effect.

## Spec Change Log

- 2026-12-08, lead (re-plan 1): plan round 1 HALTed on an intent gap (AC 5 rows behind a count main number vs `items.py` forcing main = moneyAtRisk). Orchestrator ruling (a): additive `items.py` `_Check.rows` change granted (see Design Notes). Status reset to draft for re-plan on the spec path.
- 2026-12-08, plan (re-plan 2): the grant is planned as the first two Execution tasks and one AC. The grant's condition was checked: the rows view needs no change (Design Notes, "Grant condition"). The matrix's Rows row "BLOCKED" cell (in the frozen intent block) is resolved by the grant. Round 1's task referred to a Design Notes "Catalog" list that did not exist, so the list was added: its keys, the rows link words from the UX, the column headings and the number-free shelf-life fact params. The with-expired fact's params are aligned with its text. Everything else from round 1 is kept as it was.

## Review Triage Log

### 2026-12-08 - Review pass
- verdicts: 32 findings - high 0, medium 5, low 27, false 0, maybe-false 0
- findings:
  - `[medium]` `[patch]` Blind: the note says a test pins the README deadline days; none did (same root: Edge README claim, Gap README deadline) - added `test_the_deadline_days_the_part_states_are_the_deadlines_of_the_kinds_files`; mutation applied.
  - `[low]` `[reject]` Blind: the `items.py` exemption does not let a kind name its main count - by-design: the spec's Decided in-stage (5) and (6) and the grant fix this rule; the docstring is the planned sentence.
  - `[low]` `[reject]` Blind: shelf-life fact renders "7 days leaves 3" - the sentence and the `left7` number are the contract's quoted text (Design Notes, Catalog).
  - `[low]` `[reject]` Blind: reason reads "recommends keeping 21 days" - quoted verbatim from the contract.
  - `[low]` `[reject]` Blind: `_rows` uses `stock._order` and `stock._expired` - the spec's Design Notes name `stock._order`; a drift is caught by the total-equals-lots tests.
  - `[low]` `[reject]` Blind: dummy third argument of `figures_2a.worked` - the engine's own convention for asking for the supply figures; no harm named.
  - `[medium]` `[patch]` Blind: no tests for the early `[]` branches of `detect` (same root: Gap early-exit branches) - added no-delivery and no-shippable-lot cases; mutation applied.
  - `[low]` `[reject]` Blind: `_names` fallback to `ID` could name a wrong part - the instance's `uid` is read first and a test pins the whole-table form (measured on the stack).
  - `[low]` `[reject]` Blind: spec status mismatch, dates, "by reasoning" mutation, test header wording, unused argument, repeated `listed()` - status is set at finalize; the "by reasoning" line is now an applied mutation; the rest is cosmetic and not worth a change.
  - `[low]` `[reject]` Edge: any count passes the main-cell check - same as the `items.py` row above (by-design, grant).
  - `[low]` `[reject]` Edge: `figures()` ignores a minimum days other than 21 - the figure is compared only at install, where the setting is 21; no reachable failure.
  - `[low]` `[reject]` Edge: `figures()` KeyError without asOf - the caller always passes a full context; theoretical.
  - `[low]` `[reject]` Edge: `min()` of an empty lot list when a lower option saves - savings come from stock the rule holds back, so the list is not empty; theoretical.
  - `[low]` `[reject]` Edge: a delivery of 7 days or more clamps the shelf life to 0 - the supplied longest delivery is stated in `expected/`; not reachable on the dataset.
  - `[low]` `[reject]` Edge: option ids tied to `LOWER` of (14, 7, 0) - the contract fixes the ids; theoretical.
  - `[low]` `[reject]` Edge: docstring claim that the kind names its main count - same as the first `items.py` row.
  - `[medium]` `[patch]` Edge: README deadline claim is unchecked prose - same root as the first row; fixed there.
  - `[medium]` `[patch]` Gap: unreachable `[]` and `{}` branches have no test - same as the second medium row; two cases added.
  - `[low]` `[patch]` Gap: the `units > 0` filter of the deadline is not pinned - added `test_an_emptied_lot_does_not_bring_the_deadline_forward`; mutation applied.
  - `[medium]` `[patch]` Gap: README deadline days not bound to `shipping-rule.json` - same as the first row.
  - `[low]` `[patch]` Gap: AC 1, 2, 3 and 5 and the column-names line had no applied mutation - lines written for each, all red when applied (AC 1: the tier 1 title only; the group and deadline text need a stack).
  - `[low]` `[defer]` Gap: `ShippingRuleTest` assumes the installed minimum days is 21 and the supplied dataset - stack-only class; deferred.
  - `[low]` `[reject]` Gap other: the +/-1 tolerance cannot tell a rounding difference from a one-dollar bug - by-design (U-100, DW-281).
  - `[low]` `[reject]` Gap other: tier 2 step 1 ran without `ci/release-tree.sh --from .` - the deviation is recorded in the notes; the stack ran the working tree.
  - `[low]` `[reject]` Intent: the figures are proven at the plug-in's return value over the CSV reader, and only shapes at the served surface - the spec splits it so (tier 1 figures, tier 2 shapes and add-up).
  - `[low]` `[reject]` Intent: literals such as 14, 7, 0, 34 in tests - option ids and the measured agree-label cap are the contract's and Epic 10 retro A-4's figures; no expected figure is copied.
  - `[low]` `[reject]` Intent: three facts, not two - the spec's Design Notes list three.
  - `[low]` `[reject]` Intent: the grant is read as decision-only count exemption - the spec's Decided in-stage (5) and (6).
  - `[low]` `[reject]` Intent: the deadline file is defined by the same rule that works it - the independent derivation test re-derives it with `stock.can_ship`.
  - `[low]` `[reject]` Intent: savings are within 1 of the engine - U-100, accepted by the owner.
  - `[low]` `[reject]` Intent: private engine helpers - same as the Blind row on `stock._order`.
  - `[low]` `[reject]` Intent: odd `_engine` call - same as the Blind row on the dummy argument.

## Design Notes

**Orchestrator ruling 2026-12-08 (option (a), decide; resolves the plan's round-1 intent gap):** granted to Story 13.1, in `python/ocudocket/items.py` only:
- `_Check.rows` checks the total row's main cell against moneyAtRisk ONLY when that cell is a money value. A count there is the kind's own main number (AD-28), and this kind's tests pin that its rows add up to it (54 lots / 64,569 units / $344,561.00 as of Dec 11, from `expected/`).
- `_build` keeps `main = detail["moneyAtRisk"]` for a decision. Jobs are unchanged.
- Update the docstring sentence ("The cell of the total row at main is the item's main money: ..."), and add one `python/tests/test_items.py` case: a decision whose total row's main cell is a count passes; a money main cell that differs from moneyAtRisk is still refused.
- Change ONLY what is granted. `items.py` is shared: Epic 12's Story 12.0 may edit other parts of it (Epic 10 retro A-4 size caps), never `_Check.rows`; whichever epic merges second integrates forward. The lead lists `python/ocudocket/items.py` under footprint_extensions ("grant 2026-12-08").
- Condition: the plan checks (read the code and its tests) that Epic 11's opened-decision rows view (Story 11.3, `web/src/**`) renders a count in the total row's main cell, with the headline "$96,134.00 at risk" and the rows totaling 54 lots / 64,569 units / $344,561.00. If that view needs ANY change, HALT with an intent gap naming the file and change (the lead escalates it to the orchestrator); never edit it.

**Grant condition: checked at plan time (re-plan 2). Result: Epic 11's rows view needs NO change.** Evidence:
- The served `Rows` has no main number at all. `contract/decisions.json` L1245-1270: `Rows` is `{asOf, asOfText, columns, rows}` with `additionalProperties: false`, and each `Row` cell is a `common.json` `Figure`. `Flow/Shape.cls` `RowsOf` L493-522 drops `main` and turns each cell into a figure through `FigureOf` L788-806. A count becomes `{text: "<n> <unit word>", value: "<n>"}` (L795-798, `CountText` L819-823).
- The view never compares, sums or reformats a cell. `web/src/app/shell/figure-rows.component.ts` L27-45 (`rowsView`: "nothing is sorted, summed or formatted"): a column is numeric when every filled body cell's `value` is a plain decimal (L37-38), which is true for the units and value columns of this kind. `figure-rows.component.html` L19-44 draws each cell's `cell.text`, the total row first with class `total` (L20), and its first cell as the row heading (L22-36).
- Its tests already draw count cells in a total row. `web/src/app/decisions/decision-detail.spec.ts` L966-970 draws a decision's total row `['172 lines', '48,640 units', '$343,457.50']`, and L1054 draws a job's total row `['7 lots', '', '3,325 units', '$19,302.50']`. So this kind's total row "54 lots / 64,569 units / $344,561.00" is drawn as served.
- The headline is independent of the rows. `decision-detail.component.html` L17-20 shows `decision().moneyAtRisk.text` under the label "Money at risk" (`decision-list.column.money`), and `Flow/Shape.cls` L651 serves it from the stored `detail.moneyAtRisk`. `decision-detail.component.html` L47-49 opens the rows through `rowsLoad` (`decision-detail.component.ts` L96, `getDecisionRows`).
- The served headline value is the engine's `supply.saves.0.value`. `expected/` states it as `96134.00`, and the engine works it one dollar higher, so the screen shows "$96,135.00" (Decided in-stage (2), U-100, a ROUNDED name within ±1). The view renders whatever is served, so this needs no view change either.
- One other place pins "the total is the money at risk": `ci/install-tier/decisions.sh` L103-118. It checks only the test-only kind `zz-test-decision__all` and job `zz-test-job__all`, so it is unaffected. Nothing else under `src/OcuDocket`, `python/ocudocket` or `ci/` compares a rows total with moneyAtRisk (`Flow/Lists.cls` L42 and `engine/deadlines.py` order by moneyAtRisk only).

**Governing ADs:**
- AD-2: a kind is files found by convention.
- AD-4: one owner per figure and one implementation per quantity; a kind adds no engine function; the rows come from the rules core.
- AD-15: keys `<kind>.<thing>.<part>`; dollars always show cents; a share rounds half up.
- AD-21: expected figures live only in `expected/`; a check reads the loaded plug-ins' files.
- AD-22: tiers 1 and 2.
- AD-27: the uid is `<kind>__all`; withdrawn when not returned; settled never re-raised.
- AD-28: one shape; the rows are behind the main number the module names, total first; a kind story adds a module, a catalog, a declaration, an expected file, a README part and tests.
- AD-3: the minimum days comes from the context's settings.

**Item design (Friday figures, all from the engine):**
- **Condition.** The minimum days is 21, and `figures_2a.worked(...)["supply.saves.<M>.units"] > 0` for some M in (14, 7, 0).
- **Facts:**
  1. `shipping-rule.fact.expiring`, with params `lots` (count, unit `shipping-rule.lot`), `units` (count, unit `shipping-rule.unit`) and `minimumDays` (count, unit `shipping-rule.day`), `counts {expiring.units, on-hand.units}`, and notes `[shipping-rule.note.expired-apart]`.
  2. `shipping-rule.fact.with-expired`, with params `expired` (the expired units) and `total` (the expired plus the expiring units), both counts with unit `shipping-rule.unit`, and `counts {expired.units + expiring.units, on-hand.units}`, so the screen shows 56.7% with both counts (U-41).
  3. `shipping-rule.fact.shelf-life`: the contract's sentence, with the params listed under "Catalog", from `supply.store-delivery.longest-days` and `supply.shelf-life-left.<M>`.
- **Deadline.** The first day after the as-of date on which a lot that can ship on the as-of date no longer can: the minimum of the lot's expiry less the minimum days, using `stock.can_ship`. A module function, because the PRD gives each kind its own deadline rule. Measured: 2026-12-12 Friday, 2026-12-15 Monday.
- **moneyAtRisk.** `supply.saves.0.value`, as whole dollars.
- **Options.** Ids and productNumbers follow the contract example:
  - `keep-21` (1), labels recommended, cautious and leave-as-is (the AC adds cautious to the example), amount None, notes `[note.saves-nothing, note.rule-given]`.
  - `relax-14` (2) and `relax-7` (3): amount = `supply.saves.<M>.value`, params `amount`, `units`, `left` and `minimumDays`, the effect `shipping-rule.effect.minimum-days` 21 → M days, notes `[note.saves, note.whole-dollars, note.forecast]`.
  - `relax-0` (4): the same, with `note.saves-none-left` in place of `note.saves` and `note.rest` added (the rest = `supply.expires-unused.0.value`, dated `asOf`).
- **Rows.**
  - Columns: `shipping-rule.col.part`, `.col.units`, `.col.value`, `.col.expiry`.
  - Total row: count of lots (unit lot), count of units, money, and a date cell (the earliest expiry).
  - Then each lot of `expiring_within(…, 21)` in `stock._order`: `text` with the part's name, units, value (`stock.value_of`) and expiry date.
  - Main = the units column (index 1).
  - `changedBy` holds the relax options under which the lot can ship on the as-of date (`stock.can_ship(expiry, asOf, M)`).

**Part names (decided in-stage, footprint extension):**
- Add `"SC_Data.Product": {"uid": "ID", "name": "Name"}` to `python/ocudocket_io/tables.py` `COLUMNS`, so that the CSV and instance readers give the same keys. This file is not on the contended list.
- Implement first checks the instance's column names on slot B (`SELECT TOP 1 * FROM SC_Data.Product`) and runs `test_agreement`.
- Merge risk: Epic 12 (stop buying) may add the same line.

**Decided in-stage:**
- **(1) Kind's expected file.** `shipping-rule.json` holds only `shipping-rule.deadline`. Every other AC figure is already owned by step-1-engine or step-2a-engine (AD-4, AD-21). The savings stay out because a kind's file compares exactly and the engine works them one dollar above the PRD (DW-281). So no `ROUNDED` declaration is needed outside `figures_2a.py`, and `expected.py` is unchanged.
- **(2) Option amounts are whole dollars.** They are the engine's figures from `figures_2a.worked`, which `figures_2a` itself rounds; there is no copy of the rounding. The screen therefore shows $31,661.00 and $96,135.00 where the PRD and README say $31,660.00 and $96,134.00. U-100 accepts this, provided the README and the screen say the savings are whole dollars (`note.whole-dollars`).
- **(3) Raised only at a minimum days of 21.** The title, the keep option ("Keep the 3-week rule") and the contract's option ids all name 21, and `figures_2a` works savings against 21. At any other value (reachable only through Settings, Epic 16, before the decision is settled), detect returns `[]` and the open record is withdrawn (AD-27).
- **(4) No `plan`.** It belongs to 13.2, so `acts` is false until 13.2. If the lead merges 13.1 alone, the screen shows the decision, and approving it is refused (no plan) until 13.2.
- **(5) The exemption is for a count only (re-plan 2).** The grant says a count is the kind's own main number. A text, number or date main cell stays refused, which is the safe reading (tie-break 2). It also keeps `test_items.py` L447 (`main=0`, a text cell, is a breach) green with no existing test edited. A literal "not money, so skip" reading would turn L447 red.
- **(6) "A decision" is read inside `_Check.rows` from `option_ids` (re-plan 2).** The grant confines the edit to `_Check.rows`, the docstring and one test; `_build` keeps its lines. `option_ids` is never empty for a decision (`_Check.options` L286-287 refuses an empty list, and `_build` checks the options before the rows) and is always empty for a job (L425), so jobs stay unchanged. The new `test_items.py` case pins the job side.

**Catalog (every key `OcuDocket.Text.ShippingRule` holds, prefix `shipping-rule.`; the texts are below, under "New public text" and "Quoted"):**
- `decision.title`; `rows.label` "See the lots" and `rows.hide` "Hide the lots" (UX EXPERIENCE L423, UX-DR25, quoted).
- `fact.expiring`, `fact.with-expired`, `fact.shelf-life`.
- `note.expired-apart`, `note.saves`, `note.saves-none-left` "Saves {units}, {amount}. Shelf life left for stores: none." (contract, quoted), `note.saves-nothing`, `note.rule-given`, `note.forecast`, `note.whole-dollars`, `note.rest`.
- For each of `keep-21`, `relax-14`, `relax-7` and `relax-0`: `option.<id>.name`, `.agree`, `.progress` and `.record`. Also `option.keep-21.short` and `option.keep-21.reason`. keep-21 carries the param `minimumDays` (count 21, unit day) for its reason.
- `effect.minimum-days` "Minimum days".
- `col.part` "Part", `col.units` "Units", `col.value` "Value" and `col.expiry` "Expiry date" (the FR-19 words "part, units, value, expiry date").
- `lot.one`/`.many` "lot"/"lots", `unit.one`/`.many` "unit"/"units", `day.one`/`.many` "day"/"days".
- `issue.name`, `issue.counted` and `issue.text` (with `allow: ["issue"]`).
- The shelf-life fact holds no number. Its text is "The longest delivery to a store took {longest}, so {m14} leaves stores at least {left14}, {m7} leaves {left7}, and packing until expiry leaves none." The params are `longest`, `m14`, `left14` and `m7` (counts, unit day) and `left7` (a number), so it renders the contract sentence exactly.

**New public text (veto window; quoted text is excluded). Each string goes in the catalog:**
- `fact.expiring`: "{lots} holding {units} are not expired but expire within {minimumDays}, so they cannot ship." (The AC's figures; the wording is new.)
- `note.expired-apart`: "Expired stock is not in this figure. It is shown separately."
- `fact.with-expired`: "Counting the {expired} of expired stock too, {total} of stock on hand cannot ship."
- `note.saves-nothing`: "Saves nothing. Shelf life left for stores: {left}."
- `note.rule-given`: "The contest states the 3-week rule as given."
- `note.forecast`: "The savings rest on the demand forecast."
- `note.whole-dollars`: "Savings are worked to the whole dollar."
- `note.rest`: "No minimum days saves the rest of the stock that expires unused: {rest} as of {asOf}."
- `.record` keys: "Keep the 3-week rule." / "Relax the minimum days to {minimumDays}."
- The issue keys: `issue.name` "Shipping rule decision issues: one for the open shipping rule decision.", `issue.counted` "Decision: keep or relax the 3-week shipping rule.", and `issue.text` "Stock will expire unused under the 3-week rule. A lower minimum days would save some of it."
- `col.expiry` "Expiry date" (FR-19's words, new as a column heading).
- The README part's sentences.

**Quoted (verbatim) from the contract and UX:** title; `option.keep-21.name`/`.short` "Keep the 3-week rule"; reason "OcuDocket recommends keeping {minimumDays}."; names "Relax to 14 days", "Relax to 7 days", "Pack until expiry"; agree "Approve" and "Agree to {minimumDays}: saves {amount}"; progress "Recording your choice…" and "Changing the minimum days to {minimumDays}…"; `note.saves` "Saves {units}, {amount}. Shelf life left for stores: {left}."; the shelf-life fact; and the effect name "Minimum days".

**Epic 10 retro A-4 (measured):**
- Longest agree label: "Agree to 14 days: saves $31,661.00", 34 characters.
- Longest effect line: "Minimum days", 12 characters, with values "21 days" / "14 days", 7 characters each.
- No result sentence in 13.1.
- Longest option note: 67 characters.

**Extend, don't copy (Rule 2):**
- Savings, units and shelf life come from `figures_2a.worked` and are not recomputed.
- Rows reuse `items.rows` through `recompute:rows` (Story 11.3).
- The declaration is the fixture's `DeclarationSource` shape.
- The tests copy the shape of `test_storm_warning*` and `test_readme_lots`.
- The deadline helper has no engine sibling.

**Integration ACs:** AC 1 (consumer: `Flow.Shape` through `/v1/decisions`, tier 2).
- **Consumed-by:** Story 13.2 (`plan`, the Approve of each option, settled-stays); Epic 16 (Settings shows the same saves and shelf life); Epic 19 (the guide names this decision last).
- **Consumes:** Epics 2 and 9 (engine), Epic 9 (candidates, CandidateKpiDeclaration), Story 11.3 (rows route).

**Ledger:** DW-281 is addressed by AC 2 and AC 3 and Decided in-stage (1) and (2).

**Footprint extensions:**
- `python/ocudocket_io/tables.py` (one `COLUMNS` entry).
- `python/ocudocket/items.py` (`_Check.rows` and the docstring sentence; grant 2026-12-08).
- `python/tests/test_items.py` (one added case; grant 2026-12-08).

## Verification

**Commands:** (from the worktree root; each in its own foreground call with `timeout: 600000`; `SCRATCH` is the session scratchpad)
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 python3.12 -B -m unittest tests.test_items tests.test_shipping_rule tests.test_shipping_rule_catalog tests.test_shipping_rule_readme -v` -- expected: all pass. The `test_items` count is the old count plus one.
  - mutation (grant): drop the count exemption in `_Check.rows` → `test_items` new case (count passes) and `test_shipping_rule` rows test go red. Revert, and check that `git status --short` is unchanged.
  - mutation (grant, applied 2026-12-08): `counted = False` in `_Check.rows` → `test_items` new case errors and 10 `test_shipping_rule` tests (rows, interface) error; reverted from a copy, `git diff --stat` of `items.py` unchanged.
  - mutation (deadline rule, applied 2026-12-08): the deadline helper uses the lot's expiry without subtracting the minimum days → `test_shipping_rule` deadline test and `FiguresTest` (both dates) fail; reverted from a copy.
  - mutation (instance column names, applied 2026-12-08): reading `ID` before `uid` in `_names` → `test_the_product_table_read_whole_under_the_instances_column_names_gives_the_same_rows` red; reverted from a copy.
  - mutation (AC 1, title and catalog, applied 2026-12-08): the title text in `OcuDocket.Text.ShippingRule` shortened → `test_each_record_text_fits_the_products_option_and_the_title_is_the_quoted_one` red. The group "This week" and the deadline text are pinned by `ShippingRuleTest` on a stack only; no mutation of them was applied in this pass.
  - mutation (AC 2, ROUNDED names, applied 2026-12-08): `supply.saves.14.value` added to the 2026-12-11 `shipping-rule.json` → `RoundedTest` (stated in the step-2a files only) and `FiguresTest` red.
  - mutation (AC 3, README, applied 2026-12-08, re-applied at code review after the reword): "rounded to the nearest dollar" changed to "rounded to the cent" → `test_the_part_says_the_savings_are_whole_dollars_and_the_screen_can_differ_by_one_dollar` red; "Saturday, December 12, 2026" changed to a Sunday → `test_the_deadline_days_the_part_states_are_the_deadlines_of_the_kinds_files` red.
  - mutation (AC 5, agree label, applied 2026-12-08): the relax-14 agree text lengthened past 34 characters → `test_the_longest_agree_label_and_effect_line_are_the_measured_ones` red.
  - mutation (no delivery on record, applied 2026-12-08): the shelf-life guard in `detect` removed → `test_no_delivery_on_record_raises_no_decision_because_the_shelf_life_cannot_be_stated` errors.
  - mutation (emptied lot, applied 2026-12-08): `lot["units"] > 0` removed from `_deadline` → `test_an_emptied_lot_does_not_bring_the_deadline_forward` red.
- (loop) `python3 -I ci/catalogs.py check && python3 -I ci/steps.py check && python3 -I ci/readme.py check` -- expected: PASS.
- (once) `bash ci/tests/python-unit.test.sh` -- expected: rc=0 (includes `test_reference_figures`, `test_plugins`, `test_agreement`).
- (once) `bash ci/static-checks.sh` -- expected: rc=0.
- (once) tier 2, on one throwaway stack:
  1. `bash ci/release-tree.sh --from . "$SCRATCH/ocd-e13-131.XXXXXX/e13tree"` (mktemp).
  2. `TMPDIR=$SCRATCH bash ci/stack.sh up --name e13s131 --from <tree> > "$SCRATCH/e13s131.log" 2>&1; echo rc=$?`.
  3. Run `OcuDocket.Test.Api.ShippingRuleTest` through `ci/stack.sh session --name e13s131 SC` with `%UnitTest.Manager.DebugRunTestCase`, expecting the full count of `Test` methods and 0 failures. Then run `OcuDocket.Test.Flow.CandidateKpiTest` (it now covers `OcuShippingRule`).
  4. `bash ci/stack.sh down --name e13s131`, then confirm that `docker compose ls -a | grep ocd-epic-13` is empty.

**Shared surfaces:**
- The decision list with step 2a on (one more decision).
- Loaded `CandidateKpiDeclaration` and `IssueKpiDeclaration` subclasses (`CandidateKpiTest`, `IssueKpiTest` assert ≥1).
- The plug-in scan with every step on (`test_plugins`).
- `ci/steps.py` pairing.
- Catalog keys (unique across catalogs).
- `tables.COLUMNS` (`test_agreement`).
- The `items.py` main-cell rule (`test_items.py` BreachTest; the kinds of Epics 12, 14 and 15 rely on it).
- The README markers.

Every test added or changed passes on a fresh environment, in either order. The tier 2 test runs only on the throwaway stack, never on slot B.

**QA additions (QA stage, 2026-12-08):**
- (QA) `python/tests/test_shipping_rule_qa.py` -- NEW, tier 1: the main number of the rows (a text cell holding the word count, a number, a date and a differing money are refused for a decision; a count and the money at risk pass), plain data in every field of the item for both dates, and step 2a off (the kind is not listed, detected or worked, its expected owners are not loaded, and the README part checks its step 1 figures and skips every other marker).
- (QA) `src/OcuDocket/Test/Api/ShippingRuleTest.cls` -- CHANGED, tier 2 (DW-444): the class sets the minimum days (21) and the steps (0 1 2a) it asserts on, checks the dataset is the supplied one, and puts the minimum days, the steps (or their absence), the features and the as-of date back. Two methods added: a relaxed minimum days raises no decision and withdraws the open record; with step 2a off nothing of the kind is loaded.
  - mutation (grant, text cell, QA): `"count" in found[0]["cells"][position]` widened to `"count" in str(...)` in `_Check.rows` → `test_a_text_cell_that_holds_the_word_count_is_refused_like_any_other_text_cell` red (3 of 4 words); reverted, tree identical.
  - mutation (grant, any main cell, QA): the `"count"` test dropped (`counted = bool(option_ids)`) → the text, number, date and money cases of `test_shipping_rule_qa` red.
  - mutation (Rows, lots add up): the first lot row left out of `_rows` → `test_the_lot_rows_add_up_to_the_total_row` (both dates), `test_the_total_row_is_first_and_states_the_step_1_lots_units_and_value` and `test_each_lot_row_has_the_plain_part_name_and_its_expiry_in_order` red.
  - mutation (Monday): `as_of` fixed to 2026-12-11 in `detect` → `MondayTest` deadline, facts, amounts and with-expired tests and the Monday total row red; Friday stays green.
  - mutation (nothing saved): `> 0` made `>= 0` in the condition → `test_stock_that_expires_after_the_horizon_saves_nothing_and_raises_no_decision` red.
  - mutation (rule already relaxed): the `minimum != DEFAULT_MINIMUM_DAYS` guard made `if False` → `test_a_minimum_days_that_is_already_relaxed_raises_no_decision` red for 14, 7 and 0.
  - mutation (bad setting): the missing-setting message without the key → `test_a_missing_empty_or_not_whole_setting_is_a_value_error_naming_the_key` red.
  - mutation (interface, no plan): a `plan` function added → `test_one_candidate_with_the_subject_all_and_the_uid_of_the_kind` red (both dates).
  - mutation (AC 3, README figure): "54 lots" changed to "55 lots" in the part → `test_with_step_2a_on_readme_py_reads_every_figure_marker_of_the_part_and_each_matches` red.
  - mutation (step 2a off, README): a step 2a marker moved to the step 1 owner → `test_with_step_2a_off_the_readme_part_checks_its_step_1_figures_and_skips_every_other_marker` red.
  - mutation (step 2a off, kind): `STEP = "1"` → `test_the_kind_is_listed_with_step_2a_and_only_then`, `test_with_step_2a_off_no_candidate_no_figure_and_no_expected_file_is_loaded` and the README step-off test red.
  - mutation (plain data): `on_hand / 1` (a float) in a fact's counts → `test_the_item_of_each_date_holds_no_float_and_no_decimal_object` red.
  - mutation (DW-444, tier 2, on stack): the class as it was at the implement stage, run with the minimum days set to 14 and steps 0 1 2a → all 3 methods red (the recompute wrote 0 records); the fixed class from 14 and from no recorded steps → 5 of 5 pass and the minimum days and the steps are as they were after the run.
  - mutation (tier 2 relaxed test): the relaxed value replaced by 21 → `TestAMinimumDaysThatIsAlreadyRelaxedRaisesNoDecisionAndWithdrawsTheOpenRecord` red.
  - mutation (tier 2 step-off test): the off steps replaced by `0 1 2a` → `TestWithStepTwoAOffNothingOfTheKindIsLoadedAndNoRecordIsWritten` red (3 assertions).
  - Tier 2 run on one throwaway stack (ocd-epic-13-e13q131, torn down; `docker compose ls -a | grep ocd-epic-13` empty): `ShippingRuleTest` 5 of 5, `CandidateKpiTest` 4 of 4 (the shipping rule KPI's label is 71 and its description 49 characters).
  - Final runs: `bash ci/tests/python-unit.test.sh` rc=0 (942 tests), `bash ci/static-checks.sh` rc=0.

**Code review additions (2026-12-08):** each mutation applied, the named test observed red, the file put back from a copy, and `git status --short` and `git diff --stat` unchanged.
- mutation (empty rows): the total row's expiry cell back to `items.date(min(...))` → `test_a_lower_minimum_days_that_saves_with_no_lot_held_back_yet_gives_a_total_row_of_nothing` errors (`min()` of an empty list).
- mutation (no deadline): `if deadline is None: return []` removed from `detect` → `test_no_lot_that_can_ship_raises_no_decision_and_works_no_deadline` red (every lot now expires inside the window, so savings are above 0 and the guard is reached).
- mutation (progress text, contract verbatim): `option.relax-14.progress` back to `{minimumDays}` → `test_the_sentences_that_state_no_money_render_as_the_contracts_example` red (relax-14).
- mutation (AC 1, after stop buying): `moneyAtRisk` set to `supply.expires-unused.0.value` → `DecisionOrderTest` red; the deadline without the minimum days subtracted → `DecisionOrderTest` red.
- mutation (QA money test): an option amount without its cents → `test_a_money_value_is_a_two_place_decimal_string` red (6 amounts, both dates).
- mutation (AC 4, job clause): `bool(option_ids) and` dropped from `_Check.rows` → the `test_items` granted case red (a job's count main cell is no longer a breach).
- mutation (AC 5, effect line): an option's effect `after` set to the current minimum days → `test_the_longest_agree_label_and_effect_line_are_the_measured_ones` red.
- mutation (tier 2 step-off test, on stack): `Do ..Raise()` put first in `TestWithStepTwoAOffNothingOfTheKindIsLoadedAndNoRecordIsWritten` (a record of the kind in place) → its new assertion "the recompute with step 2a off wrote no record of the kind" red; the class put back from a copy.
- Tier 2 on one throwaway stack (ocd-epic-13-e13r131, torn down; `docker compose ls -a | grep ocd-epic-13` empty): `ShippingRuleTest` 5 of 5 twice, once with the `OcuShippingRule` KPI absent before (absent after) and once with it held before (held after); the minimum days (21), the steps, the as-of date and the features read the same before and after; `CandidateKpiTest` 4 of 4.
- Final runs: the loop unit run 128 tests OK; `bash ci/tests/python-unit.test.sh` rc=0 (945 tests); `bash ci/static-checks.sh` rc=0; `ci/catalogs.py check` and `ci/steps.py check` pass.

## Implementation Notes (implement stage, 2026-12-08)

**Deviations and intent gaps (the lead should read these):**
- **`tables.COLUMNS` entry NOT made (intent gap).** The planned entry `"SC_Data.Product": {"uid": "ID", "name": "Name"}` turns three existing tests red: `test_lots_source` (2 tests: the constant statements of `Flow/Lists.cls` `TableRows` must equal `tables._statement(table)`, which would become `SELECT uid, name FROM SC_Data.Product` and needs a `Flow/Lists.cls` edit, a contended path) and `test_readers.test_the_map_is_the_one_measured_on_an_instance` (pins the whole map). Instead `shipping_rule._names` reads both forms: the CSV reader's `ID`/`Name` and the tables reader's whole-table rows (`uid`/`name`; the instance's `ID` there is the row number, so `uid` is read first). Measured on the stack: SC_Data.Product `uid` holds the part id. `python/ocudocket_io/tables.py` is unchanged. If the lead wants the planned entry, it needs a `Flow/Lists.cls` grant and a `test_readers.py` edit.
- **README markers for the shipping-rule file.** A `<!-- expected: ... -->` marker takes the first number after it, and the file's only figure is a date, which no marker can bind (the ISO date is not read as a number). `55-shipping-rule.md` therefore has markers into step-1-engine and step-2a-engine, and one `definition` marker (the decision title) into the catalog; the deadline day is stated in words, and `test_shipping_rule` pins it against `shipping-rule.json`.
- **Progress text.** `option.relax-<M>.progress` is the quoted template with `{minimumDays}` (a count of days), so it serves "Changing the minimum days to 14 days…"; the contract example reads "…to 14…". Kept as the spec quotes the template.
- **Verification step 1 of tier 2.** `ci/release-tree.sh` takes `<out> [--ref]` (tracked files of a ref), not `--from .`, so it cannot carry uncommitted files. The stack was started with `ci/stack.sh up --name e13s131` (the working tree), and the Python change was put in with `ci/stack.sh reload --name e13s131`.
- `relax-0` carries no `left` param (its note names no shelf life), so the placeholders of each option's texts equal its params (pinned in `test_shipping_rule_catalog`).
- Footprint extensions: `python/ocudocket/items.py` and `python/tests/test_items.py` (granted). No other path outside the footprint. ListsCase and the new test class were also loaded on slot B for the compile check (ListsCase is the base of `ShippingRuleTest`).

**Measured (Epic 10 retro A-4):** the longest agree label is "Agree to 14 days: saves $31,661.00", 34 characters (pinned from the catalog in `test_shipping_rule_catalog`); the effect line is "Minimum days", "21 days" before and "14 days" after. No result sentence in 13.1. The engine's savings against the stated ones: 14 days 31,661 vs 31,660, 0 days 96,135 vs 96,134 (December 11), and 7 days as of December 14 differs by one the other way; all within `figures_2a.ROUNDED`.

**Verified:** `python/tests` unit run 929 tests rc=0 (`ci/tests/python-unit.test.sh`), `ci/static-checks.sh` rc=0, `ci/catalogs.py`, `ci/steps.py` and `ci/readme.py` check pass (readme with steps 0, 1 and 2a on: 23 figures and 1 definition match). Tier 2 on one throwaway stack (ocd-epic-13-e13s131, torn down): `OcuDocket.Test.Api.ShippingRuleTest` 3 of 3 methods pass, `OcuDocket.Test.Flow.CandidateKpiTest` 4 of 4 pass and covers `OcuDocket.Ops.ShippingRuleKpi`.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The `shipping-rule` kind is a plug-in: module `python/ocudocket/kinds/shipping_rule.py`, catalog `OcuDocket.Text.ShippingRule`, issue KPI `OcuDocket.Ops.ShippingRuleKpi`, a deadline-only expected file for each date, the README part and the tests. The granted `items.py` edit lets a decision's total row carry a count as its main number.

**Files changed.**
- `python/ocudocket/items.py`: `_Check.rows` count exemption and docstring (grant 2026-12-08).
- `python/tests/test_items.py`: the one granted case.
- `python/ocudocket/kinds/shipping_rule.py`: the kind.
- `src/OcuDocket/Text/ShippingRule.cls`, `src/OcuDocket/Ops/ShippingRuleKpi.cls`: catalog and declaration.
- `expected/supplied/2026-12-11/shipping-rule.json`, `expected/supplied/2026-12-14/shipping-rule.json`: the deadline.
- `docs/readme/55-shipping-rule.md`: the README part.
- `python/tests/test_shipping_rule.py`, `test_shipping_rule_catalog.py`, `test_shipping_rule_readme.py`, `src/OcuDocket/Test/Api/ShippingRuleTest.cls`: tests.
- Footprint extensions: `python/ocudocket/items.py` and `python/tests/test_items.py` (grant 2026-12-08). `python/ocudocket_io/tables.py` was NOT changed (see Implementation Notes).

**Review.** 32 findings: 0 high, 5 medium, 27 low. Patches applied: 2 medium entries (README deadline days pinned by a test; the early-exit branches of `detect` and `figures` tested) and 2 low (the emptied-lot deadline case; mutation lines for AC 1, 2, 3 and 5). Deferred: 1 (the tier 2 class assumes the install's minimum days). Rejected: 25, each with its reason in the triage log.

**Follow-up review recommended:** false. Two medium entries were patched, but both were test additions, and the product code was unchanged by the review, so no unverified risk can be named.

**Verification.** After the patches: the loop unit run (`test_items`, `test_shipping_rule`, `test_shipping_rule_catalog`, `test_shipping_rule_readme`) 116 tests OK; `ci/catalogs.py`, `ci/steps.py` and `ci/readme.py check` pass; `ci/tests/python-unit.test.sh` rc=0 (933 tests); `ci/static-checks.sh` rc=0. Tier 2 on the throwaway stack `ocd-epic-13-e13s131` (before the review patches, which touched tests only): `ShippingRuleTest` 3 of 3 and `CandidateKpiTest` 4 of 4 passed; the stack is torn down and `docker compose ls -a | grep ocd-epic-13` is empty. The spec's loop command used `python3.12 -I`, which cannot import `tests`; it now reads `PYTHONDONTWRITEBYTECODE=1 python3.12 -B -m unittest ...`.

**Residual risks.**
- `tables.COLUMNS` has no `SC_Data.Product` entry; the kind reads both the CSV and the instance column names itself (an intent gap noted for the lead; adding the entry needs a `Flow/Lists.cls` grant and a `test_readers.py` edit).
- `option.relax-<M>.progress` serves "Changing the minimum days to 14 days..." (the quoted template with a count of days).
- The screen shows the engine's whole-dollar savings ($31,661.00, $96,135.00), one dollar from the PRD figures (U-100, DW-281).
- The longest effect sentence this kind serves is "Minimum days" with "21 days" and "14 days" (Epic 10 retro A-4).
