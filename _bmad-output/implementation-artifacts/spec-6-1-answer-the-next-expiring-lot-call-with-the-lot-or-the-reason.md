---
title: 'Answer the next-expiring-lot call with the lot or the reason none qualifies'
type: 'feature'
created: '2026-12-03'
status: 'done'
baseline_revision: 'a3c35650b1854b43708d60371013f7f64fc4334a'
baseline_commit: 'a3c35650b1854b43708d60371013f7f64fc4334a'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** `GET /ocudocket/api/v1/lots/next-expiring` (contest task 2) answers `not-built`. The engine's `next_expiring_lot` already works the answer, but its shape does not fit `contract/lots.json` (reason `tooSoon`, `part` on the lot, Decimal units; retro item A-4), and no README part shows the call.

**Approach:** One new Python adapter, `ocudocket_io.next_expiring`, validates the request values, calls the engine and maps its answer to the contract in one place. `OcuDocket.Api.Lots` reads the part's rows, checks the part, calls the adapter through `Rules.Bridge`, adds the sentence from a new `Lots` catalog and replies in the envelope. A README part `docs/readme/52-lots.md` gives the one-command call and the worked boundary example. Tier 1, tier 2 and README checks compare everything with `expected/`.

## Boundaries & Constraints

**Always:**
- The figures come from `ocudocket.engine.stock.next_expiring_lot` alone (AD-4). The engine-to-contract mapping lives only in `python/ocudocket_io/next_expiring.py`: reason `tooSoon` to `too-soon` by reusing `ocudocket.engine.figures.REASON_NAMES`, `part` only at the top level, and units as integers.
- If `minimumDays` is not given, use 21 (`DEFAULT_MINIMUM_DAYS`). Never use the install's setting. State that setting in `currentSetting` only when it is a whole number other than the minimum days used.
- If `asOf` is not given, use the context's as-of date. Any real date is accepted.
- Errors go out in the one shape, through `CodedError` and the `ErrorWriter`: `unknown-part` 404, `invalid-date` 400, `invalid-minimum-days` 400, anything else `internal` 500. An answer is never empty, and a raw error never reaches the caller.
- The sentence is rendered by `OcuDocket.Text.Renderer` from the `lots.*` catalog, with figures and dates from `OcuDocket.Text.Formatter`. The request parameter names are read from `OcuDocket.Text.Calls`.
- ObjectScript reaches Python only through `OcuDocket.Rules.Bridge.Call`. A float never crosses the bridge.
- Tests and README checks read `expected/` (through `ocudocket_io.expected`, or by loading the JSON in a CI script). They never copy a figure, uid or part id from it into source or test code.
- Public text uses US spelling and plain words, and quotes no product source.

**Never:**
- Edit any contended path: `python/ocudocket/**`, `contract/**`, `expected/**`, `release/steps`, `README.md`, the files of other areas, or `irislib/`/`irissys/`. If the story cannot be met without such an edit, HALT with an intent gap naming the path.
- Fill `/task-check`. It stays `NotBuilt` for Story 6.2.
- Grant any SQL privilege or role, or change `OcuDocket_App` or `OcuDocket_User`.
- Read the clock, or change instance settings to test `currentSetting`.
- Put prose in Python, or format a figure outside `Formatter`.

## I/O & Edge-Case Matrix

All rows are calls signed in as `sam`, with step 1 switched on. The expected values are those of the named `expected/` case.

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Found, defaults | `part=PART001` | 200 envelope. `data` is `found` of `2026-12-11/step-1-engine.json`: the lot's uid, units and expiry, asOf 2026-12-11, minimumDays 21, cutoff, counts, and one `empty` skipped lot. No `currentSetting`. `sentence` is "Lot of 10 units, expires Friday, January 14, 2028. As-of date used: Friday, December 11, 2026. Minimum days used: 21." | none |
| Boundary | `part=PART004`, `PART007`, `PART011` | Each equals `cutoff-1..3`. The lot expiring on the cutoff (2027-01-01) is in `skippedLots` with reason `too-soon` | none |
| None qualifies, given date and days | `part=PART010&asOf=2026-12-14&minimumDays=41` | Equals `none` of `2026-12-14/step-1-engine.json`: `lot` null, asOf and minimumDays as given, cutoff, counts and every skipped lot. `sentence` is "No lot qualifies. Skipped: 1 expired, 5 too soon to ship, 0 empty." | none |
| Setting differs | No `minimumDays`, and the context's `minimum-days` setting is "14" (a hand-made context; the instance is not changed) | minimumDays 21, `currentSetting` 14. With `minimumDays=14` given, no `currentSetting` | none |
| Product with no lots | A part in `SC_Data.Product` with no inventory row (for example `PROD001`) | 200, `lot` null, all counts 0 | none |
| Unknown part | `part` missing or empty, `PART999`, or `part001` (wrong case) | 404 `{code:"unknown-part", message}` | `CodedError` |
| Bad date | `asOf` = `2026-13-01`, `20261211`, `2026-12-1` or `abc` | 400 `invalid-date` | adapter answers the code |
| Bad minimum days | `minimumDays` = `-1`, `1.5`, `abc`, or a value that takes the cutoff past 9999-12-31 | 400 `invalid-minimum-days` | adapter answers the code (engine `ValueError` from `stock.cutoff`) |
| No sign-in | The address with no credentials | The platform's bare 401, with an empty body | platform |
| Bad data | A lot quantity that is not a whole number | 500 `internal`. The quantity is never rounded | adapter raises; the bridge error becomes `internal` |

</intent-contract>

## Code Map

- `python/ocudocket/engine/stock.py` (read only) -- `next_expiring_lot` (L147-183) returns `{lot{uid,part,units,expiry}|None, asOf, minimumDays, cutoff, skipped{expired,tooSoon,empty}, skippedLots[{uid,units,expiry,reason}]}` with Decimal units. `cutoff` (L78-85) raises `ValueError` for bad days or a cutoff past the last date. `inventory_lots(tables)` (L37) takes rows under the CSV headers. `INVENTORY` and `DEFAULT_MINIMUM_DAYS` are defined here.
- `python/ocudocket/engine/figures.py` (read only) -- `REASON_NAMES` (L92) is the existing engine-to-kebab reason map: reuse it. `_count` (L23) shows the whole-number rule, so a non-whole value raises `ValueError`.
- `python/ocudocket_io/tables.py` -- `COLUMNS` (L11) maps the instance's columns to the CSV headers. Convert the instance rows with `read({"files":[{"table": stock.INVENTORY}]}, query=lambda _sql: rows)` so no second column list exists. Not edited.
- `python/ocudocket/plain.py` (read only) -- the bridge's `to_plain`: a Decimal crosses as a string, so the adapter must give units as `int`.
- `src/OcuDocket/Rules/Bridge.cls` -- `Call(target, args, .result)` (L19). The target pattern allows `ocudocket_io.<module>:<function>`. A Python error is an error status.
- `src/OcuDocket/Api/Area.cls` -- `Context()` (L30), `Reply(data)` (L42) and `NotBuilt()` (L81). `FullContext` stays 1, because the settings are needed.
- `src/OcuDocket/Api/Router.cls` -- `OnPreDispatch` (L27) loads the context and maps a thrown `CodedError` or an error status to the `ErrorWriter`.
- `src/OcuDocket/Core/Context.cls` -- `Plain()` gives `{dataset, asOf, horizon, settings}`. `ReadSettings` (L88) is the precedent for reading SC_Data as the API account with `%SQL.Statement.%ExecDirectNoPriv` (Story 1.12: `sam` has no SQL privilege on SC_Data, and `%DB_SC:R` covers the data).
- `src/OcuDocket/Text/Calls.cls` (read only) -- `calls.next-expiring.part|as-of|minimum-days|sentence` give the parameter and field names.
- `src/OcuDocket/Text/Common.cls`, `src/OcuDocket/Api/ErrorWriter.cls` -- the four error codes and their messages already exist. Not edited.
- `src/OcuDocket/Text/Formatter.cls` -- `Count(count, singular, plural)` (L38), `Number` (L29), `Date` (L59). `Renderer.Render(key, params)` (L8) refuses unknown keys and missing parameters.
- `contract/lots.json` (read only) -- `NextExpiringLot`, `Lot`, `SkippedLot` and `SkippedCounts` all have `additionalProperties: false`. `currentSetting` is optional. `codes.json` defines `unknown-part` as "absent, empty or not in the dataset".
- `ci/contract.py` -- `validate <file> <operationId> <status> <answer.json> [root]`, and `validate_answer` (L466). This is the only validator: tier 1 and tier 2 both use it.
- `expected/supplied/2026-12-11/step-1-engine.json` (cases `found`, `cutoff-1..3`) and `expected/supplied/2026-12-14/step-1-engine.json` (`none`, minimum days 41) -- figure names `next-expiring.<case>.<part|uid|units|expiry|as-of|minimum-days|cutoff|skipped-<reason>[.<i>.<uid|units|expiry>]>`.
- `python/tests/dataset_cache.py`, `python/tests/test_reference_figures.py` L24-25 -- `csv_files.read(dataset_cache.SUPPLIED, dataset_cache.load_folder())` gives the supplied tables offline, including `SC_Data.Product`, which carries product names under `ID` and `Name`. Lines 207-228 forbid figures in source and expected part ids in `contract/`.
- `src/OcuDocket/Test/Api/StepOneAreasTest.cls` -- `Cases()` and `TestADispatchThroughTheRouterAnswersNotBuilt` include `/v1/lots/next-expiring`. This is a shared surface. Its `OnBeforeOneTest`/`OnAfterOneTest` save and restore the step list: reuse that pattern.
- `ci/tier2/step-one.test.sh` -- L26-31 calls (`getNextExpiringLot ?part=PART002`). The step 1 on loop at about L134 expects 501 for every call. This is a shared surface. Its `session`, `set_steps`, `cleanup` and `call` helpers are the pattern for the new tier 2 script.
- `ci/tests/contract-step-one.test.sh` L103-117 -- pin (b) requires each area to have "no method of its own" and "every route NotBuilt". This is a shared surface for Lots.
- `ci/tier.sh` -- runs every `*Test.cls` and `ci/tier2/*.test.sh` on its own fresh `ci/stack.sh` stack. A script gets `OCD_TIER_STACK`, `OCD_TIER_URL` (`http://127.0.0.1:<port>/ocudocket/api`) and `OCD_TIER_ROOT`.
- `ci/install-tier/default.sh` L277-293 (api-status) and `ci/install-tier/lib.sh` `block` (L31) -- the precedent for running a README `ci-run` block with the pinned port put in. `lib.sh` sets an EXIT trap and cannot be sourced elsewhere.
- `ci/readme.py` -- `<!-- expected: <dataset>/<as-of>/<owner>/<figure> -->` before a number. Markers of `step-1-engine` are SKIPped while `release/steps` holds only `0`. `ci/static-checks.sh` L124-131 requires a `<!-- ci-run: name -->` marker before every fenced `sh` block in `docs/readme/`.
- `docs/readme/30-api.md` -- the existing call example (`curl -s -u sam:ocudocket ...`) and the port note. The account `sam` with password `ocudocket` comes from `Core.Config` `DefaultUser`/`DefaultPassword`.

## Tasks & Acceptance

**Execution:**
- [ ] `python/ocudocket_io/next_expiring.py` (new, standard library plus `ocudocket` and `ocudocket_io`) -- `answer(tables, part, as_of, minimum_days, context)`. Here `tables` is in the engine's CSV-header form, `as_of` and `minimum_days` are the request texts ("" when absent), and `context` is `Plain()`. It returns `{"code": c}` or `{"data": {...}}`:
  - an `as_of` that is not `^\d{4}-\d{2}-\d{2}$` and a real date answers `invalid-date`
  - a `minimum_days` that is not `^[0-9]+$`, or for which `stock.cutoff` raises, answers `invalid-minimum-days`
  - otherwise it returns the mapped engine answer, with units converted to whole integers (a non-whole quantity raises `ValueError`), reasons mapped through `REASON_NAMES`, and `currentSetting` as Boundaries state. There is no `sentence`.

  `instance_answer(rows, part, as_of, minimum_days, context)` converts the rows through the tables reader (see the Code Map) and returns `answer`. Doc comments state the contract, not the history (Rule 14).
- [ ] `src/OcuDocket/Text/Lots.cls` (new; extends `OcuDocket.Text.Catalog`, `Prefix = "lots"`, `Step = "1"`) -- the keys are as follows (the two sentences are EXPERIENCE's strings):
  - `lots.next-expiring.found`: "Lot of {units}, expires {expiry}. As-of date used: {asOf}. Minimum days used: {minimumDays}."
  - `lots.next-expiring.none`: "No lot qualifies. Skipped: {expired} expired, {tooSoon} too soon to ship, {empty} empty."
  - `lots.next-expiring.unit`: "unit"
  - `lots.next-expiring.units`: "units"
- [ ] `src/OcuDocket/Api/Lots.cls` -- FIRST, on a throwaway `ci/stack.sh` stack, make the route call the bridge and confirm with one HTTP Basic call that embedded Python runs in the API process as `sam`. If it cannot, HALT with an intent gap (AD-4). Then: route `/` GET calls `GetNextExpiring()`, which reads the three request values by their `Calls` names and returns `..Reply(..Answer(part, asOf, minimumDays, ..Context()))`. `Answer(part, asOf, minimumDays, context) As %DynamicObject` works in this order:
  1. An empty part, or one with no `SC_Data.Product` row whose uid is exactly that part (`%EXACT`), throws `unknown-part`.
  2. Read `SELECT * FROM SC_Data.ProductInventory` with `%ExecDirectNoPriv` and ODBC select mode, as rows keyed by the instance's column names (values as text, NULL as JSON null).
  3. Call `Bridge.Call("ocudocket_io.next_expiring:instance_answer", [rows, part, asOf, minimumDays, context.Plain()])`. An error status throws `internal`, and an answer `{code}` throws that code.
  4. Set `sentence` (under the `Calls` sentence name) from `lots.next-expiring.found`, with units as `Formatter.Count` and the `lots.next-expiring.unit` and `units` nouns, expiry and asOf as `Formatter.Date`, and minimumDays as `Formatter.Number`. With no lot, use `lots.next-expiring.none` with the three counts as `Formatter.Number`.

  `/task-check` stays `NotBuilt`. Keep the seam lines (Class, `Prefix`, `Step`). Update the class doc comment.
- [ ] `python/tests/test_next_expiring_answer.py` (new, tier 1, A-4) -- uses the supplied tables from `dataset_cache` and the expected files through `ocudocket_io.expected.read`. For each case (`found`, `cutoff-1..3` on 2026-12-11; `none` on 2026-12-14 with its minimum days), check that `answer(...)["data"]` equals the expected figures, compared field by field, every skipped lot in order and with its kebab reason. Then check that the data, with a stand-in sentence and a stand-in envelope, passes `ci/contract.py`'s validator for `getNextExpiringLot` 200. Also cover:
  - every row of the matrix that `answer` owns: `currentSetting` with settings 14, 21, absent and given days; the date and days forms; the cutoff overflow
  - the non-whole quantity
  - that units are `int`
  - that no returned lot has quantity 0
- [ ] `src/OcuDocket/Test/Api/LotsTest.cls` (new, tier 2) -- save and restore the step list, as `StepOneAreasTest` does, with `"0 1"` set. Through `Lots.Answer` on a real instance, check:
  - the `found` case's part (its `.part` figure) with no values equals `found` (read through `Bridge.Call("ocudocket_io.expected:read", ...)`), and `sentence` equals `Renderer.Render("lots.next-expiring.found", ...)` of its own fields
  - a hand-made `Context` whose `Settings` holds `minimum-days` "14" gives minimumDays 21 and currentSetting 14
  - `PROD001` gives no lot and zero counts
  - unknown part, bad date and bad days throw their codes
- [ ] `src/OcuDocket/Test/Api/StepOneAreasTest.cls` -- remove `/v1/lots/next-expiring` from the not-built dispatch expectations only. Keep `/task-check`, and keep the path in the mapping, prefix and step-off tests.
- [ ] `ci/tests/contract-step-one.test.sh` -- in pin (b), require Lots to route `/task-check` to `NotBuilt` and `/` to a method of its own. Kpi and Humidity keep the existing pins, and every mutant still goes red.
- [ ] `ci/tier2/step-one.test.sh` -- in the step 1 on loop, stop expecting 501 from `getNextExpiringLot`. Keep its step-off 404 and its 401 checks. Update the header.
- [ ] `docs/readme/52-lots.md` (new) -- the text in Design Notes item 9, with `<!-- expected: ... -->` markers before every figure stated in prose and in the table.
- [ ] `python/tests/test_readme_lots.py` (new, tier 1, the README check) -- read `docs/readme/52-lots.md` and check:
  - its boundary table has exactly one row for each `cutoff-<n>` case of 2026-12-11
  - in each row, the part equals the case's `.part`, the product equals that part's `Name` in the supplied dataset's `SC_Data.Product`, and the units equal the `skipped-too-soon` lot whose expiry is the case's `.cutoff`
  - the row's reason reads "too soon to ship"
  - the stated cutoff is that `.cutoff` (written "January 1, 2027")
  - the command's part equals `found.part`, the README names that part's product, and the sentence block's units equal `found.units`
- [ ] `ci/tier2/lots.test.sh` (new) -- reuse the helpers of `step-one.test.sh`. Switch step 1 on and put the step list back on exit. Over real HTTP, check:
  - (a) the bare address with no credentials gets 401 with an empty body
  - (b) the README's `api-next-expiring` block, extracted from `docs/readme/52-lots.md` with a local `block` (lib.sh cannot be sourced) and run with `localhost:52773` replaced by the stack's port, prints an answer that `ci/contract.py validate lots.json getNextExpiringLot 200` passes, whose `data` equals `found`, and whose `data.sentence` appears word for word in the README part
  - (c) the calls for `cutoff-1..3` and for `none` each equal their case and validate. Each call's part, as-of date and minimum days are read from the case's own figures (`.part`, `.as-of`, `.minimum-days`), never written into the script
  - (d) the missing, unknown and lowercase part gets 404 `unknown-part`, a bad date gets 400 `invalid-date` and bad days get 400 `invalid-minimum-days`, each validated against the `default` response
  - (e) `PROD001` gets 200 with `lot` null

  Print `lots_fails=<n>` and exit non-zero when n > 0.

**Acceptance Criteria:**
- Given a fresh stack with step 1 switched on, when `sam` calls `GET /ocudocket/api/v1/lots/next-expiring?part=PART001` with HTTP Basic, then the answer is the envelope whose `data` equals `expected/` `found` (10 units, expiring in 2028, the inventory row's uid, asOf 2026-12-11, minimumDays 21) and validates against `getNextExpiringLot` 200, and its sentence is rendered from `OcuDocket.Text.Lots`.
- Given the engine renamed a field or a reason, when tier 1 runs, then `test_next_expiring_answer` fails on the real engine answers of the `expected/` cases validated against the contract (A-4).
- Given consumer `OcuDocket.Api.Lots` (Integration AC), when it calls `ocudocket_io.next_expiring:instance_answer` through `Rules.Bridge` on a real instance, then the HTTP answer for every `expected/` case equals that case and validates (`ci/tier2/lots.test.sh`).
- Given no minimum days and a context whose `minimum-days` setting is 14, when `Lots.Answer` runs, then it uses 21 and states `currentSetting` 14, and the instance's settings are unchanged.
- Given the README part, when the README check (`test_readme_lots`) and `ci/tier2/lots.test.sh` run, then the boundary products, parts, units and reasons equal `expected/` and the dataset's names, and the README command, run against the tier's fresh stack, returns the `expected/` answer with the README's sentence.

### Review Findings

Code review 2026-12-03 (full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; none failed). 46 raw findings: 28 grouped into 13 entries (high 1, medium 3, low 9; 11 patched and verified, 2 deferred to the ledger), 18 rejected (appendix).

- [x] [Review][Patch] (high, Rule 6: AD-22 "a test names a state, not its sentence, except for wording marked Fixed" and the Catalogs convention "Tests pin word for word only Fixed strings"; fix-risk low: test-only; in-story; clear; precedent Stories 1.6 and 1.8) Three tests write the non-Fixed `lots.next-expiring.*` sentences out word for word: `LotsTest` (the literal none sentence and two "Lot of " / "No lot qualifies." fragment checks), `ci/tier2/lots.test.sh` `sentence_of`, and `test_readme_lots` (which also wrote units with `%d`, no thousands separator). Build the expected sentence from the catalog entry (`ci/catalogs.py` in Python, `Renderer` keys in ObjectScript) with figures and dates the test writes itself — blind+edge+acceptance [src/OcuDocket/Test/Api/LotsTest.cls:147,164,191; ci/tier2/lots.test.sh:151; python/tests/test_readme_lots.py:131]
- [x] [Review][Patch] (medium; fix-risk low; in-story; clear) A non-whole quantity raises only for the lots the answer lists: a qualifying lot of the part that is not the earliest is accepted with its fraction, against the matrix row "Bad data" and the adapter's docstring. Check every lot of the part before answering — blind (and the QA report) [python/ocudocket_io/next_expiring.py:74]
- [x] [Review][Patch] (medium; fix-risk low; in-story; clear) The singular "1 unit" form (Design Note 7) is never compared with a sentence the product's own `Sentence` path did not build: no `expected/` lot holds 1 unit and `LotsTest.FoundSentence` mirrors the product's keys. Add a LotsTest test with a 1-unit lot whose units text is written by the test — verification-gap [src/OcuDocket/Api/Lots.cls:57]
- [x] [Review][Patch] (low) The two QA tests that add a lot remove a leftover only after reading their baseline, so a lot left by an aborted run fails them (and, for the fraction test, is never removed) — edge+blind [src/OcuDocket/Test/Api/LotsTest.cls:215,251]
- [x] [Review][Patch] (low) README figures in prose not all pinned: the second "21" has no `expected:` marker; the rule sentence's "January 1, 2027" and "Three lots of the supplied data do" are not checked — acceptance+blind [docs/readme/52-lots.md:21,26]
- [x] [Review][Patch] (low) The QA test's docstring states a figure ("one empty lot") and names its stage ("Tier 1 (QA)", Rule 14) — acceptance [python/tests/test_next_expiring_empty_lots.py:1]
- [x] [Review][Patch] (low) The QA test calls the engine's private `stock._day` (and `fromordinal` on an instance), which Design Note 1 avoids for another owner's private helper — acceptance+blind [python/tests/test_next_expiring_empty_lots.py:47]
- [x] [Review][Patch] (low) `TestASettingOfFourteenIsStatedAndNeverUsed` asserts a literal 21 where the found case's minimum days figure is at hand — acceptance [src/OcuDocket/Test/Api/LotsTest.cls:173]
- [x] [Review][Patch] (low) AC 4's "settings unchanged" check discards both `ReadSettings` statuses, so two failed reads compare `{}` with `{}` — verification-gap [src/OcuDocket/Test/Api/LotsTest.cls:170,178]
- [x] [Review][Patch] (low, Rule 13) `lots.test.sh` (b) runs the README command even when it names no `localhost:52773`, so a changed port would call port 52773, which is another instance on the host — edge [ci/tier2/lots.test.sh:209]
- [x] [Review][Patch] (low) Layout and wording nits: the method name "...FractionOfAnUnit...", a double blank line, and doc comment lines of 200+ characters in `LotsTest` and `StepOneAreasTest` — blind [src/OcuDocket/Test/Api/LotsTest.cls:4,208,246; src/OcuDocket/Test/Api/StepOneAreasTest.cls:4]
- [x] [Review][Defer] (medium; fix-risk med; out-of-footprint) An `asOf` before 1840-12-31 answers 500 `internal` whenever a lot qualifies: `Lots.Sentence` formats the as-of date, and `Formatter.Date` (through `Config.IsDate`, `$ZDateH` with its default minimum) refuses it. Measured on slot D: `Formatter.Date("1800-01-01")` refuses, `$ZDateH` refuses every date before 1840-12-31 (the 500 is inferred from the router's mapping). The spec's "Any real date is accepted", AD-5 and the README's "accepts any date" do not hold there. The fix is in Epic 1's `Formatter`/`Config` (AD-23: only the owner edits) or a spec and README change (U-55, veto) — blind+edge+acceptance [src/OcuDocket/Api/Lots.cls:59] — deferred: DW-137 escalated, owner=burndown (decision sheet)
- [x] [Review][Defer] (low; not a two-way door) An `asOf` in 9999-12-11..9999-12-31 with no `minimumDays` answers `invalid-minimum-days` while the README says "it accepts any date" (the lead's question). The code is Design Note 11's choice and the nearest of `codes.json`'s four; the over-claim is the README's, whose wording is ruled (U-55) — own [docs/readme/52-lots.md:19] — deferred: DW-138 wontfix-accepted, reopen_if DW-137's decision rewords that bullet

Rejected:
- `false` Tests formatting figures in Python break "Never: format a figure outside Formatter": that line binds product output; a test's own oracle is not product text (acceptance).
- `false` AC 1's sentence clause and AC 4's settings clause have no mutation line: Rule 19 asks one per AC and both ACs have one (verification-gap). New lines are written below for the tests this review changed.
- `low` A malformed as-of date in the context answers `invalid-minimum-days`: `Context.Load` reads the install's validated as-of date; the fix adds a guard (acceptance).
- `low` `LotsTest` assumes `skippedLots[0]` is the empty lot: it is compared with the figure, so another order fails loudly (acceptance).
- `low` `LotsTest` compares only part of the found case: tier 2 (c) compares every field through the same `Answer` over HTTP; the fix adds a loop (acceptance).
- `low` The QA file is missing from the footprint lists: the fix edits the spec's lead notes; reported to the lead in the review's Decisions instead (acceptance).
- `low` The found case relies on the install's as-of date and minimum days setting: a fresh tier stack holds the owner-fixed values by construction, and a mismatch prints `asOf` first; the fix adds a precondition block (verification-gap, edge).
- `low` Another part's row with no expiry answers `internal` for every part: spec-bound (Task step 2 reads the whole table) and the engine's reader refuses such a row for every figure; triaged before (edge).
- `low` A minimum days setting of 4,300+ digits fails `int()`: the setting is written by the install and the settings command (edge).
- `low` The inventory's JSON could pass the 3.6 MB string limit: it needs about 10,000 rows; the fix changes the spec's query (edge).
- `low` A negative quantity is listed as `empty` with negative units: that is the engine's rule (`units <= 0`, contended), integer units are contract-valid, and the data holds none (edge).
- `low` The README curl has no time limit: it needs a stalled server on a fresh stack; the fix adds deadline machinery (edge).
- `low` A failed step-list restore in cleanup is not reported: the same helper as `step-one.test.sh`, on a stack torn down after the scripts; the fix adds checks (edge).
- `low` The timestamp test's flattened times could reorder same-day lots: it would fail loudly, and the found part has none (edge).
- `low` A second `found` case in another as-of file breaks `found_part`: it fails loudly, and only one exists (edge).
- `low` The commit message says every answer is compared with `expected/`: a commit message is history; the literals it points at are patched above (edge).
- `low` `SETTING = "minimum-days"` repeats `OcuDocket.Ops.MinimumDaysSetting.Key`: the key is pinned by `ContextTest` and the declaration, and the fix adds a parameter across the bridge (blind).

Grouped, not rejected: the pre-1841 date (acceptance, edge, blind, with blind's note that `Answer`'s doc comment says `internal` while the `Formatter` refusal escapes uncoded and the router answers `internal`) is DW-137; the pre-clean order (edge x2, blind), the README pins (acceptance, blind x3), the QA file's nits and the layout nits are their patch entries; the QA fraction report and blind's docstring point are the whole-number patch; the lead's 9999 question is DW-138.

## Spec Change Log

## Review Triage Log

### 2026-12-03 — Review pass
- verdicts: 23 findings — high 0, medium 1, low 22, false 0, maybe-false 0
- findings:
  - `[low]` `[reject]` Blind: Auto Run Result still says ready-for-dev — finalize rewrites it.
  - `[low]` `[reject]` Blind: mutation record skips decisions 11, 12, 14 — Rule 19 is per AC; each AC has a line.
  - `[low]` `[reject]` Blind: default-days overflow not pinned over HTTP — the adapter test pins it and tier 2 (d) pins the overflow refusal; fix is another case, not worth it.
  - `[low]` `[reject]` Blind and Edge: `_setting` `int()` on a 4,300-digit setting — the owner's install writes the setting; theoretical.
  - `[low]` `[reject]` Blind and Edge: README "accepts any date" is refused for 9999-12-11 to 9999-12-31 with no minimumDays — real only in the last 21 days of the calendar; item 9's text is ruled kept (U-55). wontfix-accepted, reopen_if a date in that range is asked for.
  - `[low]` `[reject]` Blind: README wording of `lot.uid` — item 9 text, ruled kept (U-55).
  - `[low]` `[reject]` Blind and Edge: the whole inventory is read per request, and one bad row of another part answers internal — the spec's Code Map and matrix (bad data answers internal) fix this.
  - `[medium]` `[patch]` Blind and Verification-gap: LotsTest builds the expected sentence with the product's own formatter, and tier 2 (c) checked only a non-empty sentence, so the `none` sentence (matrix row 3) was unpinned — `ci/tier2/lots.test.sh` compare now checks every case's sentence against a sentence written out in its own reader. Mutation recorded; red observed on a stack.
  - `[low]` `[patch]` Verification-gap: README's "21" bullet, the as-of date and the minimum days in the boundary paragraph unpinned (markers skipped while step 1 is off) — `test_the_stated_minimum_days_and_as_of_date_are_the_cases` added; mutation recorded.
  - `[low]` `[reject]` Blind: tier 1 hard-codes the two as-of dates while tier 2 discovers them — both read `expected/`; a new date needs one list entry.
  - `[low]` `[reject]` Blind: `NotBuiltPaths` repeats paths of `Cases()` — a list in a test; drift shows as a red dispatch test.
  - `[low]` `[reject]` Verification-gap: no mutation lines for `%EXACT`, the 400 statuses, step-one 200 branch — covered by the AC-level Errors mutation; Rule 19 is per AC.
  - `[low]` `[reject]` Verification-gap: `settings unchanged` assertion cannot fail — it restates AC 4 and the preceding assertions do the pinning; harmless.
  - `[low]` `[reject]` Verification-gap: contract refusal test uses `assertNotEqual(..., [])` — the field-by-field and the A-4 validation tests name the reason.
  - `[low]` `[reject]` Verification-gap: tier 1 needs the host dataset cache — it fails loudly with the fetch command.
  - `[low]` `[reject]` Verification-gap: `canonical()` regroups skipped lots — order within each reason is checked; order across reasons is the engine's grouping.
  - `[low]` `[reject]` Verification-gap: the NULL path is covered in tier 1 only through `None` — tier 2 runs every case through the real SQL path.
  - `[low]` `[reject]` Edge: overflow blamed on `invalid-minimum-days` for a caller who sent no days — Design Note 11.
  - `[low]` `[reject]` Edge: an empty `asOf=` or `minimumDays=` reads as absent — the spec defines "" as absent.
  - `[low]` `[reject]` Edge: repeated query parameters take the first — theoretical for this call.
  - `[low]` `[reject]` Edge: `NOT IN` with a NULL productId in the test's product search — the column is never NULL in the supplied data; theoretical.
  - `[low]` `[reject]` Edge: the script's scratch folder is not removed — it sits under the caller's TMPDIR, and Rule 22 forbids a computed removal.
  - `[low]` `[reject]` Edge: the same case name in two as-of files — theoretical; the script then reports a clear mismatch.
  - Intent Alignment (descriptive, no findings): the default or release install answers 404 until step 1 is on (Design Notes "For the lead" (a)); `currentSetting` only with no days given (item 6); the overflow refusal (item 11). All stated in the spec.

## Design Notes

**Governing ADs:**
- AD-1: the bridge, and the pure core
- AD-2: the area class, the catalog class, the README part and the tests are found by convention
- AD-3: one context per request, and this call may use any as-of date
- AD-4: one engine function
- AD-5: the call takes any date
- AD-14: the contract, the envelope, the error shape and camelCase
- AD-15: the server writes every sentence through `Text`
- AD-16: HTTP Basic for the README example, and the bare 401
- AD-21: expected answers live only in `expected/`
- AD-22: the tiers
- AD-23: `release/steps` is not edited, and tests switch step 1 on through the instance's step list

**Consumes:**
- `next_expiring_lot` and `REASON_NAMES` (Stories 2.1 and 2.10)
- `contract/lots.json` and `codes.json` (Story 2.4)
- `OcuDocket.Text.Calls` (Story 2.4)
- the `expected/` files (Stories 2.1 and 2.10)
- `Rules.Bridge` and the tables reader (Stories 1.10 and 2.2)
- `Area`, `Router`, `Envelope`, `ErrorWriter` and `Context` (Stories 1.2 and 1.12)
- `ci/contract.py validate` and `ci/tier.sh` (Story 1.15)

**Consumed-by:**
- Story 6.2: task check 2 runs this call and shows `sentence` and the raw JSON with `lot.uid`. It reuses the README part.
- Epic 4: the task-check mark class compares a Lots row with `expected/`.
- The MCP server, which calls the API through the generated client.

The Integration AC is above.

**Decided in-stage:**
1. *The mapping lives in a new `ocudocket_io` module.* Not in the engine, which is contended, and which Epic 23 calls unmapped. Not in ObjectScript: tier 1 has no instance. `ocudocket_io` is the only target the bridge allows that is not contended. It reuses `REASON_NAMES` (Rule 2), and the unit conversion repeats the three-line whole-number check of the private `figures._count`, because that helper belongs to another owner's module.
2. *The rows are read by `Lots` with `%ExecDirectNoPriv`* (Story 1.12's precedent for `sam`; no grant, U-9 holds). `iris.sql.exec` in the API process is expected to fail on SQL privileges (inference). The rows cross as text and are converted through `tables.COLUMNS`. `SELECT *` keeps the instance's column names in Python only.
3. *Unknown part means no `SC_Data.Product` row with exactly that uid* (from the `codes.json` definition). A product with no lots answers no lot with zero counts: the dataset has 24 products and 16 with lots.
4. *Errors are checked in the order unknown-part, invalid-date, invalid-minimum-days.* Dates are strict `YYYY-MM-DD` (Python 3.12's `fromisoformat` alone would accept `20261211`). The only cutoff limit is the engine's own.
5. *Non-whole units answer `internal`*, never rounded (Story 2.4 review note).
6. *`currentSetting` is present only when it is meaningful*: no days given, and the setting is a whole number other than 21.
7. *"Lot of 1 unit".* Units go through `Formatter.Count` with catalog nouns. The 10-unit sentence equals EXPERIENCE's word for word.
8. *Parameter names come from `Calls`*, and the payload keys come from the adapter, held to the contract by validation.
9. *The README is `docs/readme/52-lots.md`* (after 40-ipm, leaving 50/51 and 53 for the other task areas). Proposed text, a veto item for the lead (public text beyond the UX strings), plain and claiming only what the product does:
   - The heading is "Task 2: the next-expiring-lot API".
   - The opening paragraph: "`GET /ocudocket/api/v1/lots/next-expiring` answers with the lot of a part that expires next and can still ship. It skips expired lots, lots too soon to ship and empty lots. The call needs the account the install creates. This command asks for Candy Canes (12 ct), part `PART001`:"
   - Then `<!-- ci-run: api-next-expiring -->` and an `sh` block: `curl -s -u sam:ocudocket "http://localhost:52773/ocudocket/api/v1/lots/next-expiring?part=PART001"`.
   - The port line follows 30-api's wording.
   - "Its `data` gives the lot (`lot.uid` is the product's identifier of the inventory row, with `lot.units` and `lot.expiry`), the as-of date and the minimum days used, the cutoff, every lot it skipped with the reason, and this sentence:" Then a `text` block with the found sentence.
   - Bullets:
     - "With no `asOf` (YYYY-MM-DD) the call uses the install's as-of date, and it accepts any date."
     - "With no `minimumDays` it always uses 21, as the contest states the rule. When the current minimum days setting is not 21, the answer also states it in `currentSetting`."
     - "When no lot qualifies, `lot` is null and the sentence gives how many lots were skipped as expired, as too soon to ship and as empty."
     - "Opened by itself in a browser, the address is refused with status 401, because the call needs the account."
     - "An unknown part, a date that is not YYYY-MM-DD and a minimum days that is not a whole number of 0 or more get `{code, message}` with `unknown-part`, `invalid-date` or `invalid-minimum-days`."
   - The boundary example: "With the as-of date December 11, 2026 and the minimum days 21, the cutoff is January 1, 2027. A lot ships only if it expires after the cutoff, so a lot that expires on January 1, 2027 is too soon to ship. Three lots of the supplied data do:"
   - The table has the columns `Product | Part | Units | Expires | Left out because`. Its rows: Gingerbread Cookies (10 ct), `PART004`, 70; Milk Chocolate Truffles (12 ct), `PART007`, 2,900; Honey Roasted Cashews (8 oz), `PART011`, 410. Each expires January 1, 2027, and each is left out as too soon to ship. Each units cell carries its `expected:` marker.
10. *The README command runs in tier 2* (`ci/tier2/lots.test.sh`), not in the install tier. `release/steps` holds only `0`, and AD-23 forbids editing it, so a release-tree install would answer 404. The tier's stack is fresh, and step 1 is switched on through the step list, as `step-one.test.sh` does. Product names live only in the dataset, which `ci/readme.py` cannot read, so the README's names are checked in tier 1 with the dataset cache.

11. *The default days can overflow too.* An `asOf` of 9999-12-31 with no `minimumDays` would take the cutoff of the default 21 days past the last date, so the adapter checks the cutoff for the days it will use and answers `invalid-minimum-days` rather than `internal`.
12. *A NULL column crosses the bridge as JSON null, an empty text as null too.* ODBC select mode gives no different value for the two, and the tables reader turns both into the CSV reader's empty cell, so a lot with no expiry or no quantity is refused the same way as in the engine's own reader.
13. *The `Lots` helpers are `Private` class methods* (`Named`, `Sentence`, `IsProduct`, `InventoryRows`); `Answer` is the one public seam the tests call. `LotsTest` adds one test of its own (a date after every expiry answers the none sentence) beside the four the spec lists.
14. *`ci/tier2/lots.test.sh` reads the cases from the `step-1-engine.json` files of every as-of date under `expected/supplied/`* and calls the found case with no date and no days, every other case with its own, so a new case in those files is checked with no edit.

**For the lead:**
- (a) `release/steps` holds only `0`, and `ci/release-tree.sh` assembles every README part. Until a release switches step 1 on (owner-only), the task 2 command in a release README answers 404. This is the same for every step 1 epic. Nothing here edits it.
- (b) Three shared test files owned by Epic 2 change: `StepOneAreasTest.cls`, `ci/tier2/step-one.test.sh` and `ci/tests/contract-step-one.test.sh`. Epic 3, which fills Kpi, probably edits the same lines, so expect a merge conflict.
- (c) `footprint_extensions`: `python/ocudocket_io/next_expiring.py`, `python/tests/test_next_expiring_answer.py`, `python/tests/test_readme_lots.py`, and those three test files.
- (d) Item 2 is listed for classification: it follows Story 1.12's privilege-free read, and grants nothing.
- (e) A-4 is addressed by the Tasks and the second AC.

**Lead rulings at spec validation (2026-12-04, unattended, veto window, kept):** item 9's README wording as written (U-55); item 2's no-privilege read as written (U-56). Build them as planned; the owner may reverse either later.

## Verification

Shared surfaces:
- the not-built expectations in `StepOneAreasTest`, `ci/tier2/step-one.test.sh` and `ci/tests/contract-step-one.test.sh`
- the catalog prefixes (a new `lots`)
- the assembled README (a new part)

Every test added or changed passes on a fresh environment, in either order. Destructive and tier 2 checks run only on a throwaway `ci/stack.sh` stack (tier.sh starts and removes its own), never on slot D.

**Commands:** (`$SCRATCH` is the stage's session scratchpad; every command runs from the worktree root.)
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 python3.12 -I -B -m unittest discover -s tests -t . -p 'test_next_expiring_answer.py'` -- expected: OK.
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 python3.12 -I -B -m unittest discover -s tests -t . -p 'test_readme_lots.py'` -- expected: OK.
- (loop) `python3 -I ci/catalogs.py check && python3 -I ci/readme.py check && python3 -I ci/contract.py check` -- expected: no FAIL.
- (loop) `TMPDIR="$SCRATCH" bash ci/tests/contract-step-one.test.sh` -- expected: all PASS.
- (loop) Slot D compile only: `iris_server_info` (`server: "ocudocket-slot-d"`) reports 2026.1 on port 1963. Then `iris_doc_load` of `src/OcuDocket/**/*.cls` and `iris_doc_compile` of `OcuDocket.Api.Lots`, `OcuDocket.Text.Lots`, `OcuDocket.Test.Api.LotsTest` and `OcuDocket.Test.Api.StepOneAreasTest`, all with `namespace: "SC"` -- expected: compile clean. No test runs on the slot.
- (loop) `TMPDIR="$SCRATCH" bash ci/tier.sh 2 > "$SCRATCH"/tier2.log 2>&1; echo rc=$?` -- expected: rc=0. LotsTest's methods run equal its `Test` methods. `lots_fails=0` and `step_one_fails=0`. If the harness moves the run to the background, wait for it.
- (once) `bash ci/static-checks.sh` -- expected: no FAIL.
- (once) `TMPDIR="$SCRATCH" bash ci/tests/python-unit.test.sh` -- expected: all tier 1 Python tests OK.
- (once) Each of `ci/tests/readme.test.sh`, `catalogs.test.sh`, `signature.test.sh`, `static-checks.test.sh`, `release-tree.test.sh`, `layers.test.sh` and `tier-checks.test.sh`, each in its own call with `TMPDIR="$SCRATCH"` -- expected: all PASS.

Mutations (Rule 19), applied, observed red and reverted:
- AC1: drop `uid` from the mapped lot. Expect `lots.test.sh` (b) and `test_next_expiring_answer` to go red.
- A-4: map `tooSoon` to `tooSoon`. Expect the contract validation in `test_next_expiring_answer` to go red.
- Integration: make `instance_answer` ignore the given `as_of`. Expect the `none` case in `lots.test.sh` (c) to go red.
- currentSetting: never set it. Expect the 14-day check in `LotsTest` to go red.
- README: change the 70 in the table to 71. Expect `test_readme_lots` to go red. Change one word of the README sentence. Expect `lots.test.sh` (b) to go red.
- Errors: skip the Product check. Expect `lots.test.sh` (d) to go red on `PART999`.
- 401: the platform answers it, so there is no product code to mutate. Give the test's bare call credentials, and expect `lots.test.sh` (a) to go red.

Mutation record (Rule 19), each applied, observed red and reverted to a byte-identical tree:
- mutation: AC1, `_lot` without `uid` -> `test_next_expiring_answer` (field-by-field and contract validation, five cases) red; on a stack `ci/tier2/lots.test.sh` (b) and (c) red.
- mutation: A-4, `reason` left as the engine's `tooSoon` -> `test_next_expiring_answer` `test_every_case_validates_against_the_contract` and the field-by-field test red for every case with a too-soon lot.
- mutation: Integration, `instance_answer` passing no `as_of` -> `ci/tier2/lots.test.sh` (c) `none` red (and `LotsTest` `TestADateAfterEveryExpiryAnswersNoLotWithTheNoneSentence`).
- mutation: currentSetting, `_setting` always `None` -> `LotsTest` `TestASettingOfFourteenIsStatedAndNeverUsed` ("the setting is stated") red; `test_next_expiring_answer` `CurrentSetting` red.
- mutation: README, 70 changed to 71 -> `test_readme_lots` `test_each_row_is_the_cases_part_product_units_expiry_and_reason` red; "expires" changed to "expiring" in the sentence block -> `ci/tier2/lots.test.sh` (b) red.
- mutation: Errors, `Answer` without the Product check -> `ci/tier2/lots.test.sh` (d) red on `PART999` and `part001`.
- mutation: 401, the bare call given credentials -> `ci/tier2/lots.test.sh` (a) red.
- mutation: sentence, `Lots.Sentence` swaps the expired and too-soon counts -> `ci/tier2/lots.test.sh` (c) `none` red (the script fills the Lots catalog's entry with figures and dates it writes itself) and `LotsTest` red.
- mutation: README figures, "it always uses 21" changed to 14 -> `test_readme_lots` `test_the_stated_minimum_days_and_as_of_date_are_the_cases` red.
- mutation: Lots route `/` answers `NotBuilt`, and `/task-check` answers a method of its own -> `ci/tests/contract-step-one.test.sh` pins "Lots answers / with a method of its own" and "Lots answers /task-check with NotBuilt" red.

QA stage (2026-12-03). Each AC and matrix row has a pinning test whose red was observed again on this tree (tier 1 locally, tier 2 on a throwaway `ci/stack.sh` stack, torn down). Gaps filled: the quantity-0 lot that would expire first, the fraction-of-a-unit lot answered `internal` on an instance, and the order of the checks (part before date before days).
- (QA) `python/tests/test_next_expiring_empty_lots.py` (new, tier 1); `src/OcuDocket/Test/Api/LotsTest.cls` (three tests added: `TestAnEmptyLotThatWouldExpireFirstIsNeverReturned`, `TestALotWithAFractionOfAUnitAnswersInternalAndIsNeverRounded`, `TestAnUnknownPartIsRefusedBeforeABadDateOrBadDays`; the first two add and remove a lot through `Product.DataApi`).
- mutation: AC1, `_lot` without `uid` -> `test_next_expiring_answer` field-by-field and contract validation red (10 failures, 2 errors).
- mutation: A-4, `reason` left as the engine's `tooSoon` -> `test_next_expiring_answer` field-by-field, contract validation and the cutoff test red (13 failures).
- mutation: Integration, `instance_answer` passing no `as_of` -> `ci/tier2/lots.test.sh` (c) `none` and (d) bad-date rows red (4 FAIL lines).
- mutation: currentSetting, `setting = None` -> `test_next_expiring_answer` `CurrentSetting` red.
- mutation: README, 70 changed to 71 -> `test_readme_lots` red; "expires" changed to "expiring" in the sentence block -> `ci/tier2/lots.test.sh` (b) red.
- mutation: Errors, `Answer` without the Product check -> `LotsTest` `TestAnUnknownPartAnInvalidDateAndInvalidDaysThrowTheirCodes` and `TestAnUnknownPartIsRefusedBeforeABadDateOrBadDays` red.
- mutation: 401, the bare call given credentials -> `ci/tier2/lots.test.sh` (a) red.
- mutation: empty lot (QA), `_units` returns at least 1 -> `test_next_expiring_empty_lots` (three subtests) and `LotsTest` `TestAnEmptyLotThatWouldExpireFirstIsNeverReturned` red.
- mutation: bad data (QA), `_units` no longer refuses a fraction -> `LotsTest` `TestALotWithAFractionOfAUnitAnswersInternalAndIsNeverRounded` red.

Code review (2026-12-03). Tier 1 locally; tier 2 on a throwaway `ci/stack.sh` stack (`ocd-epic-6-cr61`, torn down), each ObjectScript mutation loaded into the stack's class only and the original loaded back (the working tree was never changed for them); every tier 1 mutation reverted to a byte-identical file.
- mutation: bad data (review), the check of every lot of the part removed from `answer` -> `test_next_expiring_answer` `test_a_fraction_on_a_lot_the_answer_does_not_list_is_refused_too` red.
- mutation: sentence (review, catalog-based oracles), `Lots.Sentence` swaps the expired and too-soon counts -> `ci/tier2/lots.test.sh` (c) `none` red and `LotsTest` `TestADateAfterEveryExpiryAnswersNoLotWithTheNoneSentence` red.
- mutation: AC1 sentence (review), `Lots.Sentence` swaps the expiry and the as-of date of the found form -> `ci/tier2/lots.test.sh` (b) and (c) `found`, `cutoff-1..3` red.
- mutation: singular (review), `Lots.Sentence` passes the plural noun for one unit -> `LotsTest` `TestALotOfOneUnitIsCountedInTheSingular` red.
- mutation: README (review), the sentence block's expiry changed to January 15, 2028 -> `test_readme_lots` `test_the_sentence_block_states_the_found_units_and_dates` red; the rule sentence's "January 1, 2027" changed to January 2 -> `test_the_stated_cutoff_is_the_cases_cutoff` red.
- After the patches: tier 1 279 tests OK; `static-checks.sh`, `catalogs.py`, `readme.py`, `contract.py`, `layers.py`, `contract-step-one.test.sh` and `readme.test.sh` clean; slot D compile of `LotsTest` and `StepOneAreasTest` clean; on the stack `LotsTest` 9 of 9 (twice), `StepOneAreasTest` 6 of 6, `lots.test.sh` `lots_fails=0`.

## Auto Run Result

Status: done
Blocking condition: none

Summary: `GET /ocudocket/api/v1/lots/next-expiring` answers the contract's envelope with the lot or the reason none qualifies. The adapter `ocudocket_io.next_expiring` validates the request values and maps the engine's answer (reason names, `part` at top level, integer units, `currentSetting`). `OcuDocket.Api.Lots` checks the part, reads the inventory without a SQL grant, calls the adapter through `Rules.Bridge` and renders the sentence from the new `Lots` catalog. The README part `52-lots.md` shows the command and the boundary example. Embedded Python and the no-privilege read were measured working as `sam` on a throwaway stack.

Files changed:
- `python/ocudocket_io/next_expiring.py` (new): the one engine-to-contract mapping.
- `src/OcuDocket/Text/Lots.cls` (new): the four `lots.next-expiring.*` entries.
- `src/OcuDocket/Api/Lots.cls`: the route `/`, `Answer`, the sentence, the part check and the row read.
- `docs/readme/52-lots.md` (new): the task 2 README part.
- `python/tests/test_next_expiring_answer.py`, `python/tests/test_readme_lots.py` (new): tier 1.
- `src/OcuDocket/Test/Api/LotsTest.cls`, `ci/tier2/lots.test.sh` (new): tier 2.
- `src/OcuDocket/Test/Api/StepOneAreasTest.cls`, `ci/tier2/step-one.test.sh`, `ci/tests/contract-step-one.test.sh`: the shared not-built surfaces.

Footprint extensions: `python/ocudocket_io/next_expiring.py`, `python/tests/test_next_expiring_answer.py`, `python/tests/test_readme_lots.py`, `src/OcuDocket/Test/Api/StepOneAreasTest.cls`, `ci/tier2/step-one.test.sh`, `ci/tests/contract-step-one.test.sh`, `ci/tier2/lots.test.sh`.

Review findings: 23 findings across four layers. Patches applied: 2 (one medium: the `none` sentence was unpinned, now checked against a sentence written in the script's own reader; one low: README figures now pinned in tier 1). Deferred: 0. Rejected: every other finding, each with its reason in the Review Triage Log.

Follow-up review recommended: false (one medium and one low patched, both with a recorded mutation and a green re-run).

Verification performed: both new tier 1 files OK (27 and 6 tests); `ci/tests/python-unit.test.sh` OK (275 tests); `catalogs.py`, `readme.py` (5 skipped while step 1 is off) and `contract.py` clean; `ci/static-checks.sh` clean; `contract-step-one`, `readme`, `catalogs`, `signature`, `static-checks`, `release-tree`, `layers` and `tier-checks` test scripts all PASS; slot D compile of the four classes clean (no test ran on the slot); `ci/tier.sh 2` rc=0 with 40 classes, 313 methods, 3 scripts, `lots_fails=0`, `step_one_fails=0`. The sentence mutation was run on a fresh tier 2 stack: `lots.test.sh` (c) `none` and `LotsTest` went red, the file was restored and the tree is byte-identical.

Residual risks: a release install answers 404 on this call until step 1 is switched on (owner-only, `release/steps`). Merge conflicts are likely with Epic 3 in the three shared test files. The README says the call accepts any date, but a date in the last 21 days of the calendar with no `minimumDays` answers `invalid-minimum-days` (Design Note 11).
