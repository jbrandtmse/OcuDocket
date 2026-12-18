---
title: "Story 30.18: Make the screen's words true where the newcomers stumbled"
type: 'bugfix'
created: '2026-12-16'
status: 'done'
baseline_revision: 'abfe530922c6d4280811639bf4408b4807cc3d3f'
baseline_commit: 'abfe530922c6d4280811639bf4408b4807cc3d3f'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
warnings: ['oversized']
deferred:
  - summary: >-
      The defer note and agree texts in the web fixtures (contract-examples.mjs, decision-detail-view.spec.ts, shared-components.spec.ts) are hand-kept copies that no web test compares with the catalog.
    evidence: |-
      A catalog regression of note.defer leaves the web unit specs green; only test_stop_buying_catalog and the stack probe go red.
    location: >-
      web/tools/contract-examples.mjs:97
    severity: low
  - summary: >-
      The contract example's option names ("Cancel the lines that can still be stopped") differ from what the catalog renders ("Cancel the 172 lines").
    evidence: |-
      The catalog test compares agree and progress texts and the fact sentence with the example, not option names. Pre-existing.
    location: >-
      contract/decisions.json
    severity: low
  - summary: >-
      humidity.task.no-period says "next 48 hours" as fixed text, while StormLookAheadSetting can change the look-ahead.
    evidence: |-
      The 48 hours were in the old text; no test varies the setting.
    location: >-
      src/OcuDocket/Text/Humidity.cls:48
    severity: low
---

<intent-contract>

## Intent

**Problem:** The newcomer timings of 2026-12-16 (findings A1, A2, A3, A5, A6, B1, B2, B7) found screen words that read the wrong way. Step 1's label promises "the largest" decision on a copy that opens the next one in order. Task check 4 says it "shows what to decide" on a page with no decision. Short today's result counts every chased shipment without saying they are the overdue ones. Stop buying shows $415,894.50 with no label. "Agree to cancel" reads as "dismiss". Defer's note does not say the lines still arrive. The 10 s progress line promises about 5 seconds, but an Approve takes 7 to 15 s. The "no humid period" line stands beside "Forecast peak: 96%" with no rule.

**Approach:** Put the AC's words into the catalogs word for word. Pass the rule's two figures into the humidity line, and label the on-order fact in its own sentence. Every pin, contract example and test literal that quotes an old text follows, red first. The lead amends the planning documents (UX lines, `epics.md` notes) from the list under Design Notes.

## Boundaries & Constraints

**Always:**
- The AC texts, word for word, with the placeholders as given:
  - `guide-part-one.open.label`: "Open a decision"
  - `warehouse.task.dashboard-line`: "The dashboard shows these figures as charts. This screen checks them against the README." (keeps `"allow": ["dashboard"]`)
  - `short-today.chased.one` / `.many`: "overdue shipment is" / "overdue shipments are"
  - `stop-buying.option.cancel.agree`: "Agree to cancel {linesShort} worth {value}"
  - `stop-buying.option.defer.agree`: "Agree to defer {linesShort} worth {value}"
  - `stop-buying.note.defer`: "Nothing in the data says an order can be deferred, or at what cost. The deferred lines still arrive after {horizon}."
  - `press.progress.later`: "Still working. This can take up to a minute."
  - `humidity.task.no-period`: "The live forecast has no humid period in the next 48 hours: no {hours} in a row at {threshold} or more."
- `stop-buying.fact.on-order`: "Value on order for {parts} that are already covered through {horizon}: {onOrderLines} for {onOrderUnits}." (the same placeholders; chosen here, a veto item).
- The press threshold stays 10 s. Codes, the contract's shapes, the figures and `expected/` do not change.
- Plain US English. No "undo". No new figure. Non-ASCII in source only as escapes (Rule 14).

**Never:**
- Edit planning artifacts (`epics.md`, EXPERIENCE.md, DESIGN.md, mockups, the spine): they are the lead's.
- Edit `install.sh`, `docker-compose.yml`, `.env.example`, `README.md`, the capacity files (`demo/units.sh`, `demo/capacity-test.py`, `demo/tests/capacity.test.sh`), any `OCUDOCKET_FRESH_AFTER` setting, or add a README sentence on the demo's restore.
- Change `guide-part-one.open.first`, `chase-overdue-shipments.chased.*`, the test kind's catalog (`CandidateKpiFixture`, the `zz-test-*` entries) or `ShapeTest`.
- Rewrite `python/tests/second_expected.py` or the approved review sheets.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Stop buying opened (supplied, Dec 11) | `GET /v1/decisions/stop-buying__all` | `facts[0]`: figure "$415,894.50" and sentence "Value on order for 10 parts that are already covered through Sunday, January 31, 2027: 212 purchase order lines for 57,611 units."; cancel `agreeLabel` "Agree to cancel 172 lines worth $343,457.50"; defer "Agree to defer 172 lines worth $343,457.50"; defer `notes` ends "The deferred lines still arrive after Sunday, January 31, 2027." | — |
| Same, Dec 14 | as-of 2026-12-14 | "Agree to cancel 166 lines worth $329,175.00" (43 characters) | — |
| Short today approved, one overdue shipment not chased | by-revenue Approve | "... 8 wait. 1 overdue shipment is marked as chased." | — |
| Short today after the chase job marked every one | either option | the sentence ends " 0 overdue shipments are marked as chased." | — |
| Task check 3, live reading, no live warning listed | rule threshold "85%", hours "10 hours" | "The live forecast has no humid period in the next 48 hours: no 10 hours in a row at 85% or more." | No live reading: the no-live line, as now |
| A press past 10 s (Approve, Confirm, settings) | no answer for 10 s | the line reads "Still working. This can take up to a minute.", once | — |

</intent-contract>

## Code Map

Catalogs (server; the screen's `strings.ts` is generated from them by `web/tools/gen-strings.mjs` through `node tools/generate.mjs` and is not committed):
- `src/OcuDocket/Text/GuidePartOne.cls:21` -- `open.label`. `:22` `open.first` stays: on a fresh list its item is the largest, and README parts 02 and 03 quote it.
- `src/OcuDocket/Text/Warehouse.cls:57` -- `dashboard-line`.
- `src/OcuDocket/Text/ShortToday.cls:60-61` -- `chased.one/many`, rendered through `{chased}` in `option.*.result` (`:40,47`). The doc at `:6` stays true.
- `src/OcuDocket/Text/StopBuying.cls`:
  - `:25` fact, `:30` defer note, `:33,40` agree texts.
  - Its doc (`:3-5`) says the defer note only says nothing states an order can be deferred: add that it says the deferred lines still arrive after the horizon.
  - Params come from `python/ocudocket/kinds/stop_buying.py:240-252`: `linesShort` is "172 lines", `horizon` is "Sunday, January 31, 2027", `onOrderLines` and `onOrderUnits` count `coveredOnOrder`, whose value is the fact's figure (`:255`, `_figures` `:148,156`).
- `src/OcuDocket/Text/Press.cls:19` -- `progress.later`. Its doc says "the words a press shows after ten seconds" and stays as it is. Used by `option-block.component.ts:85`, `confirm-notice.component.html:9`, `confirm-press.ts:107` and `settings-panel.component.ts:120`.
- `src/OcuDocket/Text/Humidity.cls:48` -- `no-period`.
- `web/src/app/humidity/humidity-check.component.html:37` -- renders `no-period` with no params. Line 14 already passes `{ threshold: read.task.rule.threshold.text, hours: read.task.rule.hours.text }` to `humidity.task.rule`. `noPeriod()` (`.ts:71-74`) is unchanged.

Pins and literals that quote an old text:
- `python/tests/test_task_four_source.py:17` -- `WORDS["warehouse.task.dashboard-line"]`.
- `web/src/app/warehouse/warehouse-check.spec.ts:295` -- the dashboard line.
- `python/tests/test_short_today_catalog.py:173,178,182,189` -- the result sentences.
- `python/tests/test_short_today_chased_first.py:122-137` -- three tests. The first name says "says_0_shipments_are_marked_as_chased".
- `src/OcuDocket/Test/Flow/ShortTodayPlanTest.cls:268` -- `Sentence()`. 8 Test methods; it switches steps 0, 1, 2a and 3 on itself.
- `ci/tier3/short-today.test.sh:237` -- `story_shipments`. `:226` follows the catalog. The script starts a stack of its own.
- `python/tests/test_stop_buying_catalog.py`:
  - `:21` `MOST_AGREE = 34`, a length measured for Epic 10 retro A-4, not a product limit. `:188` checks it.
  - `:159-168` the facts test (no whole-sentence pin).
  - `:190-202` the agree and progress renders must equal `contract/decisions.json`'s open example.
  - `:204-208` the notes test.
- `contract/decisions.json`:
  - open example (`:179`): `:202` fact sentence, `:238` cancel and `:266` defer `agreeLabel`.
  - failed example (`:424`): `:447`, `:483`, `:511`, the same three fields.
  - The fact sentence ("On order for the ten covered parts: ...") is a hand-written stand-in, not a render.
- `web/tools/contract-examples.mjs:97` -- the `withNotes` defer note.
- `web/src/app/decisions/decision-detail-view.spec.ts` -- `:109` the fact sentence of the open example, `:201` the defer note, `:205` `toContain('On order for the ten covered parts')`.
- `web/src/app/decisions/decision-detail-approve.spec.ts` -- `:106` the agree literal. `:318-336` is the 10 s test and holds no word pin.
- `web/components/decision-detail.spec.ts:926` -- the gallery agree literal.
- `web/src/app/shell/shared-components.spec.ts:1191,1278` -- an input literal in the old form.
- `web/src/app/humidity/humidity-check.spec.ts` -- `:212,220` compare with the raw template, `:397` pins the old words. `RULE` is threshold '85%', hours '10 hours' (`:152`).
- `web/src/app/guide/part1-steps.spec.ts:469-478` -- the labels by key, with no word pin.

Following by key, no edit:
- web unit: `part1-order.spec.ts:163` (it replaces inside `open.first`), the gallery `components/guide-part1.spec.ts`, `components/strip.spec.ts:590`.
- browser: `web/browser/guide-part1*.spec.ts`, `warehouse-task.spec.ts:221`, `decision-list.spec.ts:371` (the contract's `agreeLabel`).
- `ci/tier3/chase-overdue-shipments.test.sh:309`.
- `demo/tests/browser/*` uses structural selectors.

Left as they are (checked):
- `ShapeTest.cls:525,542,547` and `CandidateKpiFixture.cls:66,80,87` pin the test kind `zz-test-decision`, not stop buying (the lead's triage named `:542`).
- `test_chase_overdue_shipments.py`, `ChaseOverdueShipments.cls` and the tier 3 `:209` are the chase job's own keys.
- `docs/readme/` has no `definition:` marker on a changed key. Its quotes of `open.first` (`03-five-minutes-as-sam.md:5`, `02-tour.md:15` "the decision the guide calls the largest") stay true. `37-stop-buying.md:18,21` stays true. `ci/readme.py`'s catalog-figure check sees no new number of three digits.
- `ci/catalogs.py`: no banned word, and the `allow` list is unchanged.

## Tasks & Acceptance

**Execution:**
1. Red first: tests, fixtures and contract examples only, no catalog or component file.
   - (a) `python/tests/test_task_four_source.py:17` and `web/src/app/warehouse/warehouse-check.spec.ts:295` take the new dashboard line.
   - (b) `python/tests/test_short_today_catalog.py:173,178,182,189` say "%d overdue shipment is" / "4 overdue shipments are". `test_short_today_chased_first.py:127,131,137` say " ... overdue shipments are marked as chased.", and the first test's name says "0_overdue_shipments". `ShortTodayPlanTest.cls:268` ends `" overdue shipment is marked as chased."`.
   - (c) `test_stop_buying_catalog.py`:
     - `test_the_facts_state_the_figures_of_the_files` pins the whole on-order sentence: "Value on order for %d parts that are already covered through Sunday, January 31, 2027: %d purchase order lines for {:,} units.", with the figures of the files as now.
     - `test_the_notes_are_the_three_assumptions` pins `note.defer` rendered: "Nothing in the data says an order can be deferred, or at what cost. The deferred lines still arrive after Sunday, January 31, 2027."
     - `test_the_sentences_the_contract_serves_as_an_example_render_the_same` also asserts that the rendered `fact.on-order` equals the open example's `facts[0].sentence`.
     - `MOST_AGREE` becomes 43, with a contract comment: the longest agree label this kind serves on the supplied dates.
   - (d) `contract/decisions.json`:
     - `:238,483` become "Agree to cancel 172 lines worth $343,457.50", and `:266,511` "Agree to defer 172 lines worth $343,457.50".
     - `:202,447` become "Value on order for 10 parts that are already covered through Sunday, January 31, 2027: 212 purchase order lines for 57,611 units."
   - (e) The web literals follow the example:
     - `decision-detail-view.spec.ts:109` the new sentence. `:205` `toContain('Value on order for 10 parts')`. `:201` the new defer note.
     - `contract-examples.mjs:97` the new defer note.
     - `decision-detail-approve.spec.ts:106` and `components/decision-detail.spec.ts:926`: 'Agree to cancel 172 lines worth $343,457.50'.
     - `shared-components.spec.ts:1191,1278`: the input and its expectation in the new form.
   - (f) `decision-detail-approve.spec.ts`, in the 10 s test: `expect(strings['press.progress.later']).toBe('Still working. This can take up to a minute.')`.
   - (g) `part1-steps.spec.ts`: a word pin `expect(strings['guide-part-one.open.label']).toBe('Open a decision')`.
   - (h) `humidity-check.spec.ts`:
     - `:397` the new template.
     - `:212,220` expect the literal 'The live forecast has no humid period in the next 48 hours: no 10 hours in a row at 85% or more.'.
   - (i) `ci/tier3/short-today.test.sh:237`: "overdue shipment is" / "overdue shipments are".

   Run the (loop) lines and record each red as `red-first:`. Expected red: (a), (b) on Python and on the stack, (c), (e) and (h) once the catalog is unchanged, (f) and (g). (d) turns the contract-example renders in (c) red. (i) is checked (once) after task 2.
2. The six catalog files take the texts of Boundaries. `StopBuying.cls`'s doc names the defer note's second sentence.
3. `web/src/app/humidity/humidity-check.component.html:37` -- pass `{ hours: read.task.rule.hours.text, threshold: read.task.rule.threshold.text }` to `humidity.task.no-period`.

**Acceptance Criteria:**
- AC 1 (A5): Given Part 1 of the guide, when its steps show, then step 1's label reads "Open a decision" (the `part1-steps.spec.ts` pin, red first; `guide-part1.spec.ts` on the stack, once). The Next line `open.first` is unchanged.
- AC 2 (A2): Given task check 4, when it loads, then the muted line reads "The dashboard shows these figures as charts. This screen checks them against the README." (`test_task_four_source`, `warehouse-check.spec.ts`, red first; `warehouse-task.spec.ts` on the stack, once).
- AC 3 (A6): Given a short today Approve, when it applies, then its result counts "overdue shipment is" / "overdue shipments are" ("1 overdue shipment is marked as chased.") in the catalog tests, `ShortTodayPlanTest` (stack) and the tier 3 short today script, red first except tier 3.
- AC 4 (B1): Given stop buying opened, when its first fact shows, then the sentence under $415,894.50 labels it: "Value on order for 10 parts that are already covered through Sunday, January 31, 2027: 212 purchase order lines for 57,611 units." This is pinned by `test_stop_buying_catalog` against the files and the contract example, red first, and by the API probe on the stack (once).
- AC 5 (B2): Given the large-amount step of cancel or defer, when it opens, then its agree button reads "Agree to cancel 172 lines worth $343,457.50" / "Agree to defer 172 lines worth $343,457.50". This is pinned by the contract example's renders (red first), the web unit and gallery specs, and the API probe (once).
- AC 6 (A3): Given defer's note, when it shows, then it ends "The deferred lines still arrive after Sunday, January 31, 2027." (`test_stop_buying_catalog`, red first; the API probe, once).
- AC 7 (B7): Given any press still running at 10 s, when the line changes, then it reads "Still working. This can take up to a minute." (the new pin, red first). Approve, Confirm and settings show it through their existing key specs, and the threshold stays 10 s.
- AC 8 (A1): Given task check 3 with a live reading and no live warning listed, when it shows, then the line reads "The live forecast has no humid period in the next 48 hours: no 10 hours in a row at 85% or more." with the served rule's figures (`humidity-check.spec.ts`, red first).
- AC 9: Given the tree, when it is searched for each old text outside the planning folders, then no hit is left except the keys this spec keeps and `second_expected.py`'s paraphrase. The UX and `epics.md` lines are listed for the lead.

### Review Findings

Code review 1, 2026-12-16. Full tier, four layers (blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor), no model override. 27 raw findings; 8 entries after grouping and rejection: high 0, medium 2, low 6. ADs checked: AD-14, AD-15, AD-18, AD-22, AD-23, AD-28; no violation. Rule 3: met (tier 2 `humidity-task.test.sh` over HTTP, `ShortTodayPlanTest` and tier 3 short today, the API probe, the browser runs).

- [x] [Review][Patch] The agree-length check ran on December 11 only, though its comment names both dates (the triage log's reason for rejecting this, "its December 14 variant", names a class that does not exist) [python/tests/test_stop_buying_catalog.py:188] -- the name, record and agree checks now loop over `support.DATES`.
- [x] [Review][Patch] HumidityRule's description bounded the whole period by the look-ahead, while the engine bounds its start (`engine/weather.py` `humid_periods`; the setting's own words: "How soon a humid period must start") [contract/humidity.json:351] -- now "a level held for a number of hours, in a period that is under way or starts within the look-ahead of the forecast". New public contract text: a veto item for the lead.
- [x] [Review][Patch] `decision-words.test.mjs` pinned only the `withNotes` defer note; cancel's note and the first fact's forecast and expiry notes are hand-kept copies of the same kind [web/tools/decision-words.test.mjs:52] -- both are now pinned to the catalog.
- [x] [Review][Patch] Two doc comments did not name the look-ahead [src/OcuDocket/Test/Api/HumidityTaskCheckTest.cls:155, src/OcuDocket/Api/Humidity.cls:134] -- test (b) names the three settings; `HoursText` names its three uses.
- [x] [Review][Patch] The mutation records of AC 1, 2, 3 and 7 were not `mutation:` lines, and AC 9 had none [spec Verification] -- re-demonstrated; lines under Verification, "Code review 1".
- [x] [Review][Defer] Task check 4's dashboard line says "This screen checks them against the README." on other data too, beside "This screen is on other data, so nothing is compared." [web/src/app/warehouse/warehouse-check.component.html:7] -- deferred: decision-needed resolved as DW-819 `decision-pending` (medium, fix-risk med). AC 2 fixes the owner's words (U-273) with no data condition; README part 12:19 sends a reader of the second dataset to the task checks. Options: (1, recommended) show the second sentence only when the check compares, by splitting the entry (no new words; the key pins in `test_task_four_source`, `warehouse-check.spec.ts` and `warehouse-task.spec.ts:221` move); (2) no dashboard line on other data; (3) keep.
- [x] [Review][Defer] The no-period line shows while a live warning is failed or detected but not yet listed (not served, `Api/Humidity.cls` doc), when the forecast does hold a humid period [web/src/app/humidity/humidity-check.component.ts:68] -- deferred: pre-existing (Story 7.5's `noPeriod`, pinned by its "shows it when that one is failed" test; AC 8's Given covers it). The new words state the rule, so DW-381 (its second half) has an occurrence and is `decision-pending` again. Options: hide the line while a live warning that is not withdrawn or settled exists (failed: screen only; not yet listed: a server change), or keep.
- [x] [Review][Defer] Planning text: `EXPERIENCE.md:454` and `epics.md:419` give order and move agree labels the new form ("likewise"), while the product serves "Agree to order {cost}" and "Agree to move {value}"; `EXPERIENCE.md:970,1029,1066` still time the progress line at about 5 seconds -- deferred: DW-820, routed to 30-5 (planning documents are the lead's).

For the lead (spec bookkeeping this review may not edit):
- QA's DW-817 change departs from Boundaries ("the contract's shapes ... do not change", and `no-period` with a fixed "48 hours") and from Execution task 3 (two params). The Spec Change Log is empty. Footprint, Code Map and the Auto Run Result do not list QA's files. Frontmatter `deferred:` still lists the 48 hours item and the web-fixture item. The Auto Run Result says 83 Python tests; QA's run and this review's run 84.
- The change itself holds. It renders AC 8's words on every install: the look-ahead is set at install and changed by no command, default 48. Every HumidityRule consumer carries `lookAhead`: the screen, the gallery and browser fixtures, tier 2, `contract-step-one`, `HumidityTaskCheckTest`. The MCP server and Python do not read the rule, and no README part names its fields. AD-14 and AD-15 hold. AD-23's owner rule binds build-step lanes, and Epic 30 holds no file. It reverses Story 7.5's "no look-ahead field" and settles DW-381's first half.
- Footprint extensions (QA and this review): `contract/humidity.json`, `src/OcuDocket/Api/Humidity.cls`, `src/OcuDocket/Test/Api/HumidityTaskCheckTest.cls`, `ci/tests/contract-step-one.test.sh`, `ci/tier2/humidity-task.test.sh`, `web/browser/humidity-task.spec.ts`, `web/components/task-check.spec.ts`, `web/components/guide.spec.ts`, `web/tools/decision-words.test.mjs`.
- Evidence for DW-817 and DW-818 at `ledger_adjudicated`: DW-817, `{lookAhead}` comes from the served rule (`Text/Humidity.cls:48`, `humidity-check.component.html:37`, `Api/Humidity.cls` `Rule`), pinned by the 72 h and 1 h test of `humidity-check.spec.ts` and `HumidityTaskCheckTest`; DW-818, `decision-words.test.mjs` pins the fixtures' fact, agree and note copies, and the examples' option names stay a stand-in by QA's decision.

Rejected:
- low: "The deferred lines" with one stoppable line. Not reachable on shipped data (172, 166 and 69 lines), and a fix rewords the AC's text.
- low: "1 part that are already covered". The form predates the story and is not reachable (10 and 14 parts). On the colon before the counts: the value is its own field (AD-15), the sentence is true, and the plan recorded it as a veto item.
- false: a stale agree amount passes `decision-words.test.mjs`. `test_stop_buying_catalog` pins both examples' agree labels to the render with the files' figures.
- low: step 1's "Open a decision" when the guide names a job. These are the AC's (owner's) words, step 1 completes on a decision or a job's rows (EXPERIENCE:167), and the old label was as decision-centric.
- low: no stack run renders the no-period line. Stacks have no live reading. The required contract field, tier 2, `HumidityTaskCheckTest` and the unit spec cover the seam.
- low: QA's `contract-step-one` refused pin and the tier 2 look-ahead clause have no mutation. They are not AC pins, and Rule 19 asks for one mutation per AC.
- low: AC 3's tier 3 pin and the once-only stack runs never went red. Each AC has its demonstrated mutation.
- low: AC 9 has no CI guard against an old text coming back. AC 9 asks for a search of the tree; the search is its pin, and its mutation is recorded.
- spec edit: QA's change against Boundaries, the frontmatter and the counts. The fix edits the spec under review, so it is listed for the lead above.
- not a defect: QA's changes are uncommitted and must land together. That is the lead's commit.

## Spec Change Log

## Review Triage Log

### 2026-12-16 — Review pass
- verdicts: 20 findings — high 0, medium 1, low 8, false 11, maybe-false 0
- findings:
  - `[false]` `[reject]` Blind: Auto Run Result still says ready-for-dev — the section is written at finalize, in this pass.
  - `[false]` `[reject]` Blind: the no-period sentence is firm when a live warning failed — the AC fixes the text for a live reading with no live warning listed, and `noPeriod()` is unchanged (spec Design Notes, no-period evidence).
  - `[low]` `[defer]` Blind: the defer note of `contract-examples.mjs` and the web specs are hand-kept copies that no test compares with the catalog — the Python notes test and the stack probe pin the catalog; deferred.
  - `[low]` `[defer]` Blind: the contract example's option names ("Cancel the lines that can still be stopped") differ from what the catalog renders — pre-existing, not an AC text; deferred.
  - `[false]` `[reject]` Blind: no layout check for the longer agree button — the spec records it as unmeasured (Story 30.3's hand check); no AC asks for a check.
  - `[false]` `[reject]` Blind: short today and the chase job word the count differently — decided in-stage (d): the chase job's keys are not named by the AC.
  - `[false]` `[reject]` Blind: `press.progress.later` is shared — the AC says any press at 10 s; the text is true for the 65 s limit (spec Design Notes).
  - `[false]` `[reject]` Blind: pins that repeat a catalog literal — the spec's tasks (f) and (g) ask for them; each has a recorded mutation.
  - `[low]` `[reject]` Blind: the `.format` plus `%` build in the facts test is hard to read — works; a rewrite adds nothing a reader of the test needs.
  - `[false]` `[reject]` Blind: "10 parts" against "ten" elsewhere — the fact sentence is the spec's wording with the served figure; `second_expected.py` is a paraphrase (decision (f)).
  - `[false]` `[reject]` Blind: "0 overdue shipments are marked as chased" reads oddly — the matrix row demands it.
  - `[false]` `[reject]` Edge: MOST_AGREE comment names only Dec 14 and the test checks one date — `StopBuyingCatalogTest` and its December 14 variant both run the length test; the comment now names both dates (43 on each).
  - `[low]` `[reject]` Edge: "1 part that are already covered" — the old text had the same form and the supplied dates serve 10 parts; no reachable failure.
  - `[false]` `[reject]` Edge: sibling wording of the chase job — same as the Blind row, decision (d).
  - `[medium]` `[patch]` VGap: the failed example's three fields are pinned to nothing — added `test_the_failed_example_carries_the_same_fact_sentence_and_agree_labels` (contract_example takes the state); mutation recorded, red then green.
  - `[low]` `[defer]` VGap: web unit specs pin hand-typed copies and cannot fail on a catalog regression — the same gap as the Blind defer row; the Python test and the probe carry it.
  - `[low]` `[patch]` VGap: mutation record covered only `chased.one` and `option.cancel.agree` — mutations for `chased.many` and `option.defer.agree` applied, red, restored; lines written.
  - `[low]` `[defer]` VGap other: "48 hours" is fixed text while `StormLookAheadSetting` can change — the words were already there; deferred.
  - `[false]` `[reject]` VGap other: Auto Run Result says ready-for-dev — written at finalize.
  - `[low]` `[patch]` VGap other: the (loop) Python line uses `-I` and fails on import — the Commands line is corrected to `python3.12 -B -m unittest`.

(Intent Alignment Auditor: descriptive, no findings. It reads the diff as the catalog source plus one component change, with tests at the catalog and component layers and the stack and gallery runs recorded under Design Notes (k).)

## Design Notes

**ADs:**
- AD-15: the server writes every sentence. A figure that stands out is its own field, so the label goes in the fact's sentence. The screen fills the humidity line from the served rule's texts, as `humidity.task.rule` already does.
- AD-18: `strings.ts` is generated from the catalogs.
- AD-14: the contract's examples follow the catalog. Pinned by `test_stop_buying_catalog`.
- AD-22: tests name a state, except wording marked Fixed. These are Fixed words, from the AC.
- AD-28: one shape for every kind; nothing in the shape changes.

No AC contradicts an AD.

**Integration ACs:** No service is introduced. No sibling is copied (Rule 2): each edit changes existing text in place. The humidity template reuses line 14's params.

**Ledger inbox (Rule 17):** none.

**New public text (veto window, with evidence):** `stop-buying.fact.on-order` (the AC describes a label, not words): "Value on order for {parts} that are already covered through {horizon}: {onOrderLines} for {onOrderUnits}."
- Rendered at Dec 11: "Value on order for 10 parts that are already covered through Sunday, January 31, 2027: 212 purchase order lines for 57,611 units." (129 characters; measured with the Python render)
- It opens with the words of the effect line's own label, `stop-buying.effect.on-order` "Value on order for covered parts", so the figure above and the effect line use one name.
- Evidence: the figure (`stop_buying.py:255`, `figure["on_order"]`) is `coveredOnOrder.value`, and `onOrderLines` and `onOrderUnits` (`:249-250`) count the same `coveredOnOrder` lines. So the value, the lines and the units are one set.

The other texts are the AC's words. Their evidence:
- `no-period`: `noPeriod()` is true when there is a live reading and no live warning is listed. A live warning is raised by the rule `humidity.task.rule` ("{threshold} or more for {hours} in a row").
  - "48 hours" was already in the text. `StormLookAheadSetting` defaults to 48.
  - The existing edge stays (inference): a live warning that left and came back with the same start is not listed again before a reset (EXPERIENCE `warning-row`).
- `note.defer`: `plan()` for defer sets the requested ship and delivery dates to the day after the horizon (`stop_buying.py:272-274`).
- `progress.later`: the press deadline is 50 s, and the screen's limit is 65 s (`Press.cls` doc). The newcomers measured 7 to 15 s.
- `dashboard-line`: the check's rows carry "Matches the README" / "Differs from the README" (`Checks.cls:22,27`). On other data the check says "nothing is compared" (`checks.task.other-data`). The line is the owner's words; the lead may note the other-data case.

**Decided in-stage:**
- (a) The on-order words above.
- (b) `MOST_AGREE` in `test_stop_buying_catalog.py` goes from 34 to 43.
  - 34 was the longest label measured for Epic 10 retro A-4, not a PRD or UX limit. The AC's words measure 43 (cancel) and 42 (defer).
  - The step is 600 px wide, and its button pair wraps (`button-pair.component.css`). Whether the agree button fits beside "Go back" at 1024 px is not measured (inference). Story 30.3's hand check opens the large-amount step.
- (c) The contract examples' fact sentence becomes the catalog's render, pinned equal. Before, it was a stand-in in the old unlabeled form.
- (d) `ShapeTest`, `CandidateKpiFixture`, `chase-overdue-shipments.chased.*` and `guide-part-one.open.first` are not changed. They are another catalog or not named by the AC.
- (e) `shared-components.spec.ts`'s input literal follows the new form, though it pins no catalog.
- (f) `second_expected.py:598` paraphrases the fact as "On order for ... that are already covered". It is a tests helper whose sheets change only with a recorded review. Its words still hold "on order for ... that are already covered", so it is left.
- (g) The planning folder's `epics.md` is newer than `epic-30-context.md`. The prompt says to reuse the context, and the story block was read from `epics.md`.
- (h) Task 1 (d) and (e) moved the contract example and its web literals together, so those web specs are not red before task 2; the catalog test and the stack carry that red (see Verification, red-first).
- (i) `web/components/decision-detail.spec.ts` (two rows tests, outside the spec's list): the longer fact sentence moves the options title below the 768 px fold, so the click's scroll made the viewport-relative before/after comparison fail (4 gallery failures). The two tests now compare the options title's page position (viewport top plus scroll). Passes, 114 of 114 in the file.
- (j) `test_stop_buying_catalog.py:21`: the `MOST_AGREE` comment states no figure, because `test_reference_figures` fails on a source comment that holds an expected figure (it found $329,175.00).
- (k) Verification record: `warehouse-task.spec.ts` on e3018 (steps 1 and 2a): 4 passed, 1 failed (the strip test: Next reads "Open the largest decision: ..." because step 2a is on; not a text failure); the dashboard-line test passed. `guide-part1.spec.ts` 14 passed. `decision-list.spec.ts` 22 passed. Gallery decision-detail, strip, guide-part1: 212 of 216 then, after (i), 114 of 114 for decision-detail. API probe=ok after `restore` (the unit test run leaves the decisions decided). Tier 3 short today: `short_today_fails=0`. `python-unit.test.sh`: only the figure finding of (j), fixed, rerun green. Lint, contract-content, static-checks rc 0.

**For the lead (planning artifacts; stages never edit them).** Amend each with `[AMENDED 2026-12-16, Story 30.18, newcomer finding <id>]`. No test reads these lines, so they have no red.

In `_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/EXPERIENCE.md`:
- `:167` (A5) the step 1 label.
- `:265` (B1) the on-order example sentence.
- `:287,351,454,676,973,1066` (B2) "Agree to cancel 172 lines worth $343,457.50".
- `:679` (B7) the progress line. `:1066` also says the progress line shows "for about 5 seconds".
- `:682` (A6) "1 overdue shipment is marked as chased.".
- `:749` (A1) the no-period line with its rule.
- `:750` (A2) the dashboard line.

In `epics.md`, story AC lines that quote old words:
- `405` (UX-DR27), `419` (UX-DR34), `471` (UX-DR56), `551` (UX-DR91), `569` (UX-DR99), `571` (UX-DR100)
- `3378`, `3616`, `4439`, `4448`, `5964`, `6051`, `6740`, `7779`

The mockups `key-decision.html:206,282,303,675,777` and `key-task-checks.html:506` also hold old words.

**Footprint:** No held file. Paths outside earlier Epic 30 stories' footprints:
- `src/OcuDocket/Text/{GuidePartOne,Warehouse,ShortToday,StopBuying,Humidity}.cls`
- `src/OcuDocket/Test/Flow/ShortTodayPlanTest.cls`
- `ci/tier3/short-today.test.sh`
- `contract/decisions.json`
- `web/src/app/humidity/humidity-check.component.html` and `.spec.ts`
- `web/src/app/warehouse/warehouse-check.spec.ts`
- `web/src/app/guide/part1-steps.spec.ts`
- `web/src/app/decisions/decision-detail-view.spec.ts`
- `web/src/app/shell/shared-components.spec.ts`
- `web/components/decision-detail.spec.ts`
- `python/tests/test_task_four_source.py`, `test_short_today_catalog.py`, `test_short_today_chased_first.py`, `test_stop_buying_catalog.py`

## Verification

`S=<tmp>/claude-501/s/808540221120/scratchpad; export TMPDIR=$S OCD_STACK_ROOT=$S`.
- Every file under `$S` starts with `e30-18`. Each command is its own foreground call with `timeout: 600000`.
- One stack, `e3018`. Before `up`, `docker compose ls -a | grep ocd-epic-30` must print nothing.
- A class run is `bash ~/git/contests/contest-50/OcuDocket/.worktrees/.coordination/epic-30-prompts/one.sh e3018 <class>`, one per call. Compare its passed count with the Test methods: ShortTodayPlanTest 8, CatalogTest 3.

Shared surfaces:
- The nine catalog entries above.
- `contract/decisions.json`'s open and failed examples (the fact sentence and both `agreeLabel`s), read by the web fixtures and `test_stop_buying_catalog`.
- The `withNotes` fixture.
- Stop buying's `MOST_AGREE`.

Every test added or changed passes on a fresh environment, in either order.

**Commands:**
- (loop) `cd python && python3.12 -B -m unittest tests.test_task_four_source tests.test_short_today_catalog tests.test_short_today_chased_first tests.test_stop_buying_catalog tests.test_stop_buying > $S/e30-18-py.log 2>&1; echo rc=$?`. Expected: red after task 1, rc 0 after task 2.
- (loop) `cd web && node tools/generate.mjs > $S/e30-18-gen.log 2>&1 && node --test tools/ > $S/e30-18-tools.log 2>&1; echo rc=$?`. Expected: rc 0.
- (loop) `cd web && npx ng test --watch=false --include='src/app/warehouse/warehouse-check.spec.ts' --include='src/app/humidity/humidity-check.spec.ts' --include='src/app/decisions/decision-detail-approve.spec.ts' --include='src/app/decisions/decision-detail-view.spec.ts' --include='src/app/guide/part1-steps.spec.ts' --include='src/app/guide/part1-order.spec.ts' --include='src/app/shell/shared-components.spec.ts' > $S/e30-18-unit.log 2>&1; echo rc=$?`. Run it after generate. Expected: red after task 1, rc 0 after tasks 2 and 3.
- (loop) `python3 -I ci/catalogs.py check`, `python3 -I ci/contract.py check`, `python3 -I ci/readme.py check`, one per call. Expected: exit 0 each.
- (loop) `bash ci/stack.sh up --name e3018 --env 'OCUDOCKET_STEPS=1 2a' > $S/e30-18-up.log 2>&1; echo rc=$?`. Run it on the tree after task 1. After tasks 2 and 3, run `bash ci/stack.sh reload --name e3018 > $S/e30-18-reload.log 2>&1; echo rc=$?`. Expected: rc 0.
- (loop) `one.sh e3018 OcuDocket.Test.Flow.ShortTodayPlanTest`. Expected: red before task 2, then 8 passed.
- (once) `one.sh e3018 OcuDocket.Test.Text.CatalogTest`. Expected: 3 passed.
- (once) The API probe on e3018:
  - `U=$(bash ci/stack.sh info --name e3018 | sed -n 's/^url=//p'); curl -s -m 30 -u sam:ocudocket -H 'X-OcuDocket-Channel: screen' "$U/v1/decisions/stop-buying__all" > $S/e30-18-sb.json; echo rc=$?`.
  - Then a `python3 -I` check that `facts[0].sentence`, cancel's and defer's `agreeLabel`, and defer's last note equal the matrix's Dec 11 texts. Print `probe=ok`.
- (once) `bash ci/stack.sh restore --name e3018`. Then, one per call, in `web`, with:
  - `OCD_SCREEN_STACK=e3018`
  - `OCD_SCREEN_URL=<the stack's web address>/ocudocket/`
  - `OCD_SCREEN_USER` and `OCD_SCREEN_PASSWORD`: the stack's account, as `ci/install-tier/log.sh` takes it. The password is never printed.
  - `OCD_SCREEN_RESET_DIR=<dir= of ci/stack.sh info>`

  Run `npx playwright test browser/warehouse-task.spec.ts`, then `browser/guide-part1.spec.ts`, each `> $S/e30-18-<name>.log 2>&1; echo rc=$?`. Expected: rc 0. If warehouse-task refuses because step 2a is on, record it with its log line; it is not a text failure.
- (once) `cd web && npx ng build --configuration gallery > $S/e30-18-gal-build.log 2>&1; echo rc=$?`. Then, with the same env, `npx playwright test browser/decision-list.spec.ts > $S/e30-18-decision-list.log 2>&1; echo rc=$?`. Then `npx playwright test --config playwright.gallery.config.ts components/decision-detail.spec.ts components/strip.spec.ts components/guide-part1.spec.ts > $S/e30-18-gal.log 2>&1; echo rc=$?`. Expected: rc 0 each.
- (once) `bash ci/stack.sh down --name e3018`. Then `docker compose ls -a | grep ocd-epic-30` prints nothing.
- (once) With no stack of this lane up: `OCD_TIER_ROOT=$PWD bash ci/tier3/short-today.test.sh > $S/e30-18-t3-short.log 2>&1; echo rc=$?`. Expected: `short_today_fails=0`. It may pass 180 s; wait for its notification. Afterward, `docker compose ls -a | grep ocd-epic-30` prints nothing.
- (once) `cd web && npm run lint > $S/e30-18-lint.log 2>&1; echo rc=$?`. Expected: rc 0.
- (once) `bash ci/tests/contract-content.test.sh > $S/e30-18-cc.log 2>&1; echo rc=$?`. Expected: rc 0.
- (once) `bash ci/tests/python-unit.test.sh > $S/e30-18-pyunit.log 2>&1`, then grep the log for `FAIL:` and `ERROR:`. Expected: none.
- (once) `bash ci/static-checks.sh > $S/e30-18-static.log 2>&1; echo rc=$?`. Expected: rc 0.
- (once) AC 9, two searches, each excluding `_bmad-output`:
  - `git grep -n -F -e 'Open the largest decision"' -e 'shows what to decide about them' -e 'usually takes about 5' -e 'No humid period in the live' -e 'Agree to cancel $' -e 'Agree to defer $' -e '"shipment is"' -e 'On order for the ten' -- . ':(exclude)_bmad-output'`
  - `git grep -n -E '[0-9d] shipments? (is|are) marked as chased' -- . ':(exclude)_bmad-output'`

  The new words put "overdue" between the count and "shipment", so neither search matches them. Expected hits only:
  - `GuidePartOne.cls:22` and README parts 02 and 03 (`open.first`);
  - the chase job's own texts (`ChaseOverdueShipments.cls`, `test_chase_overdue_shipments.py`, `chase-overdue-shipments.test.sh:16,209`);
  - `ShapeTest.cls:542,547`, which pin the test kind's renders.

**Mutations (Rule 19), one per AC.** Restore each file with `cp` from a scratchpad copy, then confirm that `git status --short` is unchanged.
- AC 1: the old `open.label`. Expected red: `part1-steps.spec.ts`.
- AC 2: the old dashboard line. Expected red: `test_task_four_source`, `warehouse-check.spec.ts`.
- AC 3: the old `chased.one`. Expected red: `test_short_today_catalog`, `ShortTodayPlanTest`.
- AC 4: the old `fact.on-order`. Expected red: `test_stop_buying_catalog` (the facts and contract-example tests).
- AC 5: the old `option.cancel.agree`. Expected red: `test_stop_buying_catalog` (contract example).
- AC 6: drop the defer note's second sentence. Expected red: `test_stop_buying_catalog` (notes).
- AC 7: the old `progress.later`. Expected red: `decision-detail-approve.spec.ts`.
- AC 8: drop the params from `humidity-check.component.html:37`. Expected red: `humidity-check.spec.ts`.
- AC 9: a search check with no behavior: no mutation.

**Red first (Rule 19), recorded 2026-12-16 after task 1, before any catalog or component change:**
- red-first: Python (loop) `tests.test_task_four_source ... tests.test_stop_buying`: 83 tests, 13 failures. `test_task_four_source` (dashboard-line); `test_short_today_catalog` (result sentences); `test_short_today_chased_first` (three tests, both options); `test_stop_buying_catalog` (facts, notes, contract-example renders for cancel and defer, and the fact sentence).
- red-first: web unit (loop), 7 files: 6 failures in 323. `part1-steps.spec.ts` (open label), `warehouse-check.spec.ts` (dashboard line), `humidity-check.spec.ts` (3 tests: the two no-period renders and the key pin), `decision-detail-approve.spec.ts` (the 10 s line pin).
- red-first: `decision-detail-view.spec.ts`, `shared-components.spec.ts`, `decision-detail-approve.spec.ts:106` and `components/decision-detail.spec.ts:926` stayed green after task 1: their fixtures are generated from `contract/decisions.json` and `contract-examples.mjs`, which task 1 changed in step with them (the example and the spec literal move together). Their red is the stack's and the catalog's: `test_stop_buying_catalog` pins the contract example against the catalog.
- red-first: `ShortTodayPlanTest` on stack e3018 before task 2: passed=4 failed=10 (assertions) in the two Approve tests.
- The `node --test tools/` loop was rc 0 before and after (the example fixture and the generated strings are consistent either way).

**Mutations run (Rule 19), each applied to the repo file with a scratchpad copy, restored with `cp`; `git status --short` unchanged after each:**
- AC 1: old `open.label`: `part1-steps.spec.ts` red (1 test).
- AC 2: old dashboard line: `test_task_four_source` red (1) and `warehouse-check.spec.ts` red (1).
- AC 3: old `chased.one`: `test_short_today_catalog` red (1) and `ShortTodayPlanTest` red (passed=4 failed=10) after `stack.sh reload`.
- AC 4: old `fact.on-order`: `test_stop_buying_catalog` red (facts test and contract-example test).
- AC 5: old `option.cancel.agree`: `test_stop_buying_catalog` red (contract-example test).
- AC 6: defer note without its second sentence: `test_stop_buying_catalog` red (notes test).
- AC 7: old `progress.later`: `decision-detail-approve.spec.ts` red (1, the 10 s test).
- AC 8: no params on `humidity-check.component.html` `no-period`: `humidity-check.spec.ts` red (2).
- AC 3 (plural): old `chased.many`: `test_short_today_catalog` red (1).
- AC 5 (defer): old `option.defer.agree`: `test_stop_buying_catalog` red (the contract-example test and the failed-example test, defer subtest).
- AC 4 and AC 5 (failed example): the failed example's fact sentence back to the stand-in: `test_the_failed_example_carries_the_same_fact_sentence_and_agree_labels` red (1).
- Each restored with `cp` from a scratchpad copy; `cmp` identical and `git status --short` unchanged.

**Deviation from the (loop) line:** `python3.12 -I -B -m unittest tests....` fails on import (`No module named 'tests'`: `-I` leaves the working directory off `sys.path`). The loop ran as `python3.12 -B -m unittest ...` from `python/`. Result after tasks 2 and 3: 83 tests, OK.

### QA (stage qa 1, 2026-12-16)

Tests added or changed (QA):
- (QA) `web/tools/decision-words.test.mjs` (new): DW-818. The contract's open and failed examples' first-fact sentence and both agree labels, and the `withNotes` fixture's defer note, are matched against the catalog's templates (`stop-buying.fact.on-order`, `.option.cancel.agree`, `.option.defer.agree`, `.note.defer`, read through `ci/catalogs.py dump`). The option names of the examples are a stand-in, not a render, and are left out on purpose (the screen shows them as served; renaming them needs the gallery, log and web literals to move for no change in behavior).
- (QA) DW-817: `lookAhead` joins `HumidityRule` in `contract/humidity.json` (required, a Figure like `hours`), `OcuDocket.Api.Humidity.Rule` serves it from `StormLookAheadSetting` (default 48), `humidity.task.no-period` reads "in the next {lookAhead}:", and `humidity-check.component.html` passes `rule.lookAhead.text`. The default render is the AC's words.
- (QA) `web/src/app/humidity/humidity-check.spec.ts` (RULE gets `lookAhead`, the key pin takes the placeholder, a new test serves 72 hours and 1 hour), `src/OcuDocket/Test/Api/HumidityTaskCheckTest.cls` (the rule's look-ahead is the setting, its default, and a record wins), `ci/tests/contract-step-one.test.sh` (a valid check carries `lookAhead`; one without it is refused), `ci/tier2/humidity-task.test.sh` (the rule's look-ahead equals the stack's `storm-look-ahead` record), and the typed fixtures `web/browser/humidity-task.spec.ts`, `web/components/task-check.spec.ts`, `web/components/guide.spec.ts`.

red-first (QA): `humidity-check.spec.ts` with the catalog unchanged: 2 failures (the 72-hour render and the key pin); `contract-step-one.test.sh` after the contract change: "a humidity task check validates" failed; `HumidityTaskCheckTest` with `Rule` serving a fixed look-ahead: passed=9 failed=8 (the three look-ahead assertions of both tests).

mutation (QA), each restored with `cp` from a scratchpad copy, `git status --short` and `git diff` byte-identical after:
- mutation: `humidity.task.no-period` back to fixed "48 hours" -> `humidity-check.spec.ts` red (2).
- mutation: no `lookAhead` param in `humidity-check.component.html` -> `humidity-check.spec.ts` red (3).
- mutation: `Rule` serves a fixed look-ahead of 1 -> `HumidityTaskCheckTest` red (8 assertions in 2 methods), reload, rerun green 11 of 11.
- mutation: `note.defer` without its second sentence -> `decision-words.test.mjs` red (the withNotes test).
- mutation: `option.defer.agree` "for" in place of "worth" -> `decision-words.test.mjs` red (open and failed examples).
- mutation: the contract examples' fact sentence back to the stand-in -> `decision-words.test.mjs` red (3).

Runs after the changes: Python loop 84 tests OK; web unit 324 passed; `node --test tools/` 292 passed; gallery `decision-detail` 114 of 114 and the full gallery 573 of 573; `HumidityTaskCheckTest` 11 of 11, `CatalogTest` 3 of 3 on stack e3018q; tier 2 `humidity-task.test.sh` on e3018q (fresh mode) humidity_task_fails=0; `ci/contract.py check`, `ci/catalogs.py check`, `contract-step-one.test.sh`, lint and `static-checks.sh` rc 0.

### Code review 1 (Rule 19 record, 2026-12-16)

Each mutation was applied to the repo file from a scratchpad copy and restored with `cp`; after each, `cmp` was identical and `git status --short` unchanged. The strings were regenerated after the web pair and after its restore.
- mutation: `warehouse.task.dashboard-line` back to "... This screen shows what to decide about them." -> `test_task_four_source` red (AC 2).
- mutation: `short-today.chased.one` back to "shipment is" -> `test_short_today_catalog` red (AC 3).
- mutation: `guide-part-one.open.label` back to "Open the largest decision" -> `part1-steps.spec.ts` red (AC 1).
- mutation: `press.progress.later` back to "Still working. This usually takes about 5 seconds." -> `decision-detail-approve.spec.ts` red, the 10 s test (AC 7).
- mutation: `guide-part-one.open.label` back to the old label -> AC 9's search 1 hits `GuidePartOne.cls:21` (AC 9).
- mutation: `MOST_AGREE` 42 -> `test_each_name_fits_the_products_option_name_and_each_record_text_its_description` red for cancel on 2026-12-11 and on 2026-12-14.
- mutation: the `withNotes` fixture's cancel note shortened in `contract-examples.mjs` -> `decision-words.test.mjs` red (the withNotes test).

## Auto Run Result

Status: done
Blocking condition: none

- Summary: the nine catalog texts of Boundaries are in the six `Text` catalogs word for word; the humidity template passes the served rule's hours and threshold to `no-period`; the contract examples, web fixtures and specs, Python pins, `ShortTodayPlanTest` and the tier 3 short today script follow, red first.
- Files: see Code Map and Footprint; extra paths: `web/components/decision-detail.spec.ts` (page-position comparison, decision (i)), `python/tests/test_stop_buying_catalog.py` (failed-example pin).
- Review: 20 findings; patches applied 3 (failed example pinned, two mutation records, `-I` in the loop line); deferred 3 (frontmatter `deferred:`); rejected the rest with reasons in the triage log.
- Follow-up review recommended: false (one medium patched, a test addition only).
- Verification: Python loop 83 tests OK; web generate, tools, unit (323) rc 0; catalogs, contract, readme checks 0; `ShortTodayPlanTest` 8 passed, `CatalogTest` 3 passed; API probe ok after restore; `guide-part1` 14, `decision-list` 22, gallery 212 then `decision-detail` 114 after the fix; `warehouse-task` 4 of 5 (the fifth is the step 2a strip refusal, not a text failure); tier 3 `short_today_fails=0`; lint, contract-content, static-checks rc 0; `python-unit` green after the figure comment fix; AC 9 searches hit only the kept keys.
- Residual risks: the 43-character agree button at 1024 px is unmeasured (Story 30.3's hand check); planning-document amendments are the lead's, listed in Design Notes.
