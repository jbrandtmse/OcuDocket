---
title: "Story 30.31: Take the README's pictures from a local stack of the candidate"
type: 'chore'
created: '2026-12-20'
status: 'done'
baseline_revision: 'ab7c9b128cb14c7db3ae615a142991cbad8c2487'
baseline_commit: 'ab7c9b128cb14c7db3ae615a142991cbad8c2487'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** A judge cannot see the product's own side of the integration (the issue with its options and workflow task, the production with OcuDocket's items, a purchase order line changed by an Approve, the feed health counts), and the README's three screenshots show header words that 1.0.2 no longer has ("List starts fresh" over "Not due") and no issue line (Stories 30.26, 30.29). Judge-fixes brief item A7; the README pass (30.27) links these files next.

**Approach:** From throwaway stacks of the current head with the release's steps, take the pictures with a Playwright script kept in the scratchpad (not committed), view each one, and commit only PNG files under `docs/images/`: four new product-side pictures, the Planner's Tableau picture copied after a sha256 check, the README's three screenshots retaken under their own names, and one new phone picture. No product code, test, README part or image list changes.

## Boundaries & Constraints

**Always:**
- Stacks via `ci/stack.sh` only, one at a time: `e3031` (local install) then `e3031d` (demo setting), each started only after `docker compose ls -a | grep ocd-epic-30` prints nothing, both with `--env 'OCUDOCKET_STEPS=1 2a health-view 3 soft-goods back-test'` (the release's steps, `docs/release/procedure.md:20`), never a CPU or memory cap, each torn down with `ci/stack.sh down --name <literal>` as soon as its pictures are taken.
- The weather source is the stack's default `https://weather-source.invalid` (`ci/stack.sh` writes it into every new stack's `.env`; RFC 6761, never resolves; recorded as "No answer", `python/ocudocket_io/weather_feed.py:97-100,191`). No product code, `.env.example`, `docker-compose.yml` or `install.sh` edit for it.
- Credentials are read at run time into shell or script variables and never printed, logged, put on a command line that is echoed, or written into the repository: `sam`'s password from the stack's `.env` `OCUDOCKET_PASSWORD`, else the README's default (`install.sh:439`); the demo account from `http://127.0.0.1:<port>/ocudocket/sign-in.json` as `ci/install-tier/settings.sh:113-123` reads it; the admin password for picture 2 as in Design Notes "Admin sign-in".
- Every picture is viewed (Read the PNG) before it is committed, and its check is recorded in `## Verification` "Picture checks": no password, token, key, absolute machine path (`/Users/`, `/private/`, `/tmp/`), container id or host name, port number, or other contest entry anywhere in it; it shows what its alt text says.
- Browser: Chromium (Playwright from `web/`), locale `en-US`, time zone `America/Los_Angeles`, light color scheme, guide off; device scale factor 1, except `home-phone-390.png` at 2.
- Pictures 1 and 3 show the product's own JSON or rows as returned, unedited (whole records; no field removed, renamed or reordered). The only words added to a picture are the captions listed in Design Notes.
- The Tableau file is copied byte for byte, only after `shasum -a 256` prints `723e5efd93ea1b4ec11c9a003162fdcfd90297e778966271ba0f682e17bee047`; a mismatch stops the story (HALT `blocked`, `Needs Planner decision: tableau sha`).

**Never:**
- No change outside `docs/images/` (no README part, `README.md`, `docs/details/`, test, `ci/` script, image list in `ci/release-check.sh` or `python/tests/test_readme_layout.py`, product or web code, planning file). Never touch `bi/tableau/` or `~/git/contests/contest-50/collateral/` (read only).
- No screenshot script committed (none exists in the repository; `screenshot(` appears nowhere under `web/`, `ci/`, `demo/`).
- Never answer the workflow task in a portal page; the only Approve is the screen's (AD-8). Never the online demo for anything but reading.
- No picture of a sign-in form with a filled password field, a browser address bar, or a terminal prompt with a host name.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Tableau copy | collateral file sha256 matches | `docs/images/tableau-late-shipments.png` byte-identical (cmp) | mismatch: stop, HALT blocked |
| Feed health with failures | stack `e3031`, `.invalid` source, at least 2 attempts stored | "Data feed health" row: Attempts N, Errors N, "No answer" N (N >= 2) | 0 attempts after 25 min: record and stop the stack; HALT `blocked` with the view's text |
| Open decision as issue | `stop-buying__all` open, its issue in status workflow | picture 1 shows the issue record, its options (one recommended) and one open workflow task | issue not yet in workflow: wait (poll the decision API's readiness) up to 15 min |
| PO line before/after | one line of the 172 stoppable, Approve "Cancel the 172 lines" on the screen | the same uid read twice; `status` differs ("Cancelled" after) and is marked | Approve fails: record, take nothing, HALT blocked |
| Demo header idle | stack `e3031d` before any press | 390 px home: "Demo resets" over "10 minutes after a change" | header absent: wrong stack, stop |
| Retaken README shots | stack `e3031d` | `decision-options.png` and `decision-log.png` show the issue line (U-297); header shows "Demo resets" | issue line absent: record, HALT blocked |

</intent-contract>

## Code Map

- `ci/stack.sh:1-80` -- `up --name N --env NAME=VALUE`, `info`, `session <ns>` (lines on stdin), `down --name N`; default weather pin `:~60-68`; the env names it accepts.
- `docs/release/procedure.md:20` -- the release's steps `0 1 2a health-view 3 soft-goods back-test` (`release/steps` holds only `0`; `Core/Config.cls:181-192` adds `OCUDOCKET_STEPS`).
- `_bmad-output/implementation-artifacts/spec-30-29-*.md` Verification -- precedent: `up --name e3029 --env OCUDOCKET_DEMO=1 ...`, port and dir from `info`, the demo password read from `sign-in.json` into a variable.
- `web/playwright.config.ts`, `web/browser/stack.ts`, `web/browser/feed-health.spec.ts`, `web/browser/decision-log.spec.ts`, `web/browser/dashboards.spec.ts` -- how browser specs sign in (`OCD_SCREEN_URL/USER/PASSWORD`) and reach each view; reuse their selectors in the scratch script.
- Screen routes (hash): home `/ocudocket/`; a decision `/ocudocket/#/decisions/stop-buying__all` (`web/src/app/decisions/routes.ts:6`); the log `/ocudocket/#/log` (`web/src/app/log/routes.ts:13`); feed health `/ocudocket/#/feeds` (`web/src/app/feeds/routes.ts`, last entry under "Other views"); dashboard viewer `/csp/sc/_DeepSee.UserPortal.DashboardViewer.zen?DASHBOARD=OcuDocket/OcuDocket KPIs.dashboard` (`Text/Warehouse.cls:55`, `Text/Calls.cls:30`).
- Issue line texts: `Text/DecisionDetail.cls:31` `decision-detail.issue.open`, `Text/Log.cls:33` `log.entry.issue`; `issueUid` on `GET /ocudocket/api/v1/decisions/{uid}` (`contract/decisions.json`).
- Product data API: `OcuDocket.Product.DataApi.Get(path, uid, .record)` (`src/OcuDocket/Product/DataApi.cls:10`) calls `GET /api/SC/scdata/v1/<path>/<uid>` over HTTP as the service account (`Product/Client.cls:9,15,33`); paths `issues`, `purchaseorderlines` (`PathOf`, `:36`). Called inside the stack through `ci/stack.sh session --name e3031 SC`: no password leaves the instance.
- Issue tables: `SC_Data.Issue` (`Product/Issues.cls:20`), `SC_Core_Data_Internal.IssueAnalysis` (`:23`); options are `SC_Core_Data_Internal.ActionScenario` (`irislib/SC/Core/Data/Internal/ActionScenario.cls`: `optionNumber`, `optionName`, `description`, `recommended`; read its link to the analysis there). Workflow task: `EnsLib_Workflow.TaskResponse` (`irislib/EnsLib/Workflow/TaskResponse.cls`), the task the item "OcuDocket Workflow" holds for the issue (`src/OcuDocket/Ops/WorkflowItem.cls:1-6`: a role with no users, so it stays open). Read the reference classes for column names only; quote no source.
- Production: `SC.Core.BP.SCDefaultProduction` (`src/OcuDocket/Product/Production.cls:8`); OcuDocket's eight items "OcuDocket Gate", "Kpi Gate", "Changes", "Analysis", "Weather", "Reconciler", "Workflow", "Kpi Reader" (`src/OcuDocket/Ops/*Item.cls`). Page `/csp/sc/EnsPortal.ProductionConfig.zen?PRODUCTION=SC.Core.BP.SCDefaultProduction`; `sam` gets 403 there (`ci/install-tier/adapter.sh:175-180`, `web/browser/dashboards.spec.ts:28`).
- Stop-buying cancel sets a line's `status` to `Cancelled` (`python/ocudocket/kinds/stop_buying.py:270-280`); `ci/tier3/stop-buying.test.sh:89-122,382` finds the stoppable lines and the before/after by SQL in a session.
- Image guards (unchanged, names kept): `ci/release-check.sh:74-81` and `python/tests/test_readme_layout.py:58-63,177-200` (`IMAGES`, `ALTS`, `check_screens`, `check_images`) name only the three README screenshots; `docs/readme/02-screenshots.md:1-5` links them.
- Drafts (read only): `~/git/contests/contest-50/collateral/readme-pass-2026-12-19/drafts.md:66-70,79-87,546-571` -- the four new names, their alt texts and what each must show.

## Tasks & Acceptance

**Execution:**
1. Red first: run the (loop) picture check; it fails on the missing files. Verify the Tableau sha256, then `cp` it to `docs/images/tableau-late-shipments.png`.
2. Stack `e3031` up (Verification). Write `$S/e30-31-shots.mjs` (Playwright, run from `web/` with `node`) and `$S/e30-31-reads.sh` (session reads to JSON under `$S`), and take, in this order:
   a. Before any press: `e30-31-decision-1366.png` (scratch: `stop-buying__all` at 1366 px, full page, the issue line visible) and `e30-31-dashboard-check.png` (scratch: the "OcuDocket KPIs" dashboard as `sam`, seven charts).
   b. `docs/images/sco-issue-options.png`: read for `stop-buying__all`'s `issueUid` the issue (`DataApi.Get("issues", uid)`), its latest analysis's ActionScenario rows, and its open workflow task row; render the three blocks under their captions as one page (monospace, light), screenshot at 1280 px width.
   c. `docs/images/sco-production-items.png`: admin sign-in (Design Notes), the production configuration page; every "OcuDocket ..." item visible (a taller viewport or the page's own filter, recorded); clip away the portal's title bar that names the server.
   d. `docs/images/sco-order-line-before-after.png`: read one stoppable line with `DataApi.Get("purchaseorderlines", uid)`; Approve "Cancel the 172 lines" on the screen as `sam` (with its confirm step); wait for the log entry "Done"; read the same uid again; render before above after, changed keys marked; screenshot.
   e. `e30-31-log-1366.png` (scratch: the log entry with the issue line at 1366 px).
   f. `docs/images/feed-health-errors.png`: "Data feed health" at 1280 px once Attempts >= 2 (one fetch every 10 minutes, `Core/Config.cls:21`), the whole view.
   Then `ci/stack.sh down --name e3031`.
3. Stack `e3031d` up with `--env OCUDOCKET_DEMO=1` added. "Enter the demo" on the sign-in screen. Before any press: `docs/images/home-phone-390.png` (390 x 844 viewport, scale 2, viewport only); `docs/images/decision-list.png` (1280 x 730 viewport only, as today); `docs/images/decision-options.png` (`stop-buying__all`, 1280 px full page). Approve "Cancel the 172 lines"; then `docs/images/decision-log.png` (the log at 1280 px, clipped to the page's content as today). Then `ci/stack.sh down --name e3031d`.
4. View each of the nine committed PNGs and the three scratch shots; record each check under "Picture checks"; run the (loop) and (once) lines; record the results.

**Acceptance Criteria:**
- Given the tree after this story, when the (loop) picture check runs, then `docs/images/` holds exactly `decision-list.png`, `decision-options.png`, `decision-log.png`, `sco-issue-options.png`, `sco-production-items.png`, `sco-order-line-before-after.png`, `feed-health-errors.png`, `tableau-late-shipments.png` and `home-phone-390.png`, each a PNG under 1 MB, the Tableau file's sha256 is the Planner's, and `git status --short` lists no path outside `docs/images/`.
- Given each committed picture, when it is viewed, then it shows what its alt text (Design Notes) says, including the issue line on `decision-options.png` and `decision-log.png` (U-297) and "Demo resets" over "10 minutes after a change" on `home-phone-390.png` (U-298), and none shows a password, token, key, absolute machine path, container id, host name or another entry (recorded per picture).
- Given the README as it is (02-screenshots.md unchanged), when `cd python && python3 -I -B -m unittest tests.test_readme_layout` and `bash ci/release-check.sh <release tree with these pictures>` run, then both pass (names and alt texts of the three screenshots unchanged).
- Given the stacks, when the story ends, then `docker compose ls -a | grep ocd-epic-30` prints nothing.

### Review Findings

Code review 2026-12-20 (tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor; each layer and the reviewer viewed all nine PNGs against their alt texts and the Contest Planner's six conditions (U-302)). No picture shows a secret, a machine path, a port, a host name, a container id, another entry, a story id or product source; none shows anything false about the product; the PNGs carry no text metadata chunks. Fields: severity | fix-risk | footprint | spec-status.

- [x] [Review][Patch] The (loop) picture check cannot go red on three AC 1 clauses: it prints the Tableau sha without comparing it, counts only `*.png`, and reads the footprint from `git status`, which cannot see the commit — med | low (one Verification command) | in-story | clear [spec `## Verification` "(loop) Picture check"] — fixed: the command compares the sha (`shasum -c`), counts every file and reads `git diff --name-only ab7c9b12 85d1d2e1` (long `:(exclude)` pathspecs; a git error prints a FAIL line); green on the tree, four mutations red.
- [x] [Review][Patch] The (once) layout command fails as written under `-I` on Python 3.14 (ModuleNotFoundError before any test runs), so AC 3's own command can never go green — low | low | in-story | clear (AC 3's wording is in the intent contract and stays; Decided in-stage (11) gives the form that runs) [spec `## Verification` "(once)" layout line] — fixed: the line is the discover form (rc 0, 13 tests).
- [x] [Review][Patch] AC 2, AC 3 and AC 4 have no `mutation:` line (Rule 19) — low | low | in-story | clear [spec `## Verification`] — fixed: AC 3 and AC 4 mutations applied and seen red, AC 2's observed red (QA) recorded.
- [x] [Review][Defer] `tableau-late-shipments.png` shows Tableau's "Abc" placeholder column in both text tables, cut-off date cells and a half-cut last row in each; nothing false, but it looks unfinished to a judge — med | low | out-of-footprint (the Planner's sha-pinned file; `bi/tableau/OcuDocket.twb:348,395` put every field on Rows, none on Text) | spec-bound [docs/images/tableau-late-shipments.png] — deferred: DW-865 decision-pending owner=burndown, human=Planner (Tableau Desktop retake and a new sha, or accept)
- [x] [Review][Defer] `feed-health-errors.png` shows failed attempts with no word that the install pointed the feed at an address that never resolves; a judge could read it as the shipped feed failing — med | low | in-epic | clear [docs/images/feed-health-errors.png; its placement in `docs/details/59-feed-health.md` is 30.27's] — deferred: DW-866 routed owner=30-27 (a veto-item sentence, or decline with reason)
- [x] [Review][Defer] The five pictures 30.27 links, and the Tableau sha, have no committed signature, size or sha check; `check_links` tests only that each file exists (`python/tests/test_readme_layout.py:170`), so the Design Notes "Image lists" guard is weaker than stated — med | low | in-epic | spec-bound here (no test change in this story) [python/tests/test_readme_layout.py:188-199, ci/release-check.sh:78-85] — deferred: DW-867 routed owner=30-27
- [x] [Review][Defer] `sco-production-items.png` is 1160 px wide at scale 1: at the 830 px README column its item names are about 9 px, legible but the smallest text of the nine — low | med (a retake needs a stack and an admin sign-in) | in-story | clear [docs/images/sco-production-items.png] — deferred: DW-868 wontfix-accepted (reopen_if the Planner or a judge finds the names unreadable)
- [x] [Review][Defer] `sco-issue-options.png`: ids 13-15 appear only in the ActionScenario caption (the GET's `scenarios` carry no ids), the options show twice, and the picture is about 2,120 px tall at 830 px — low | med (a new read and a change to the U-302 captions) | in-story | spec-bound (task 2b's three blocks, Decided in-stage (1)) [docs/images/sco-issue-options.png] — deferred: DW-869 wontfix-accepted
- [x] [Review][Defer] `sco-issue-options.png` wraps long JSON string values back to column 0 (`2027",` on its own line) — low | low | in-story | clear [docs/images/sco-issue-options.png] — deferred: DW-870 wontfix-accepted (render with a hanging indent if the picture is ever retaken)

Rejected:
- `false` "Before the approval:" / "After the approval:" go beyond method and path (condition 2): these are the spec's own captions (Design Notes "Captions"), sent to the Planner with the alt texts in U-302 (cycle log `question=picture_alt_texts+captions+...`); condition 2 lists what a caption must not carry (password, user:password, Authorization header, cookie, session token, machine path), and they carry none.
- `false` The commit subject says every picture came from a candidate stack, but the Tableau file did not: the subject is the story's title, the spec and the Picture checks say the Tableau file is the Planner's copy, and the commit stays local.
- `low` The spec still gives the old `home-phone-390.png` alt in Design Notes "Alt texts" (line 131), the implement Picture-checks line says "no OLD -> NEW", and the earlier triage row calls the alt Planner-approved: the fix is a spec edit outside this review's tracking sections; the Spec Change Log holds the alt in force, and this review checked the picture against it (pass, `## Verification`). Lead: update Design Notes before the hand-over lists the alt texts.
- `low` Design Notes "Footprint" says "six new or retaken PNGs plus the copied Tableau file" (seven); the story ships nine: a spec edit; AC 1 and the commit hold nine.
- `low` "Decided in-stage" skips (6), and the earlier triage row cites (7) for the discover form, which is (11): a spec edit, cosmetic.

## Spec Change Log

- 2026-12-20 lead (U-302 condition 6): `home-phone-390.png` alt text changed, because the picture ends inside the first decision: NEW alt: The home view 390 pixels wide with the demo setting on: the header reads "Demo resets" over "10 minutes after a change", above "5 decisions" and the first decision with its deadline and money at risk. (Was: "... above the open decisions with their deadlines and money at risk".) Reported to the Contest Planner.

## Review Triage Log

### 2026-12-20 - Review pass
- verdicts: 10 grouped rows covering every layer finding - high 0, medium 0, low 6, false 4, maybe-false 0
- findings:
  - `[low]` `[patch]` Auto Run Result and a stale template line in Picture checks - fixed in the spec at finalize (status line, template line removed).
  - `[low]` `[patch]` Boundaries say scale 1 but two text pictures are scale 2 - recorded as Decided in-stage (7); the contract block is read-only.
  - `[low]` `[reject]` Different issue ids on `sco-issue-options.png` and `decision-options.png` - two stacks by design (Design Notes); retaking both groups from one stack costs a second full run for no change in what a judge learns; recorded in (8).
  - `[low]` `[reject]` `home-phone-390.png` shows one decision, a wrapped deadline and two divider lines in the header - the 1.0.2 phone layout as it renders (30.25); the alt text is the Planner-approved text (U-302); reported to the lead for the visual smoke.
  - `[low]` `[reject]` No legend for the yellow marks - the captions are fixed by the spec and U-302 condition 2; recorded in (9).
  - `[low]` `[reject]` Option rows repeated in two blocks, hard-coded ids in the caption, JSON in place of rows - the caption is the exact query run and (1) to (3) record why.
  - `[false]` `[reject]` No test guards the six new pictures - the spec scopes out tests and image lists; 30.27's `check_links` pins the linked files; the (loop) check and its mutation are the story's guard.
  - `[false]` `[reject]` AC 3 command fails as written - the discover form passed 13 tests (7); the AC's names and alt texts are unchanged.
  - `[false]` `[reject]` `cycle-log-epic-30.md` modified outside `docs/images/` - the lead's bookkeeping, not part of this story's diff and not committed here.
  - `[false]` `[reject]` Pictures are renderings of stored reads, not product screens (intent reading C) - the spec (task 2b, 2d) asks for exactly these renderings.

## Design Notes

**Item 6, replace or new (decided):** retake `decision-list.png`, `decision-options.png` and `decision-log.png` under their own names (all three show the withdrawn header words today; the last two gain the 30.26 issue line); add `home-phone-390.png`. The README parts, the approved drafts (`README-preview.md:24-28`) and both image lists keep the same names and alt texts, so nothing that 30.27 places moves. The 1366 px decision page and log entry are scratch shots for the lead's smoke, not files.

**Image lists (decided):** `ci/release-check.sh` and `test_readme_layout.py` `IMAGES` stay on the three screenshots. `IMAGES` is zipped with `ALTS` and `02-screenshots.md` (30.27's part); the five pictures 30.27 links are guarded by `check_links` once linked. `home-phone-390.png` is linked by nothing in the drafts: it is for the Planner (video, listing); no guard.

**Two stacks, one at a time (decided):** the demo setting gives every shipped account a random password it does not keep and makes no `sam` (`Ops/DemoSetting.cls`, AD-16), so the product's admin pages cannot be opened on a demo stack; the header words show only with the demo setting (`app-header.component.html:19-20`). So `e3031` (local) takes pictures 1-4 and the scratch shots, and `e3031d` (demo, as 30.29's `e3029`) the four screen pictures, as the existing three were taken (Planner, gated demo, 1280 px, demo account).

**Admin sign-in for picture 2 (decided in-stage; reversible, throwaway stack only):** the stack's environment holds no account that may open the production page. Through `ci/stack.sh session --name e3031 %SYS`, the instance generates a random password inside IRIS, sets it on `_SYSTEM` (enabled, no forced change) and writes it to a file inside the container; the script reads that file into a variable (`docker compose -p <project> exec -T iris cat <file>`). The password never appears in a command line, a session transcript or a log; the stack is torn down after. No product account or role changes.

**Captions (the only words added to pictures; veto window, NEW):**
- `sco-issue-options.png`: `GET /api/SC/scdata/v1/issues/<uid>`; `SELECT optionNumber, optionName, description, recommended FROM SC_Core_Data_Internal.ActionScenario WHERE <link to the issue's latest analysis>`; `SELECT <task columns> FROM EnsLib_Workflow.TaskResponse WHERE <the issue's open task>` -- each the exact request or query that produced the block, with the real uid.
- `sco-order-line-before-after.png`: `Before the approval: GET /api/SC/scdata/v1/purchaseorderlines/<uid>` and `After the approval: GET /api/SC/scdata/v1/purchaseorderlines/<uid>`. Evidence: `DataApi.Get` sends that GET (`DataApi.cls:10,45`, `Client.cls:15`).
- Every other picture is a screen or portal page as it renders; no word added.

**Alt texts (veto window; the lead sends them to the Contest Planner):**
- NEW alt: sco-issue-options.png: One decision as Supply Chain Orchestrator holds it: the issue, its options and the workflow task that waits for a choice -- the drafts' own text (`drafts.md:66,83`), copied exactly.
- NEW alt: sco-production-items.png: The product's interoperability production with OcuDocket's items -- the drafts' own (`drafts.md:68,84`).
- NEW alt: sco-order-line-before-after.png: One purchase order line in the product's data before an approval and after it -- the drafts' own (`drafts.md:70,85`).
- NEW alt: feed-health-errors.png: Data feed health with failed attempts: the attempts, the errors and a count for each type of error -- the drafts' own (`drafts.md:554`); true with one type ("No answer") shown: the view lists each type that has any (`docs/details/59-feed-health.md`).
- NEW alt: tableau-late-shipments.png: The Tableau dashboard "Late shipments and the sales orders they hold up" with the supplier Golden Oven Bakery picked: its late shipments with expected date, arrival date and days late, and the sales orders they hold up. -- the Planner's, final (the drafts' Bonus row links the file, `drafts.md:166`; their image line `:546` is not to be placed).
- NEW alt: home-phone-390.png: The home view 390 pixels wide with the demo setting on: the header reads "Demo resets" over "10 minutes after a change", above "5 decisions" and the first decision with its deadline and money at risk [AMENDED 2026-12-20, lead, U-302 condition 6] -- new text; if the viewport shows something else, the implement stage restates it to what shows and records OLD -> NEW here.
- Unchanged alt (still true; pinned in `test_readme_layout.py:59-63` and kept by the drafts): `decision-list.png`, `decision-options.png`, `decision-log.png`. The implement stage confirms each by eye (Today and This week groups; money at risk, deadline, facts, options, reason; each approved decision with its effect before and after).

**Architecture:** AD-8 (documented calls; the task is answered only by the screen's Approve through `completeissueworkflow`), AD-16 (sign-in: `sam` and the demo account; no secret printed; admin pages not reachable on a demo), AD-20 (feed health counts by type, one row), AD-15 (no new screen sentence; pictures show catalog text), AD-22/AD-23 (throwaway stacks), AD-24 (demo setting). Complies with each.

**Integration ACs (Rule 1/2):** no service or module. Consumes: `ci/stack.sh`, the screen, `OcuDocket.Product.DataApi.Get`, the portal's production page. Consumed-by: 30.27 (links `sco-*.png`, `feed-health-errors.png`, `tableau-late-shipments.png`; `check_links` pins them), the Contest Planner (alt-text veto; `home-phone-390.png` for the video or listing). Extends: nothing; the scratch script reuses the browser specs' sign-in and selectors (Rule 2: not committed, so no copy lands).

**Ledger inbox:** none.

**Footprint:** `docs/images/` only (six new or retaken PNGs plus the copied Tableau file). No footprint extension.

**ETA:** implement about 2.75 hours: stack `e3031` up 0.25 h; scripts and reads 0.75 h; pictures 1-4 and scratch shots 0.5 h (the feed's second attempt lands 10 minutes after the first); stack `e3031d` up and four shots 0.5 h; checks and (once) gates 0.75 h.

## Verification

`S` is the session scratchpad; every file there starts with `e30-31`. `export TMPDIR=$S OCD_STACK_ROOT=$S`. Each command is its own foreground call with `timeout: 600000`; a command the harness moves to the background is waited for, never restarted. At most one stack: before each `up`, `docker compose ls -a | grep ocd-epic-30` prints nothing; at the end it prints nothing.

Shared surfaces: the bytes of `docs/images/decision-list.png`, `decision-options.png`, `decision-log.png` (names unchanged; `ci/release-check.sh` and `test_readme_layout.py` check only presence and the PNG signature). Every test added or changed passes on a fresh environment, in either order (none is added or changed).

**Commands:**
- (loop) Picture check: `cd docs/images && for f in decision-list decision-options decision-log sco-issue-options sco-production-items sco-order-line-before-after feed-health-errors tableau-late-shipments home-phone-390; do test -f $f.png && [ "$(head -c 8 $f.png | od -An -tx1 | tr -d ' \n')" = 89504e470d0a1a0a ] && [ $(wc -c < $f.png) -lt 1048576 ] && echo "ok $f" || echo "FAIL $f"; done; [ "$(ls | wc -l | tr -d ' ')" = 9 ] && echo "ok count 9" || echo "FAIL count"; echo "723e5efd93ea1b4ec11c9a003162fdcfd90297e778966271ba0f682e17bee047  tableau-late-shipments.png" | shasum -a 256 -c - >/dev/null 2>&1 && echo "ok tableau sha" || echo "FAIL tableau sha"; cd ../.. && { git diff --name-only ab7c9b128cb14c7db3ae615a142991cbad8c2487 85d1d2e16a24ec8bade1c65e54aa1538a223bb08 -- . ':(exclude)docs/images' ':(exclude)_bmad-output/implementation-artifacts/spec-30-31-take-the-readme-s-pictures-from-a-local-stack-of-the-candida.md' || echo "git diff failed"; } | sed 's/^/FAIL outside docs\/images: /'` -- red before task 1 (FAIL lines); after: eleven `ok` lines and no `FAIL` line. (Amended in code review: the first form printed the sha without comparing it, counted only `*.png`, and read the footprint from `git status`, which cannot see the commit; 85d1d2e1 is the story's commit.)
- (loop) Stack `e3031`: `bash ci/stack.sh up --name e3031 --env 'OCUDOCKET_STEPS=1 2a health-view 3 soft-goods back-test' > $S/e30-31-up.log 2>&1; echo rc=$?` (rc 0, `attempt=1`); `bash ci/stack.sh info --name e3031` for port and dir; shots per task 2; `bash ci/stack.sh down --name e3031`.
- (loop) Stack `e3031d`: the same `up` with `--name e3031d` and `--env OCUDOCKET_DEMO=1` added; shots per task 3; `bash ci/stack.sh down --name e3031d`.
- (once) `cd python && python3 -I -B -m unittest discover -s tests -t . -p test_readme_layout.py > $S/e30-31-layout.log 2>&1; echo rc=$?` -- rc 0, 13 tests (also run by tier 1, in this form). (Amended in code review: the first form, `-m unittest tests.test_readme_layout`, fails under `-I` on Python 3.14 with ModuleNotFoundError before any test runs; AC 3 names that form, and Decided in-stage (11) gives this one.)
- (once) Release check on the pictures: `GIT_INDEX_FILE=$S/e30-31-index git read-tree HEAD && GIT_INDEX_FILE=$S/e30-31-index git add docs/images && T=$(GIT_INDEX_FILE=$S/e30-31-index git write-tree) && bash ci/release-tree.sh $S/e30-31-rtree --ref $T --steps "0 1 2a health-view 3 soft-goods back-test" > $S/e30-31-rtree.log 2>&1; echo rc=$?`, then `bash ci/release-check.sh $S/e30-31-rtree > $S/e30-31-rcheck.log 2>&1; echo rc=$?` -- rc 0 each (the temp index stays in the scratchpad).
- (once) `bash ci/tests/python-unit.test.sh > $S/e30-31-pyunit.log 2>&1`; grep `FAIL:` and `ERROR:` -- none.
- (once) `bash ci/static-checks.sh > $S/e30-31-static.log 2>&1; echo rc=$?` -- rc 0.
- (once) `git diff --stat HEAD -- . ':!docs/images'; git status --short | grep -v '^.. docs/images/'` -- prints nothing (besides this spec).
- (once) `docker compose ls -a | grep ocd-epic-30` -- prints nothing.

**Mutations (Rule 19):** AC 1: copy the tree's `docs/images` to `$S/e30-31-mut/`, truncate one PNG there to 4 bytes and run the picture check's loop in that folder -> red (`FAIL <name>`); the tree is not touched. AC 3: none needed (no test changed; the existing guards run as they are).

Picture checks (implement stage; each PNG was viewed with Read before it was kept):
- decision-list.png: 1280 x 730, 145.2 KB; shows the decision list on the demo stack (5 decisions; the Today and This week groups with deadline, money at risk and the recommended option of each), header "Demo resets" over "10 minutes after a change", guide off; the alt text still holds; looked for password/token/key/path/container id/host/port/other entry: none.
- decision-options.png: 1280 x 1448 (full page), 250.4 KB; shows the stop-buying decision (money at risk, deadline, facts, "See the lines", the issue line naming the product's issue id, three options with the recommended one selected, effect, reason and Approve), header "Demo resets" over "10 minutes after a change"; the alt text still holds; looked for password/token/key/path/container id/host/port/other entry: none.
- decision-log.png: 1280 x 550 (clipped to the entry plus margin), 95.6 KB; shows the log with one Done entry (choice, effect, before and after, "By Demo visitor. Channel: Sam's screen.", the issue line "... and this Approve answered its workflow task.") and the header "Demo resets" over the reset time; the alt text still holds; looked for password/token/key/path/container id/host/port/other entry: none.
- sco-issue-options.png: 1720 x 4400 (860 px at scale 2, re-rendered from the same stored reads at 16 px text so it reads at 830 px, U-302 condition 5; first take was 1280 x 1789), 715 KB; shows three blocks under their captions (GET of the issue with its latest analysis and the three scenarios; the ActionScenario rows 1 to 3 with option 1 recommended; the open workflow task, status Unassigned, role "OcuDocket Workflow", not complete); matches its alt text; looked for password/token/key/path/container id/host/port/other entry: none (the issue uid and row ids are data).
- sco-production-items.png: 1160 x 304 (clipped below the portal's title bar, which names the server and the signed-in user), 57.4 KB; shows Production Configuration of SC.Core.BP.SCDefaultProduction, "Production Running", and the items OcuDocket Gate, Kpi Gate, Reconciler, Weather (services), Analysis (process), Changes, Kpi Reader, Workflow (operations), all eight with a green status; matches its alt text; looked for password/token/key/path/container id/host/port/other entry: none.
- sco-order-line-before-after.png: 1720 x 1704 (860 px at scale 2, re-rendered the same way; first take was 1280 x 724), 261 KB; shows the same line uid read twice under the two captions; "status" Active -> Cancelled and "lastUpdatedTime" marked as changed; matches its alt text; looked for password/token/key/path/container id/host/port/other entry: none.
- feed-health-errors.png: 1280 x 312 (clipped to the view), 42.3 KB; shows "Data feed health", the Weather feed, Counting since, Attempts 2, Errors 2, No answer 2; matches its alt text; looked for password/token/key/path/container id/host/port/other entry: none.
- tableau-late-shipments.png: 1300 x 1800, 427.5 KB; the Planner's file, copied byte for byte (cmp) after sha256 723e5efd93ea1b4ec11c9a003162fdcfd90297e778966271ba0f682e17bee047 matched; shows the dashboard "Late shipments and the sales orders they hold up" with the supplier Golden Oven Bakery, the late shipments table and the sales orders table; matches its alt text; looked for password/token/key/path/container id/host/port/other entry: none.
- home-phone-390.png: 780 x 1688 (390 x 844 at scale 2, viewport only), 171.0 KB; shows the home view at phone width with the header "Demo resets" over "10 minutes after a change", the guide off, the line that the screen is designed for a tablet or laptop, "5 decisions" and the first decision (Candy Canes, deadline and money at risk); the alt text holds as written (the first decision is the one in view; no OLD -> NEW); looked for password/token/key/path/container id/host/port/other entry: none.
- Scratch shots (not committed; seen by the lead): e30-31-decision-1366.png (the decision at 1366 px with the issue line), e30-31-log-1366.png (the log entry at 1366 px with the issue line), e30-31-dashboard-check.png (the "OcuDocket KPIs" dashboard as sam, seven charts).

Decided in-stage: (1) The ActionScenario block uses `WHERE ID IN (13, 14, 15)`: the ids are the ones the analysis row lists in its `scenarios` column (the table has no column that points back to the analysis, and `%INLIST` and `$LISTFIND` on that column matched no row), so the caption is the exact query run. (2) The task query is `WHERE ID = 33`, the issue's `workflowId` shown in the first block. (3) Rows are shown as JSON objects (column name to value) in selected order; the API record is shown whole, indented only. (4) The portal page was clipped below the title bar that names the server; the admin password of `_SYSTEM` was generated inside IRIS on the throwaway stack e3031, read into a script variable and never printed. (5) `home-phone-390.png` shows the first decision only; the viewport ends inside it. (7) The two text pictures (`sco-issue-options.png`, `sco-order-line-before-after.png`) are rendered at 860 px, 16 px text, device scale 2, instead of the Boundaries' 1280 px at scale 1: the Planner's U-302 condition 5 (readable at 830 px) governs. (8) The two stacks issue different issue ids (`sco-issue-options.png` from `e3031`, `decision-options.png` and `decision-log.png` from `e3031d`); the README does not present them as the same record. (9) The yellow marks in `sco-order-line-before-after.png` carry no legend: the caption list allows no added words. (10) The production picture also lists the product's own items beside OcuDocket's eight; the alt text says "with OcuDocket's items". (11) The (once) layout command as written (`python3 -I -B -m unittest tests.test_readme_layout` from `python/`) fails with ModuleNotFoundError on this machine's Python 3.14 (`-I` drops the current folder from the path); the form tier 1 uses, `python3 -I -B -m unittest discover -s tests -t . -p test_readme_layout.py`, ran 13 tests OK.

QA picture checks (QA stage; every PNG viewed with Read; U-302 conditions (1) page only, (2) captions method and path or query only, (3) portal picture frame, (4) no product source text, (5) readable at about 830 px, (6) shows what its alt says; effective text size at 830 px is an estimate (inference) from the 14-16 px interface text, scaled by 830 / picture width):
- decision-list.png: (1) pass (2) pass, no caption (3) n/a (4) pass (5) pass, factor 0.65: body about 10 px, small labels about 9 px (the same as the README's existing screenshots at 1280) (6) pass.
- decision-options.png: (1) pass (2) pass (3) n/a (4) pass (5) pass, about 10 px body, 9 px labels (6) pass, issue line present.
- decision-log.png: (1) pass (2) pass (3) n/a (4) pass (5) pass, about 10 px (6) pass.
- sco-issue-options.png: (1) pass (2) pass, three captions are `GET /api/SC/scdata/v1/issues/<uid>` and two SELECT statements, nothing else (3) n/a (4) pass, table and class names only (5) pass, 1720 px wide, factor 0.48: 32 px text becomes about 15 px (6) pass.
- sco-production-items.png: (1) pass (2) n/a, no caption (3) pass, the title bar with server and signed-in user is clipped away and no license line shows (4) pass, the production class name is a name (5) pass but the smallest: 1160 px wide, factor 0.72, item names about 9-10 px (6) pass, all eight OcuDocket items visible beside the product's own.
- sco-order-line-before-after.png: (1) pass (2) pass, the two captions are the GET with the line uid (3) n/a (4) pass (5) pass, same as sco-issue-options, about 15 px (6) pass, status Active -> Cancelled and lastUpdatedTime marked.
- feed-health-errors.png: (1) pass (2) n/a (3) n/a (4) pass (5) pass, 1280 px, about 10 px body, 9 px labels (6) pass, Attempts 2, Errors 2, No answer 2.
- tableau-late-shipments.png: (1) pass, no frame (2) n/a (3) n/a (4) pass (5) pass, 1300 px, factor 0.64, about 13 px rows (6) pass; cmp identical to `collateral/pictures-1.0.2/tableau-late-shipments.png`, sha256 723e5efd... confirmed.
- home-phone-390.png: (1) pass (2) n/a (3) n/a (4) pass (5) pass, 780 px natural width, shown at natural size, text about 32 px (6) FAIL: the alt says "above the open decisions with their deadlines and money at risk"; the picture ends inside the first decision (Candy Canes, one deadline, one amount, the "5 decisions" heading). Proposed alt: The home view 390 pixels wide with the demo setting on: the header reads "Demo resets" over "10 minutes after a change", above the decision list, which starts with its first decision, its deadline and money at risk. (Also seen, not a failure: the header wraps to three rows with two stray vertical dividers, the 1.0.2 phone layout.)

QA test run (QA): `cd python && python3 -m unittest tests.test_readme_layout` rc 0, 13 tests (the discover form also rc 0); the (loop) picture check nine ok, count 9.
mutation: AC 1 (a PNG is damaged) truncate `decision-log.png` to 4 bytes in a scratch copy `e30-31q-mut` -> `check_images` (test_readme_layout, test_e) red "decision-log.png is not a PNG"; delete `decision-list.png` there -> red "is missing"; truncate `sco-production-items.png` -> (loop) `FAIL sco-production-items`; truncate the Tableau copy -> sha256 no longer 723e5efd... (grep count 0). Tree unchanged (git status same, HEAD f73fe64a).
mutations_demonstrated=4
Gap (QA): `check_images`, `ci/release-check.sh` and the `IMAGES` list pin only the three README screenshots; the five other new pictures and the Tableau sha have no committed guard until 30.27's `check_links` links them (spec scope: no test change). The (loop) command is the only guard today.

Code review checks (2026-12-20; every mutation on scratch copies `e30-31r-mut*`, the tree byte-identical after: `git status --short`, `git diff --stat` and the nine images' sha256 unchanged, HEAD f73fe64a):
- Picture checks (review): the four layers and the reviewer viewed all nine PNGs, the three old screenshots and 830 px downscales. U-302 conditions (1) to (6) hold for all nine; `home-phone-390.png` was checked against the alt in force (Spec Change Log), not the Design Notes line: pass. Dimensions and sizes match the Picture checks above. The PNGs carry no text or EXIF chunks (only IHDR, IDAT, IEND; pHYs on the Tableau file). The two data pictures match the stored reads (`e30-31-issue-reads.txt`, `e30-31-line-before.json`, `e30-31-line-after.json`) key for key and in order, and their captions are the exact calls in `e30-31-reads.sh` (`DataApi.Get` sends the GET, `DataApi.cls:10`). The line uid `...-30` is the same in both blocks.
- (loop) amended form, run on the tree: eleven `ok`, no `FAIL`. (once) layout, discover form: rc 0, 13 tests; the AC's own form: rc 1, ModuleNotFoundError.
mutation: AC 1 (amended loop) one byte appended to the Tableau copy -> `FAIL tableau sha`; an extra file in docs/images -> `FAIL count`; the footprint clause on ab7c9b12..f73fe64a -> `FAIL outside docs/images: ...cycle-log-epic-30.md` and `...sprint-status.yaml`; a pathspec git refuses -> `FAIL outside docs/images: git diff failed`.
mutation: AC 2 (observed, QA) the planned alt "above the open decisions with their deadlines and money at risk" against `home-phone-390.png` -> condition (6) FAIL; the lead changed the alt (Spec Change Log).
mutation: AC 3 `decision-options.png` cut to 4 bytes in a scratch root -> `check_images` returns "docs/images/decision-options.png is not a PNG" (the unchanged copy returns nothing); test_e also runs its own two mutants (missing, not a PNG) red on every run.
mutation: AC 4 (simulated listing) a `docker compose ls -a` line for `ocd-epic-30-e3031`, the project name `ci/stack.sh:223-224` gives the stack, piped through `grep ocd-epic-30` -> printed (rc 0, red); the real listing now prints nothing (rc 1).

## Auto Run Result

Status: done
Blocking condition: none

Summary: nine PNGs under `docs/images/` (three retaken, five new, the Planner's Tableau file copied after its sha256 matched); no product code, test, README part or image list changed. The two text pictures were re-rendered at 860 px, 16 px text, scale 2 so they read at 830 px (U-302 condition 5).
Files changed: `docs/images/decision-list.png`, `decision-options.png`, `decision-log.png` (retaken); `feed-health-errors.png`, `home-phone-390.png`, `sco-issue-options.png`, `sco-order-line-before-after.png`, `sco-production-items.png`, `tableau-late-shipments.png` (new); this spec.
Review: patches 2 (spec text), deferred 0, rejected 8 (4 low, 4 false), each with its reason in the triage log. Follow-up review recommended: false.
Verification: (loop) picture check nine ok, count 9, the Planner's sha; stacks `e3031` and `e3031d` each `attempt=1` and torn down; layout tests 13 OK (discover form); `ci/release-tree.sh` and `ci/release-check.sh` rc 0 (rerun after the re-render); `python-unit.test.sh` 2134 tests, no FAIL or ERROR; `ci/static-checks.sh` rc 0; footprint: only `docs/images/` and this spec; `docker compose ls -a | grep ocd-epic-30` prints nothing; AC 1 mutation red (`FAIL home-phone-390`).
Residual risks: phone picture header (stray dividers, wrapped deadline) is the 1.0.2 layout; issue ids differ between the two stacks' pictures; `cycle-log-epic-30.md` is modified in the tree by the lead and is not part of this commit.
