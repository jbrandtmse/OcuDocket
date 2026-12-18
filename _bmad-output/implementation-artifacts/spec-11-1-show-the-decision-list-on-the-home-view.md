---
title: 'Show the decision list on the home view'
type: 'feature'
created: '2026-12-05'
status: 'done'
baseline_revision: 'a911e5cf5904cbba8acb85539b5e063073162923'
baseline_commit: 'a911e5cf5904cbba8acb85539b5e063073162923'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-11-context.md'
  - '{project-root}/_bmad-output/planning-artifacts/ux-designs/ux-OcuDocket-2026-11-28/DESIGN.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** The home view has empty slots where the decision count and the decision list belong (Story 1.8), so Sam cannot see what needs a decision. Epic 10 builds the decision API at the same time, so this story builds the screen against the merged step 2a contract with fixtures taken from its examples.

**Approach:** Two new screen areas fill the two slots with feature `decisions`. `decision-count` goes in slot 10. The list goes in slot 20, as `deadline-group` headings with `decision-row`s. The two areas share one `listDecisions` load, and the list shows every served text unchanged and in the served order. A new reader in `web/tools/` turns the contract's examples into fixtures, so that Stories 11.2 to 11.6 can reuse it.

## Boundaries & Constraints

**Always:**
- Show the served `count.text`, group `name`, group `empty`, `deadlineText`, `moneyAtRisk.text`, `title` and `recommended` unchanged, in the API's order (AD-15).
- Take every fixed string from a catalog through `ocuText`. Sizes are in rem. Every control is native and has a visible focus ring.
- The row is a `<button type="button">` that is at least 44 px high and opens `#/decisions/<uid>` on a click, Enter or Space.
- A failed row carries the "Failed" pill (`warning` tone) before its title and still opens.
- The "Next step" pill (`guide` tone) shows 8 px before the title only while `Frame.guideOn()` is true and the root signal `NEXT_STEP_UID` holds that row's uid.
- Edit shared shell files additively only.

**Never:**
- Sort, count, format, compare or parse anything the API serves on the screen.
- Use `innerHTML`.
- Write or stub server code, edit `contract/**`, or use a contended path.
- Edit Epic 4's guide files or `kpi/` files.
- Add a sixth build generator: AD-18 names five.
- Add the decision view route, guide events or the changed-figure mark. Those belong to Stories 11.2 and 11.4 and to Epic 19.
- Run tests on the dev slot.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| First load | `listDecisions` has not answered yet | "Loading the decision list…" (`shell.frame.loading`) stands in slot 20. Slot 10 is empty | none |
| Must-ship | contract example `fresh-must-ship` | "2 decisions" in display-lg with "You decide everything. Nothing changes until you say so." on its baseline. "Today" has a muted clock and the line "Nothing is due today. 2 decisions are due this week.". "This week" holds stop-buying, then shipping-rule, in served order. No "Later". Every heading row has "Deadline" and "Money at risk" | none |
| Full plan, due today | derived `fullPlan`: candy canes `dueToday: true` | "5 decisions". The "Today" clock is orange. The row has the 4 px orange bar and "Today, December 11" in orange-ink `body-strong` | none |
| Failed row | derived `withFailed`: 2 rows, one `state: failed`, `count.text` "1 decision" | The count reads "1 decision", the served text, not a count of the rows. The "Failed" pill stands before the title, and the row still opens | none |
| Later group | derived `withLater` | The served "Later" group renders after "This week" | none |
| Next step | `NEXT_STEP_UID` = `stop-buying__all` | With the guide on, the pill shows on that row only. With the guide hidden, or with the uid set to null, no row has a pill | none |
| None left, local install | example `none-left`, `demo:false` | "No decisions" and one message: "No decision is left. Everything on the list has been decided. The README says how to reset." With the guide hidden, the last sentence is left out. No group renders | none |
| None left, online demo | `none-left`, `demo:true` | "No decisions" and "No decision is left. Everything on the list has been decided. The list starts fresh by itself, at the time shown at the top of this screen." whether the guide is on or hidden | none |
| Load fails | `listDecisions` answers 500 or the connection is refused | Slot 20 shows `ocu-failure-notice` and slot 10 shows nothing. "Try again" calls `listDecisions` once more and the list renders | the notice holds no decision-log pointer, because no press is involved |
| Feature absent | status `features` lacks `decisions` | Neither slot renders, and no element is left behind | none |
| First view at 1024×768 | must-ship and full plan × guide on at step 1 and guide hidden × no banner and banner 2 | The as-of date, the count and the whole first row are in the viewport with `scrollY` 0. With the guide on at step 1, the first row's bottom is within [696, 747] (must-ship) and [561, 612] (full plan). With the guide hidden, only "visible without scrolling" applies: no pixel window (epics.md L3988 amended 2026-12-06 by the lead, Rule 5 tier 1: UX-DR140 states the measured window for the guide on at step 1 only) | failure notice and failed rows exempt (UX-DR140) |

</intent-contract>

## Code Map

- `web/src/app/shell/area.ts:7-14`: `HOME_SLOT_ORDER.decisionCount` (10) and `.decisionList` (20). `AreaInfo` (L39-51) allows one slot per area, so the count and the list are two area folders. `slotsOf()` serves the harnesses.
- `web/src/app/shell/home.component.ts:28-36`: a slot renders only while `frame.features()` holds its feature. Slot types are keyed by folder. `HOME_SLOTS` (L10) is the token tests override.
- `web/tools/gen-areas.mjs:14-66`: finds `*/area.ts`. No shared file needs an edit.
- `web/src/app/kpi/area.ts`, `kpi-grid.component.{ts,html}`: the sibling to extend. The load is `versionedLoad(async () => (await this.api.listKpis()).data)`, then `@switch(state())` with ready / `ocu-failure-notice [read]="reload"` / progress line.
- `web/src/app/shell/versioned-load.ts:20`: must be called in an injection context. It reloads on `frame.version()` and keeps the last value while a reload runs.
- `web/src/app/shell/frame.ts`: `demo` (L65-66, from `sign-in.json`), `guideOn` (L68), `features` (L62), `version`.
- `web/src/app/shell/shell-api.ts:27`: `ShellApi`. The generated `listDecisions(): Promise<Envelope & {data: DecisionList}>` comes from `contract/decisions.json` (`DecisionList` L781, `DeadlineGroup` L809, `DecisionRow` L834; examples `fresh-must-ship` L41, `none-left` L97).
- `web/src/app/shell/status-pill.component.ts:20`: `tone` is `'warning'` (triangle) for Failed and `'guide'` for Next step. The words go in `ng-content`. `icon.component.ts`: `clock` and `chevron-right`, sizes `md`/`lg`. `failure-notice`, `progress-line` (`text: StringKey`), `empty-state`, `text.pipe.ts` (`ocuText`).
- `src/OcuDocket/Text/Kpis.cls:4-22`: the catalog pattern. `ci/catalogs.py:120-186`: the rules (Prefix must be one kebab-case segment and unique; key `<prefix>.<thing>.<part>`; ASCII only, with `…`).
- `web/src/app/guide/gallery/guide-harness.ts` and `task-check/gallery/task-harness.ts:84-110`: harnesses that start the real `RootComponent` with test `HOME_SLOTS`/`GUIDE_STEPS` and expose `ocuGuide`/`ocuPlaced`. `shell/gallery/main.ts:16-49`: the harness switch.
- `web/components/stub.ts`: `newInstance`/`stubInstance` (status `features`, `resetNumber`), `contrastOf` (L130), `box`, `designTokens().px('touch-min')`. `components/kpi-tiles.spec.ts:43-58,92-110,249-262` is the pattern for light/dark, contrast and 44 px. `components/guide.spec.ts:105-107,312-318,481-483` covers the 1024×768 viewport, guide step 1, first-view `toBeInViewport` and banner 2 (`resetNumber += 1`). The as-of date is `ocu-app-header .readout .type-body-strong` (guide.spec.ts:316, `toBeInViewport({ ratio: 1 })`).
- `web/browser/guide.spec.ts`, `web/browser/task-check.spec.ts:89,144-147`: a hybrid stack spec that serves the gallery build and forwards calls to the stack. `ci/install-tier/screen.sh:215-275`: the stack spec runs.
- `web/tools/lint-screen.mjs`: what it forbids (no literal text, px, number or date formatting, innerHTML, ellipsis).
- DESIGN.md L198-227 has the tokens for `decision-count`, `deadline-group`/`-today`/`-today-empty`, `decision-row`/`-hover`/`-today`. DESIGN.md L786-806 has the first-view budget. DESIGN.md L904 covers the marker growing a row from 93 to 121.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Text/DecisionList.cls` -- NEW catalog `OcuDocket.Text.DecisionList`, Prefix `decision-list`, Step `2a`. Keys and texts:
  - `count.line`: "You decide everything. Nothing changes until you say so."
  - `column.deadline`: "Deadline"
  - `column.money`: "Money at risk"
  - `row.recommended`: "Recommended option"
  - `pill.failed`: "Failed"
  - `pill.next-step`: "Next step"
  - `none-left.local`: the three sentences
  - `none-left.local-hidden`: the first two sentences
  - `none-left.demo`: the demo sentence
  -- the screen's fixed words, generated into strings (AD-15).
- `web/tools/contract-examples.mjs` (+ `contract-examples.test.mjs`) -- NEW:
  - `exampleOf(contractJson, operationId, name, status = '200')` returns the example's envelope.
  - `readExample(file, operationId, name)` reads `contract/<file>.json` with node:fs.
  - `decisionLists(contractJson)` returns `mustShip`, `noneLeft` (both verbatim) and the derived `fullPlan`, `withFailed`, `withLater` and `oneDecision`. These are spreads of `fresh-must-ship`, with texts from UX-DR67/UX-DR150 and the DESIGN width table (candy canes "Today, December 11" "$499.90"; order short parts "Monday, December 14" "$145,315.20"; move suppliers "Saturday, December 12" "$131,166.50").
  - The test checks each fixture's fields against the schema's `required`/`properties`/`enum`.
  -- the reusable fixture reader the epic lacks. Stories 11.2 to 11.6 use it for `getDecision`, `getStrip` and the rest.
- `web/src/app/shell/next-step.ts` -- NEW `NEXT_STEP_UID`, a root `InjectionToken<WritableSignal<string | null>>` with the factory `signal(null)` -- the marker seam. Epic 19 writes to it, and `job-row` in 11.5 reads it.
- `web/src/app/decisions/decision-list-answer.ts` -- NEW root `DecisionListAnswer` holding `current: WritableSignal<VersionedLoad<DecisionList> | undefined>` -- the one load the two slots share.
- `web/src/app/decisions/area.ts`, `decision-list.component.{ts,html,css}`, `deadline-group.component.{ts,html,css}`, `decision-row.component.{ts,html,css}` -- the list area (`feature: 'decisions'`, slot `decisionList`).
  - The list owns `versionedLoad(listDecisions)`, publishes it to `DecisionListAnswer`, and clears it on destroy.
  - It renders loading, failed, none-left (with the catalog key chosen from `demo()` and `guideOn()`) or the served groups.
  - The row navigates with `Router.navigateByUrl('/decisions/' + uid)`.
- `web/src/app/decision-count/area.ts`, `decision-count.component.{ts,html,css}` -- the count area (`feature: 'decisions'`, slot `decisionCount`). It renders only while the shared load is `ready`.
- `web/src/app/decisions/decisions.spec.ts` -- Vitest (TestBed with `HOME_SLOTS` overridden, a `ShellApi` stub answering fixtures read through `readFileSync` + `exampleOf`) -- every I/O row except the first view, plus Enter and Space navigation through a Router spy.
- `web/src/app/decisions/gallery/decisions-harness.ts` and `web/src/app/shell/gallery/main.ts` -- add the `?decisions` harness, extending the guide harness:
  - It provides the two slots and the guide with test step 1, whose Next line names "Stop buying parts that are already covered" and wraps to two lines, so the strip is 271 px.
  - It exposes `ocuNextStep(uid)`, `ocuGuide(on)` and `ocuPlaced`.
  -- additive edit to `main.ts`.
- `web/components/decision-list.spec.ts` -- the gallery spec in Chromium, light and dark, with the API answered from `decisionLists()`:
  - every visual state: the display-lg count, the clock colors, the bar, the pills and their 8 px gap, wrapping with no cut;
  - contrast of the row's pairs (`contrastOf`) and 44 px row targets;
  - the first-view matrix from the last I/O row, with `NEXT_STEP_UID` = `stop-buying__all` as DESIGN L800 measures.
- `web/browser/decision-list.spec.ts` + `ci/install-tier/screen.sh` -- a hybrid stack spec on the decisions harness:
  - sign-in and status come from the stack, with `decisions` added to the forwarded status's features;
  - `/v1/decisions` comes from the fixtures;
  - it checks the first view (must-ship, guide on at step 1, no banner and banner 2), contrast in light and dark, and 44 px;
  - `screen.sh` gains an additive run of it after `guide.spec.ts`.
  -- Rule 3 real-runtime evidence.

**Acceptance Criteria:**
- Given the generated areas and a status whose features include `decisions`, when the home view opens, then `ocu-decision-count` renders above `ocu-decision-list`, both above the KPI slot, from one `GET /v1/decisions`. Given features without `decisions`, neither renders. (Integration: consumer `HomeComponent`.)
- Given any served list, when it renders, then the order of the groups and rows in the DOM equals the served order. The must-ship example serves December 13 before December 12, and the screen keeps that order.
- Given a `decision-row`, when it is focused and Enter or Space is pressed, or it is clicked, then the router navigates to `/decisions/<uid>`. The row's box is at least 44 px high, and line two wraps, never cut.
- Given the gallery spec at 1024×768 with the must-ship and the full-plan fixtures, the guide on at step 1 and hidden, and no banner and banner 2, when the home view loads, then in all eight cases the as-of date, the count and the whole first `decision-row` are in the viewport (`toBeInViewport({ ratio: 1 })`) with `scrollY` 0; and with the guide on at step 1 the first row's bottom is within [696, 747] (must-ship, `NEXT_STEP_UID` = `stop-buying__all`, so the first row carries the pill) and [561, 612] (full plan, first row candy canes with no pill). With the guide hidden no pixel window is asserted (epics.md L3988 as amended).
- Given the gallery spec and the stack spec in light and dark, when they run, then every row text and background pair meets WCAG 2.1 AA (4.5, or 3 for large text), and no `lint-screen` finding is raised.

### Review Findings

Code review 2026-12-06 (full: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 41 raw findings, 19 entries (high 0, medium 2, low 17), 16 rejected.

- [x] [Review][Patch] (medium) A none-left answer that still holds failed rows hides them, so a failed decision leaves the home view and cannot be opened; EXPERIENCE says it stays in its place until a reset. Fix: with `noneLeft` set, show the one message, then the served groups that carry no "nothing is due" line [web/src/app/decisions/decision-list.component.ts:36] (edge-case-hunter)
- [x] [Review][Patch] (medium) The "Harness stays out" check of `ci/tests/web.test.sh` does not name the decisions harness (`ocu-zz-decision`, `zz-decisions`), as Stories 4.3 and 4.4 did for theirs [ci/tests/web.test.sh:213] (verification-gap)
- [x] [Review][Patch] The count's line never wraps under the count: `flex: 1 1 0` gives it a zero basis, against its own comment [web/src/app/decision-count/decision-count.component.css:21] (blind-hunter)
- [x] [Review][Patch] The reduced-motion test cannot fail: base.css already forces `animation: none` and `transition: none` under reduced motion [web/components/decision-list.spec.ts:340] (blind-hunter+acceptance-auditor)
- [x] [Review][Patch] The focus-ring test's `focused.left - container.left > 0` always holds (the list's 1 px border), and `outline-offset < 0` lets a ring stick out of the row [web/components/decision-list.spec.ts:308] (blind-hunter+acceptance-auditor+verification-gap)
- [x] [Review][Patch] The failed-row test's title claims a "Next step" gap and a 93-to-121 growth that the test does not measure [web/components/decision-list.spec.ts:183] (blind-hunter)
- [x] [Review][Patch] The due-today row is never hovered in the contrast test, so its orange-ink deadline on action-soft (about 4.61 in dark) is not measured [web/components/decision-list.spec.ts:274] (blind-hunter+acceptance-auditor)
- [x] [Review][Patch] `screen.sh`'s header list, its gallery-build failure message and the new pass message ("Today with its line") are out of date or claim more than the stack spec checks [ci/install-tier/screen.sh:17] (blind-hunter+acceptance-auditor)
- [x] [Review][Patch] The stack spec's 44 px check cannot fail (the row's content is taller); it lacks the computed `min-height` check the gallery spec has [web/browser/decision-list.spec.ts:150] (verification-gap)
- [x] [Review][Patch] The stack spec's comments misstate which features it adds to the stack's status [web/browser/decision-list.spec.ts:28] (blind-hunter+acceptance-auditor)
- [x] [Review][Patch] `decisionLists` returns lists that share nested objects with each other, so a test that changes one without a copy changes the others [web/tools/contract-examples.mjs:61] (edge-case-hunter)
- [x] [Review][Patch] `schemaProblems` ignores `const` and `pattern`, which contract/decisions.json uses, and checks `oneOf` as `anyOf`, against its own comment [web/tools/contract-examples.mjs:84] (edge-case-hunter)
- [x] [Review][Patch] The muted clock counts the served rows; the served `empty` line is the signal the contract gives [web/src/app/decisions/deadline-group.component.ts:28] (acceptance-auditor)
- [x] [Review][Patch] The transport spec's failed-retry test asserts before the second answer has been read [web/src/app/decisions/decisions-transport.spec.ts:122] (verification-gap)
- [x] [Review][Patch] The second half of the group-order test reverses a two-row week into ascending deadline order, so a sort by deadline stays green there [web/src/app/decisions/decisions.spec.ts:213] (verification-gap)
- [x] [Review][Patch] The 400 px margin mutation line claims all 16 first-view cases and the full-plan visual test went red, and the "never cut" clip was reasoned, not applied [spec ## Verification] (verification-gap)
- [x] [Review][Patch] The two Vitest specs read the contract with `readFileSync('../contract/...')` instead of the reader's `readContract`, the pattern Stories 11.2 to 11.6 will copy [web/src/app/decisions/decisions.spec.ts:30] (review)
- [x] [Review][Defer] `.github/workflows/ci.yml`'s timing notes do not record this story's 52 gallery tests or its stack spec in `--screen`, whose "next browser spec" reserve it uses [.github/workflows/ci.yml:199] — deferred: out of the epic's footprint (blind-hunter)
- [x] [Review][Defer] `ci/install-tier/screen.sh` gains a fifth copy of the 15-line stack-spec run block; Stories 11.2 to 11.6 would copy it again [ci/install-tier/screen.sh:275] — deferred: a helper over five blocks is more than a two-way door (review, Rule 2)

**Rejected:**
- (false) The 3 s budget is neither checked nor deferred: epics.md L3831 puts the answer's budget in Story 10.4's AC, Story 11.1's ACs carry no timing, and a fixture's answer time measures nothing (blind-hunter).
- (low) `encodeSegment` re-implements the router's encoding: it is correct (checked with `DefaultUrlSerializer`: `a/b c?d#e(f)` and `a(b)` parse to one segment and round-trip), Design Notes (ii) chose it, and `router.navigate` would rework every Router-spy test. A later row should import it, not copy it (blind-hunter).
- (low) A uid of `''` or `index.html`, or one with a lone surrogate, misroutes or throws: uids are `<kind>__<scope>` (AD-27) and the server writes them (edge-case-hunter, two findings).
- (low) The production build has no `/decisions/:uid` route: by design, Story 11.2's route (Design Notes (d)) (edge-case-hunter).
- (low) `Frame.demo()` reads false before `sign-in.json` answers or when it fails: the frame reads it at start, before the status that lists the feature, and a tri-state flag is a change to Epic 1's `Frame` (edge-case-hunter).
- (false) A newer list destroyed while an older one lives clears the shared load: one home view exists at a time; the reachable overlap is guarded and tested (edge-case-hunter).
- (low) A `$ref` with no `#`, an impossible calendar date, or an example given by `$ref`/`externalValue` slips through the reader: the contract holds none of them (checked), and each fix is a guard (edge-case-hunter, three findings).
- (low) The commit says served texts show unchanged, yet `noneLeft`'s sentence is the catalog's: Design Notes (b) (edge-case-hunter).
- (false) AC 1's "above the KPI slot" is untested: `shell.spec.ts` "renders every HOME_SLOT_ORDER value in the fixed order" pins 10, 20, ... 40, and `decisions.spec.ts` pins the generated slots at 10 and 20 (acceptance-auditor).
- (false) QA's `decisions-transport.spec.ts` is not committed: QA may not commit; the lead commits it with this review's patches (acceptance-auditor, verification-gap).
- (false) The gallery 44 px height check cannot fail: with the computed `min-height` line, the test can (verification-gap).
- (false) Sub-clauses (AC 1 "one GET", AC 5 stack contrast and lint) lack `mutation:` lines: Rule 19 asks one demonstrated mutation per AC, and each AC has one (verification-gap).

## Spec Change Log

- 2026-12-06 (lead, unattended ruling, decide): plan HALT `intent gap` on the first-view AC answered. epics.md L3988 amended as recommended: the as-of date, the count and the first row are visible without scrolling in every case; the 696-747 / 561-612 px window applies with the guide on at step 1 (UX-DR140). The PENDING clause in the first-view I/O row is replaced. Re-dispatched to finish planning.

## Review Triage Log

### 2026-12-06 — Review pass
- verdicts: 30 findings (blind-hunter 11, edge-case-hunter 13, verification-gap 6; the intent-alignment audit was descriptive and filed none) — high 0, medium 3, low 26, false 1, maybe-false 0. Routes: 9 patch, 21 reject.
- findings:
  - `[low]` `[patch]` BH1 the harness comment says step 1 completes on a decision open that nothing emits — comment rewritten to say what the code does (same as EC10)
  - `[low]` `[reject]` BH2 a row opens `/decisions/<uid>`, a route only the harness has — by design: the route is Story 11.2's (Design Notes (d), Consumed-by 11.2)
  - `[low]` `[reject]` BH3 a row's accessible name carries no "Deadline" or "Money at risk" context — the labels are the UX's visual column headings; a fix needs structure and text the spec does not name, and no failure is shown
  - `[low]` `[reject]` BH4 a trailing empty group would double its border — the contract serves an empty group only as Today, which is first; no user-reachable case
  - `[low]` `[patch]` BH5 test titles claim checks they do not make — the key test is renamed, the Later test title now says what it checks, the reduced-motion test reads the rows' computed animation and transition (same as VG3)
  - `[low]` `[reject]` BH6 `schemaProblems` misreports `allOf` and ignores some keywords — latent: the contract's list schemas use none of them
  - `[low]` `[reject]` BH7 fixtures typed `any`; the Vitest spec reads the contract with `readFileSync` — cosmetic, both work from `web/`
  - `[low]` `[reject]` BH8 constants duplicated between the two Playwright specs — the stack spec is the deliberately smaller repeat (implementation note (h)); no divergence today
  - `[low]` `[reject]` BH9 banner 2 waits 5 s in the gallery spec and 15 s in the stack spec — the gallery spec is a stub answered at once and passed on every run; no failure shown
  - `[low]` `[reject]` BH10 the next-step pill has no production writer — by design: Epic 19 writes `NEXT_STEP_UID` (Design Notes (e))
  - `[low]` `[reject]` BH11 `screen.sh` checks exit code, file name and "skipped", not a test count — the same pattern as the `guide.spec.ts` check beside it
  - `[low]` `[patch]` EC1 `encodeURIComponent` leaves `(` and `)`, which the router reads as an outlet — `encodeSegment` in the row encodes them
  - `[medium]` `[patch]` EC2 no test opens a uid with reserved characters — one added in `decisions.spec.ts` (same root cause as VG1)
  - `[low]` `[reject]` EC3 a ready list with no groups and no `noneLeft` draws an empty box — the contract serves `noneLeft` for an empty list
  - `[low]` `[reject]` EC4 a trailing empty group doubles its border — same as BH4
  - `[low]` `[reject]` EC5 an empty `count.text` draws an empty heading — the API serves text for every count
  - `[low]` `[reject]` EC6 the production build has no `/decisions/:uid` route yet — same as BH2
  - `[low]` `[reject]` EC7 a stack status without a numeric `resetNumber` would stall banner 2 — the stack's status always has it; the spec passed on a real stack
  - `[low]` `[reject]` EC8 a call with a query string would miss the stub — the screen calls the bare address; the spec passed on a real stack
  - `[low]` `[reject]` EC9 `$ref` escapes in `schemaProblems` — latent, no such ref in the contract
  - `[low]` `[patch]` EC10 the harness comment about step 1 — same as BH1
  - `[low]` `[reject]` EC11 Enter and Space are not driven through the Router spy in Vitest — by design: jsdom runs no native activation; the Chromium spec covers both keys (implementation note (v))
  - `[low]` `[reject]` EC12 the served `noneLeft` sentence is never shown — by design, Design Notes (b)
  - `[false]` `[reject]` EC13 the AC's "no lint-screen finding" has no evidence — `npm run lint` runs `lint-screen` and is a (loop) verification line, green
  - `[medium]` `[patch]` VG1 the row's `encodeURIComponent` is pinned by no test — test and mutation line added (see EC2)
  - `[low]` `[patch]` VG2 AC 1, AC 3, AC 4 (guide hidden) and AC 5 had no `mutation:` line — five mutations applied, observed red, reverted (checked with `cmp`), lines written
  - `[medium]` `[patch]` VG2b the 44 px assertion cannot fail: the row's content is taller than 44 px — the test now also asserts the computed `min-height`; the mutation that deletes it goes red
  - `[low]` `[patch]` VG3 two `tagName` assertions that cannot fail, and titles that claim more than the test checks — removed or renamed (see BH5)
  - `[low]` `[reject]` VG4 `ocuNextStep` is called right after the count shows, with no wait for the hook — the hook is registered before the first render, and a miss would fail loudly
  - `[low]` `[reject]` VG5 two `HomeComponent`s in one TestBed share the root answer — the test asserts row titles of the second only and passes for that reason

## Design Notes

**Governing ADs:**
- AD-14: features gate the slots; the shell refetches.
- AD-15: served text unchanged; fixed strings come from catalogs.
- AD-18: Angular, native controls, hash routes; five generators, none added.
- AD-22: tier 1, then browser.
- AD-23: built against the contract while Epic 10 builds the server.
- AD-24: the demo flag comes from `sign-in.json`, through `Frame.demo`.
- AD-28: one shape for the list's rows.

**Decided in-stage:**
- (a) Two area folders, because `AreaInfo` has one slot each. The list component owns the single `versionedLoad` and shares it through the root `DecisionListAnswer`. A root-level load would refetch while another view is open, against AD-14.
- (b) The none-left message comes from the catalog, chosen by `Frame.demo()` and `Frame.guideOn()`. A non-null `noneLeft` only signals the state. The screen never cuts a served sentence (AD-15), and the demo wording is the screen's, not a contract example. EXPERIENCE L663-664 says "the count, and one message", so the served empty Today group is not drawn in that state.
- (c) Fixtures are read at test time by `web/tools/contract-examples.mjs`, not by a build generator, because AD-18 fixes five. Rule 2: `gen-examples.mjs` reads `expected/`, `fixture.mjs` builds generator-test roots and `answers.ts` holds hand stubs, so none of them reads contract examples. The derived fixtures are spreads of the contract example, checked against its schema.
- (d) The row is a `<button>` because Space must open it, and a link opens on Enter only. Its target `/decisions/<uid>` is Story 11.2's route (AD-18: the address carries only the uid).
- (e) `NEXT_STEP_UID` lives in `shell/` because `job-row` (11.5) shares it. Its writer limits it to guide steps 1 to 3 (UX-DR38).
- (f) The catalog Prefix is `decision-list`, so it cannot collide with a `decisions` catalog that Epic 10 may add.
- (g) No press in this story, so A-11's partial-path rows, A-13's deadline and the live-region item do not apply. The loading line reuses `shell.frame.loading`.
- (h) The gallery spec (Playwright in Chromium, a browser test) carries the whole first-view matrix of the amended AC: 2 fixtures × guide on at step 1 or hidden × no banner or banner 2. The stack spec repeats only the tighter must-ship case with the guide on at step 1, as real-runtime evidence (Rule 3), to keep the install-tier run short. The full-plan case needs no `NEXT_STEP_UID` change: its first row is candy canes, which carries no pill (DESIGN L796, row 93).

**Decided in-stage (implementation):**
- (i) The row's title text stands in its own `span.text`, so that no word space follows the pill and the pill's gap is exactly the 8 px of DESIGN (106 px with the "Next step" pill). The row's `<button>` has no line; the 1 px line under a row is on `ocu-decision-row`, so DESIGN's 93 and 121 are the host's box, and the last row of the list, which has no line, is 92. The accessible name of a row reads its pills, title, deadline, money and option from its children.
- (ii) The row opens `/decisions/` plus `encodeURIComponent(uid)`: the same address for every uid the contract shows, and a uid with a reserved character cannot change the route.
- (iii) A marked failed row shows the "Next step" pill first and the "Failed" pill next to the title; the guide never names a failed decision, so this only fixes the order.
- (iv) `web/src/app/guide/gallery/guide-harness.ts` is Epic 4's and keeps its steps private, so the decisions harness defines its own four Part 1 steps (a copy of that harness's ids, labels and "Next" keys, with step 1 changed) and reuses the exported `testTaskSteps` for Part 2. Step 1's "Next" line comes from its `live` hook: the existing key `shell.header.as-of` with the decision's title as its parameter, because no catalog key names that decision yet (Epic 19 writes the guide's own lines). It wraps to two lines, and the strip is 271 px.
- (v) jsdom runs no native key activation, so `decisions.spec.ts` pins that a row is the one native `<button type="button">` that a key reaches unhandled, and the real Enter and Space on a focused row are `components/decision-list.spec.ts`'s, in Chromium. The harness adds a test view at `/decisions/:uid` that shows the uid, so the spec can see which row opened; Story 11.2 adds the real view.
- (vi) `web/tools/contract-examples.d.mts` types the reader for the type-checked component tests; `schemaProblems` checks a fixture against its schema. The stack spec changes nothing on the stack (no step list, no KPI fixture): the harness has no KPI slot.
- (vii) The failure notice and the loading state are tier 1 only: a stubbed 500 makes Chromium log a console error, which the gallery spec treats as a problem.

**Server half (A-6):** the change item's KPI read is Epic 10's, and nothing is built for it here.

**Consumed-by:**
- 11.2: the row's route and the fixture reader.
- 11.4: `decision-count` gains a `changed` input, and the notice goes above the count.
- 11.5: `NEXT_STEP_UID`, the `pill.failed` key and the reader for `strip.json`.
- 11.6: the fixture reader.
- Epic 19: writes `NEXT_STEP_UID`.

**Consumes:** `Frame`, `versionedLoad`, `ShellApi.listDecisions`, `failure-notice`, `progress-line`, `status-pill`, `icon`, `TextPipe`, `HOME_SLOT_ORDER`, the `contract/decisions.json` examples.

**Footprint extensions:** `src/OcuDocket/Text/DecisionList.cls`, `web/tools/contract-examples*.mjs`, `web/src/app/shell/next-step.ts`, `web/src/app/shell/gallery/main.ts` (additive), `web/components/decision-list.spec.ts`, `web/browser/decision-list.spec.ts`, `ci/install-tier/screen.sh` (additive).

**Ledger inbox:** none.

## Verification

**Commands:**
- (loop) `cd web && npm ci` if `web/node_modules` is missing -- expected: installed, not committed.
- (loop) `cd web && npm run lint && cd .. && python3 -I ci/catalogs.py check && bash ci/tests/catalogs.test.sh` -- expected: green.
- (loop) `cd web && node --test tools/contract-examples.test.mjs` -- expected: pass.
- (loop) `cd web && npm test > "$SCRATCH/web-unit.log" 2>&1; echo rc=$?` -- expected: rc=0, and `decisions.spec.ts` runs all its tests.
- (loop) `cd web && npm run gallery > "$SCRATCH/gallery.log" 2>&1; echo rc=$?` -- expected: rc=0, and `decision-list.spec.ts` passes in light and dark.
- (loop) Slot C compile only: `iris_server_info` (`server: "ocudocket-slot-c"`) reports 2026.1. Then `iris_doc_load` and `iris_doc_compile` of `OcuDocket.Text.DecisionList` with `namespace: "SC"` -- expected: clean.
- (loop) `bash ci/stack.sh up --name t111`, then, from `web/`, `OCD_SCREEN_STACK=t111 OCD_SCREEN_URL="<the url= that up printed>/ocudocket/" OCD_SCREEN_USER="$user" OCD_SCREEN_PASSWORD="$pw" node_modules/.bin/playwright test browser/decision-list.spec.ts`, with `user` and `pw` set to the values of `ci/install-tier/screen.sh:30-31` (the form of its line 248; never echoed), then `bash ci/stack.sh down --name t111`, one call each -- expected: rc=0, none skipped.
- (once) `bash ci/tests/web.test.sh` -- expected: green.
- (once) `bash ci/release-tree.sh "$SCRATCH/d11"`, then `bash ci/install-tier.sh --tree "$SCRATCH/d11" --screen > "$SCRATCH/it-screen.log" 2>&1; echo rc=$?` -- expected: rc=0, with the `decision-list` row passing.
- Mutations (Rule 19), each applied, observed red, and reverted (the files restored byte for byte from a copy, checked with `cmp`):
  - mutation: count from `rows.length` (`decision-count.component.ts` builds the text from the rows of the groups) → red: `decisions.spec.ts` "shows the served count, not the count of the rows" (1 decision against 2 decisions) and the three none-left tests;
  - mutation: rows sorted by deadline (`deadline-group` sorts `group().decisions` by `deadline`) → red: `decisions.spec.ts` "shows the served count with the line ... in the served order", "shows \"5 decisions\" ..." and "shows on the row the marker names", and (code review, ascending sort) "renders the groups in the served order even when the API serves them otherwise", whose second half now reverses the full plan's week;
  - mutation: the row as an `<a href="">` (`decision-row.component.html`) → red: `decisions.spec.ts` "is a native button of type \"button\"", "opens /decisions/<uid> on a click", "leaves a key to the native button", "still opens"; and `components/decision-list.spec.ts` "Space on a focused row opens #/decisions/<uid>" in light and dark (Chromium: Space does not activate a link);
  - mutation: the pill shown without `guideOn` (`marked` drops `this.frame.guideOn() &&`) → red: `decisions.spec.ts` "is absent while the guide is hidden, shows again when the guide comes back, and is absent when the marker names no row";
  - mutation: the demo key not chosen (`decision-list.component.ts` drops its `frame.demo()` line) → red: `decisions.spec.ts` "on the online demo shows the demo sentence, whether the guide is on or hidden";
  - mutation: the row's padding raised (`decision-row.component.css` top and bottom padding 16 to 24) → red: `components/decision-list.spec.ts` the first view, 8 of the 16 first-view cases (every guide-on case, which holds the pixel window).
  - mutation: the feature of `decisions/area.ts` renamed to `decision` (AC 1) → red: `decisions.spec.ts` "are the decisions feature, the count in slot 10 and the list in slot 20, and the generated home slots hold both", "renders the count above the list, above nothing else, from one GET of the list" and "puts no element in the home view while the status does not list the feature, and both once it does", and the rest of the home-view tests;
  - mutation: `encodeURIComponent` dropped from the row's address (`decision-row.component.ts`) → red: `decisions.spec.ts` "opens a uid with reserved characters as one encoded address segment";
  - mutation: `min-height` deleted from the row's CSS (AC 3, 44 px) → red: `components/decision-list.spec.ts` "a row is one native button of at least 44 px ..." in light and dark, through its computed `min-height` assertion (the row's content is taller than 44 px, so the height assertion alone cannot fail);
  - mutation: the option label's color set to a light gray (AC 5, contrast) → red: `components/decision-list.spec.ts` "every text of the count and the list has the contrast its size needs" for four of the five lists in light mode;
  - mutation: a 400 px top margin on the count (AC 4) → red: `components/decision-list.spec.ts` the first view in 12 of the 16 cases, in light and dark: every must-ship case, and the full-plan cases with the guide on at step 1. The four full-plan cases with the guide hidden stay green (that first row ends near 690, still in the window), and no other test goes red (re-observed in code review; the earlier record claimed all 16 and the full-plan visual-state test);
  - mutation: line two clipped (`.option > .type-body` given `overflow: hidden`, `text-overflow: ellipsis` and `white-space: nowrap`) (AC 3, never cut) → red: `components/decision-list.spec.ts` "line two wraps and is never cut ..." in light and dark (code review).
- (code review) mutations, each applied, observed red and reverted (restored from a copy, checked with `cmp`):
  - mutation: with `noneLeft` set, no group is drawn (`decision-list.component.ts` `groups` returns `[]`) → red: `decisions.spec.ts` "keeps a failed decision, which is not counted, in its place under the one message, and it still opens";
  - mutation: a failed retry leaves the load `ready` (`versioned-load.ts` `reload` sets `ready` after `run`, applied temporarily to Epic 1's file) → red: `decisions-transport.spec.ts` "shows the failure notice again, and no count, when \"Try again\" is answered with a failure too";
  - mutation: the clock of an empty "Today" never muted, again after `clockEmpty` reads the served `empty` line (applied with the ascending row sort above, which that test does not read) → red: `decisions.spec.ts` "gives every heading row the labels ... muted while it holds nothing";
  - mutation: the count's line back to `flex: 1 1 0` → red: `components/decision-list.spec.ts` "in a window narrower than the count and its whole line, the line wraps under the count instead of beside it" in light and dark;
  - mutation: the row's focus ring offset only -1 px (`.row:focus-visible { outline-offset: -1px }`) → red: `components/decision-list.spec.ts` "a row is one native button of at least 44 px ..." in light and dark;
  - mutation: the due-today deadline orange on hover (`.today:hover .deadline { color: var(--color-orange) }`) → red: `components/decision-list.spec.ts` the contrast test of `fullPlan` in light and dark, which now hovers the due-today row as well as a plain one;
  - mutation: a 0.2 s background transition on the row → red: `components/decision-list.spec.ts` "the list has no animation or transition of its own, so reduced motion moves nothing in it" (and the hover test, which reads the fill mid-transition) in light and dark;
  - mutation: `schemaProblems` without its `const` check and with `oneOf` as `anyOf` → red: `tools/contract-examples.test.mjs` "schemaProblems: checks const and pattern, and a oneOf fits only when exactly one form fits"; and the first fix of the shared fixtures, one `structuredClone` over all the lists (which keeps their shared objects shared), → red: "decisionLists: no two lists share an object ...";
  - the "Harness stays out" pattern of `ci/tests/web.test.sh` with `ocu-zz-decision|zz-decisions` matches the gallery build (`dist-gallery/`, which holds the decisions harness) and nothing in a production build (`npm run build`), and `web.test.sh` passes (30 PASS);
  - the stack spec's computed `min-height` line is the gallery spec's, whose mutation is above; it was run on a stack (6 pass), not mutated there.
- (QA) Test file added: `web/src/app/decisions/decisions-transport.spec.ts` (Vitest, the real `ShellApi` with only `fetch` replaced: "Load fails" through a 500 answer and a refused connection, "Try again", and a later load that keeps the list on screen).
- (QA) mutations, each applied, observed red and reverted (restored from a copy, checked with `cmp`):
  - mutation: "Try again" does nothing (`decision-list.component.ts` `reload` becomes an empty async function) → red: `decisions-transport.spec.ts` the 500 and the refused-connection tests and the failed-again test, and `decisions.spec.ts` "shows the failure notice in the list slot ... \"Try again\" calls once more and shows the list";
  - mutation: a later load sets the state to `loading` first (`versioned-load.ts`, applied temporarily to Epic 1's file) → red: `decisions-transport.spec.ts` "keeps the list and the count on screen, with no loading line, until the new answer is in";
  - mutation: the "Failed" pill never shown (`decision-row.component.html` `@if (failed())` becomes `@if (false)`) → red: `decisions.spec.ts` "shows the served count, not the count of the rows, and a \"Failed\" pill ..." and "shows with the Failed pill when the marker names a failed row, the marker first";
  - mutation: the due-today mark dropped (`[class.today]` removed from the row's button) → red: `decisions.spec.ts` "shows \"5 decisions\", the orange clock and the due-today mark on the candy canes row alone";
  - mutation: the due-today bar moved to `::after` (`decision-row.component.css`) → red: `components/decision-list.spec.ts` "the full plan: ... the 4 px orange bar ..." in light and dark;
  - mutation: the clock of an empty "Today" never muted (`deadline-group.component.ts` `clockEmpty` always false) → red: `decisions.spec.ts` "gives every heading row the labels ... and shows the clock of \"Today\" muted while it holds nothing";
  - mutation: the served "Later" group not rendered (`decision-list.component.html` iterates `data.groups.slice(0, 2)`) → red: `decisions.spec.ts` "renders after \"This week\", with the served name" and "renders the groups in the served order even when the API serves them otherwise";
  - mutation: the guide-hidden none-left key dropped (`decision-list.component.ts` always `none-left.local`) → red: `decisions.spec.ts` "on a local install leaves the last sentence out while the guide is hidden, and puts it back with the guide";
  - mutation: Enter swallowed (`(keydown.enter)="$event.preventDefault()"` on the row's button) → red: `decisions.spec.ts` "leaves a key to the native button ..." and `components/decision-list.spec.ts` "Enter on a focused row opens #/decisions/<uid> ..." in light and dark.

**Shared surfaces:** the catalog roster (`strings.ts`, `ci/catalogs.py dump`), the gallery harness union in `main.ts`, the browser-spec list in `screen.sh`, and the generated `homeSlots`. Search the test trees for assertions on the length of `homeSlots`. Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The home view's count slot (10) and list slot (20) are filled by two new areas with feature `decisions`, from one shared `listDecisions` load: `decision-count` (display-lg served count text and the fixed line), and `decision-list` with `deadline-group` headings and `decision-row` buttons (Failed and Next step pills, due-today bar, none-left message chosen by `Frame.demo()` and `Frame.guideOn()`, failure notice and loading line). `NEXT_STEP_UID` is the root marker seam. `web/tools/contract-examples.mjs` is the reusable fixture reader for Stories 11.2 to 11.6. Built against the contract's examples; no server code.

**Files changed.**
- `src/OcuDocket/Text/DecisionList.cls`: catalog `decision-list` (nine fixed strings).
- `web/src/app/decisions/` and `web/src/app/decision-count/`: the two areas, the list, group and row components, `DecisionListAnswer`, the gallery harness and its stand-in view.
- `web/src/app/decisions/decisions.spec.ts`: 31 Vitest tests.
- `web/src/app/shell/next-step.ts`: `NEXT_STEP_UID` (footprint extension).
- `web/src/app/shell/gallery/main.ts`: additive `?decisions` harness switch (footprint extension).
- `web/tools/contract-examples.{mjs,test.mjs,d.mts}`: fixture reader and its tests (footprint extension).
- `web/components/decision-list.spec.ts`: Chromium gallery spec, light and dark (footprint extension).
- `web/browser/decision-list.spec.ts` and `ci/install-tier/screen.sh` (additive): stack spec and its install-tier run (footprint extensions).

**Review.** Four layers, 30 findings (high 0, medium 3, low 26, false 1): 9 patched, 21 rejected with recorded reasons (see the Review Triage Log), none deferred. Patches: the row encodes `(` and `)` in a uid; a reserved-character test; a computed `min-height` assertion (the height assertion alone could not fail); tautological assertions removed and misleading titles fixed; a harness comment corrected; six new mutation lines, each applied, observed red and reverted.

**Follow-up review recommended: true.** Two medium entries were patched on this first pass. The unverified risk: the patches (`encodeSegment`, the computed `min-height` and reduced-motion assertions) were checked by their own mutations and by full runs, but no independent layer re-read them.

**Verification (final tree).** `npm run lint`, `ci/catalogs.py check`, `ci/tests/catalogs.test.sh`: green. `contract-examples.test.mjs`: 11 pass. `npm test`: 452 Vitest tests pass. `npm run gallery`: 226 pass. Slot C (2026.1): `OcuDocket.Text.DecisionList` loads and compiles clean in `SC`. Stack `t111`: `browser/decision-list.spec.ts` 6 pass, none skipped (stack torn down). `ci/tests/web.test.sh`: green. Install tier `--screen` on a tree built from the working tree: all checks passed, including the `decision-list` row.

**Residual risks.** A row opens `/decisions/<uid>`, which only the harness registers until Story 11.2 (in the real app the shell's wildcard raises the not-available banner). `NEXT_STEP_UID` has no production writer until Epic 19. The server half (the change item's KPI read, A-6) is Epic 10's and is not built here.

**Footprint extensions (paths outside `web/src/**/decision*/**` and `web/src/**/strip/**`):** `src/OcuDocket/Text/DecisionList.cls`, `web/src/app/shell/next-step.ts`, `web/src/app/shell/gallery/main.ts`, `web/tools/contract-examples.mjs`, `web/tools/contract-examples.test.mjs`, `web/tools/contract-examples.d.mts`, `web/components/decision-list.spec.ts`, `web/browser/decision-list.spec.ts`, `ci/install-tier/screen.sh`.
