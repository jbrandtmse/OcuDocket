---
title: 'Bring the architecture page to what 1.0.2 ships'
type: 'chore'
created: '2026-12-19'
status: 'done'
baseline_revision: '08d92bf927a795e8bc44b3a3e4ae1c0b1fa1856f'
baseline_commit: '08d92bf927a795e8bc44b3a3e4ae1c0b1fa1856f'
review_loop_iteration: 0
followup_review_recommended: false
context: []
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** `docs/architecture.md` (linked from the README since Story 30.27) still says at line 9 that it describes the design "as of November 30, 2026" and that "Nothing described here has been released yet" (mock judging, expert and head-to-head finding T1). A code check of the page against 1.0.2 also found four sentences that are false or too broad today: one diagram arrow (the product does not raise the issues by itself), the list of approved actions, the "built for the as-of date" claim for every cube, and two universal claims (the adapter, the clock).

**Approach:** Edit only the sentences listed in Design Notes (each `OLD -> NEW`, each with file:line evidence), leave every other sentence and every figure as it is, and pin the new version sentence and the corrected arrow in the page's existing check (`ci/tests/wording-readme.test.sh`, `check_architecture`), red first.

## Boundaries & Constraints

**Always:** plain US English; every changed sentence is one of the `OLD -> NEW` items below, word for word; the parts table keeps its seven rows and two columns; both Mermaid diagrams still render (the `mmdc` check below); every existing pin of the page stays green (the restore paragraph with "commits late" and the stop sentence, step 6's wait, the no-REST paragraph, the two diagram messages, "10 minutes after the last change", "the Superset report", the Install time table and its prose, the Apple sentence rule).

**Never:** no new section, row or diagram; no change to "## Install time" (its figures are pinned by `ci/tests/tested-on.test.sh` and are not wrong); no "only", "first", "undo", "every KPI", "all or nothing" or "guarantee" in a changed sentence; no ticket, story or ledger id in the page; no SC.*/irislib/irissys source; no edit to `README.md`, `docs/readme/`, planning artifacts, `.claude/` or `_bmad/`; no new test function or test file (the README's three test counts must not move).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Version sentence | `module.xml` `<Version>1.0.2</Version>` | page holds "This page describes OcuDocket 1.0.2." and no "released yet" | `check_architecture` fails naming the sentence |
| Version moves alone | mutant: `module.xml` 1.0.2 -> 1.0.3, page unchanged | the check fails | mutant FAIL if the check passes |
| Dated sentence back | mutant: line 9 restored to the November 30 text | the check fails | as above |
| Old arrow back | mutant: the new raise arrow replaced by `P->>P: The KPI finds the record and raises an issue` | the check fails (diagram lacks the raise arrow) | as above |
| Diagram syntax | page rendered with `mmdc` | exit 0, two SVGs | a syntax slip exits 1 (shown: a broken arrow `R->>>O::` exits 1) |

</intent-contract>

## Code Map

- `docs/architecture.md` -- the page. Line 9 (dated sentence), 46-49 (parts table rows), 64 (arrow), 79 (step 2), 89 (clock sentence), 95 (adapter sentence). Every other line stays.
- `ci/tests/wording-readme.test.sh` -- `check_architecture` (lines 129-160) pins the page; the base copy (lines 222-235) copies the files the checks read; architecture mutants at lines 300-312; the header comment item 3 (lines 13-19) states what is pinned. Extend these (Rule 2: the sibling check, no new test).
- `python/tests/test_readme_whole_entry.py:598-607` -- `check_public` scans the page for British spellings and banned words (`ci/catalogs.py:29` `BANNED`); `:765-768` pins "the Superset report" in the demo paragraph. Unchanged; must stay green.
- `ci/tests/tested-on.test.sh:177,369-406` -- reads the page (Apple sentences; "## Install time" table). Unchanged; must stay green.
- `module.xml:6` -- `<Version>1.0.2</Version>`, the version the new sentence states.
- Evidence anchors (read only): `src/OcuDocket/Flow/Reconcile.cls:1-20` (reconcile: rebuild candidate cube, then `kpiissues`, then `runissueanalysis`), `src/OcuDocket/Product/Issues.cls:69,75` (the two calls), `python/ocudocket/kinds/*.py` and `python/ocudocket/jobs/*.py` (each plan), `src/OcuDocket/Flow/Executor.cls:122-133` -> `src/OcuDocket/Product/DataApi.cls:16-28` (every row through the data API), `src/OcuDocket/BI/Dates.cls:3`, `src/OcuDocket/Ops/FeedHealthCube.cls:3`, `src/OcuDocket/BI/Dashboards.cls:25`, `src/OcuDocket/Ops/IssueKpiDeclaration.cls:1-15`, `src/OcuDocket/Ops/StormWarningKpi.cls`, `ci/layers.py:13-14` rule (c), `ci/clock.py` (via `ci/static-checks.sh:287`), `src/OcuDocket/Api/Humidity.cls:226`.

## Tasks & Acceptance

**Execution:**
- `ci/tests/wording-readme.test.sh` -- RED FIRST: copy `module.xml` into `$base`; in `check_architecture` read the version from `$1/module.xml` (`<Version>...</Version>`) and require the page to hold "This page describes OcuDocket <version>." and no "released yet"; add "Raise the KPI's issues (one for each record) and start their analysis" to the diagram texts the check requires; add three mutants (version moved alone in `module.xml`; line 9 restored to the dated sentence; the new arrow replaced by the old `P->>P` arrow); update header item 3 to say what is pinned. Run it before the page edit: the shipped-files case must FAIL (no version sentence, no raise arrow) -- that is the red.
- `docs/architecture.md` -- apply items 1-9 of "Sentences" below word for word; nothing else.
- `_bmad-output/implementation-artifacts/spec-30-30-bring-the-architecture-page-to-what-1-0-2-ships.md` -- record red/green and the `mutation:` lines under Verification.

**Acceptance Criteria:**
- Given the page, when a judge opens it, then line 9 reads "This page describes OcuDocket 1.0.2. It is updated at each release to match what shipped." and no sentence says the design is dated or not released.
- Given the parts table and the decision diagram, when each row and arrow is read against the code, then each is true for 1.0.2 (the evidence below), and the diagram's raise arrow goes from OcuDocket to the product.
- Given `module.xml`'s version changes without the page, when `ci/tests/wording-readme.test.sh` runs, then it fails.
- Given the page after the edit, when every test that reads it runs (`wording-readme`, `tested-on`, `test_readme_whole_entry`), then each is green, and no changed sentence holds "only", "first", "undo", "every KPI", "all or nothing" or "guarantee".

### Review Findings

Code review 2026-12-19 (full-opus: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 30 layer rows: 11 grouped into the 5 entries below, 19 rejected).

- [x] [Review][Patch] (med, fix-risk low, in-story) The "One as-of date" bullet's first sentence claims more than `ci/clock.py` scans (it does not scan the screen's `Date.now()` in `web/src/app/shell/frame.ts:110` or `docker/before-start.sh:91`), and it is not the Planner's U-304 text — replace it with "Inside the instance, OcuDocket reads the current time in one place, and a build check fails on any other read." and pin it in `check_architecture`, red first [docs/architecture.md:89] (blind+edge+auditor; lead's U-304 directive)
- [x] [Review][Patch] (med, fix-risk low, in-story) The test header says "(the product does not raise the issues by itself)", which is false: the product's minute task raises and closes the issues of its KPIs (`src/OcuDocket/Test/Product/ProductTasks.cls:4`, `docs/handoff/ocudocket-bmad-handoff.md:105`) — drop the parenthetical [ci/tests/wording-readme.test.sh:20] (auditor)
- [x] [Review][Patch] (low, fix-risk low, in-story) The version pin matches a substring ("OcuDocket 1.0." passes inside "1.0.2."; "1.0.2.1." passes against 1.0.2) and the line's update promise is unchecked — require the whole two-sentence line [ci/tests/wording-readme.test.sh:137] (verification-gap+edge)
- [x] [Review][Patch] (low, fix-risk low, in-story) Header item 3 does not say that the parts table's shape and the banned-word lines are pinned; two failure messages misdescribe the check ("this release changed", "the line that starts") [ci/tests/wording-readme.test.sh:13-21,170-172] (blind+verification-gap+auditor)
- [x] [Review][Patch] (low, fix-risk low, in-story) The two-column check of the parts table has no mutant [ci/tests/wording-readme.test.sh:168] (verification-gap)

Note for the lead: Design Notes item 9 still gives the NEW text before U-304; the page now carries U-304's first sentence (the second sentence is unchanged). The review did not edit Design Notes.

Rejected:
- `false` The old `P->>P` self-raise arrow kept beside the new arrow passes (verification-gap, edge, blind): the product's minute task does raise its KPIs' issues (`Test/Product/ProductTasks.cls:4`), so that arrow is not false and a guard against it would pin a wrong premise.
- `low` A newly written "design as of" sentence beside the version line passes (verification-gap, edge, blind): only new wording reaches it (a merge keeping the old line is caught by "released yet"), and the fix is a new guard.
- `low` Raise arrow moved after Sam's choice; participant aliases swapped; an unchecked row replaced (count still 9); the rule line replaced; a banned word on a hard-wrapped continuation line (edge x5): each needs a deliberate odd edit, and each fix is a new guard.
- `low` Three mutants match the version as `[0-9.]*` while the read takes `[^<]*` (edge, auditor): a suffixed version makes them FAIL loudly ("changed nothing"); no release uses one.
- `low` A missing `module.xml` reports "no Version line" (edge): the file is always at the root and copied into the base tree.
- `known` The adapter sentence (item 8) is wider than `ci/layers.py` rule (c) (`Test/Product/` and the cubes' `sourceClass` exempt) (blind, auditor): KEPT by the Planner as written (U-304); not refiled.
- `false` "Job" and "warning" unexplained, and the data-API list holds non-approval changes (blind): each listed change is an approved option's plan (`shipping_rule.py:229` sets the minimum days; jobs are approved through the same call); item 4 is Planner-kept text.
- `spec-bound` Line 40 still says "the IRIS BI dashboards" (blind, auditor info): the Design Notes keep the pinned demo paragraph (the viewer paths the proxy passes).
- `false` Diagram and steps disagree on who starts the analysis (blind): step 3's "Its production runs OcuDocket's analysis process" is true (the product's production runs it after `runissueanalysis`); step 2 is Planner-kept text.
- `spec-bound` The page omits Superset's container, the Tableau views and the reset's version refusal (blind): "correct, not expanded" (Design Notes); "One container: the product's instance" holds, Superset being the optional `bi` profile (`docker-compose.yml:24`).
- `low` The cubes row is slightly broad for two cubes that read neither clock nor as-of date; the KPI row leaves out the product's own minute task (auditor items 3, 4): neither is false; Planner-kept text.

## Spec Change Log

## Review Triage Log

### 2026-12-19 — Review pass
- verdicts: 17 layer findings (blind 6, edge 6, verification-gap 4, intent 1 descriptive) grouped by shared root cause into the 10 rows below — high 0, medium 2, low 8, false 0, maybe-false 0; 4 patched, 6 rejected
- findings:
  - `[medium]` `[patch]` Raise-arrow pin checked the message text only, so a reversed arrow (P->>O) passed (blind, edge, verification-gap, edge claim on the header) — pin now matches the whole line `  O->>P: Raise ...`; mutant "the raise arrow reversed" added, red observed.
  - `[low]` `[patch]` The "released yet" guard had no mutant of its own (blind) — mutant "not released added" added, red observed.
  - `[low]` `[patch]` Version regex rejected a suffixed version and showed "no Version line" (blind, edge) — the sed now takes any text inside the first Version element.
  - `[low]` `[patch]` Header and comment said line 9 although the check accepts the sentence on any line (blind, edge) — the header now says "the page says".
  - `[low]` `[reject]` `released yet` matched per physical line, so "not yet released" passes (edge) — the page has no such sentence; wording variants are not a reachable regression, and a wider ban adds guards.
  - `[medium]` `[reject]` Items 2-5, 7, 8, 9 are pinned by no test (verification-gap; intent audit) — the intent's Approach scopes the pins to the version sentence and the corrected arrow, and Boundaries forbid a new test; closing it means widening the spec.
  - `[low]` `[reject]` "A build check fails on any other read/call" is wider than ci/clock.py and ci/layers.py scan (blind, edge x2, verification-gap note on Test/Product) — the NEW text is the veto-window sentence the spec fixes word for word; the scanned scope (src, python, docker .cos) is the product's code.
  - `[low]` `[reject]` The "One as-of date" bullet reads awkwardly (blind) — NEW text fixed by the spec word for word.
  - `[low]` `[reject]` "A dashboard" (row) against "the IRIS BI dashboards" (line 40) (blind) — the spec's Design Notes decide that the demo paragraph stays (pinned, the viewer paths the proxy passes).
  - `[low]` `[reject]` Intent audit: the README links point at the `main` blob — a descriptive remark; the edit lands on the branch the release is cut from.

## Design Notes

**Sentences (veto window, public text outside the drafts; OLD -> NEW; each old text appears only in `docs/architecture.md`, checked by a repository grep excluding planning artifacts):**

1. Line 9. OLD "This page describes the design as of November 30, 2026. It is updated at each release to match what shipped. Nothing described here has been released yet." -> NEW "This page describes OcuDocket 1.0.2. It is updated at each release to match what shipped." Evidence: `module.xml:6`; the update promise is now held by the new pin (a version change without the page fails `wording-readme.test.sh`).
2. Parts table, "Data model and data API", first sentence. OLD "Every action Sam approves changes the data through the documented data API: place an order, cancel or defer order lines, move lines to another supplier, remove expired lots." -> NEW "Every action Sam approves changes the data through the documented data API: place an order, cancel or defer order lines, move orders or lines to another supplier, mark shipments as chased, change the minimum shelf days, and set the quantity of expired lots to zero." Evidence: plans in `python/ocudocket/kinds/order_short_parts.py:550`, `stop_buying.py:271-280`, `move_suppliers.py:513-519` (whole orders and split lines), `short_today.py:370` and `jobs/chase_overdue_shipments.py:206` (`ocuChasedTime`), `shipping_rule.py:229` (`OcuSetting` minimum days), `jobs/remove_expired_stock.py:146` (lot `quantity` to 0; the lot is not deleted); every row through `Flow/Executor.cls:122-133` -> `Product/DataApi.cls:16-28`. The row's second sentence (custom objects) is true and stays.
3. Parts table, "Analytics cubes". OLD "OcuDocket's own cubes, built for the as-of date. A cube that reads the system clock would show a different number every day." -> NEW "OcuDocket's own cubes. Those over the dataset are built for the as-of date, since a cube that reads the system clock would show a different number every day." Evidence: `BI/Dates.cls:3` (date levels from the recorded as-of date); the feed-health cube counts live feed events and has no as-of level (`Ops/FeedHealthCube.cls:3`), so the old "built for the as-of date" was too broad.
4. Parts table, "KPI framework", second sentence. OLD "For each kind of decision, one more KPI makes the product create an issue for each decision of that kind." -> NEW "For each kind of decision, job and warning, an issue KPI makes the product create one issue for each record of that kind when OcuDocket asks it to." Evidence: `Ops/IssueKpiDeclaration.cls:1-15`, `Ops/CandidateKpiDeclaration.cls` (five decision kinds and the jobs), `Ops/StormWarningKpi.cls`; the ask is `Product/Issues.cls:69` (`kpiissues`) from `Flow/Reconcile.cls` step 3. Matches the README's "nine issue KPIs" (`docs/readme/02a-how-it-uses-supply-chain-orchestrator.md:8`).
5. Parts table, "IRIS BI". OLD "Dashboards and pivot tables over the same cubes." -> NEW "A dashboard and its pivot tables over the same cubes." Evidence: one dashboard, "OcuDocket KPIs" (`BI/Dashboards.cls:25`).
6. Decision diagram, line 64. OLD `P->>P: The KPI finds the record and raises an issue` -> NEW `O->>P: Raise the KPI's issues (one for each record) and start their analysis`. Evidence: `Flow/Reconcile.cls:1-20` (rebuilds the candidate cube, calls `kpiissues` for each KPI, then `runissueanalysis` for each new issue; the product's own task starts an analysis only as a fallback), `Product/Issues.cls:69,75`. The next arrow, `P->>O: Run the analysis for this issue`, stays true: the product's issue analysis runs OcuDocket's analysis item (`Ops/AnalysisItem.cls`, `Product/Analysis.cls` `OnRequest`).
7. Step 2, second sentence. OLD "A KPI over a cube of those records makes the product create one issue for each decision, not one for each data row." -> NEW "OcuDocket then asks the product to raise the issues of a KPI over a cube of those records, and the product creates one issue for each decision, not one for each data row." Evidence: as item 6.
8. "The rules know nothing about the product", second sentence. OLD "One adapter is the only code that calls the product's APIs or changes its data." -> NEW "Every call to the product's classes and APIs, and every write to its tables, is made in one package, the adapter, and a build check fails on any other." Evidence: AD-1 rule; `ci/layers.py:13-14` rule (c) (only `src/OcuDocket/Product/` calls a product class or REST API or writes a product table), run by `ci/static-checks.sh:285`. The old "one adapter ... the only code" read as one class; the code drives the package from `Flow/*` and `Ops/*`.
9. "One as-of date", second sentence. OLD "The current time is used only where it belongs: by the weather feed, in the timestamps OcuDocket writes, to stop waiting for an issue the product does not make ready, and for the time the screen gives for when the demo's list next starts fresh." -> NEW "Inside the instance, OcuDocket reads the current time in one place, and a build check fails on any other read. [AMENDED 2026-12-20, U-304] It is used by the weather feed and to tell whether its latest reading is recent, in the timestamps OcuDocket writes, for the time limits of its waits, and for the time the screen gives for when the demo's list next starts fresh." Evidence: AD-3; `ci/clock.py` via `ci/static-checks.sh:287`; callers of `Core/Clock.cls` `Now()`/`Ticks()`: `Flow/Weather.cls:116`, `Api/Humidity.cls:226` (stale mark), `Store/Press.cls:57,80`, `Store/DecisionLog.cls`, `Flow/Press.cls:105,120` (press deadline), `Flow/Reconcile.cls`, `Product/Issues.cls`, `Ops/AfterInstall.cls`, `Ops/LanguageServer.cls` (bounded waits), `Api/Status.cls:42`. The old list missed the stale mark and the install's and press's time limits, so its "only" was false.

**Checked and left as they are (true for 1.0.2; evidence):** big-picture flowchart (`module.xml:32-38`, `mcp/src/transport.ts:1-3`, `Rules/Bridge.cls:123`, `python/ocudocket_io/tables.py:70-72`, `Flow/Weather.cls:60`); the one-package paragraph (`docker/after-start.cos:4-5`, `Ops/Installer.cls:447-458`; IPM has no reset, `Text/Checks.cls:3-5`); the demo paragraph (`demo/caddy/Caddyfile` allow-list with 404 default; daily install `demo/host-check.sh:12-40`; "the IRIS BI dashboards" there names the viewer paths the proxy passes and is left, since the paragraph is pinned and the owner's demo wording follows it); rows "Issues and the issue flow", "Interoperability production" (`Ops/ChangesItem.cls:13` pool 1), "Embedded Python" (`Rules/Bridge.cls:123`, `Flow/Weather.cls:60`, `Ops/Generator.cls:33`); arrows A1, A2, A4, A5-A14 and their order (`Recompute.cls:38`, `CandidateWriter.cls:297-309`, `Analysis.cls:83-99,114,153-231`, `Api/Decisions.cls:65,99-129`, `Api/DecisionsComplete.cls:17-20`, `Issues.cls:87-89`, `Flow/Approve.cls:96-121`, `Flow/Action.cls:168-187,208`, `Recompute.cls:34-49,95-115`, `Store/DecisionLog.cls:92-129`); steps 1, 3, 4, 5, 6 (as the arrows; step 5 `Executor.cls:71-101,433`, `State.cls:20-21`, `Press.cls:51`); "Documented calls" (`Ops/QueueIssueAnalysisItem.cls:1-16`, `Ops/Installer.cls:255-264`, `Product/Dataset.cls:369,373`, `Product/Analysis.cls:65-101,230`; production configuration, credentials and the feed-message purge are not writes to the product's data, KPIs or issues, which is the paragraph's scope); reset (`docker/after-start.sh:77-78`, `docker/before-start.sh:89-113`, `reset.sh:1-5`); sign-in (`module.xml:24-27`, `Ops/DemoSetting.cls:81,155,203,142-147`); the MCP section (`mcp/package.json:14-17`, `module.xml:11-17`); "One place for expected answers" (`Api/Marks.cls:1-4`, `python/ocudocket/marks.py:1-6`, `ci/readme.py`); "Install time" (pinned, not wrong).

**Decided in-stage:**
- "Correct, not expanded": omissions (the five other production items, Superset, Tableau, the product's scheduled tasks) are not added; only false or over-broad sentences change. Step 6 "rebuilds its cubes" stays: the task KPIs' cubes are rebuilt there, the candidate cube by the reconcile queued at the same point (`Recompute.cls:95-115`, `Reconcile.cls` step 2).
- The decision log sentence is left as it is (true); Story 30.26's issue id on an entry is not added (it would be new text).
- Keep "It is updated at each release to match what shipped." and pin it to `module.xml` so the page cannot go stale silently; no new test function, so the README's `check_counts` is untouched.
- The mermaid check uses the local `mmdc` with the installed Chrome (puppeteer config in the scratchpad); the repository has no Mermaid check of its own, and GitHub's renderer is Mermaid's.

**Fallback (Planner's, if the implement cannot finish in the time box):** items 1, 6, 7, 8 and 9 (the false sentences) with the version pin; items 2-5 (over-broad table rows) are left for after the freeze.

**Architecture:** AD-1 (item 8), AD-3 (item 9), AD-7 and AD-8 (items 4, 6, 7, the documented-calls paragraph), AD-9 (the diagram's order), AD-5 (item 3), AD-12, AD-16, AD-17, AD-24, AD-25 (unchanged paragraphs checked). The page complies with each; no AD changes.

**Integration ACs (Rule 1/2):** no service, module or shared component is introduced. No consumers in this story. Consumes: none. Consumed-by: the README's links to the page (`docs/readme/02a-how-it-uses-supply-chain-orchestrator.md:3`, `docs/readme/50-for-developers.md:3`). Extends: `check_architecture` in `ci/tests/wording-readme.test.sh` (no copy).

**Ledger inbox:** none.

**Footprint extensions:** `ci/tests/wording-readme.test.sh` (the page's pin). `docs/architecture.md` is the story's own file.

**ETA:** implement about 45 minutes: red pin and mutants 10 min, page edits 10 min, loop runs 5 min, once gates (tier 1 and static checks) about 15 min, spec record 5 min.

## Verification

`$S` is the session scratchpad; create `$S/e30-3030/puppeteer.json` once with `printf '{"executablePath":"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome","headless":"new"}\n' > "$S/e30-3030/puppeteer.json"`. Each command is one foreground call with `timeout: 600000`.

**Commands:**
- (loop) `TMPDIR=$S bash ci/tests/wording-readme.test.sh > "$S/e30-3030-wording.log" 2>&1; echo rc=$?; grep '^FAIL' "$S/e30-3030-wording.log"` -- expected: rc=0, no FAIL (red before the page edit: the shipped-files architecture case FAILs).
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 python3 -I -B -m unittest discover -s tests -t . -p test_readme_whole_entry.py` -- expected: `Ran 17 tests` and `OK`.
- (loop) `TMPDIR=$S bash ci/tests/tested-on.test.sh > "$S/e30-3030-tested-on.log" 2>&1; echo rc=$?; tail -1 "$S/e30-3030-tested-on.log"` -- expected: rc=0, `failed=0`.
- (loop) `mmdc -q -p "$S/e30-3030/puppeteer.json" -i docs/architecture.md -o "$S/e30-3030/arch-out.md"; echo rc=$?` -- expected: rc=0 and `arch-out-1.svg`, `arch-out-2.svg` written.
- (once) `TMPDIR=$S bash ci/tests/python-unit.test.sh > "$S/e30-3030-tier1.log" 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' "$S/e30-3030-tier1.log"` -- expected: rc=0, no match.
- (once) `TMPDIR=$S bash ci/static-checks.sh > "$S/e30-3030-static.log" 2>&1; echo rc=$?; grep '^FAIL' "$S/e30-3030-static.log"` -- expected: rc=0, no FAIL.
- `python3 ci/readme.py check` and `ci/tests/static-checks.test.sh` are not run: neither reads `docs/architecture.md` and no README part changes.

**Mutations (Rule 19; record red here):**
- mutation: `module.xml` `<Version>` 1.0.2 -> 1.0.3, page unchanged -> `wording-readme` architecture mutant "the version moved alone" red.
- mutation: line 9 restored to the November 30 sentence -> architecture mutant "the dated sentence back" red.
- mutation: the new raise arrow replaced by `P->>P: The KPI finds the record and raises an issue` -> architecture mutant "the old raise arrow" red.
- mutation (diagram syntax): `R->>O: Candidates` -> `R->>>O:: Candidates` in a copy -> `mmdc` rc=1 (observed at planning).

**Evidence (implement run):**
- red (before the page edit): `wording-readme.test.sh` rc=1; `FAIL architecture: architecture.md lacks: This page describes OcuDocket 1.0.2.`, and the two new line-9 and arrow mutants reported "the mutation changed nothing" (the page held neither text yet).
- green (after the page edit): `wording-readme.test.sh` rc=0, 100 PASS, no FAIL; `test_readme_whole_entry.py` Ran 17 tests, OK; `tested-on.test.sh` rc=0, `failed=0`; `mmdc` rc=0, `arch-out-1.svg` and `arch-out-2.svg` written.
- mutation: `module.xml` `<Version>` moved alone (sed to 99.0.0 on the copy), page unchanged -> PASS "architecture mutant (the version moved alone): fails (architecture.md lacks: This page describes OcuDocket 99.0.0.)" (red as required).
- mutation: line 9 restored to the November 30 sentence -> PASS "architecture mutant (the dated sentence back): fails (architecture.md lacks: This page describes OcuDocket 1.0.2.)".
- mutation: the new raise arrow replaced by `P->>P: The KPI finds the record and raises an issue` -> PASS "architecture mutant (the old raise arrow): fails (the diagram lacks: Raise the KPI's issues (one for each record) and start their analysis)".
- mutation (diagram syntax): `R->>O: Candidates` -> `R->>>O:: Candidates` in a scratchpad copy -> `mmdc` rc=1.
- mutation (review pass): the raise arrow reversed to `P->>O: Raise the KPI's issues` -> PASS "architecture mutant (the raise arrow reversed): fails (the diagram lacks the arrow from OcuDocket to the product: ...)" (the pin now matches the whole arrow line).
- mutation (review pass): line 9 kept and "Nothing described here has been released yet." appended -> PASS "architecture mutant (not released added): fails (architecture.md says released yet)".
- green (after the review patches): `wording-readme.test.sh` rc=0, 102 PASS, no FAIL.
- (QA) `ci/tests/wording-readme.test.sh` `check_architecture` extended (no new test function): the parts table keeps a header, a rule, seven rows and two columns; the changed lines (version sentence, the four table rows, step 2, the as-of and adapter bullets) hold none of "only", "first", "undo", "guarantee", "every KPI", "all or nothing". Green: rc=0, 104 PASS, no FAIL; `test_readme_whole_entry` Ran 17, OK; `static-checks.sh` rc=0.
- (QA) mutation: the "IRIS BI" table row deleted -> architecture mutant "a table row dropped" red (8 table lines).
- (QA) mutation: "A dashboard" -> "The only dashboard" in the IRIS BI row -> architecture mutant "a banned word in a changed row" red.
- Tree check: the mutants run on copies in the check's own temp tree; `git status --short` shows only the spec, `ci/tests/wording-readme.test.sh` and `docs/architecture.md` changed. The old texts hold "only" (items 8, 9), none of the new sentences hold "only", "first", "undo", "every KPI", "all or nothing" or "guarantee".
- (CR) U-304: item 9's first sentence placed as the Planner's text, "Inside the instance, OcuDocket reads the current time in one place, and a build check fails on any other read." (the rest of the bullet unchanged). Red first, page untouched: `wording-readme.test.sh` rc=1, `FAIL architecture: architecture.md lacks: Inside the instance, OcuDocket reads the current time in one place, and a build check fails on any other read.`, and the new mutant "the clock sentence back" reported "the mutation changed nothing". Green after the page edit: rc=0, 107 PASS, no FAIL.
- (CR) mutation: the as-of bullet's first sentence put back to "The current time is read in one place, and a build check fails on any other read." -> architecture mutant "the clock sentence back" red (lacks: Inside the instance, ...).
- (CR) mutation: line 9's "It is updated at each release to match what shipped." removed -> architecture mutant "the update promise removed" red (the pin now matches the whole line, so a longer or shorter version no longer passes as a substring).
- (CR) mutation: the IRIS BI row split into three columns -> architecture mutant "a third column in a row" red (a parts table line does not have two columns).
- (CR) "the released yet" check now runs before the whole-line version check, so "not released added" still names "released yet"; "the dated sentence back" now fails on "released yet" (still red).
- (CR) after the patches: `mmdc -q -p "$S/e30-3030/puppeteer.json" -i docs/architecture.md -o "$S/e30-30r-mmdc/arch-out.md"` rc=0, `arch-out-1.svg` and `arch-out-2.svg` written; `test_readme_whole_entry` Ran 17 tests, OK; `tested-on.test.sh` rc=0, `failed=0`; `ci/static-checks.sh` rc=0, 47 PASS, no FAIL; tier 1 `python-unit.test.sh` rc=0 (2143 tests), no `FAIL:`/`ERROR:`.

**Shared surfaces:** `docs/architecture.md`, read by `ci/tests/wording-readme.test.sh`, `ci/tests/tested-on.test.sh` and `python/tests/test_readme_whole_entry.py`; no list, count, schema or screen text changes; the README's three test counts do not move. Every test added or changed passes on a fresh environment, in either order (the bash check copies what it reads into its own temp tree). No stack and no IRIS call are needed.

**Manual checks:**
- Each changed sentence equals its NEW text in Design Notes word for word; `git diff docs/architecture.md` shows no other change.

## Auto Run Result

Status: done
Blocking condition: none

**Change:** `docs/architecture.md` carries the nine sentences of Design Notes word for word (version sentence, four parts-table rows, the raise arrow, step 2, the adapter and clock sentences); `check_architecture` in `ci/tests/wording-readme.test.sh` now pins the version sentence against `module.xml`, the absence of "released yet" and the whole raise arrow line, with five new mutants (version moved alone, dated sentence back, old arrow, reversed arrow, "not released" added). No new test function; the page's other sentences and figures are untouched.

**Files changed:** `docs/architecture.md` (the nine sentences); `ci/tests/wording-readme.test.sh` (pin, base copy of `module.xml`, mutants, header item 3); this spec.

**Review:** 17 layer findings in 10 rows: 4 patched (arrow pin matches the whole line plus a reversed-arrow mutant; "released yet" mutant; version regex; header wording), 6 rejected with reasons in the triage log (pins beyond the spec's scope; veto-window sentences fixed word for word; the demo paragraph's "dashboards" stays by the spec's decision). Deferred: none. `followup_review_recommended: false` (no high, one medium-grade test-pin patch).

**Verification:** `wording-readme.test.sh` rc=0 (102 PASS, no FAIL), red first before the page edit; `test_readme_whole_entry.py` 17 tests OK; `tested-on.test.sh` rc=0, `failed=0`; `mmdc` rc=0 with two SVGs; tier 1 `python-unit.test.sh` rc=0 (2143 tests, no FAIL/ERROR); `ci/static-checks.sh` rc=0, no FAIL.

**Residual risk:** the sentences for the clock and the adapter say "a build check fails on any other read/call"; the checks scan `src/`, `python/` and the `docker/` `.cos` files, not scripts, `demo/` or `mcp/` (veto-window text, fixed by the spec).
