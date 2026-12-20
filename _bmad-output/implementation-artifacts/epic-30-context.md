# Epic 30 Context: Release: the README, the rehearsal and the listing

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Ship the entry from a tested tree: a README that installs as written, the IPM package published, and a release procedure that walks the owner through every step only the owner may take. Versions 1.0.0 and 1.0.1 are published (Story 30.5 stays open only for the owner's release acts). Three mock judges then found that what is built is strong but a judge cannot see it in five minutes, and that the main screen cannot be read on a phone. Stories 30.24-30.31 are the 1.0.2 fix-forward batch that answers them. Done: 30.24 (version 1.0.2), 30.25 (phone layout), 30.26 (the product's issue on a decision's page and log entry; the sign-in line), 30.28 (honest BI charts), 30.29 (plainer header words, the recorded-sample sentence, amounts on one line) and 30.31 (nine pictures under `docs/images/`). Story 30.32 (purchase order column) was dropped by the Planner's Amendment 1. What remains, in this order: 30.27 (the owner-approved README pass, next), then 30.30 (the architecture page). Amendment 1 aims the candidate at 13:30Z on Sunday, December 20; it is due to the Contest Planner by 18:00Z that day; code freeze is 11:59 PM Eastern that day.

## Stories

- Story 30.24: Take in the published 1.0.1 changes and move the version to 1.0.2 (done)
- Story 30.25: Make the home view, a decision's page, the confirm step and the log readable on a phone (done)
- Story 30.26: Name the product's issue behind each decision, and say what OcuDocket is on the sign-in card (done)
- Story 30.28: Make the IRIS BI dashboard's charts read honestly (done)
- Story 30.29: Use plainer header words, explain the recorded storm warning and keep amounts on one line (done)
- Story 30.31: Take the README's pictures from a local stack of the candidate (done)
- Story 30.27: Place the owner-approved README pass of December 19 (next)
- Story 30.30: Bring the architecture page to what 1.0.2 ships (last)
- Story 30.32: Show the purchase order number in the lines (dropped by Amendment 1)
- Story 30.5: Release (in progress; waits on the owner's release acts, not on this batch)
- Stories 30.1-30.4, 30.6-30.23: README parts and checks, rehearsals, wording and screen fixes, install waits, the after-install update retry (done)

## Requirements & Constraints

- **No push, no hosted run.** Nothing goes to `origin` in this batch (no epic, `ci-check/` or `rehearsal/` branch, no tag): a pushed branch would publish build history on a public repository. Every commit stays local; `git fetch origin` is allowed. The release itself (release commit onto `origin/main`, push, tag, demo deploy, GitHub release, Open Exchange) is the Planner's and the owner's.
- **Gates are local, all green, no waivers.** Per story: the spec's verification, smoke and fresh check. Before the candidate: tiers 1, 2 and 3 (uncapped Docker; never cap the tests), `ci/static-checks.sh`, `ci/release-tree.sh` with the release's steps, and the install tier on that release tree. A red is fixed through rework, never waived.
- **Version is 1.0.2** everywhere the version is stated, with every pin (the package-version mutant is 1.0.3). The IPM and Online Demo bonus rows are placed. "What changed in 1.0.1" in `docs/release/notes.md` stays byte-identical to the tag.
- **Done stories' guards stay green:** the phone-width tests (390/600 px; 768 px and above unchanged), 30.29's no-wrap numbers at 768/1024/1366 px, 30.28's dashboard checks (seven widgets, no All row, on-time share pinned to the tile, no toolbars, the demo proxy answering every chart click 2xx).
- **What is on screen now (the README must match):**
  - 30.26: a decision's page and a done decision's log entry carry a line giving the full `issueUid` as plain text, only when non-empty, saying the product raised the issue, its analysis holds the options and Approve answers its workflow task. The sign-in card says: "OcuDocket turns the warehouse's data in Supply Chain Orchestrator into a short list of decisions, each with its figures, its options and a deadline."
  - 30.29: the demo header reads "Demo resets" over the reset time, or over "10 minutes after a change". The recorded warning row says "This warning comes from a recorded sample and shows how a storm warning reads, not a storm ahead." The withdrawn "live forecast has no humid period" sentence must not be quoted anywhere.
  - 30.28: the "OcuDocket KPIs" dashboard has seven charts (no total bars; expired stock in lots and in units apart; on-time share as one percent series equal to the tile). The task 4 line and `docs/details/58-warehouse-kpis.md` say the dashboard "charts the counts and amounts behind these figures" (pinned). Known, not fixed in this batch: the on-time hover shows two decimals; the expiring chart shows every expiry status.
- **Pictures in place (30.31, Planner-approved names and alt texts):** `sco-issue-options.png`, `sco-production-items.png`, `sco-order-line-before-after.png`, `feed-health-errors.png` and `tableau-late-shipments.png` (the Planner's file, sha256 `723e5efd…047`, accepted as is with its "Abc" column) are new and are what the drafts link; `decision-list.png`, `decision-options.png` and `decision-log.png` were retaken under their own names with unchanged alt texts; `home-phone-390.png` is new and linked by nothing in the drafts (it is for the Planner). Picture names did not change, so the drafts' links hold. `feed-health-errors.png` shows two "No answer" attempts from the stack's never-resolving weather source.
- **30.27:** place the approved drafts (`readme-pass-2026-12-19/drafts.md` in the owner's collateral folder, read only) word for word as amended by the Planner's rulings: new "How it uses Supply Chain Orchestrator" section after the screenshots; TL;DR without "No Undo"; word limit raised to about 6,100; class-file links only in that one table; the three test counts filled from the candidate with the command that counts each; the 1.0.2 release notes (not the drafts' Tableau image line). README check and pinned-text tests move red first. Check the README's decision-page and dashboard sentences against the screen. Also:
  - Release notes: a test pins the intro version and the published "What changed in 1.0.1" section; the upgrade bullet covers a 1.0.1 volume as well as 1.0.0 (1.0.2 refuses both).
  - `docs/details/41-tested-on.md` must stop saying release run 50167149289 installed this release's tree: a 1.0.2 run's id or wording the Planner approves.
  - Feed-health picture: where `docs/details/59-feed-health.md` places it, add a sentence that the install's weather source never resolves (a veto item), or decline with a reason.
  - Picture guard: extend the README layout test's image check (today only the three screenshots, and `check_links` only tests that a file exists) to the linked pictures, and pin the Tableau file's sha.
  - Bonus Table, rows moved red first in `python/tests/test_readme_whole_entry.py`: after "Find a Bug in Supply Chain Orchestrator" add, word for word, "| Complete the Survey | The contest survey was completed on December 19, 2026, with this entry's Open Exchange link. | + |", then right after it "| First Article on Developer Community | [From issue to decision: what happens after Supply Chain Orchestrator raises an issue](https://community.intersystems.com/post/issue-decision-what-happens-after-supply-chain-orchestrator-raises-issue) | + |" (unless the table's test fixes another order). If the story edits that test file, its dead not-yet-placed machinery (dead `check_bonus` branch, stale comment, mutants that no longer pin) is reopened.
- **30.30:** remove the dated "not released" sentence near the top of `docs/architecture.md`; the parts table and the sequence diagram match 1.0.2, each claim checked against the code; every pin follows. Fallback if time runs short: remove only that sentence.
- **Public sentences go to the Planner first.** Every new or changed sentence a visitor sees (screen, README outside the approved drafts, alt text) is sent as a veto item as soon as a spec has it, with old and new and every place the old words appear; work continues. The candidate is not handed over while such an item is unanswered.
- **Public text rules:** plain US English; they/them for the owner; no other entry named or alluded to; no "only", "first" or universal claim the code does not prove; no ticket, story or ledger id on a screen or in the README; nothing on how a shipped account could be taken over; no `SC.*`, `irislib` or `irissys` source.
- **No Undo.** A failed action puts back what it already changed (one stated limit); a decision that went through stands until a reset. No sentence may say otherwise.
- **Out of scope:** an Undo, the purchase order column, a humidity decision, an interactive API page, token refresh before expiry, weather location from the data, removing test classes from the package, any new feature, a Tableau retake. `docs/release/procedure.md` is the owner's release text and is not this batch's.

## Technical Decisions

- **Release route unchanged.** `ci/release-tree.sh` assembles `README.md` from `docs/readme/*.md` and generates the contract bundle and `web/dist/`. On this branch `README.md` is a one-line stub: edit the `docs/readme/` parts, never `README.md`, `web/dist/` or `contract/ocudocket-api.json`. `ci/release-commit.sh <tree> --onto origin/main` is run later by the Planner. The candidate's release tree is built outside the worktree, terms-scanned and public-checked, with a hand-over listing the head, tier counts, every changed screen sentence (old and new), picture names and alt texts, the re-recorded demo broker states and demo test totals with the proxy rule changes, and anything dropped.
- **Image lists.** `ci/release-check.sh` and the layout test's `IMAGES` (zipped with `ALTS` and `02-screenshots.md`) cover the three screenshots; the other linked pictures are guarded only by `check_links` until 30.27 extends the check.
- **Screen text comes from catalogs** (`OcuDocket.Text.Catalog` subclasses), generated into the web client at build; generated outputs are never committed. A KPI's definition text lives in the catalog and the README check compares against it; expected figures live only under `expected/`.
- **Web client:** Angular, Vitest component tests, Playwright (Chromium) browser specs. One layout for 1024 px and wider; narrower windows wrap and hide nothing.
- **BI:** OcuDocket's cubes and dashboards are in `OcuDocket.BI`, opened under the product's `/csp/sc` application. The online demo's proxy passes only recorded broker states (`demo/broker-states.json`).
- **Docker:** touch only throwaway `ocd-*` stacks (via `ci/stack.sh`) and the epic's own dev stack; never another IRIS instance; one stack at a time.

## Cross-Story Dependencies

- 30.27 links the pictures 30.31 committed; `check_links` fails if a linked name is missing, so keep the drafts' names.
- 30.27's sentences about a decision's page and the dashboard follow 30.26 and 30.28 (the 1.0.2 notes' line "A decision's page and its entry in the decision log show the Supply Chain Orchestrator issue behind the decision." is true); its "tested on" fix depends on which run, if any, the Planner names for 1.0.2. Amendment 1 allows the README pass to land after the code freeze if time runs short.
- 30.30's page mentions the decision log entry: check its claims against 30.26 (the entry carries the product's issue id). Its sentence "The demo starts fresh 10 minutes after the last change..." does not quote the header label and is still true.
- The Planner's answers on any sentence are applied as small follow-up commits at the next story boundary.
- Drop order if the deadline is at risk: 30.30 (or its one-sentence fallback). Judge it at each story boundary.
- Story 30.5 stays open for the owner's acts; this batch does not close the epic, merge, or run a retrospective.
