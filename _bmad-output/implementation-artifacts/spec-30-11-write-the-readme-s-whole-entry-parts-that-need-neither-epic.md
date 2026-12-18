---
title: "Story 30.11: Write the README's whole-entry parts that need neither Epic 33 nor Epic 21"
type: 'chore'
created: '2026-12-15'
status: 'done'
baseline_revision: '1d590e70c46f49fca53ec674a1c2760db586a082'
baseline_commit: '1d590e70c46f49fca53ec674a1c2760db586a082'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
warnings: [oversized]
deferred:
  - summary: >-
      Story 30.5 (release step): place the IPM Package Deployment and Online Demo rows of the Bonus Table, in the template's place,
      from the owner-approved snapshot of 2026-12-14 word for word, once the package is published with the Open Exchange listing
      and the demo serves the release; resolve their [AFTER release] markers then (the zpm registry name; the demo's sign-in), and
      re-check the TL;DR's demo sentence the same day.
    evidence: |-
      Snapshot text, IPM Package Deployment row, Proof cell (word for word, marker included):
      `zpm "install ocudocket"` [AFTER release: the exact name once published]. To verify the install: `Write ##class(OcuDocket.Core.SavedCopy).IsReady()` prints 1, and the install prints a `CHECK` line for each of the 17 tables and each reference figure (see "Install into your own instance with IPM").
      Added: +
      Snapshot text, Online Demo row, Proof cell (word for word, marker included):
      https://demo.ocudocket.com/ [AFTER release: the sign-in, if any, goes here]. Some controls are switched off on the demo and listed under "The online demo".
      Added: +
      Story 30.11 AC 1 (epics.md, Story 30.11): these two rows are not placed by 30.11; "a DW-n routed to 30.5".
      The release step must also check: the demo's gate is off and "Enter the demo" shows at https://demo.ocudocket.com/ocudocket/; the
      tour's demo links open their views after that sign-in; the demo serves the release's steps (the five kinds listed).
    location: docs/readme/05-bonus-table.md (rows go between "Docker Container Usage" and "Implement an InterSystems Community Idea")
    severity: med
  - summary: >-
      Tour steps 2 and 3 and "Five minutes as Sam" assume the decision stop-buying__all is still open: on the shared demo another visitor
      may have approved it (the demo resets 5 minutes after the last change), and on a local install a second tour needs ./reset.sh.
    evidence: |-
      Blind hunter and edge-case hunter, same claim. The text is the spec's Design Notes text, so adding a sentence is new public text (veto
      item); Story 30.3 rehearses each tour step on the release candidate and can settle whether a one-line note (reset, or wait for the demo
      reset) is wanted. Not a false claim: the steps say what happens when the decision is open.
    location: docs/readme/02-tour.md steps 2-3; docs/readme/03-five-minutes-as-sam.md
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** The README is assembled from `docs/readme/` parts that earlier epics wrote; nothing at its top says what OcuDocket is, how a juror tours it in three minutes or what Sam's Monday looks like, and there is no bonus table or "Why I built this". Several clear parts also lack what the published bonus definitions and the owner ask for (the SCO-only notice, the Docker part's warehouse task, Sam in the community idea part), `55-shipping-rule.md:34` claims more than a test pins (DW-495), and `docs/architecture.md:40` leaves the Superset report out of what the demo proxy passes (DW-754).

**Approach:** Add five new parts that sort before `09-online-demo.md` (TL;DR, tour, "Five minutes as Sam", "Why I built this", Bonus Table), placing the owner-approved texts word for word and writing the tour and Sam's story against the real routes and catalog labels; make the listed small edits to clear parts; pin all of it with one new tier 1 test, shown red first.

## Boundaries & Constraints

**Always:** Owner-approved texts (snapshot sections 1, 2, 4) are copied byte for byte apart from Markdown line wrapping and the removal of review-only markers; the snapshot file is never named or linked in the repository. Every new sentence is plain US English, true to the code (file and line in Design Notes), with no "only"/"first" comparison claim, no other entry named, no "undo" except in "no Undo"/"No Undo", never "every KPI", "all or nothing" only in a paragraph that also says "commits late", and "the main number of every decision opens the rows behind it" where that rule is stated. The tour and Sam parts state no figure (no number of two or more digits outside links). Every placed claim's repository path, section and link exists in the tree.

**Never:** Edit a held file (`held-files.txt`: `ci/readme.py`, `ci/static-checks.sh`, `docs/readme/12-second-dataset.md`, `38-short-today.md`, `39-order-short-parts.md`, `52-lots.md`, ...), `README.md`, `install.sh`, product code (`src/**`, `python/ocudocket*/**`, `web/**`, `mcp/**`), Tableau or Superset files, or planning artifacts. No fenced `sh`/`objectscript` block in a new part (static check: every such block needs a `ci-run` marker). No IPM or Online Demo bonus row, no survey/article/video row, no Status column, no listing text (section 3). No reword of a placed text: a claim the tree contradicts is a Planner decision.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Assembly order | `docs/readme/*.md` in C-locale name order | `01-tldr.md` first, `02-tour.md` second, then `03-`, `04-`, `05-`, then `09-online-demo.md` | test fails naming the first part out of place |
| Placed text drift | a word of the TL;DR, a Bonus row or "Why I built this" changed | the placed-text test fails naming the section | mutant must go red |
| Bonus rule | a row added out of template order, a blank Proof, an Added other than `+`, a Status column, an unknown title | the bonus test fails | never a row-count assertion |
| Dead claim | a backticked repository path, a section name or a tour route that does not exist | the claims test fails naming it | mutant: rename a path in a copy |
| Public-text slip | "only" (not in "read-only"), "undo" outside "no Undo", "every KPI", a British spelling, a `catalogs.BANNED` word, a two-digit number in tour/Sam | the public-text test fails naming the word | mutant per rule |
| Screen label drift | a quoted label in tour/Sam that is neither a catalog text, a README heading nor a phrase quoted in another part | the label test fails naming it | catalogs read through `ci/catalogs.py collect` |

</intent-contract>

## Code Map

- `docs/readme/09-online-demo.md` -- today's first part; the new parts sort before it. Its owner paragraph is pinned by `ci/tests/wording-readme.test.sh` (`check_demo`): do not touch it.
- `ci/release-tree.sh:45-56` -- the README is `docs/readme/*.md` in name order (shell glob, C locale), one blank line between parts. Not held, not edited.
- `ci/tests/wording-readme.test.sh:60-62,124-131` -- `loose_claims`: any README part paragraph (a bullet or numbered item is its own paragraph) with "all or nothing"/"guarantee" and no "commits late" fails; any part with "every KPI" fails. The new parts must pass it as is.
- `ci/static-checks.sh:131-145` (held, read only) -- no absolute machine path in `docs/readme/`; every fenced sh/objectscript block needs `<!-- ci-run: name -->`; `10-install.md` keeps `./install.sh`, `docker compose up -d`, `sam`/`ocudocket`, the address, the WSL 2 line; no "tested on" in `10-install.md`.
- `ci/readme.py` (held, read only) -- compares figure markers and flags any unmarked number of 3+ significant digits equal to a loaded owner's figure; `release/steps` today is `0` only.
- `ci/catalogs.py:29-42,46-` -- `BANNED` and `BRITISH` lists and `collect(root, [])` (every catalog key to its text); reuse, as `python/tests/test_readme_feed_health.py:36-47,78-84` does.
- `python/tests/test_readme_feed_health.py` -- sibling the new test extends (pattern: read parts, catalog via `ci/catalogs.py`, banned/British check).
- `ci/tests/python-unit.test.sh:28` -- tier 1 runs `python -I -B -m unittest discover -s tests -t .` in `python/`: a new `python/tests/test_readme_*.py` is discovered with no registration.
- `web/src/app/shell/app.config.ts:16` (`withHashLocation()`), `web/angular.json:26` (`baseHref: /ocudocket/`), route files `web/src/app/{decisions,log,settings,feeds,on-time,lots,humidity,warehouse}/routes.ts` (`path: 'decisions/:uid'`, `'log'`, `'supplier-kpi'`, `'next-expiring-lot'`, `'humidity-alerts'`, `'warehouse-dashboard'`, `'feeds'`); task-check routes need the guide on (`task-check/task-check-route.ts:7,13-14`), and the guide is on by default (`shell/frame.ts:77`).
- `src/OcuDocket/Text/*.cls` -- the catalogs (the screen's `web/src/generated/strings.ts` is generated from them and gitignored). Labels used: "Enter the demo", "Sign in", "Today", "This week", "Later", "Money at risk", "Deadline", "To do and watch", "Warehouse KPIs", "The four tasks", "Supplier performance KPI", "Next-expiring lot API", "Humidity alerts", "Warehouse dashboard", "Open it", "Open the largest decision: Stop buying parts that are already covered.", "See the lines", "Recommended option", "Cautious option", "Leave as is", "Approve", "Done.", "See it in the decision log", "Changed", "Decision log", "Matches the README", "Changed since the last reset", "Differs from the README", "Other views".
- `python/ocudocket/kinds/stop_buying.py:1-2,17-20` -- uid `stop-buying__all`; options cancel (recommended), defer (cautious), keep (leave as is); effect of cancel/defer is the value on order for the covered parts before and after. `web/src/app/decisions/approve-press.ts:146-152` -- an applied answer marks the decision count and the moved KPI tiles "Changed" and shows "Done." with the effect (`approve-notice.component.html:3-13`).
- `src/OcuDocket/Flow/MinimumDays.cls:1-25` and `ci/tier3/shipping-rule.test.sh:16-18,208-212` (held, read only) -- after relax-14 the shippable units are `stock.shippable.14.units`: the one figure a test pins as moving (DW-495). `python/ocudocket/engine/figures_2a.py:164-177` -- savings and `supply.short/covered` stay at `stock.DEFAULT_MINIMUM_DAYS`.
- `expected/supplied/2026-12-11/step-2a-engine.json` -- `supply.saves.0.value` 96135.00 + `supply.expires-unused.0.value` 477062.00 = `supply.expires-unused.21.value` 573197.00 (the only side-by-side pair `55-shipping-rule.md` shows); the 21/14/7 expires-unused figures, which do not add up to the savings by 1, are not stated (Epic 13 retro item 5).
- `demo/caddy/Caddyfile:10-15` -- the proxy passes the Superset report's page, its listed static files and its read calls (DW-754). AD-24 Rule bullet 2 says the same.
- `module.xml:10,18,40`, `src/OcuDocket/BI/ShippableStock.cls:7` (`DependsOn = SC.Data.ProductInventory`), `src/OcuDocket/BI/SupplyShipments.cls:7`, `src/OcuDocket/Product/Dataset.cls:351,355` (`SC.Core.Util.DataLoader`), `src/OcuDocket/Product/Analysis.cls:62,80,217`, `docs/readme/40-ipm.md:9-12` (`enable -map -ns SC`) -- why the package does not install on plain IRIS (no `SC` namespace, no `SC.*` classes). Not resting on any line of the held `Installer.cls`.
- `docs/readme/36-no-undo.md`, `39-move-suppliers.md:29`, `docs/architecture.md:82` -- No Undo; the timeout limit word for word; put-back failure stops changes.
- `docs/readme/16-tableau.md:3,5,11,13` -- workbook, three views, Tableau Desktop against a local install, the decision: complete, no edit.
- `docs/readme/59-feed-health.md:3` -- purpose sentence without Sam (the community idea part).

## Tasks & Acceptance

**Execution:**
- `python/tests/test_readme_whole_entry.py` -- NEW, written first and run red (parts missing). Holds the snapshot's placed texts as constants (TL;DR, the placed Bonus rows, "Why I built this"), the template's twelve titles, and check functions over a root folder; each `test_*` runs a check on the repository and on a mutated temp copy that must fail. Checks: (a) name order: `01-tldr.md`, `02-tour.md` first and second; (b) placed texts equal after whitespace normalization; (c) bonus table: header `| Bonus Title | Proof | Added |`, titles a subsequence of the template order, each Proof non-blank, each Added `+`, no fourth column; (d) claims: every backticked repository path in the new parts exists, every section a new part names (`(see "X")`, `under "X"` for "No Undo", `the section "X"`) is a `##`/`###` heading of a part, every link is `https://demo.ocudocket.com/ocudocket/` or `http://localhost:52773/ocudocket/` plus an optional `#/` route matching a `path:` of `web/src/app/**/routes.ts` (`:uid` = `stop-buying__all`, read from `stop_buying.py`), and the demo and local link lists of `02-tour.md` name the same routes; (e) public text over the new parts (rules in Boundaries), using `catalogs.BANNED` and `catalogs.BRITISH`; (f) quoted labels in tour/Sam are catalog texts (substring of a `collect` value), README headings, or phrases quoted in another part; (g) the lead list of `02-tour.md` is six bullets in the AC's order (keys: "all or nothing", "before and after", "Cautious option", "back-test", "MCP server", "Five kinds"); (h) the due-date sentence; (i) `10-install.md`'s first body line starts "OcuDocket runs only on InterSystems Supply Chain Orchestrator." and still names the image, and its "### Try a warehouse task" follows both launch blocks and names "Warehouse dashboard"; `40-ipm.md`'s first paragraph holds "It does not install on plain InterSystems IRIS." and the part keeps `IsReady()`; `03-five-minutes-as-sam.md` links `#/warehouse-dashboard` (the Docker row's claim); (j) `59-feed-health.md` names Sam in its purpose sentence; `16-tableau.md` names the three views, `bi/tableau/OcuDocket.twb`, "Tableau Desktop", "local install" and "which supplier to call"; (k) `docs/architecture.md`'s demo-proxy paragraph names "the Superset report" (DW-754); (l) `55-shipping-rule.md` lacks "every figure that rests on it", its approving paragraph names the shippable stock and no other moving figure, it holds no `supply.expires-unused.21|14|7` marker, and in `expected/` saves.0 + expires-unused.0 = expires-unused.21 (DW-495, Epic 13 retro item 5). Rule 2: extends the pattern of `test_readme_feed_health.py` (catalog reuse) and `wording-readme.test.sh` (each check also fails on a mutant); a new file because both siblings pin one part each and `ci/static-checks.sh` is held.
- `docs/readme/01-tldr.md` -- NEW: `# OcuDocket`, `## TL;DR`, the TL;DR paragraph (marker removed; see Design Notes N1, N2). The snapshot was REPLACED 2026-12-15 on the Planner's N1 ruling (sha256 prefix `dcec1603260e3bcc`): the TL;DR now reads "plus three warehouse jobs and a storm warning"; re-read the file and copy it word for word.
- `docs/readme/02-tour.md` -- NEW: "A reviewer's three-minute tour" (text in Design Notes).
- `docs/readme/03-five-minutes-as-sam.md` -- NEW: "Five minutes as Sam" (text in Design Notes).
- `docs/readme/04-why-i-built-this.md` -- NEW: `## Why I built this` and the four paragraphs.
- `docs/readme/05-bonus-table.md` -- NEW: `## Bonus Table`, one sentence, the table with exactly these placed rows, in template order: Business Intelligence Visualization, Docker Container Usage, Implement an InterSystems Community Idea, Find a Bug in Supply Chain Orchestrator (N3, N4: the Build Your Own Dataset and Embedded Python rows are placed by Story 30.1 at Epic 21's merge, word for word; IPM and Online Demo by Story 30.5).
- `docs/readme/10-install.md` -- prefix line 3 with the SCO sentence; append "### Try a warehouse task" after the no-bash part.
- `docs/readme/40-ipm.md` -- append "It does not install on plain InterSystems IRIS." to the first paragraph (line 3).
- `docs/readme/55-shipping-rule.md` -- replace the first sentence of line 34 (DW-495; text in Design Notes).
- `docs/readme/59-feed-health.md` -- line 3: name Sam in the purpose clause.
- `docs/readme/36-no-undo.md` -- add the limit sentence (N2 (a), kept by the Planner; veto item U-262; text in Design Notes).
- `docs/architecture.md` -- line 40: add the Superset report to what the proxy passes (DW-754).

**Acceptance Criteria:**
- Given the five new parts, when `docs/readme/*.md` is joined in name order as `ci/release-tree.sh` does, then the TL;DR is the first part, the tour follows it, and the TL;DR, every placed Bonus row and "Why I built this" equal the owner-approved snapshot's words with no bracketed marker.
- Given the Bonus Table, when it is read, then its header is `Bonus Title | Proof | Added`, its titles follow the template order, every row is claimed with a Proof and a `+`, and no Build Your Own Dataset, Embedded Python, IPM, Online Demo, survey, article or video row is in it (the first two are Story 30.1's at Epic 21's merge); the IPM and Online Demo rows are recorded word for word for Story 30.5 (`deferred:`).
- Given the tour and "Five minutes as Sam", when they are read against the router and the catalogs, then every link opens a real route on the demo and on a local install, every quoted label is a real screen text, the lead list holds the six claims in the AC's order each pointing to where it is seen, the tour holds the due-date sentence, Sam's story goes from opening the screen to the approval, the moved figures, the log and one warehouse task, and neither states a figure.
- Given `10-install.md`, `40-ipm.md`, `59-feed-health.md`, `16-tableau.md`, `55-shipping-rule.md` and `docs/architecture.md`, when checked, then the SCO sentences, the warehouse task, Sam, the BI items, the narrowed shipping-rule claim (DW-495), the aligned side-by-side figures (Epic 13 retro item 5) and the Superset report (DW-754) are present as above.
- Given the story's checks, when run before the parts exist, then they fail (red first), and after the change every gate under Verification passes.

### Review Findings

Code review 2026-12-15 (`bmad-code-review`, tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 34 raw findings, 16 entries after grouping, 13 rejected). The placed texts (TL;DR, the four Bonus rows, "Why I built this") were compared by script with the snapshot (sha256 prefix `dcec1603260e3bcc`), in the parts and in the test's constants: equal after whitespace normalization. Each text patch below rewrites a sentence this story wrote (not a placed text) and is a veto-window item: old and new are given.

- [x] [Review][Patch] Sam's step 2 named an "Open it" button that guide step 1 does not show: the step has no `opens` (`web/src/app/decision-count/guide.ts:25-34`), and the guide marks the stop-buying row "Next step" (`decision-row.component.html:3-5`) [docs/readme/03-five-minutes-as-sam.md:6] (medium; the auditor graded it high). Old: `2. Sam presses "Open it". The decision says` New: `2. Sam opens the decision marked "Next step" on the list. The decision says`. Pin: `SAM_STEPS[1]`.
- [x] [Review][Patch] "Task check 4 sets each warehouse KPI's figure in this README" claimed more than task check 4 does: it has five rows (`src/OcuDocket/Test/BI/TaskFourTest.cls:46`), while "Warehouse KPIs" holds eight tiles and the README gives figures for two it does not set (`60-shippable-stock.md:3`, `51-on-time.md`) [docs/readme/10-install.md:42; docs/readme/03-five-minutes-as-sam.md:10] (medium). Old: `Task check 4 sets each warehouse KPI's figure in this README beside its figure now` New: `Task check 4 sets this README's figure for each KPI of task 4 beside its figure now` (both parts). Pins: check (i), `SAM_STEPS[5]`.
- [x] [Review][Patch] Tour step 2 said each option shows "its effect and its reason", but only the recommended option has a reason (`src/OcuDocket/Flow/Shape.cls:736`) and "Leave as is" has no effect (`python/ocudocket/kinds/stop_buying.py:226`) [docs/readme/02-tour.md:15] (medium). Old: `Each option is marked "Recommended option", "Cautious option" or "Leave as is", with its effect and its reason.` New: `Each option is marked "Recommended option", "Cautious option" or "Leave as is"; the recommended and cautious options show their effect, and the recommended option gives its reason.` Pin: `TOUR_STEPS[1]`.
- [x] [Review][Patch] Tour step 1 said "Short today lists the orders due now": a short-today decision is one per short part and decides which due lines ship whole and which wait; its rows are the shipments on the way (`38-short-today.md:3,7`, `src/OcuDocket/Text/ShortToday.cls:30`) [docs/readme/02-tour.md:14] (low). Old: `Short today lists the orders due now:` New: `When a part is short today, its decision is which of the lines due now ship whole and which wait:` (the due-date half after the colon is unchanged). Pin: `TOUR_STEPS[0]`.
- [x] [Review][Patch] A row another story places could go in without its owner-approved words pinned: `LATER_ROWS` added, and check (b) fails for a later title that is in neither `NOT_YET_PLACED` nor `PLACED_ROWS` [python/tests/test_readme_whole_entry.py check_placed] (medium).
- [x] [Review][Patch] AC 3's "neither states a figure" caught only numbers of two or more digits: check (e) now flags any digit in the tour and Sam's story outside links, list numbers and "Step/Task/Task check N" [check_public] (medium).
- [x] [Review][Patch] The second half of the limit-sentence test could not fail (it asserted that a `str.replace` worked): `check_limit` holds the whole sentence "Approve has one limit: ..." with two red mutants [test_the_limit_sentence_is_in_the_no_undo_part] (low).
- [x] [Review][Patch] Check (d) read the decision uid from the module docstring: `decision_uid` builds it from `KIND`, the subject and the join in `ocudocket.candidates.uid`; mutant `KIND = "stop-buy"` is red [check_claims] (low).
- [x] [Review][Patch] The moved figures ("Changed") of tour step 3 and Sam's step 4 were not pinned: a step key may now be a tuple of phrases [check_steps] (low).
- [x] [Review][Patch] Check (f) passed any phrase another part quotes, so a stale label quoted elsewhere stayed green: its one fallback is now a dashboard name of `bi/tableau/OcuDocket.twb` [check_labels] (low).
- [x] [Review][Patch] Check (e) never scanned the parts this story edits: `EDITED_PARTS` and `docs/architecture.md` are held to US spelling and the banned words [check_public] (low).
- [x] [Review][Patch] Check (c) read any `[` in a Proof as a placeholder, which would fail a later README-only row written with a Markdown link: it now flags review markers, TBD and TODO, and a Markdown-link Proof is asserted accepted [check_bonus] (low).
- [x] [Review][Patch] The test's docstring named a Tableau edit the story does not make and left out the No Undo edit [python/tests/test_readme_whole_entry.py:1-11] (low).
- [x] [Review][Patch] DW-788's summary leaves out the release-day check that the demo serves the release's steps: trailer lines on DW-788 and DW-790 (also: add the placed rows to `PLACED_ROWS`) [ledger] (low).
- [x] [Review][Defer] The limit sentence says a late-committed write "can leave one order or line changed", but short today writes `SupplyShipment` rows (`python/ocudocket/kinds/short_today.py:370`) and the shipping rule one `OcuSetting` row (`shipping_rule.py:229`) through the same executor; `docs/architecture.md:82` says "one row" [docs/readme/36-no-undo.md:9; docs/readme/02-tour.md:5] (medium) — deferred: DW-794 `decision-pending` owner=burndown, "Needs Planner decision". The words are the listing's, kept by the Planner (N2 (a), U-262); not reworded here.
- [x] [Review][Defer] On the shared demo another visitor can also overtake tour step 4's "newest entry" and Sam's step 5 (DW-789's root cause) [docs/readme/02-tour.md:17; docs/readme/03-five-minutes-as-sam.md:9] (medium) — deferred: occurrence appended to DW-789 (Story 30.3), noting that a clean rehearsal sees neither case.

Rejected:
- low (blind, verification-gap): check (c) does not refuse survey, article or video rows. By design: those rows arrive later as README-only changes (epic context), and refusing them would fail that commit's tier 1. None is in the table now.
- low (blind, edge): the Review Triage Log's tallies, the QA tallies and the Auto Run Result's "14 tests". Fixing them edits the spec under review. The loop command now runs 15 tests OK.
- low (edge): curly quotes would pass checks (d) to (f). No part has one, and the guard adds complexity for an unlikely slip.
- low (edge): a local install whose `.env` changes the account or as-of date. The tour gives the defaults that `10-install.md` documents, and covering the case is new public text for an edge a juror does not meet.
- low (edge): check (m) toggles fences only on lines that start "```". No part uses another fence form.
- low (auditor): the due-date reason cites the PRD glossary and leaves out addendum 2.26. Decided in-stage 6: the plain-words reason ("which carry no information") is what 2.26 found, and its figure is not published.
- low (auditor): tour steps 3 and 6 have no link. Step 3 acts on the page step 2 opened, and step 6 is local only (Decided 5).
- low (blind): DW-789 is routed to a clean-machine rehearsal. The routing is the lead's; the occurrence line says a clean rehearsal sees neither case.
- info (auditor): `sprint-status.yaml` read `review` while the spec read `done`. This review syncs the tracker.
- low (own Rule 2 check): `catalogs_module` is a 4-line copy of the loader in `test_readme_feed_health.py` (also in `test_readme_humidity.py`). Sharing it means a new helper module and edits to two other test files, for four lines.

## Spec Change Log

- 2026-12-15 (lead, plan halt 1): rulings N2 (a), N3 (a) Back to 30.1, N4 (b) recorded under Design Notes; N1 sent to the Contest Planner. Status stays `blocked` until N1 is answered.
- 2026-12-15 (lead, after the Planner's ruling): N1 (a) applied (snapshot replaced, `dcec1603260e3bcc`), N4 (b) and N2, N3 kept; Tasks name the four placed rows and make the `36-no-undo.md` sentence required; status `ready-for-dev`, no re-plan needed (the plan already assumed (a) for N1 and N2).

## Review Triage Log

### 2026-12-15 - Review pass
- verdicts: 22 findings reported (blind 8, edge 9, verification-gap 4 and 1 other, intent-alignment 0), logged as 17 rows because findings with the same claim share a row - high 0, medium 4, low 9, false 4, maybe-false 0 (by row)
- findings:
  - `[low]` `[reject]` Blind 1: tour step 3 says "the button that agrees to it" without a label - the spec's Design Notes text; naming the label is new public text, and the step is true as written.
  - `[medium]` `[defer]` Blind 2 and Edge 5: the tour's decision may already be settled (shared demo, or a second local tour) - routed to Story 30.3 (deferred item); no sentence added without the veto window.
  - `[false]` `[reject]` Blind 3: the limit sits in "No Undo" but the lock after a failed put-back does not - the TL;DR says "one limit is stated under "No Undo"", which holds; N2 (a) kept by the Planner (U-262); the owner text is not reworded.
  - `[low]` `[reject]` Blind 4: the `36-no-undo.md` limit sentence is bare - exactly the Planner-kept text (N2 (a)); not changed.
  - `[low]` `[reject]` Blind 5: "all or nothing" with exceptions in the tour - the spec's text, the owner's listing wording, and the paragraph says "commits late" (wording gate); not reworded.
  - `[low]` `[reject]` Blind 6: nested double quotes in the community idea row - owner-approved text, placed word for word; never changed here.
  - `[low]` `[reject]` Blind 7 and Verification-gap 4: `route_paths` ignores route nesting, and `uid` falls back to "?" - a router move that keeps the path string is not reachable in this story; the fix (model nesting) is more than a direct correction. Reopen if a route is moved under a parent.
  - `[low]` `[reject]` Blind 8 and Verification-gap other: the shipping-rule check holds a data identity and a brittle mutant - check (l) is the spec's, and the Epic 13 retro item 5 pin; a refreshed `expected/` file would be a visible change.
  - `[low]` `[reject]` Edge 1: the order check hard-codes `09-online-demo.md` after the five parts - the spec's matrix row; a part inserted later fails loudly and is a visible decision for that story.
  - `[medium]` `[patch]` Edge 2 and Verification-gap 3: the label check passed any substring of a catalog text - now a whole catalog text, a heading or a phrase another part quotes; truncation mutants `"Open"` and `"Appro"` added to test_f (red).
  - `[low]` `[reject]` Edge 3: links in the TL;DR, "Why I built this" and the Bonus Table are not checked - they are owner-approved texts pinned word for word by check (b).
  - `[low]` `[reject]` Edge 4: `StopIteration` if `40-ipm.md` had no body paragraph - it fails loudly, with the part named in the traceback.
  - `[false]` `[reject]` Edge 6: the guide's largest decision may differ on another dataset - the tour is written for the supplied dataset; the second dataset is Epic 21's and not on this tree.
  - `[false]` `[reject]` Edge 7: "agrees to the amount" is unconditional in Sam's story - Sam's decision is the largest one, which asks first (`large-amount-step.component.html`); the spec's text.
  - `[false]` `[reject]` Edge 8: "Every decision ... offers a cautious option" - `order_short_parts.py` gives order-nothing the cautious label when the cautious order is not offered, so a "Cautious option" is always on the decision (checked against the module doc).
  - `[low]` `[reject]` Edge 9: "It does not install on plain InterSystems IRIS." is an inference - the owner's text, recorded in Design Notes with its evidence; Story 30.2 confirms it.
  - `[medium]` `[patch]` Verification-gap 1: the numbered steps of the tour and Sam's story could lose a step with no check red - `check_steps` and `test_g2` added (a dropped step mutant is red for the tour's step 4 and Sam's steps 4 and 5).
  - `[medium]` `[patch]` Verification-gap 2: a lead bullet's "Step N" was never compared with the steps - `check_lead` now requires the step each key points to (1, 2, 3, 4); mutants "Step 4" to "Step 1" and "Step 3" to "Step 9" added to test_g (red).
  - Intent-alignment auditor (descriptive, no findings): reading A with part of C implemented; the assembled README is built at release by `ci/release-tree.sh` (the README.md stub is held), and the new test reads the parts, not an assembled README; the spec's last `(once)` line reads the assembled top.

## Design Notes

**Needs Planner decision (blocking; owner-approved text, not reworded here).** Evidence checked against the tree at `5feeed8eb5e0a5a521292791db213b7850793e3c` (branch OCD-epic30, integrated to feature 9655f5b9):
- **N1: TL;DR "plus two warehouse jobs and a storm warning".** The tree has three jobs: `python/ocudocket/jobs/remove_expired_stock.py:27` (STEP 2a), `pack_first_list.py:44` (2a) and `chase_overdue_shipments.py:48` (STEP 3, added by Story 26.1, bfc88995, 2026-12-12, after the snapshot's base 52926311); `docs/readme/56-chase-overdue-shipments.md:3` "Step 3 also adds the job "Chase overdue shipments"". Three of the TL;DR's five decision kinds are step 3 too (`short_today.py:62`, `order_short_parts.py:90`, `move_suppliers.py:82`), so "five kinds" and "two jobs" cannot both hold at release. Options: (a) the Planner changes "two" to "three" (the listing's "Two jobs, which are..." follows); (b) keep "two" only if step 3 is cut, and then "five kinds" goes too. Recommendation: (a).
- **N2: TL;DR "(one limit is stated under "No Undo")".** `docs/readme/36-no-undo.md` ("## No Undo", lines 1-7) states no limit; the timeout limit is in `39-move-suppliers.md:29` ("What Approve changes") and `docs/architecture.md:82`. Options: (a) this story adds one sentence to `36-no-undo.md`, the listing's own words: "Approve has one limit: a write that times out and that the product commits late can leave one order or line changed." (new public text, veto item; `36-no-undo.md` is clear and in the footprint); (b) the Planner rewords the parenthesis. Recommendation: (a).
- **N3: Build Your Own Dataset row.** Its proof names `data/second/`, `python/ocudocket_tools/generator.py`, `expected/second/2026-12-11/`, the section "A second dataset" and `OCUDOCKET_DATASET=second`; none is on this tree (Epic 21 unmerged; every one is in `held-files.txt`), so the claims check cannot pass and the owner's rule ("list only completed bonuses") does not hold on this tree. Options: (a) Back to 30.1: the row is placed, word for word, by Story 30.1 at Epic 21's merge, beside the proof check against part 12 it already keeps; (b) place it now and exempt it from the claims check until Epic 21 merges. Recommendation: (a). Back to 30.1 (if ruled): AC 1's "Build Your Own Dataset row's text is the snapshot's", the held files `docs/readme/12-second-dataset.md`, `data/second/**`, `expected/second/**`, `python/ocudocket_tools/generator.py`.
- **N4: Embedded Python row, "So do the weather feed and the dataset generator (`##class(OcuDocket.Ops.Generator).Run`)."** `src/OcuDocket/Ops/Generator.cls` is not on this tree (Epic 21's, held). The weather feed half is true (`src/OcuDocket/Flow/Weather.cls:60`, `Bridge.Call("ocudocket_io.weather_feed:fetch", ...)`); the rest of the row is true (`src/OcuDocket/Rules/Bridge.cls:1-4`). Options: (a) the Planner supplies the row without the generator clause now ("So does the weather feed."), and Story 30.1 restores the snapshot's sentence at Epic 21's merge; (b) the whole row goes to Story 30.1 with the dataset row. Recommendation: (a): the Embedded Python bonus is complete on this tree.
- **Lead rulings, 2026-12-15 (runner, unattended; N1 waits for the Contest Planner):**
  - **N3: (a) Back to 30.1** (decide; the re-dispatch brief's rule: "If a 30.11 AC turns out to need a held file, move that AC back to 30.1 and report it"). The Build Your Own Dataset row is not placed by this story; Story 30.1 places it word for word at Epic 21's merge, beside the proof check it keeps.
  - **N4: (b) the whole Embedded Python row goes back to Story 30.1** (decide; same rule; no owner-approved words are changed). If the Planner supplies the row without the generator clause in the N1 answer, it is placed now instead.
  - **N2: (a)** (veto window: new public text): `36-no-undo.md` gains "Approve has one limit: a write that times out and that the product commits late can leave one order or line changed.", which makes the placed TL;DR's parenthesis true; the TL;DR is placed word for word. Reversal: the Planner rewords the parenthesis and the sentence is removed.
  - **Contest Planner's ruling, relayed by the orchestrator 2026-12-15 (delegation):** N1 (a): the snapshot is replaced (sha256 prefix `dcec1603260e3bcc`; exactly three lines changed: the TL;DR's "plus three warehouse jobs and a storm warning.", the listing's "Three jobs" bullet, the claims row); place it word for word. N4: the Embedded Python row waits for Story 30.1 at Epic 21's merge, as written, with the generator clause: do not place it now. N2 (a) KEPT (veto item U-262). N3 (a) KEPT.
  - **N1: to the Contest Planner** (answered above) through the orchestrator (`## Clarification Needed`): the TL;DR is owner-approved text and "any fact the release changes goes to the Planner, never reworded in the build" (`epic-30-texts`). The lead applies the answer here before implement.

The plan below assumes the recommended options; a different ruling changes only the TL;DR words, `36-no-undo.md` and the rows of `05-bonus-table.md`.

**Decided in-stage.**
1. Part names and order: `01-tldr.md`, `02-tour.md`, `03-five-minutes-as-sam.md`, `04-why-i-built-this.md`, `05-bonus-table.md`, then today's `09-online-demo.md` onward. A juror reads what it is, how to check it, Sam's day, why, the bonus claims, then the demo, install and reference parts.
2. Headings added: `# OcuDocket` (the README has no title today) and `## TL;DR`; `## Bonus Table` (the snapshot's own section name); "Why I built this" is `##`, not the snapshot's `###`, so that it is not nested under the section before it: its words and four paragraphs are unchanged.
3. TL;DR's demo sentence: the words before `[AFTER release]` stand as they are ("...and it has an online demo at https://demo.ocudocket.com/."): the demo answers today (GET `https://demo.ocudocket.com/` 200 on 2026-12-15) and `09-online-demo.md` describes it; the marker's re-check is Story 30.5's.
4. The Bonus Table carries one new sentence, from Story 30.1's amended AC: "Each row is subject to the contest's published bonus definitions."
5. The BI tour step has no demo link: the workbook connects to a local install only (`16-tableau.md:3,7`); the step points to the section "Tableau".
6. The due-date reason uses the PRD glossary (`prd.md:115`: the requested dates are the promise; the "committed" dates carry no information). Addendum 2.26 (the committed date's back-test error, `addendum.md:139`) is the evidence behind it and is not stated: the published back-test (`70-back-test.md`) does not include the committed date, so a juror could not check it, and the AC asks for no figure.
7. Epic 13 retro item 5: the README already shows only the aligned pair ($96,135 saves at 0 days and $477,062 left, which add to the 21-day $573,197 exactly), and line 26 says the savings are rounded to the dollar as the screen shows them; no text changes, the new test pins that it stays so.
8. DW-495: the approving sentence is cut to the one figure a test pins as moving (shippable stock, `ci/tier3/shipping-rule.test.sh`); no sentence about what stays at 21 days is added (no test pins it).
9. The tour is written for the release's switched-on steps (today's `release/steps` is `0`); Story 30.3 re-checks every step on the release candidate, and Story 30.5's step must check the gate is off (deferred item). No stack is started for this story.
10. The community idea part already says how the feed helps; the edit names Sam. The BI part is complete: no edit, the test pins its four items.

**New public sentences (veto window; evidence).**
- `01-tldr.md`: "# OcuDocket", "## TL;DR" (headings only).
- `02-tour.md`:
  - "## A reviewer's three-minute tour" (AC title).
  - "What OcuDocket does, and where to see it:"
  - "- Approve changes the product's data all or nothing: OcuDocket makes the change through the product's data API one row at a time, and if a write fails, it puts back every row it already changed and logs the action as failed. This has one limit: a write that times out and that the product commits late can leave one order or line changed. If putting back fails, OcuDocket stops taking changes until a reset. Step 3 approves a decision." (`Flow/Executor.cls:10-23`; `39-move-suppliers.md:29`; `architecture.md:82`; listing text, owner-approved.)
  - "- Every decision is logged with its effect before and after, and it stands until a reset: there is no Undo. Step 4 opens the log." (`Flow/Approve.cls:74,109`, `Confirm.cls:61,91`, `MinimumDays.cls:62,93`; `36-no-undo.md:3`.)
  - "- Every decision that rests on the demand forecast says so and offers a cautious option, marked "Cautious option". Step 2 opens one." (PRD `prd.md:279`; `stop_buying.py:19`, `shipping_rule.py:132`, `order_short_parts.py:14-16`.)
  - "- The back-test of the arrival estimates is published, with the command that runs it: see the section "The back-test of the arrival estimates"." (`70-back-test.md`.)
  - "- An optional MCP server lets an MCP client read the decision list and approve a decision through OcuDocket's API: see the section "MCP server"." (`45-mcp.md:3`.)
  - "- Five kinds of decisions sit on one list, grouped by deadline. Step 1 opens it." (`python/ocudocket/kinds/` five modules; group labels in the decisions catalog.)
  - "The steps work on the online demo and on a local install. On the demo, press "Enter the demo". On a local install, sign in with the account `sam` and the password `ocudocket`, and if `./install.sh` printed another port, use that port in the local links." (`shell/sign-in.component.html:13-20`; `10-install.md:16`.)
  - "1. **The decision list.** Open https://demo.ocudocket.com/ocudocket/ (local: http://localhost:52773/ocudocket/). The home view lists the open decisions under "Today", "This week" and "Later", each with its "Money at risk" and "Deadline". Below them, "To do and watch" holds the jobs and the warnings, and "Warehouse KPIs" holds the KPI tiles. Short today lists the orders due now: an order counts as due on the date the store requested, because OcuDocket takes the requested dates as the promise to the store and does not use the dataset's committed dates, which carry no information." (`shell/area.ts:7-14`; `38-short-today.md:7`; `prd.md:115`; due-date tour half.)
  - "2. **One decision.** Open https://demo.ocudocket.com/ocudocket/#/decisions/stop-buying__all (local: http://localhost:52773/ocudocket/#/decisions/stop-buying__all), the decision the guide calls the largest. It shows the money at risk, the deadline and the facts behind them. The main number of every decision opens the rows behind it: here "See the lines" opens the purchase order lines that can still be stopped. Each option is marked "Recommended option", "Cautious option" or "Leave as is", with its effect and its reason." (`decisions/routes.ts:6`; `decision-detail.component.html:18-59`; `stop_buying.py:17-20`.)
  - "3. **Approve.** Press "Approve" on the recommended option. A large amount asks first: press the button that agrees to it. OcuDocket cancels those lines through the product's data API, and the home view says "Done." with the value on order for the covered parts before and after. The decision count, and any KPI tile whose figure moved, shows "Changed"." (`shell/large-amount-step.component.html:3-8`; `approve-press.ts:146-152`; `stop_buying.py:17-20`.)
  - "4. **The decision log.** Open https://demo.ocudocket.com/ocudocket/#/log (local: http://localhost:52773/ocudocket/#/log). The approval is the newest entry, with its effect before and after." (`log/routes.ts:13`; `35-decisions.md:32`; `log-entry.component.html:2-19`.)
  - "5. **The four task checks.** With the guide on, as it is until you hide it, each task check sets the README's figures beside the figures now and marks each row "Matches the README", "Changed since the last reset" or "Differs from the README":" then four bullets, each "Task N, "<name>": <demo link> (local: <local link>)" for supplier-kpi, next-expiring-lot, humidity-alerts, warehouse-dashboard. (`task-check-route.ts:7,13-14`; `shell/frame.ts:77`; route files; `51-on-time.md:3`, `53-humidity.md:5`, `58-warehouse-kpis.md:5`.)
  - "6. **Tableau.** On a local install with Tableau turned on, open `bi/tableau/OcuDocket.twb` in Tableau Desktop: the dashboard "Late shipments and the sales orders they hold up" shows a supplier's late shipments and the sales orders they hold up, to decide which supplier to call. See the section "Tableau"." (`16-tableau.md:3,7,11,13`.)
- `03-five-minutes-as-sam.md`:
  - "## Five minutes as Sam"; "Sam manages the warehouse. On a Monday morning in December, Sam opens OcuDocket, on the demo at https://demo.ocudocket.com/ocudocket/ or on a local install at http://localhost:52773/ocudocket/, to see what needs deciding."
  - "1. Sam signs in. The header shows the date the data is as of, and the guide says what to do next: "Open the largest decision: Stop buying parts that are already covered."" (`decision-count/guide.ts:27-30`; header "Data as of".)
  - "2. Sam presses "Open it". The decision says how much money is at risk and by when, and "See the lines" lists the purchase order lines that can still be stopped. The recommended option cancels them; the cautious option defers them until after the horizon." (`stop_buying.py:17-27`.)
  - "3. Sam reads the reason, presses "Approve" on the recommended option and agrees to the amount."
  - "4. Back on the home view, OcuDocket says "Done." with the value on order for the covered parts before and after, and the decision count shows "Changed": one decision fewer is open." (`approve-press.ts:146-152`; `35-decisions.md:5`; `36-no-undo.md:5`.)
  - "5. Sam opens "See it in the decision log". The entry says what Sam chose, with its effect before and after. There is no Undo: the decision stands until a reset."
  - "6. Then one warehouse task: under "The four tasks", Sam opens "Warehouse dashboard" (https://demo.ocudocket.com/ocudocket/#/warehouse-dashboard, local: http://localhost:52773/ocudocket/#/warehouse-dashboard). Task check 4 sets each warehouse KPI's figure in this README beside its figure now and marks any that changed since the last reset." (`warehouse/routes.ts:8`; `58-warehouse-kpis.md:5`.)
- `05-bonus-table.md`: "## Bonus Table"; "Each row is subject to the contest's published bonus definitions."
- `10-install.md`: "OcuDocket runs only on InterSystems Supply Chain Orchestrator." (owner text) at the start of line 3; "### Try a warehouse task" and "Once you are signed in, try a warehouse task: with the guide on, open "Warehouse dashboard" under "The four tasks" on the home view. Task check 4 sets each warehouse KPI's figure in this README beside its figure now. "Five minutes as Sam" walks the same task after a decision."
- `40-ipm.md`: "It does not install on plain InterSystems IRIS." (owner text) at the end of line 3. Evidence: `module.xml:10` compiles the whole `OcuDocket` package, whose `OcuDocket.BI.ShippableStock` (`ShippableStock.cls:7`) and `OcuDocket.BI.SupplyShipments` (`:7`) declare `DependsOn` on `SC.Data.*` classes and whose loader calls `SC.Core.Util.DataLoader` (`Dataset.cls:351,355`); the manager step maps IPM into namespace `SC` (`40-ipm.md:9-12`, `enable -map -ns SC`), which plain IRIS lacks (inference: not run; Story 30.2's claims check confirms it on a plain IRIS instance).
- `55-shipping-rule.md:34`, first sentence becomes: "Approving a lower minimum days changes the minimum days setting, and the shippable stock follows it." (DW-495; `MinimumDays.cls:21-23`; `ci/tier3/shipping-rule.test.sh:16-18`.) The rest of the line, with its two markers, is unchanged.
- `59-feed-health.md:3`: "...so that a humidity reading that looks out of date can be traced to a feed that is failing" becomes "...so that Sam can tell whether a humidity reading that looks out of date comes from a feed that is failing" (bonus row's own words, owner-approved).
- `docs/architecture.md:40`: "...Sam's screen, OcuDocket's REST API, and the IRIS BI dashboards." becomes "...Sam's screen, OcuDocket's REST API, the IRIS BI dashboards, and the Superset report." (DW-754; `Caddyfile:10-15`; AD-24.)
- `36-no-undo.md` (N2 (a) only): "Approve has one limit: a write that times out and that the product commits late can leave one order or line changed."

**Figures the new parts state (DW-446's rule, cited, not closed).** None in the TL;DR, "Why I built this", the tour or Sam (the test forbids a two-digit number there outside links). Placed rows: none on the recommended rulings (BI, Embedded Python, Docker, community idea, bug rows: the "772" of DPI-I-772 and the issue numbers sit in identifiers and links, which `ci/readme.py` does not read as figures). If N3 (b) is ruled: seed `1` and the snapshot date 2026-12-11 (Epic 21's `docs/readme/12-second-dataset.md`, held). Edited parts: `55-shipping-rule.md` keeps its markers (`stock.shippable.21.units` 53,123 and `.14.units` 70,248). No figure goes behind a new `expected` marker.

**Ledger.** DW-495: addressed (task `55-shipping-rule.md`; test check (l)). DW-754: addressed (task `docs/architecture.md`; check (k)). Epic 13 retro item 5: addressed (Decided 7; check (l)). DW-446: its rule binds the figures above; the entry stays with Story 30.1.

**Architecture decisions.** AD-21 (expected figures in one place; the README check), AD-24 (what the demo proxy passes; the gate), AD-17 (one package, `module.xml`), AD-16 (one sign-in; the demo's "Enter the demo"), AD-18 (the screen and its hash routes), AD-15 (labels come from the catalogs), AD-22 (tier 1 test). No AD is contradicted.

**Integration ACs (Rule 1/2).** No service is introduced. Consumes: the catalogs (`ci/catalogs.py collect`), the route files, `expected/`. Consumed-by: Story 30.2 (checks the assembled README carries every required part), Story 30.3 (rehearses each tour step), Story 30.5 (places the IPM and Online Demo rows), Story 30.1 (the four-tasks table's links into this tour; the dataset row on N3 (a)).

## Verification

**Commands:**
- `(loop) cd python && python3 -I -B -m unittest discover -s tests -t . -p test_readme_whole_entry.py -v` -- expected: red before the parts exist (each check names what is missing), green after.
- `(once) python3 ci/readme.py check` -- expected: exit 0.
- `(once) bash ci/tests/wording-readme.test.sh` -- expected: no FAIL line.
- `(once) bash ci/tests/readme.test.sh` -- expected: no FAIL line.
- `(once) cd python && python3 -I -B -m unittest discover -s tests -t . -p 'test_shipping_rule_*.py'` -- expected: OK (`test_shipping_rule_readme.py`, `test_shipping_rule_qa.py` read part 55).
- `(once) cd python && python3 -I -B -m unittest discover -s tests -t . -p test_readme_feed_health.py` -- expected: OK.
- `(once) bash ci/tests/tableau-files.test.sh` -- expected: no FAIL line (reads part 16).
- `(once) bash ci/static-checks.sh` -- expected: no FAIL line (held: read-only use).
- `(once) bash ci/tests/release-tree.test.sh` -- expected: no FAIL line (copies `docs/readme/*.md`).
- `(once) TMPDIR=<scratchpad> bash ci/tests/python-unit.test.sh > <scratchpad>/e30-11-tier1.log 2>&1; echo rc=$?` then grep `FAIL:`/`ERROR:` -- expected: rc=0 (a `.part` cache failure from another lane: rerun that module).
- `(once)` assemble the README alone as `ci/release-tree.sh:45-56` does (`for p in docs/readme/*.md` in C-locale order into `<scratchpad>/e30-11-README.md`) and read its top: `# OcuDocket`, TL;DR, then the tour.

**Mutations (Rule 19), one per AC:** AC1: change one word of the TL;DR in a copy -> check (b) red; move `02-tour.md` to `08-tour.md` in a copy -> check (a) red. AC2: swap two Bonus rows / blank one Proof -> check (c) red. AC3: change `#/log` to `#/logs` -> check (d) red; quote "Approve it now" -> check (f) red; swap two lead bullets -> check (g) red. AC4: drop "It does not install on plain InterSystems IRIS." -> check (i) red; restore "every figure that rests on it" -> check (l) red; drop "the Superset report" from architecture.md -> check (k) red. AC5: the loop command before the parts exist -> red.

**Results (implement stage, 2026-12-15):**
- red-first: `python/tests/test_readme_whole_entry.py` written before any part; the loop command ran RED with the parts missing (13 tests, `FAILED (failures=5, errors=8)`: `FileNotFoundError` for `01-tldr.md`, `02-tour.md`, `03-five-minutes-as-sam.md`, `05-bonus-table.md`; check (a) "part 1 is 09-online-demo.md, not 01-tldr.md"; (j), (k), (l) and the `36-no-undo.md` limit sentence failed on today's text). Log: `<tmp>/claude-501/s/808540221120/scratchpad/e30-11-red.log`.
- green: the loop command, 13 tests OK after the parts (log `<tmp>/claude-501/s/808540221120/scratchpad/e30-11-green.log`); each check also fails on its own temp-copy mutant inside the test.
- mutation: AC1 one TL;DR word changed in `01-tldr.md` -> `test_b` red; `02-tour.md` moved to `08-tour.md` -> `test_a` red (and the tests that read it); reverted, tree byte-identical (logs under `<tmp>/claude-501/s/808540221120/scratchpad/e30-mut/`).
- mutation: AC2 the Docker row's Proof blanked -> `test_c` and `test_b` red; reverted.
- mutation: AC3 `#/log` changed to `#/logs` -> `test_d` red; `"Approve it now"` quoted -> `test_f` red; first two lead bullets swapped -> `test_g` red; reverted.
- mutation: AC4 "It does not install on plain InterSystems IRIS." dropped -> `test_i` red; "for every figure that rests on it" restored -> `test_l` red; "the Superset report" dropped from `docs/architecture.md` -> `test_k` red; reverted.
- once lines: `ci/readme.py check` rc 0; `wording-readme.test.sh`, `readme.test.sh`, `tableau-files.test.sh`, `static-checks.sh`, `release-tree.test.sh` no FAIL; `test_shipping_rule_*` (28) and `test_readme_feed_health.py` (9) OK; tier 1 PASS (1877 tests, log `e30-11-tier1b.log`; the first run, `e30-11-tier1.log`, failed one test, `test_reference_figures`, on a figure literal in the new test's mutant; the mutant now edits one digit and the module passes). The assembled README (`e30-11-README.md`) opens `# OcuDocket`, `## TL;DR`, then the tour.

- mutation (review patch, 2026-12-15): AC3 a quoted label cut to `"Open"` or `"Appro"` -> `test_f` red; a lead bullet's "Step 4" changed to "Step 1" or "Step 3" to "Step 9" -> `test_g` red; tour step 4 renamed, Sam's step 5 loses "See it in the decision log", Sam's step 4 loses "Done." -> `test_g2` red (each mutant is built on the test's private copy of the repository, so the tree stays byte-identical; the working tree is checked by the `green` assertions).
- review patch results: the loop command runs 14 tests OK (`<tmp>/claude-501/s/808540221120/scratchpad/e30-11-green2.log`); tier 1 re-run after the patch (`e30-11-tier1c.log`).

**QA (2026-12-15):**
- (QA) `python/tests/test_readme_whole_entry.py` extended (no new file): `check_assembled` and `test_m_the_assembled_readme_opens_with_one_title_the_tldr_and_the_tour` (README joined in C-locale name order as `ci/release-tree.sh` does: `# OcuDocket` is the first line and the only top-level heading outside fences, TL;DR then tour are the first two sections, and the six sections the placed texts and the tour name are headings). 15 tests OK.
- red-first confirmed: the 15-test file run on a `git archive 1d590e70` tree (parts absent) fails all 15 (`failures=5, errors=9` plus test_m red); the spec's red-first line is true.
- placed texts: the TL;DR, the four placed Bonus rows and "Why I built this" in the parts AND in the test's constants equal the snapshot of sha256 prefix `dcec1603260e3bcc` word for word (whitespace normalized; "three warehouse jobs").
- mutation: AC1 "warehouse manager" -> "warehouse owner" in `01-tldr.md` -> `test_b` red; reverted, `git status --short` unchanged.
- mutation: AC2 `| + |` -> `| yes |` on the Docker row of `05-bonus-table.md` -> `test_c` (and `test_b`) red; a Status column added to the header -> `test_c` red; reverted.
- mutation: AC3 `#/log)` -> `#/logs)` in `02-tour.md` -> `test_d` red; `"Approve it now"` -> `test_f` red; "Step 3 approves" -> "Step 9 approves" -> `test_g` red; "which carry no information" -> "little" -> `test_h` red; `"Done." with` -> `done with` in Sam's step 4 -> `test_g2` red; reverted.
- mutation: AC4 "It does not install on plain InterSystems IRIS." dropped from `40-ipm.md` -> `test_i` red; the SCO sentence dropped from `10-install.md` -> `test_i` red; "every figure that rests on it" restored in `55-shipping-rule.md` -> `test_l` red; "the Superset report" dropped from `docs/architecture.md` -> `test_k` red; Sam dropped from `59-feed-health.md` -> `test_j` red; the limit sentence changed in `36-no-undo.md` -> `test_the_limit_sentence...` red; reverted.
- mutation: QA gap (m) `## Bonus Table` -> `# Bonus Table` -> `test_m` red (and `test_c`); reverted.
- mutations_demonstrated=5 ACs (AC1-AC5, AC5 by the baseline run), 17 real-tree mutants.

**Code review (2026-12-15):**
- mutation: AC3 Sam's step 2 back to `presses "Open it"` -> `test_g2` (and `test_f`) red; tour step 2 back to "with its effect and its reason" -> `test_g2` red; tour step 1 back to "Short today lists the orders due now" -> `test_g2` red; Sam's step 4 "one decision fewer" -> "1 decision fewer" -> `test_e` red; Sam's step 6 back to "each warehouse KPI's figure in this README" -> `test_g2` red; reverted from scratchpad copies, `git diff` and `git status --short` byte-identical (`<tmp>/claude-501/s/808540221120/scratchpad/e30-cr-30-11-mut/`).
- mutation: AC4 `10-install.md` back to "each warehouse KPI's figure in this README" -> `test_i` red; `36-no-undo.md` "Approve has one limit" -> "Approve has a limit" -> `test_the_limit_sentence_is_in_the_no_undo_part` red; reverted, tree byte-identical.
- in-test mutants added (each on the test's private copy): a later row's title dropped from `NOT_YET_PLACED` with no `PLACED_ROWS` words -> `test_b` red; a `[AFTER release]` Proof -> `test_c` red, a Markdown-link Proof accepted; `KIND = "stop-buy"` -> `test_d` red; one-digit figures in the tour and Sam, a banned word in `10-install.md`, a British spelling in `docs/architecture.md` -> `test_e` red; a quoted phrase only another part quotes, and a renamed Tableau dashboard -> `test_f` red; "Changed" dropped from tour step 3 and Sam's step 4, the reason clause of tour step 2 and "each KPI of task 4" of Sam's step 6 changed -> `test_g2` red.
- gates after the last patch: loop command 15 tests OK (`e30-cr-30-11-loop2.log`); tier 1 PASS, 1879 tests on Python 3.12 (`e30-cr-30-11-tier1.log`); `ci/static-checks.sh` rc 0, no FAIL; `python3 ci/readme.py check` rc 0; `wording-readme.test.sh` rc 0, 85 PASS, no FAIL; `readme.test.sh` rc 0, no FAIL; `release-tree.test.sh` rc 0, no FAIL. No stack started.

**Standing criterion (Rule 19, added by the lead at spec validation):** every test added or changed passes on a fresh environment, in either order (the new test reads only the working tree and temp copies it makes; no stack).

**Shared surfaces:** the assembled README's part list and order (read by `ci/tests/release-tree.test.sh`, `ci/tests/wording-readme.test.sh`, `ci/readme.py`, `ci/static-checks.sh`); `55-shipping-rule.md` (two Python tests); `59-feed-health.md` (one Python test); `docs/architecture.md` (`wording-readme.test.sh` check_architecture). Every test added or changed passes on a fresh environment, in either order. No runtime is touched.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Five new README parts (`01-tldr.md`, `02-tour.md`, `03-five-minutes-as-sam.md`, `04-why-i-built-this.md`, `05-bonus-table.md`) place the owner-approved TL;DR, "Why I built this" and four Bonus rows word for word (snapshot sha256 prefix `dcec1603260e3bcc`), and write the tour and Sam's story against the real routes and catalog labels. Six small edits to clear parts: SCO notice and "Try a warehouse task" (`10-install.md`), the plain-IRIS sentence (`40-ipm.md`), the narrowed approving sentence (`55-shipping-rule.md`, DW-495), Sam in the purpose sentence (`59-feed-health.md`), the limit sentence (`36-no-undo.md`, N2 (a)) and the Superset report (`docs/architecture.md`, DW-754). One new tier 1 test, `python/tests/test_readme_whole_entry.py` (14 tests), shown red first.

**Files changed.** `docs/readme/01..05-*.md` (new); `docs/readme/10-install.md`, `36-no-undo.md`, `40-ipm.md`, `55-shipping-rule.md`, `59-feed-health.md`; `docs/architecture.md`; `python/tests/test_readme_whole_entry.py` (new); this spec. No sentence differs from the Design Notes text. No footprint extension.

**Review.** 22 findings reported, logged as 17 rows (see the Review Triage Log): 3 medium patched (whole-label match in check (f); numbered steps in the tour and Sam's story; the step each lead bullet cites), 1 medium deferred (the tour assumes the decision is still open; routed to Story 30.3 as a deferred item), the rest rejected with reasons (spec-bound or owner text, false, or low and not worth the fix).

**Verification.** Loop command 14 tests OK after the patch; `ci/readme.py check` rc 0; `wording-readme.test.sh` and `static-checks.sh` no FAIL (re-run after the patch); tier 1 PASS 1878 tests after the patch (`e30-11-tier1c.log`); the other once lines (`readme.test.sh`, `release-tree.test.sh`, `tableau-files.test.sh`, `test_shipping_rule_*`, `test_readme_feed_health.py`) passed in the implement pass and read only files the review patch did not change. No stack was started; `docker compose ls -a | grep ocd-epic-30` prints nothing.

**Follow-up review recommended: true.** Three medium patches, all to the new test's checks: the strengthened checks were shown red by in-test mutants but were not reviewed again.

**Residual risks.** The IPM sentence "It does not install on plain InterSystems IRIS." rests on code reading, not a run (Story 30.2 confirms). The tour's decision may already be settled on the shared demo (deferred to 30.3). `NOT_YET_PLACED` in the test lists the Bonus rows other stories place: Story 30.1 removes "Build Your Own Dataset" and "Embedded Python" from it, Story 30.5 removes "IPM Package Deployment" and "Online Demo".
