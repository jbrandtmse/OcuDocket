---
title: 'Name each part by its dataset name in short today'
type: 'bugfix'
created: '2026-12-12'
status: 'done'
review_loop_iteration: 0
baseline_revision: '521e1aa8e78f5cc0495bc2689aae78c8ec086331'
baseline_commit: '521e1aa8e78f5cc0495bc2689aae78c8ec086331'
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** Short today names a part in its own words ("candy cane", "bag of peppermint bark", "Revenue per candy cane") while order short parts uses the dataset's name with its unit ("Candy Canes (12 ct)", U-201/U-206). One unit of Candy Canes (12 ct) is a 12-count pack, so "per candy cane" misstates the unit (DW-625).

**Approach:** Rewrite the short today catalog `OcuDocket.Text.ShortToday` so every part's `.one` and `.many` equal order short parts' (the dataset name exactly, units included, no case change, the plural ending only on the four singular count nouns), its title, its two pack list headings (U-196) and every by-revenue sentence take those words, reworded to read as plain English ("per unit of Candy Canes (12 ct)"); update the README part and the tests; keep two catalogs and add a tier 1 test that both kinds name every part the same way (owner answer U-208, U-206).

## Boundaries & Constraints

**Always:**
- Words are the dataset's `Name` of the part (`SC_Data.Product`), exactly as `OcuDocket.Text.OrderShortParts` already holds them (`.one`/`.many`, lines 83-162). `short-today.<part>.one` = that kind's `.one`; `.many` = that kind's `.many` (plural ending only on PART005, PART006, PART013, PART016).
- Every short today sentence that names a part reads as plain English with the unit-bearing name in it; new public text is recorded under Design Notes as veto items (US spelling, claims only what holds).
- Figures stay put: `expected/` is byte-identical (`git diff --exit-code -- expected/`), every README marker keeps its figure, and no rules-core quantity changes. A moved NUMBER is a HALT `blocked` with the old and new values.
- Two catalogs stay (Design Notes: why one helper is not possible); the cross-check test fails when any part's words differ between the two kinds.

**Never:**
- No edit to `contract/`, `OcuDocket.Api`, `web/` (including screen test fixtures), `Flow/Shape.cls`, `Text/PackList.cls`, `python/ocudocket/items.py`, `python/ocudocket/engine/**` (AD-28: a kind change adds nothing there).
- No edit to held files: `src/OcuDocket/Test/Flow/ShortTodayListTest.cls`, `ShortTodayPlanTest.cls` (Epic 25), `web/src/styles/print.css`, `ci/readme.py`, `python/tests/test_reference_figures.py`, `FigureGateTest.cls`, planning artifacts. Their needed edits are grant or planning items below.
- No change to option ids, product numbers, labels, params, the item shape, the kind's Python module behavior or any figure. No new `expected/` file.
- Do not fix the "Other text (not fixed)" list in Design Notes.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Friday item (DW-625) | supplied, as-of 2026-12-11, PART001 short | title "Candy Canes (12 ct) are short today"; by-revenue name "Pack by revenue per unit of Candy Canes (12 ct)"; short "Pack first the orders that earn the most per unit of Candy Canes (12 ct): 131 lines ship, 8 wait"; result "You chose to pack first the orders that earn the most per unit of Candy Canes (12 ct). The pack list is recorded: 131 lines ship, 8 wait. 1 shipment is marked as chased."; fact.stock starts "Stock of Candy Canes (12 ct): " | none |
| Pack list headings (U-196) | plan of by-revenue as of 2026-12-11, entry rendered by `PackList.Rendered` | served `columns.units` "Candy Canes (12 ct) needed", `columns.revenuePerUnit` "Revenue per unit of Candy Canes (12 ct)" (screen and print show the served text) | none |
| Every part of the dataset | each of the 16 parts | `.one`/`.many` equal order short parts'; `.needed` = `.many` + " needed" (= order short parts' `.need`); `.per-unit` = "Revenue per unit of " + `.one`; `.title` = `.many` + " is short today" (PART002, PART009) or " are short today"; by-revenue name at most 64 characters | none |
| Words differ between kinds | a mutation changes one part's `.one`, `.many` or `.needed` in either catalog | the cross-check test fails naming the part and the key | test red |
| Part with no words | uid "PART999" or "PART 999" | unchanged fallbacks: title "A part is short today", part/parts `unit.one`/`unit.many`, headings "Units needed"/"Revenue per unit" | never a raw key |
| Figures | supplied, 2026-12-11 and 2026-12-14 | every figure of `expected/supplied/<date>/short-today.json` and every README marker unchanged | HALT `blocked` on a moved number |

</intent-contract>

## Code Map

- `src/OcuDocket/Text/ShortToday.cls` -- the catalog. Class doc (:1-11) describes the part words (update: the words are the dataset's names, as `OrderShortParts`). By-revenue keys (:31-37) say "per {part}". Part keys (:63-142): 16 parts x `title`, `one`, `many`, `needed`, `per-unit`. Footprint extension (not in the epic list, not held).
- `src/OcuDocket/Text/OrderShortParts.cls:83-162` -- READ ONLY: the ruled names (`.one`, `.many`, `.need` = `.many` + " needed").
- `python/ocudocket/kinds/short_today.py` -- READ ONLY (no change needed): `_words` (:79-86) passes `title`/`part` (.one)/`parts` (.many) keys; `_headings` (:292-299) the `{key, fallback}` pack list headings `<part>.needed`, `<part>.per-unit`. `{part}` is used only in by-revenue texts; `{parts}` in `fact.stock`, `fact.on-the-way`.
- `python/ocudocket/items.py:224-229` `_Check.key` and `src/OcuDocket/Flow/Shape.cls:809-813` `Say` -- READ ONLY: an item names only keys of its own kind (the reason one shared word source is not possible).
- `src/OcuDocket/Flow/Shape.cls:879-890` -- READ ONLY: a `.one`/`.many` key the catalog lacks renders `<kind>.unit.one|many`.
- `src/OcuDocket/Text/PackList.cls:7-10` -- READ ONLY: headings `{key, fallback}` rendered once when the log entry is built; the screen and print show the served text (no web change).
- `python/tests/test_short_today_catalog.py` -- tier 1, not held. Pins old words at :138, :142, :150, :157, :166, :171, :193-197 (heading rule `words[1][0].upper()+... " needed"`, `"Revenue per " + words[0]`), :246-264 (title/words per part).
- `python/tests/test_order_short_parts_catalog.py:35-66, :351-368` -- READ (reuse, do not change): `parts_of_the_dataset`, `name_of`, `plural`, `part_keys`, the U-206 name test and its singular list.
- `python/tests/test_readme_short_today.py:84-98` -- pinned README phrases ("(recommended)" stays).
- `docs/readme/38-short-today.md` -- the README part: lines 3, 7, 12, 18, 22 name the part "candy cane(s)".
- `ci/tier3/short-today.test.sh:237` -- the story's literal result sentence "per candy cane"; step 7 (:300-327) reads the served `record.packList` (add the headings check). Not held.
- `src/OcuDocket/Test/Flow/ShortTodayListTest.cls:273,295,296,299` and `ShortTodayPlanTest.cls:277` -- HELD (Epic 25; on OCD-epic25 at :279,301,302,305 and :283): pin the old title and by-revenue words; go red until the grant below is applied.
- `expected/supplied/2026-12-11|14/short-today.json` -- READ ONLY, hold no words.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Text/ShortToday.cls` -- set the 16 parts' `.one`, `.many`, `.title`, `.needed`, `.per-unit` and the five by-revenue texts (`name`, `record`, `short`, `result`, `reason`) to the Design Notes words; update the class doc (contract, not history) -- DW-625, U-201/U-206/U-196.
- `python/tests/test_short_today_catalog.py` -- re-pin the quoted words (title, by-revenue short/name/reason/result, PART001 headings) to the new words; change the per-part heading rule to `.needed == .many + " needed"` and `.per-unit == "Revenue per unit of " + .one`; add per-part assertions `.one == name_of(part)` (dataset name) and the title rule; keep the fallback assertions -- the catalog's own pins.
- `python/tests/test_part_names.py` (new) -- tier 1 cross-check over `ci/catalogs.py dump`: the set of parts holding words in each catalog equals the dataset's bill-of-materials parts (`parts_of_the_dataset`); for every part, `short-today.<p>.one == order-short-parts.<p>.one == dataset Name`, `.many` equal across both kinds, `short-today.<p>.needed == order-short-parts.<p>.need`; each failure names the part and key -- the "two catalogs" condition.
- `docs/readme/38-short-today.md` -- reword lines 3, 7, 12, 18, 22 per Design Notes (every marker and figure kept byte-identical); `python/tests/test_readme_short_today.py` -- add the pinned phrases `per unit of Candy Canes (12 ct)` and `Candy Canes (12 ct)` and a check that "candy cane" (any case, singular) no longer appears -- the README part.
- `ci/tier3/short-today.test.sh` -- line 237: the story's words become "...the most per unit of Candy Canes (12 ct). The pack list is recorded: ..."; step 7: add that the served `record.packList.columns` units and revenuePerUnit headings equal "Candy Canes (12 ct) needed" and "Revenue per unit of Candy Canes (12 ct)" -- the pack list as served (screen and print render that text).

**Acceptance Criteria:**
- Given short today's catalog, when any key that names one of the 16 parts is read, then it uses the dataset name exactly (units included, no case change), `.many` adds the plural ending only for Gingerbread House Kit, Shortbread Tin, Caramel Popcorn Tin and Gift Basket & Wrap Set, and the by-revenue texts read "per unit of {part}".
- Given both step 3 catalogs, when the cross-check test runs, then every part's `.one`, `.many` and needed heading are equal across the kinds, and changing any one of them in either catalog turns it red naming the part.
- Given a stack as of December 11, 2026, when by-revenue is approved over HTTP, then the answer sentence is the new result sentence and the log entry's served pack list headings are "Candy Canes (12 ct) needed" and "Revenue per unit of Candy Canes (12 ct)" (tier 3).
- Given the README part, when `ci/readme.py check` runs with step 3 on, then every marker matches as before and the part is named "Candy Canes (12 ct)", never "candy cane".
- Given the story ends, when `git diff --exit-code -- expected/` and the kind's figure tests of December 11 and 14 run, then the diff is clean and every figure test passes; a moved number is a HALT `blocked`.
- Given the held tier 2 classes, when the lead obtains the grant, then the exact edits listed under Design Notes make them pass; until then the implement stage leaves them unedited and reports them red-by-design.
- Given the Needs-planning-change list, when the lead applies it, then every live planning copy quoting the old words carries the marker (lead's task).

### Review Findings

Code review 2026-12-12 (cr-1, full mode; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 18 raw findings in 13 entries: 4 patch, 0 decision-needed, 0 defer, 9 rejected). Every patch finding is low (sev low, fix-risk low, in-story, spec-clear, two-way door).

- [x] [Review][Patch] The README guard lets a wrong-case or singular name through: `(?i)` also makes the " (12 ct)" exception case-insensitive, so "candy canes (12 ct)", "Candy Cane (12 ct)" and "Candy Canes (12 CT)" pass, and the second name on line 7 is not among the pinned phrases (blind-hunter+edge-case-hunter+acceptance-auditor+verification-gap) [python/tests/test_readme_short_today.py:106]
- [x] [Review][Patch] The tier 3 script's header still describes step 7 without the two served pack list headings it now checks (Rule 14: the header says what it pins) (blind-hunter) [ci/tier3/short-today.test.sh:20]
- [x] [Review][Patch] The catalog's class doc gives the rule of `.needed` and `.per-unit` but not of `.title` (its `.many` and " are short today", " is" for the two mass nouns) (blind-hunter) [src/OcuDocket/Text/ShortToday.cls:9]
- [x] [Review][Patch] The catalog test's header says "the three keys of every part" (five since before this story) and does not name the new pins (`.one` is the dataset's name, the title rule) (blind-hunter) [python/tests/test_short_today_catalog.py:1]

**Rejected:**
- `low` README part words carry no definition marker, and line 12 quotes the option name while line 11 uses a marker (blind-hunter): pre-existing (the part never had markers); already the Epic 23 retro's action item A-5 (owner Story 30.1/30.2); the by-revenue name holds `{part}`, so no definition marker can cover it; line 12's quotes are the owner veto text (U-216).
- `false` README line 3 "70 can ship ... need 86 of them" reads as 70 candy canes (blind-hunter): the subject is the product "Candy Canes (12 ct)", so the count is of that product (12-count packs) and states nothing false; the words are the owner veto text (U-216).
- `maybe-false` the longer served headings may crowd the pack list on screen and in print (blind-hunter): the head cells have no `nowrap`, so a long heading wraps; the 52 rem container query keeps 5 rem over the 47 rem measured; only PART001 reaches a pack list in the supplied dataset (39 characters). Settles with a browser render of the served PART001 pack list at 52 rem; any fix is a `web/` change the spec forbids (low even if real).
- `false` AC 7 (planning amendments) is open and has no pinning test (blind-hunter+verification-gap): the lead's task by the spec and the stage prompt, not a finding.
- `false` "per unit of unit" for a part with no words (edge-case-hunter): DW-647, wontfix-accepted by the lead (no part of the supplied dataset reaches it).
- `false` the tier 3 heading check hard-codes the part's name (edge-case-hunter): the script runs only as of 2026-12-11 (`as_of`, line 37), where the short part is PART001, and AC 3 states the literal headings, as line 237 states the literal story sentence.
- `false` the QA test is uncommitted (acceptance-auditor+verification-gap): QA stages may not commit; the lead commits it.
- `low` the Review Triage Log is cut off mid-bullet and holds a second `## Auto Run Result` (acceptance-auditor+verification-gap): the fix edits the spec outside its tracking sections; left to the lead (Issues Encountered).
- `low` AC 6's mutation line names only `ShortTodayPlanTest` (verification-gap): Rule 19 asks one demonstrated mutation per AC, which AC 6 has; `ShortTodayListTest`'s edited asserts are exact-string equality on served values; a further stack session is more than a direct correction.

## Spec Change Log

## Review Triage Log

### 2026-12-12 — Review pass
- verdicts: 20 findings — high 0, medium 2, low 10, false 8, maybe-false 0
- findings:
  - `[false]` `[reject]` Blind: web fixtures (`contract-examples.mjs`, `decision-list.spec.ts`) keep the old words — the intent's Boundaries forbid editing `web/`; listed in Design Notes "Other text (not fixed)"; fixtures never read the catalog.
  - `[medium]` `[patch]` Blind, Edge, Verification-gap: the README guard test is weak (case-sensitive plural regex; "Candy Canes (12 ct)" satisfied by line 12 alone) — patched: regex `(?i)candy canes?\b(?! \(12 ct\))` plus a unit-less-parenthesis check, and pinned phrases for lines 3, 7, 18 and 22; mutation recorded.
  - `[low]` `[reject]` Blind: tier 3 heading check raises KeyError if `columns` is missing — the neighboring `record["packList"]["groups"]` read is unguarded the same way and a traceback also fails the step; not worth a guard.
  - `[low]` `[reject]` Blind, Edge, Verification-gap: `MASS_NOUNS` hard-coded in the catalog test — the list is the spec's table; an unlisted part asserts "are" and fails loudly if its title differs.
  - `[low]` `[reject]` Blind: `&` and parentheses in public text are not escape-tested — no change to any renderer or screen; web escaping is existing behavior.
  - `[low]` `[reject]` Blind: `test_part_names.py` indexes missing keys directly (bare KeyError) and imports helpers from another test module — the first test fails first on a missing part set; the import is the reuse the spec asks for (Rule 2).
  - `[false]` `[reject]` Blind: `.title`/`.per-unit` not compared across kinds — the spec's cross-check names `.one`, `.many`, `.needed`; the order short parts catalog has no title/per-unit of the same shape; `.per-unit` and `.title` derive from `.one`/`.many`, pinned per part in the catalog test.
  - `[false]` `[reject]` Blind: ObjectScript tests cover only PART001 — the per-part words are pinned in tier 1 for all 16 parts; the tier 2 classes only follow the served PART001 item.
  - `[false]` `[reject]` Blind: spec `Auto Run Result` stale and `mutation:` lines free-form — `## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Short today names each of the 16 parts by its dataset name, units included and case kept, exactly as order short parts does (`.one`, `.many`; `.needed` = `.many` + " needed"; `.per-unit` = "Revenue per unit of " + `.one`; title "<many> are short today", "is" for Peppermint Bark (8 oz) and Hot Cocoa Mix (6 pk)); the five by-revenue texts read "per unit of {part}". The README part is reworded to the same words; a new tier 1 test checks both catalogs name every part alike. Every figure of December 11 and 14 is unchanged (`expected/` clean).

**Files changed.**
- `src/OcuDocket/Text/ShortToday.cls`: the words (footprint extension).
- `python/tests/test_short_today_catalog.py`: re-pinned words, per-part dataset-name and title rules, record sentence pin (footprint extension).
- `python/tests/test_part_names.py` (new): both kinds name every part the same way (footprint extension).
- `python/tests/test_readme_short_today.py`: pinned phrases for lines 3, 7, 12, 18, 22 and a stricter no-"candy cane" check (footprint extension).
- `docs/readme/38-short-today.md`: lines 3, 7, 12, 18, 22; markers and figures byte-identical, 32.4's chase wording kept.
- `ci/tier3/short-today.test.sh`: the story's result sentence and the served pack list headings (footprint extension).
- `src/OcuDocket/Test/Flow/ShortTodayListTest.cls`, `ShortTodayPlanTest.cls`: only the spec's quoted strings (free after Epic 25's merge, as the lead ruled).

**Review.** 20 findings: patches applied 3 (README guard, record sentence pin, two mutation lines), deferred 0, rejected 17 with the reasons in the triage log. Follow-up review recommended: false (two medium patches, both test-only and each shown red by a recorded mutation; no unverified risk to name). Patched counts: medium 2, low 1.

**Verification.** (loop) unit modules OK (124 tests), `git diff --exit-code -- expected/` rc 0, `ci/catalogs.py check` rc 0, all after the patches. (once) `ci/readme.py check` no FAIL; `ci/static-checks.sh` rc 0; `ci/tests/python-unit.test.sh` rc 0 after the patches. On the throwaway stack `ocd-epic-32-v323` (before the test-only patches; torn down): `PackListTest` 8/8, `ShortTodayListTest` 3/3, `ShortTodayPlanTest` 8/8, and `ci/tier3/short-today.test.sh` `short_today_fails=0`. `docker compose ls -a | grep ocd-epic-32` empty.

**Residual risks.** A part uid with no catalog words renders "per unit of unit" (DW-647, accepted). The planning-text list and the web fixtures stay the lead's and the Planner's, as the spec lists. No release-readiness item (DW-445 and the rest) was met.

## Design Notes

**One helper or two catalogs: two catalogs (decided from the code).** A part's words are catalog text, and an item may name only catalog keys of its own kind: `items._Check.key` refuses another kind's key (`python/ocudocket/items.py:224-229`), `Shape.Say` throws on one (`Shape.cls:809-813`), and the spine's "Items of step 2a" convention (U-194) fixes "a catalog key of the item's own kind". One word source for both kinds would need a shared catalog class or cross-kind keys: a change to `items.py`, `Shape.cls` and a held spine line, against AD-28 ("a kind story adds a module, a catalog class ...") and AD-2 (one catalog class per kind). A shared Python key-builder would still leave two catalog entries per word, so it adds nothing. So two catalogs stay, and `python/tests/test_part_names.py` checks both name every part the same way.

**Changed catalog keys (old -> new).** By-revenue (`short-today.option.by-revenue.*`):
- `name`: "Pack by revenue per {part}" -> "Pack by revenue per unit of {part}"
- `record`: "Pack first the orders that earn the most per {part}: {ship} ship ({shipValue}) and {wait} wait ({waitValue})." -> "Pack first the orders that earn the most per unit of {part}: {ship} ship ({shipValue}) and {wait} wait ({waitValue})."
- `short`: "Pack first the orders that earn the most per {part}: {ship} ship, {wait} wait" -> "Pack first the orders that earn the most per unit of {part}: {ship} ship, {wait} wait"
- `result`: "You chose to pack first the orders that earn the most per {part}. The pack list is recorded: {ship} ship, {wait} wait. {chased} marked as chased." -> "You chose to pack first the orders that earn the most per unit of {part}. The pack list is recorded: {ship} ship, {wait} wait. {chased} marked as chased."
- `reason`: "Packing the orders that earn the most per {part} first ships {more} more revenue than packing the oldest orders first." -> "Packing the orders that earn the most per unit of {part} first ships {more} more revenue than packing the oldest orders first."

Parts (`short-today.<part>.*`). New: `.one` and `.many` as below; `.title` = `.many` + " is short today" (PART002, PART009, mass nouns) else " are short today"; `.needed` = `.many` + " needed"; `.per-unit` = "Revenue per unit of " + `.one`. Old: `.one`/`.many` as below; `.title` as below; `.needed` = old `.many` capitalized + " needed"; `.per-unit` = "Revenue per " + old `.one` (ShortToday.cls:63-142).

| Part | old .one / .many | old .title | new .one | new .many | new .title |
|---|---|---|---|---|---|
| PART001 | candy cane / candy canes | Candy canes are short today | Candy Canes (12 ct) | Candy Canes (12 ct) | Candy Canes (12 ct) are short today |
| PART002 | bag of peppermint bark / bags of peppermint bark | Peppermint bark is short today | Peppermint Bark (8 oz) | Peppermint Bark (8 oz) | Peppermint Bark (8 oz) is short today |
| PART003 | butter sugar cookie / -s | Butter sugar cookies are short today | Butter Sugar Cookies (12 ct) | Butter Sugar Cookies (12 ct) | Butter Sugar Cookies (12 ct) are short today |
| PART004 | gingerbread cookie / -s | Gingerbread cookies are short today | Gingerbread Cookies (10 ct) | Gingerbread Cookies (10 ct) | Gingerbread Cookies (10 ct) are short today |
| PART005 | gingerbread house kit / -s | Gingerbread house kits are short today | Gingerbread House Kit | Gingerbread House Kits | Gingerbread House Kits are short today |
| PART006 | shortbread tin / -s | Shortbread tins are short today | Shortbread Tin | Shortbread Tins | Shortbread Tins are short today |
| PART007 | milk chocolate truffle / -s | Milk chocolate truffles are short today | Milk Chocolate Truffles (12 ct) | Milk Chocolate Truffles (12 ct) | Milk Chocolate Truffles (12 ct) are short today |
| PART008 | dark chocolate Santa / -s | Dark chocolate Santas are short today | Dark Chocolate Santas | Dark Chocolate Santas | Dark Chocolate Santas are short today |
| PART009 | pack of hot cocoa mix / packs of hot cocoa mix | Hot cocoa mix is short today | Hot Cocoa Mix (6 pk) | Hot Cocoa Mix (6 pk) | Hot Cocoa Mix (6 pk) is short today |
| PART010 | bag of roasted cinnamon almonds / bags of ... | Roasted cinnamon almonds are short today | Roasted Cinnamon Almonds (8 oz) | Roasted Cinnamon Almonds (8 oz) | Roasted Cinnamon Almonds (8 oz) are short today |
| PART011 | bag of honey roasted cashews / bags of ... | Honey roasted cashews are short today | Honey Roasted Cashews (8 oz) | Honey Roasted Cashews (8 oz) | Honey Roasted Cashews (8 oz) are short today |
| PART012 | bag of mixed holiday nuts / bags of ... | Mixed holiday nuts are short today | Mixed Holiday Nuts (16 oz) | Mixed Holiday Nuts (16 oz) | Mixed Holiday Nuts (16 oz) are short today |
| PART013 | caramel popcorn tin / -s | Caramel popcorn tins are short today | Caramel Popcorn Tin | Caramel Popcorn Tins | Caramel Popcorn Tins are short today |
| PART014 | cranberry granola bar / -s | Cranberry granola bars are short today | Cranberry Granola Bars (6 ct) | Cranberry Granola Bars (6 ct) | Cranberry Granola Bars (6 ct) are short today |
| PART015 | bag of chocolate covered pretzels / bags of ... | Chocolate covered pretzels are short today | Chocolate Covered Pretzels (8 oz) | Chocolate Covered Pretzels (8 oz) | Chocolate Covered Pretzels (8 oz) are short today |
| PART016 | gift basket and wrap set / -s | Gift basket and wrap sets are short today | Gift Basket & Wrap Set | Gift Basket & Wrap Sets | Gift Basket & Wrap Sets are short today |

Unchanged keys that name a part through `{parts}` now render the new `.many`: `fact.stock` ("Stock of Candy Canes (12 ct): ..."), `fact.on-the-way` ("On the way with Candy Canes (12 ct): ..."). The longest by-revenue name is "Pack by revenue per unit of Chocolate Covered Pretzels (8 oz)" (61 of 64 characters).

**Public text (veto item):**
- `short-today.part001.needed` = "Candy Canes (12 ct) needed" (U-196 heading; each part: its `.many` + " needed", the same words as order short parts' `.need`)
- `short-today.part001.per-unit` = "Revenue per unit of Candy Canes (12 ct)" (U-196 heading; each part: "Revenue per unit of " + its `.one`)
- `short-today.<part>.title` = the table's new titles ("Candy Canes (12 ct) are short today"; "is" for Peppermint Bark (8 oz) and Hot Cocoa Mix (6 pk))
- The five by-revenue texts above ("per unit of {part}")
- README `docs/readme/38-short-today.md`: line 3 "...one part is short today: Candy Canes (12 ct)."; line 7 "A line ships whole when the units of Candy Canes (12 ct) it needs fit in what is left of the stock that can ship, ... The revenue of a line is its value, and its revenue per unit is that value over the units of Candy Canes (12 ct) it needs."; line 12 "- "Pack by revenue per unit of Candy Canes (12 ct)" (recommended) walks the lines that earn the most per unit first."; line 18 "..., the units of Candy Canes (12 ct) it needs, its revenue and its revenue per unit, ... A line that needs none of the part shows no revenue per unit."; line 22 "...1 shipment, with 440 units of Candy Canes (12 ct)." (only the quoted words change; every marker and figure stays)
- Fallback (unchanged keys, new rendering): for a key-shaped part uid the catalog has no words for (none in the supplied dataset), the by-revenue texts render "per unit of unit" (Shape's `unit.one` fallback); the lead may route a better fallback wording.

**Decided in-stage:**
- "per unit of {part}" rather than "per pack of": a pack word is wrong for a kit, a tin or a set, and "unit" is the kind's own count word (`short-today.unit.one`), so one sentence fits all 16 names.
- Title verb follows the name: "is" for the two mass nouns (as the old titles), "are" otherwise; the title starts with `.many` so it reads as the order short parts headings do.
- Screen and print: the pack list headings are rendered on the server when the log entry is built (`PackList.Rendered`) and shown as served, so no `web/` change; the tier 3 script pins the served text; `print.css` (held) is untouched.
- Screen test fixtures in `web/` and the contract examples are not changed: they are fixtures with a made-up uid (`short-today__candy-canes`) that never read the catalog, `web/` and `contract/` are AD-28 lines, and a longer title can move the component tests' measured layout. They are listed below for the Planner.
- The kind's Python module needs no change (it passes keys only); its doc stays true.

**Needs held-file grant (lead asks the orchestrator; the implement stage does not edit these):**
- `src/OcuDocket/Test/Flow/ShortTodayListTest.cls` (OCD-epic25 :279, :302, :305; feature head :273, :296, :299): replace each `"Candy canes are short today"` with `"Candy Canes (12 ct) are short today"`; (OCD-epic25 :301; head :295) replace `"Pack first the orders that earn the most per candy cane: "` with `"Pack first the orders that earn the most per unit of Candy Canes (12 ct): "`.
- `src/OcuDocket/Test/Flow/ShortTodayPlanTest.cls` (OCD-epic25 :283; head :277): replace `"pack first the orders that earn the most per candy cane"` with `"pack first the orders that earn the most per unit of Candy Canes (12 ct)"`.

**Needs planning change (the lead applies each with `[AMENDED 2026-12-12, Story 32.3, U-208/U-206]`; mockups untouched):**
- `ux-designs/ux-OcuDocket-2026-11-28/EXPERIENCE.md:301` `"{Part} are short today", for example "Candy canes are short today"` -> `"{Part} are short today" ({Part} is the part's dataset name; "is" for a mass noun), for example "Candy Canes (12 ct) are short today"`
- `EXPERIENCE.md:408`, `:680`, `epics.md:495` (UX-DR67), `:6540`, `:6570`, `prd.md:74`: "per candy cane" -> "per unit of Candy Canes (12 ct)"; "Candy canes are short today" -> "Candy Canes (12 ct) are short today"; prd.md:74 "one: candy canes," -> "one: Candy Canes (12 ct),"
- `EXPERIENCE.md:764` and `epics.md:6477`: "Candy canes needed" -> "Candy Canes (12 ct) needed"; "Revenue per candy cane" -> "Revenue per unit of Candy Canes (12 ct)"
- `epics.md:687` (UX-DR150), `:699` (UX-DR155): "Candy canes are short today" -> "Candy Canes (12 ct) are short today"; `epics.md:6525`: "pack by revenue per candy cane" -> "pack by revenue per unit of Candy Canes (12 ct)"
- `prds/prd-OcuDocket-2026-11-28/addendum.md:185`: "Pack by revenue per candy cane" -> "Pack by revenue per unit of Candy Canes (12 ct)"
- Specs: `spec-23-1-...md:115,117,180` and `spec-23-2-...md:156,180` (append " [AMENDED 2026-12-12, Story 32.3, U-208: the part's dataset name, "per unit of Candy Canes (12 ct)"]")

**Other text (not fixed)** -- public text that words a part its own way:
- `src/OcuDocket/Text/Lots.cls:21` `lots.task.request` "...the next-expiring lot of Candy Canes..." (no "(12 ct)")
- `src/OcuDocket/Text/Lots.cls:33` `lots.task.checked` "Next-expiring lot of Candy Canes"
- `docs/readme/39-order-short-parts.md:25` "for the Santas", "for the Gingerbread Cookies" (twice; no "(10 ct)")
- `contract/decisions.json:624-625` "Peppermint Bark", `:642-643` "Hot Cocoa Mix" (contract example rows)
- `contract/strip.json:259-260` "Milk Chocolate Truffles", `:281-282` "Gingerbread Cookies", `:369-370` "Granola Bars" (contract example rows)
- Screen test fixtures (not served): `web/tools/contract-examples.mjs:52` ("Candy canes are short today", "...per candy cane: 131 lines ship, 8 wait"), `:170-171`; `web/tools/contract-examples.test.mjs:48`; `web/src/app/decisions/decisions.spec.ts:264,268,487,488`; `web/src/app/decisions/decision-detail-approve.spec.ts:823,827`; `web/components/decision-list.spec.ts:257`; `web/components/decision-detail.spec.ts:531,609`; `web/src/app/decisions/decision-detail-rows.spec.ts:89,90,198`
- Not listed: `docs/handoff/ocudocket-bmad-handoff.md` (internal, not shipped); mockups.

**Governing ADs:** AD-15 (every sentence from the catalog; key parameters), AD-28 (a kind's catalog is its own file; nothing in `contract/`, `OcuDocket.Api`, `web/`), AD-2 (one catalog class per kind), AD-4 (no quantity or figure changes), AD-22 (tiers), the "Items of step 2a" and "Catalogs" conventions (own-kind keys, U-194).

**Integration ACs:** no new service or module. Consumes: `OcuDocket.Text.Renderer` and `Flow.Shape` (render the words), `Text.PackList.Rendered` (headings), `ci/catalogs.py dump`. Consumed-by: Story 32.4 and 32.5 (same catalog), Story 26.3 and 21.2 (pin the served words). The integration row is the tier 3 press (served sentence and pack list headings).

**Ledger:** DW-625 is addressed by the Friday item, Pack list headings, Every part and Words differ rows and AC 1 to 3.

**Footprint extensions:** `src/OcuDocket/Text/ShortToday.cls`, `python/tests/test_short_today_catalog.py`, `python/tests/test_readme_short_today.py`, new `python/tests/test_part_names.py`, `ci/tier3/short-today.test.sh`.


**Lead rulings (2026-12-12, spec gate):**
- The two held test edits (`ShortTodayListTest.cls`, `ShortTodayPlanTest.cls`, both changed on Epic 25's branch) are made only on a head that holds Epic 25: the story waits for Epic 25's merge (`story_waiting on=25`); the lead integrates forward before the implement spawn, and the edits are then ordinary in-footprint test edits, made on Epic 25's merged version of each file (no grant needed).
- The 'per unit of unit' fallback is accepted as is (no part of the supplied dataset reaches it): DW-647 (wontfix-accepted, reopen_if a served dataset has a short part without catalog words).
- The public text below is filed by the lead as one owner veto item; implement it exactly as written.

## Verification

**Commands:**
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 python3.12 -B -m unittest tests.test_short_today_catalog tests.test_part_names tests.test_readme_short_today tests.test_short_today tests.test_short_today_plan tests.test_order_short_parts_catalog tests.test_catalog_spelling` -- expected: OK.
- (loop) `git diff --exit-code -- expected/` -- expected: rc 0.
- (loop) `python3 -I ci/catalogs.py check .` -- expected: rc 0.
- (once) `python3 ci/readme.py check` -- expected: no FAIL line.
- (once) `bash ci/tests/python-unit.test.sh` and `bash ci/static-checks.sh` (two calls) -- expected: rc 0.
- (once) one throwaway stack (`TMPDIR=<scratchpad>/e32 OCD_STACK_ROOT=<scratchpad>/e32 ci/stack.sh up --name v323`, one class per call, torn down): `OcuDocket.Test.Text.PackListTest`, and, once the grant is applied, `OcuDocket.Test.Flow.ShortTodayListTest` and `OcuDocket.Test.Flow.ShortTodayPlanTest` -- expected: all pass (without the grant the two held classes fail only on the quoted words; report them).
- (once) after that stack is down: `OCD_TIER_ROOT=$PWD TMPDIR=<scratchpad>/e32 bash ci/tier3/short-today.test.sh` -- expected: `short_today_fails=0`; `docker compose ls -a | grep ocd-epic-32` empty after.

**Shared surfaces:** the short today catalog's words (`test_short_today_catalog.py`, the held `ShortTodayListTest`/`ShortTodayPlanTest`, `ci/tier3/short-today.test.sh`, `ci/catalogs.py`); the README part's phrases and markers (`test_readme_short_today.py`, `ci/readme.py`); the order short parts catalog is read, not changed (`test_order_short_parts_catalog.py`); `expected/` unchanged (`FigureGateTest` list unchanged). Standing criterion: every test added or changed passes on a fresh environment, in either order.

**QA additions (QA):** `python/tests/test_short_today_catalog.py` gains `test_the_facts_name_the_part_by_its_dataset_name` (matrix row "Friday item": `fact.stock` starts "Stock of Candy Canes (12 ct): " and `fact.on-the-way` "On the way with Candy Canes (12 ct): "; no test pinned either). No new test file: `python/tests/test_part_names.py`, `test_readme_short_today.py`, `ci/tier3/short-today.test.sh` and the tier 2 classes already pin every AC and matrix row.

**Mutations (Rule 19, QA 2026-12-13; each applied, red observed, reverted with `git checkout -- <file>`, `git status --short` clean after):**
- mutation: AC 1: `short-today.part016.many` "Gift Basket & Wrap Sets" -> "gift basket and wrap sets" -> `tests.test_short_today_catalog` red (the per-part title/words test and the per-part headings test, PART016).
- mutation: AC 2: `short-today.part001.one` "Candy Canes (12 ct)" -> "Candy Canes (12 Ct)" -> `tests.test_part_names` red naming PART001, key one (both subtests).
- mutation: AC 3: `short-today.option.by-revenue.result` "per unit of {part}" -> "per {part}", and `short-today.part001.per-unit` -> "Revenue per candy cane" -> `ci/tier3/short-today.test.sh` `short_today_fails=2` (step 4 answer sentence, step 7 heading revenuePerUnit); the same result mutation on a reloaded stack turned `OcuDocket.Test.Flow.ShortTodayPlanTest` red (`TestAnApproveOfByRevenueChasesTheShipmentAtTheEntrysInstantAndKeepsTheRenderedPackList`).
- mutation: AC 4: `docs/readme/38-short-today.md` line 12 back to "Pack by revenue per candy cane (recommended) ... per candy cane first" -> `tests.test_readme_short_today` red (the no-"candy cane" test and the pinned-phrase test). Re-applied by code review 2026-12-12 after the guard became "every case-insensitive `candy cane(s)` name, with any parenthesis, is exactly `Candy Canes (12 ct)`": the same two tests red; and line 7's second name "over the units of Candy Canes (12 ct) it needs" -> "candy canes (12 ct)" (which the old guard let through) -> `test_the_part_names_the_part_by_its_dataset_name_never_as_a_candy_cane` red. Each reverted with `git checkout -- docs/readme/38-short-today.md`, byte-identical to the copy taken before (`cmp`).
- mutation: AC 5: `expected/supplied/2026-12-11/short-today.json` `short-today.part001.by-revenue.ship` 131 -> 132 -> `git diff --exit-code -- expected/` rc 1, `tests.test_short_today` (FridayTest: figures equal the expected file), `tests.test_short_today_plan`, `tests.test_short_today_catalog` and `ci/readme.py check` red (reverted; diff rc 0).
- mutation: AC 6: the by-revenue `result` mutation above, loaded with `ci/stack.sh reload` -> `OcuDocket.Test.Flow.ShortTodayPlanTest` red (two asserts of `TestAnApproveOfByRevenue...`; the class passes 8/8 unmutated).
- mutation: AC 7: none (the planning-text list is the lead's task; no test pins it).
- mutation: matrix row "Friday item" (fact.stock, QA test): `short-today.fact.stock` "Stock of {parts}:" -> "Stock of units:", and `short-today.fact.on-the-way` "On the way with {parts}:" -> "On the way with it:" -> `test_the_facts_name_the_part_by_its_dataset_name` red each.

**QA runs (2026-12-13):** tier 1 (loop) OK, `expected/` diff rc 0; stack `ocd-epic-32-q323` (one stack, torn down): `PackListTest` 8/8, `ShortTodayListTest` 3/3, `ShortTodayPlanTest` 8/8, all passed on the final tree; `ci/tier3/short-today.test.sh` (its own stack) `short_today_fails=0` (16 PASS).

## Auto Run Result

Status: done
Blocking condition: none

(Lead note 2026-12-13: the implement finalize commit d69606ba dropped `## Design Notes`, `## Verification` and this section; the first two are restored verbatim from 521e1aa8 (the plan), so the implement stage's own mutation lines are not in them: QA rewrites them.)
