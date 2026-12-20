---
title: 'Story 30.27: Place the owner-approved README pass of December 19'
type: 'chore'
created: '2026-12-20'
status: 'done'
baseline_revision: 'd2399d5bcd2a5da14e589dd195f9070d0fb9414f'
baseline_commit: 'd2399d5bcd2a5da14e589dd195f9070d0fb9414f'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
warnings: [oversized]
deferred:
  - summary: >-
      The README's prose counts (five custom objects, nine issue KPIs, eight production items, 80 humidity readings) are pinned to the words, not to the code or the data file.
    evidence: |-
      Changing a source count leaves every README test green; the words are owner-approved. A test that counts the declared custom objects, the production items and the readings of data/weather-sample-readings.json against the README's numbers would settle it.
    location: >-
      docs/readme/02a-how-it-uses-supply-chain-orchestrator.md, docs/readme/05-bonus-table.md
    severity: low
---

<intent-contract>

## Intent

**Problem:** The README of 1.0.1 does not show, at its top, what OcuDocket does with Supply Chain Orchestrator, how it was built or how it was tested; the owner approved a README pass on 2026-12-19 (the drafts, as amended by the Contest Planner's 15 rulings) that says so, and the Bonus Table lacks the survey and first-article rows.

**Approach:** Place every approved text word for word in its named part (four new parts, nine changed parts, two detail pages, the 1.0.2 release notes), with each pinned-text test moved red first; fill the three test counts from this candidate with the commands below and pin them; extend the picture check to every linked picture; and handle DW-855, DW-857, DW-866 and DW-867.

## Boundaries & Constraints

**Always:**
- The source of every text is `~/git/contests/contest-50/collateral/readme-pass-2026-12-19/drafts.md` (read only) as amended by `planner-rulings.md` in the same folder; `claims.md` gives each statement's source. Copy each "New" block byte for byte from `drafts.md` (never retype it), then apply only the rulings and deviations this spec lists.
- Edit `docs/readme/*.md` parts only; `README.md` stays the one-line stub (`ci/release-tree.sh` assembles it). Never edit `web/dist/` or `contract/ocudocket-api.json`.
- Red first per test file: edit the test, run it, record the failing test names in `## Verification`, then place the text, run it green.
- Figures follow DW-446's rule: the TL;DR's four figures keep their `<!-- expected: ... -->` markers exactly as drafted; the three test counts are plain numbers (checked below: no figure is within 1 of them).
- Public text: plain US English, no ticket/story/ledger id, no "only"/"first" claim, no sentence implying an Undo (the word appears only where the drafts put "No Undo"), no class names in README prose outside the 02a table (ruling 3).
- Done stories' guards stay green (30.25-30.31 tests are not touched).

**Never:**
- Reword an approved text beyond the rulings and the one listed deviation (notes bullet 4). A draft sentence the tree contradicts is not reworded silently: it goes to Design Notes as `Needs Planner decision`.
- Name or link the drafts folder, `claims.md`, a ledger id or a story number in any public file.
- Place: the drafts' build-vocabulary edits of `80-second-dataset.md` (ruling 14); the Tableau page picture line (`drafts.md:546`; not to be placed, 30.31 spec and epic context); the optional "about half a minute" clause (ruling 15); any `[OWNER: ...]`, `[COUNT: ...]` or `[CONFIRM AT RELEASE]` mark.
- Touch `bi/tableau/**`, `src/OcuDocket/BI/Tableau/**`, `src/OcuDocket/Ops/TableauReader*`, `docs/details/16-tableau.md`, `docs/release/procedure.md`, `docs/architecture.md` (30.30's), planning artifacts, `.claude/`, `_bmad/`, `collateral/` (outside the repo).
- `git commit`, `git push`, `git reset`, `git rebase`, any hosted run, `SendMessage`; `rm` on a computed path (Rule 22).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Whole entry, placed | parts after placement | `test_readme_whole_entry` green: first parts `01, 02, 02a, 03, 04, 04a, 04b, 05, 06, 07` then `09`; TL;DR three paragraphs word for word; ten Bonus rows each equal to its `PLACED_ROWS` words | red first: TLDR/PLACED_ROWS/NEW_PARTS changed before the parts |
| Bonus row with no approved words | mutant adds `| Second Article on Developer Community | x | + |` | `check_placed` finds "no owner-approved words" | replaces the dead `NOT_YET_PLACED`/`LATER_ROWS` machinery |
| Survey / first-article rows | rows after "Find a Bug", survey then article | template order holds (`TEMPLATE` index 8, 9); mutant swapping the two rows is red ("out of the template") | if a check fails on their words: `intent gap: survey row fails <check>` / `first-article row fails <check>`, never reword |
| Linked pictures (DW-867) | every `docs/images/*.png` a part or detail page links | each exists, starts with the PNG signature, is under 1 MiB; `tableau-late-shipments.png` sha256 = `723e5efd93ea1b4ec11c9a003162fdcfd90297e778966271ba0f682e17bee047` | mutants: stub bytes, missing file, one changed byte of the Tableau file -> red |
| Badge in 04b | `[![Online demo check](.../actions/workflows/demo-check.yml/badge.svg)](.../demo-check.yml)` | `check_links` accepts exactly these two addresses; any other `github.com/jbrandtmse/OcuDocket` target without `blob/main` stays red | mutant `demo-check.yml` -> `demo-checks.yml` red (workflow file must exist) |
| Test counts | the 04b sentence | `check_counts` recounts with the rules below and finds the README's three numbers equal | mutant +1 on any number -> red; a later story that adds a test must update 04b |
| Word limit | assembled README | `check_words` passes at `LIMIT_WORDS = 6100` (ruling 1) | if the count is over 6,100, set the next hundred above it and record the count |
| Listing check | listing text with or without the TL;DR's four hidden markers | `ci/listing-check.py` compares after dropping `<!-- ... -->` on both sides; three paragraphs read up to the next heading | a changed TL;DR word still FAILs |
| Notes (DW-855) | `docs/release/notes.md` | intro names the `module.xml` version; "What changed in 1.0.2" sits above "What changed in 1.0.1"; the 1.0.1 section is byte-identical to `v1.0.1` (sha256 pinned) | mutants: intro 1.0.1, a changed 1.0.1 byte, sections swapped -> red |

</intent-contract>

## Code Map

- `docs/readme/` -- 18 parts at HEAD; every "Old" text in `drafts.md` matches the tree byte for byte (diffed at plan time: the tree's parts equal the 1.0.1 base the drafts were written on). New: `02a-how-it-uses-supply-chain-orchestrator.md`, `04a-how-this-was-built.md`, `04b-how-it-was-tested.md`, `50-for-developers.md`. Changed: `01-tldr.md`, `03-five-minutes-as-sam.md`, `05-bonus-table.md`, `06-tour.md`, `07-four-tasks.md`, `10-install.md`, `11-ipm.md`, `30-api.md`, `35-decisions.md`. Unchanged: `80-second-dataset.md` (ruling 14) and the rest.
- `docs/details/51-on-time.md:5` (first sentence, optional line 1, ruling 11), `docs/details/59-feed-health.md` (picture line after the paragraph that ends "no reload.", optional line 3, then the DW-866 sentence), `docs/details/41-tested-on.md:13` (DW-857).
- `docs/release/notes.md` -- intro line 3 ("OcuDocket 1.0.2 is ..."), `## What changed in 1.0.1` at line 5 (byte-identical to `git show v1.0.1:docs/release/notes.md`).
- `docs/images/` -- the five pictures the drafts assume all exist (30.31): `sco-issue-options.png`, `sco-production-items.png`, `sco-order-line-before-after.png`, `tableau-late-shipments.png`, `feed-health-errors.png`; 30.31's alt texts for the three `sco-*` pictures and `feed-health-errors.png` are the drafts' own (no difference to record).
- `python/tests/test_readme_whole_entry.py` -- `NEW_PARTS:31`, `TLDR:119`, `PLACED_ROWS:154`, `LATER_ROWS/NOT_YET_PLACED:73-74` (dead: `NOT_YET_PLACED = []`), `EDITED_PARTS:76`, `check_placed:329`, `check_bonus:359` (dead branch `:386-387`), `check_claims:406` (backticked tokens `:413`; checks REPO links only of `SAM_PARTS` + `07`), `check_public:459` (NEW_PARTS: only/first/undo/digits; EDITED_PARTS + RELEASE_DOCS: spelling and banned words), `check_assembled:578` (`sections[:2]`), `COPIED:701` (the copy holds only these), mutants that move: `test_b` "from seed `1`" (`:802`), `test_d` `under "No Undo"` in `01-tldr.md` (`:851`).
- `python/tests/test_readme_layout.py` -- `ORDER:17`, `IMAGES/ALTS:62-67`, `LIMIT_WORDS:93`, `check_links:154` (rejects any `github.com/jbrandtmse/OcuDocket` target outside `REPO`: the badge), `check_images:184` (three screenshots only), `copy_of_layout:440`.
- `python/tests/test_release_docs.py` -- `check_notes:445`, `NotesTest:728`, `build_listing_dir:461` (reads `01-tldr.md` line 4 only), `ListingCheckTest.test_one_changed_word_of_the_tldr_fails:778` ("Monday-morning" leaves the TL;DR).
- `ci/listing-check.py:24-35` -- `tldr()` joins the lines under `## TL;DR` to the next heading; no comment stripping.
- `ci/tests/tested-on.test.sh:282` -- builds the 41-tested-on line-13 sentence word for word.
- `python/tests/test_readme_feed_health.py` (no fenced block; markers), `python/tests/test_readme_second_dataset.py` (pins `80-second-dataset.md`, unchanged here), `python/tests/test_readme_required_parts.py`, `ci/tests/wording-readme.test.sh`, `ci/tests/readme.test.sh`, `ci/static-checks.sh:138-190` (README rules: no "tested on"/size/download time in `10-install.md`; every fenced `sh`/`objectscript` block needs a `ci-run` mark, so the clone and `zpm "install"` blocks are `text` fences as drafted).
- `.github/workflows/demo-check.yml:13` -- cron `4,19,34,49 * * * *` (the badge's workflow).
- Evidence for the planner-added sentences: `docs/rehearsal/50167149289/*.json` (`steps` = `0 1 2a health-view 3 soft-goods back-test`); run sha `09336225` (cycle log, Story 30.5 `hosted_run_dispatched`), whose `module.xml` is 1.0.0 and whose source differs from v1.0.0's `3810984b` only in `python/tests/test_release_docs.py`; `ci/stack.sh:42,303-304` (a stack's `.env` gets `OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid`); `python/ocudocket_io/weather_feed.py:97-100,191`; `src/OcuDocket/Text/Feeds.cls:22` ("No answer"); `src/OcuDocket/Text/Shell.cls:16-17` (the two header labels 30.29 changed) and the `strip.warning.sample` sentence it added.

## Tasks & Acceptance

**Execution (in this order; one test file red, then its texts, keeps each red visible without a long loop):**
1. `python/tests/test_readme_whole_entry.py` -- RED FIRST. `NEW_PARTS` gains `02a-...`, `04a-...`, `04b-...` in name order; `TLDR` becomes the three drafted paragraphs (B2, `drafts.md:104-108`, with the four markers); `check_placed` compares the TL;DR part's body (all lines that are not headings) to it. `PLACED_ROWS`: B3 (`drafts.md:146`, ruling 7: no recorded sentence), B4 (`:166`), B5 (`:184`), then after "Find a Bug" the survey row and the first-article row word for word (prompt texts). Replace `LATER_ROWS`/`NOT_YET_PLACED`/`not_yet` and the dead `check_bonus` branch with: every table row has its words in `PLACED_ROWS` (fix the stale comment). `check_assembled`: sections start `TL;DR`, `How it uses Supply Chain Orchestrator`, `Five minutes as Sam`. `check_claims`: a backticked token that is the text of a `REPO` link is checked through its link's path, not as a root path. `EDITED_PARTS` gains `50-for-developers.md`, `41-tested-on.md` stays, `51-on-time.md` added. `COPIED` gains `data/weather-sample-readings.json` and the 13 class files the 02a table links; the copy creates empty stand-ins for `_bmad-output/planning-artifacts/`, `_bmad-output/implementation-artifacts/`, `_bmad/`, `.claude/` and copies `CLAUDE.md` (04a names them). Add `check_counts` (task 5's rules, run over `ROOT`'s test trees, text from `root`'s `04b`). Move mutants: `test_b` seed mutant -> `"five custom objects"`->`"six custom objects"`; `test_d` `under "No Undo"` mutant -> in `02a`; add mutants for the survey and article rows (word changed -> red; rows swapped -> "out of the template"), a row with no approved words, and `check_counts`. Run: record the red tests.
2. Place the texts of task 1's pins: `01-tldr.md` (title, `## TL;DR`, B2's three paragraphs; no badge: ruling 10); new `02a-...md` (B1, `drafts.md:47-70`, ruling 2 place, ruling 3 links kept); `03-five-minutes-as-sam.md` step 1 (`:410`) and step 3 (`:378`); new `04a-...md` (B6 `:196-209` with ruling 9's first sentence "I built OcuDocket with Claude Code agents, working to the BMAD Method." and ruling 8: the second paragraph without its mark, "The idea, the product decisions and the final review are mine. The agents wrote most of the code and the tests."); new `04b-...md` (B7 `:227-229`: heading, then the badge line `:245`, then the paragraph with the three counts and "This badge is the check" in place of "The badge at the top of this page", ruling 10); `05-bonus-table.md` (B3, B4, B5, survey row, first-article row); `06-tour.md` step 3 (`:392`); `07-four-tasks.md` (`:342`, `:362`, port sentence `:428`). Run task 1's file green.
3. `python/tests/test_readme_layout.py` -- RED FIRST: `ORDER` (+ `02a`, `04a`, `04b`, `50`), `LIMIT_WORDS = 6100`, `check_links` allows exactly the badge's two addresses (and the workflow file exists), `check_images` (DW-867) covers every `docs/images/*.png` that any part or detail page links (exists, PNG signature, under 1 MiB) and pins the Tableau sha256; `IMAGES`/`ALTS` stay the three screenshots for `check_screens`. Mutants for each. Run red, then place `50-for-developers.md` (B9 `:470-474`), `10-install.md` (clone lines `:269-278`, two paragraphs `:290-292`), `11-ipm.md` (`:304-314` and `:320`), the port sentence out of `30-api.md` (once) and `35-decisions.md` (four times, `:431`). Run green; record the assembled word count.
4. `python/tests/test_release_docs.py` + `ci/listing-check.py` -- RED FIRST: `build_listing_dir` uses the whole TL;DR body; the changed-word test changes "Holiday Rush"; new tests: a listing without the four hidden markers passes, one with them passes; `NotesTest` (DW-855): intro is `OcuDocket <module.xml version> is`, "What changed in 1.0.2" above "What changed in 1.0.1", the 1.0.1 section's sha256 equals the one computed from `git show v1.0.1:docs/release/notes.md` at implement time (held as a constant). Then `listing-check.py` drops `<!-- ... -->` from both texts before comparing (docstring updated), and `docs/release/notes.md` gets `## What changed in 1.0.2` with B10's five bullets (`drafts.md:510-514`), bullet 4 per Design Notes, above the 1.0.1 section; intro and the 1.0.1 section unchanged.
5. Test counts (ruling 13), after every test edit of this story, from the worktree root; write each figure with a thousands comma:
   - ObjectScript test methods: `git ls-files 'src/OcuDocket/Test/*Test.cls' | xargs grep -h -E '^Method Test' | wc -l` (plan time: 1329, in 152 classes)
   - Python tests: `git ls-files 'python/tests/*.py' | xargs grep -h -E '^\s*def test_' | wc -l` (plan time: 1963; this story adds some)
   - Tests of the screen: `git ls-files 'web/*.spec.ts' | xargs grep -h -E '^\s*(it|test)\(' | wc -l` (plan time: 1491 = web/src 1078 + web/components 258 + web/browser 155; the `test.skip(...)` guard calls inside browser specs are not tests, and the form above leaves them out)
   Record the three outputs in `## Verification`; `check_counts` uses the same rules (`os.walk`, skipping `node_modules`).
6. `docs/details/51-on-time.md:5` -- first sentence -> optional line 1 (`drafts.md:538`, ruling 11). `docs/details/59-feed-health.md` -- after the paragraph that ends "no reload.": the picture line (`drafts.md:554`), then the DW-866 sentence (Design Notes). `docs/details/41-tested-on.md:13` + `ci/tests/tested-on.test.sh:282` -- DW-857 (Design Notes), red first on `tested-on.test.sh`.
7. Spec -- fill `## Verification` results, mutations, the word count, the three counts with their commands' output, and the `Needs Planner decision` / OLD -> NEW list as placed.

**Acceptance Criteria:**
- Given the placed parts, when `python3 ci/readme.py check` runs on the worktree and on the release tree built with the release's steps, then it passes, and the release tree's `README.md` opens `# OcuDocket`, `## TL;DR`, the screenshots, `## How it uses Supply Chain Orchestrator`, `## Five minutes as Sam`.
- Given each test file this story changes, when it was edited and run before its texts were placed, then it failed (recorded), and after placement it passes.
- Given the Bonus Table, when it is read, then after "Find a Bug in Supply Chain Orchestrator" come "Complete the Survey" and "First Article on Developer Community" with exactly the Planner's words, and every row equals its held words.
- Given the README, when the three counts are recounted with task 5's commands, then they equal the 04b figures (pinned by `check_counts`).
- Given every picture a part or detail page links, when the layout test runs, then each is a PNG under 1 MiB and the Tableau file's sha256 is the Planner's.
- Given the release tree, when `bash ci/release-check.sh` runs on it, then it passes; and `ci/tests/static-checks.test.sh` passes last.


- [ ] (Lead, at the spec gate: the Contest Planner's change after reviewing the 30.31 pictures) Copy `~/git/contests/contest-50/collateral/pictures-1.0.2/sco-issue-options.png` over `docs/images/sco-issue-options.png` (same name; 1720x3281; the Planner cut the middle block, the SELECT from the scenario table, which repeated the options already in the issue's own answer). Verify sha256 `b32578f3526dac32998f776cce7e3adcdbd28bc1306dfeff10028e7af35ee2a8` after the copy (a mismatch is a stop). The alt text stays word for word. If DW-867's image check pins this picture's size or sha, pin the new values.

### Review Findings

Code review, 2026-12-20 (full tier: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor): 42 raw findings, 11 entries after grouping (high 0, medium 1, low 10); 9 patched, 2 deferred to the Planner, 21 rejected (below).

- [x] [Review][Patch] (medium; fix-risk low, tracking text only; in-story; spec-clear) The red-first record that AC 2 requires, the planned Verification commands, `## Design Notes` and the `## Auto Run Result` heading were lost when the implement stage rewrote this file -- `## Design Notes` restored from the spec gate (`6c87e647`), the section break and the heading restored, the Verification commands restored, the red-first record rebuilt (the story's changed tests run against the story base's texts), and the drafts comparison and one `mutation:` line per AC recorded under `### Code review` [spec]
- [x] [Review][Patch] (low; fix-risk low; in-story) `check_claims` did not walk the new part "For developers" (it sits in `EDITED_PARTS`, because `NEW_PARTS` is the order `check_order` pins), so a renamed folder or class it names stayed green -- it walks that part too; the copy gains `Ops/CandidateKpiDeclaration.cls` and empty `ci/`, `contract/` and `mcp/`; two mutants [python/tests/test_readme_whole_entry.py:501]
- [x] [Review][Patch] (low; fix-risk low; in-story) `check_public_marks` caught only `[OWNER`, `[COUNT` and `[CONFIRM AT RELEASE`, and the interval only as "15 minutes" beside a lower-case "check", "badge" or "GitHub" -- it adds `[AFTER`, `[CHECK` and `[Paste`, "fifteen minutes" and "15-minute", in any case; three mutants [python/tests/test_readme_whole_entry.py:403]
- [x] [Review][Patch] (low; fix-risk low; in-story) `ci/listing-check.py` let the drafts' marks `[COUNT` and `[CONFIRM AT RELEASE` through -- both are in `MARKERS` and the docstring, and the marker test covers them [ci/listing-check.py:20]
- [x] [Review][Patch] (low; fix-risk low; in-story) The three new headings of `11-ipm.md`, which its placed paragraph quotes ("From this folder", "What the install does"), were not pinned -- added to `PLACED_LINES`; one mutant [python/tests/readme_placed_lines.py:179]
- [x] [Review][Patch] (low; fix-risk low; in-story) `link_targets`' docstring said a badge is listed "as its image and as its link"; it is listed twice, both times as a link -- docstring corrected [python/tests/test_readme_layout.py:133]
- [x] [Review][Patch] (low; fix-risk low; in-story) `check_images`' docstring named only the Tableau picture as the Planner's file -- it names `PLANNER_PICTURES` [python/tests/test_readme_layout.py:222]
- [x] [Review][Patch] (low; fix-risk low; in-story) The header of `ci/tests/tested-on.test.sh` still said rule 6's part names "the release tree" and had no rule 7 -- rule 6 reads "a release tree of version 1.0.0", and rule 7 (the install part's range of the four install times) is described [ci/tests/tested-on.test.sh:20]
- [x] [Review][Patch] (low; fix-risk low; in-story) An unused import, `RECORDED_SENTENCE` (the Build Your Own Dataset row no longer holds that sentence) -- removed [python/tests/test_readme_whole_entry.py:26]
- [x] [Review][Defer] (low; fix-risk low; in-story; spec-bound text) The 02a table's Task 4 row says the KPIs are "shown as tiles and on an IRIS BI dashboard"; since Story 30.28 the dashboard charts the counts and amounts behind them (U-300's words in `docs/details/58-warehouse-kpis.md:9`; the expiring share itself is not charted) [docs/readme/02a-how-it-uses-supply-chain-orchestrator.md:15] -- deferred: DW-872 `decision-pending` for the Planner (owner-approved text, looser but not false; a proposed text is in the entry)
- [x] [Review][Defer] (low; closable by a person) Ruling 10 asks the build team to confirm that the demo check stays green through the demo's daily install [docs/readme/04b-how-it-was-tested.md:3] -- deferred: DW-873 `decision-pending` `note=human=`: 12 runs from 2026-12-18T05:23Z to 2026-12-20T06:35Z, all successful; whether one fell inside the install is not shown

Rejected:
- `false` (blind-hunter, verification-gap) A wrong word could be pinned as owner-approved because `PLACED_LINES` was taken from the parts: every placed block was compared byte for byte with the drafts as amended (`### Code review` under `## Verification`), with no difference beyond the rulings and the U-303 deviations.
- `false` (blind-hunter, verification-gap) The frontmatter's `status: done` against sprint status `review`: the frontmatter is build-auto's machine state, and sprint status is the lead's.
- `false` (edge-case) The 04b interval check misses "15-minute": 04b is pinned whole by `check_placed_lines`, so any added word is red.
- `false` (edge-case) `check_placed_lines` raises `FileNotFoundError` when a part moves: a loud error is a red test.
- `false` (edge-case) `package_version()` raises on a `module.xml` with no `<Version>`: a loud error is a red test.
- `by-design` (edge-case) `check_counts` counts ROOT's test trees, not the copy's: task 1 says so, and the copy holds no test trees.
- `by-design` (verification-gap) `os.walk` also counts untracked files: task 5 names `os.walk`; both forms give 1,329, 1,972 and 1,491 (rejected at the implement review too).
- `by-design` (edge-case) Sam's step 1 says "a Friday" though `.env` can set another as-of date: ruling 5, owner-approved; the walk is of the default date.
- `by-design` (edge-case) The TL;DR's deadline and its "largest" carry no marker: owner-approved text; DW-446's marker rule is for figures, not dates or ranks.
- `by-design` (acceptance-auditor) "1,972 Python tests" leaves out the tests under `.claude/skills/`: ruling 13 and the drafts' count rule (`python/tests/`); those test the tooling, not OcuDocket.
- `by-design` (blind-hunter, acceptance-auditor) The 1.0.2 notes leave out smaller changes (the sign-in card's sentence, the confirm step and the log on a phone, amounts on one line), and the upgrade bullet speaks of Docker volumes: B10 as amended by U-303, which removed the drafts' confirm mark; reported to the Planner in the closing summary.
- `by-design` (verification-gap) `ci/release-check.sh` still checks only the three screenshots: Decided in-stage (Design Notes); the layout test covers every linked picture.
- `low` (blind-hunter) The implement review's tallies do not add up: history in the implement stage's own triage log; correcting it edits the spec under review.
- `low` (blind-hunter) DW-871 (the prose counts are pinned to the words) could be fixed in about 20 lines: closed `wontfix-accepted` with `reopen_if` at harvest; a LOW over 15 lines is not a fix-pack item.
- `low` (blind-hunter) In a changed part a placed line may move (the clone block below the install command) and stay green: unlikely, and an order pin adds logic beyond a direct correction.
- `low` (edge-case) A 04b count below 1,000 would break `pinned()`: a third of the tests would have to go (theoretical).
- `low` (edge-case) Two links that share a backticked label but name different paths: no part has one, and the fix adds a list structure.
- `low` (edge-case) The published 1.0.2 section is not pinned once the version moves on: real only at a later release, whose notes story pins it as this one pins 1.0.1.
- `low` (acceptance-auditor) `docs/architecture.md:9` still says nothing is released, and 02a and 50 link the page: Story 30.30's AC, or its one-sentence fallback, removes it; this pass must not ship without one of them.
- `low` (verification-gap) `python/tests/readme_placed_lines.py` is untracked while `test_readme_whole_entry.py` imports it: no edit fixes this; the lead's commit must add the file by its path.
- `low` (code review) The new comments tag their author ("(QA)", "(QA, Story 30.27)"): the tests' established convention (for example `ci/tests/release-check.test.sh`, `python/tests/test_lots_source.py`); no harm named.


- [x] [CI] tier 1 `bash ci/tests/issue-calls.test.sh` red at the candidate head (affd11f9): `FAIL only Issues.cls names a product issue call: python/tests/readme_placed_lines.py` — the CALLS rule (`kpiissues|runissueanalysis|closeissue|completeissueworkflow`) scans `src/` and `python/`; this story's word-for-word README data module holds the README sentence that names `completeissueworkflow`. The README text is owner-approved and must not change. Make the test true to its intent (only `Issues.cls` calls the product's issue calls) without weakening it for code: e.g. a narrow, named exemption for `python/tests/readme_placed_lines.py` (README text, not a call) with a reason and a mutant that still goes red when real code names a call — or keep the README text there in a form the rule does not read, if that is clearly better and the word-for-word pins still hold. Red first (red today), then `bash ci/tests/issue-calls.test.sh` fully green (0 fails; Story 30.26's part is already fixed), `cd python && python3 -m unittest tests.test_readme_whole_entry`, `bash ci/static-checks.sh`.

#### Rework re-review 1 (code review, 2026-12-20; range d2399d5b..HEAD)

Checklist: the `[CI]` item is fixed. `bash ci/tests/issue-calls.test.sh` rc=0, 43 PASS, `issue_calls_fails=0`. The call rule still holds for code: the exemption keys on one path and one whole line, only for the call names, and only while the file holds exactly one such line. The other rules read the whole file, and every mutant goes red. The README text is unchanged (`git diff d2399d5b..HEAD -- docs/ python/ README.md` is empty). No HIGH, no MED.

- [x] [Review][Patch] The exemption's whole-line anchors were not falsifiable. Every new mutant appended a line, so with `^[ \t]*` and `[ \t]*$` removed all 43 checks stayed green. The mutant "hides a call on the exempt line" appended a new line rather than editing line 39, and the spec described it two ways. Fix: the `mutant` helper takes an optional fifth argument (the old line, replaced in place with its indentation kept), and that mutant becomes "the README text file puts the exempt words inside a code line". It is red with the anchors and green without them, as the mutation line records. (verification-gap, blind-hunter, acceptance-auditor; low; fix-risk low: one test file, its own mutant shows it) [ci/tests/issue-calls.test.sh:121-137,146]
- [x] [Review][Patch] The header listed rule (a)'s names without `completeissueworkflow`, the name its exception is about, and the edited (f) line was 159 characters. (a) now names all four, the exception includes "the same words inside a code line are not exempt", and (f) is rewrapped. (blind-hunter; low; fix-risk low: comment only) [ci/tests/issue-calls.test.sh:4-8,24-25]
- [x] [Review][Patch] `## Verification` did not run `ci/tests/issue-calls.test.sh`, the test whose omission caused this rework, and Shared surfaces did not name the new coupling. A loop command and the coupling are now recorded. (blind-hunter, verification-gap; low; fix-risk low: tracking section) [## Verification]

Rejected:
- `false` (edge-case) `README_TEXT` keys are not in the existence loop, so deleting `python/tests/readme_placed_lines.py` would leave the exemption orphaned. With the file gone there is nothing to exempt and the rule stays true, and `tests.test_readme_whole_entry` imports the module, so its loss is noticed there.
- `low` (edge-case, blind-hunter, acceptance-auditor) The rework's verdicts line ("low 3, false 2 ... 6 rejected") does not match its own list (6 low, 5 false; 1 patched, 10 rejected, as `### Rework pass 1` says). Correcting it edits the spec's triage log.
- `low` (acceptance-auditor) The frontmatter says `review_loop_iteration: 0` while the cycle log's `dev_complete` says 1. The frontmatter is build-auto's machine state, not a review edit.
- `low` (blind-hunter) One rework rejection (the stale exemption) cites the count-0 mutation as its evidence. The verdict holds, because with the line gone no call name is left, but correcting the reason edits the spec's triage log.

## Spec Change Log

- 2026-12-20 rework iteration 1 (lead): the candidate gates found `ci/tests/issue-calls.test.sh` red on this story's README data module (a tier 1 shell test the story's Verification did not run).

## Review Triage Log

### 2026-12-20 -- Review pass
- verdicts: 22 findings reported by the four layers (blind 11, edge 5, verification-gap 5, intent-alignment 1 descriptive), grouped below by root cause: high 0, medium 1, low 15, false 2, maybe-false 0; patches 5, deferred 1, rejected the rest with their reasons
- findings:
  - `[low]` `patch` (verification-gap) the install part's "between 2 min 18 s and 3 min 7 s in four installs" had no pin to the records -- `ci/tests/tested-on.test.sh` section 7 recomputes the range from 41's four "install.sh took" times; two mutants (a changed bound, "three installs") red.
  - `[low]` `patch` (verification-gap) `assertNotIn("<!--", without_markers(tldr))` cannot fail -- removed; the notes-intro mutant dropped the space after "1.0.1" -- space kept.
  - `[low]` `patch` (verification-gap) no test changed the TL;DR's third paragraph -- `test_one_changed_word_of_the_tldr_last_paragraph_fails` added (this made the Python count 1,972; `check_counts` caught it, 04b updated).
  - `[medium]` `patch` (verification-gap, AC 1/6 mutation) a changed TL;DR figure was not shown red on `ci/readme.py check` -- run on a release tree (see `## Verification`, once lines).
  - `[low]` `patch` (found by tier 1, not a reviewer) `test_reference_figures` refused the TL;DR figures held in `test_readme_whole_entry.py` -- the file's `EXAMPLES` entry lists the three watched figures; `test_every_example_entry_is_used_by_a_line` and the stated-figures test pass. Footprint extension: `python/tests/test_reference_figures.py`.
  - `[low]` `reject` (blind-hunter, edge-case, verification-gap) `repository_counts()` uses `os.walk`, not `git ls-files` -- the spec's task 5 says `check_counts` uses `os.walk`, skipping `node_modules`; today both agree (1,329 / 1,972 / 1,491 checked).
  - `[low]` `reject` (blind-hunter, edge-case) "GitHub starts it every few hours" against the workflow's 15-minute cron -- the Contest Planner's own words (U-303), placed word for word; reported in the closing summary.
  - `[low]` `reject` (blind-hunter, edge-case) the 04b sentence "install commands were run as written" cites the 1.0.0 run while 10-install gains a clone block, a Superset note and the registry line -- the sentence is the owner-approved draft; DW-857 says the page names the version; reported to the Planner.
  - `[low]` `reject` (blind-hunter) issue 23 absent from the Find a Bug row; second-dataset evidence dropped from its row; the deadline without a marker; `LIMIT_WORDS` up; other brittleness notes -- owner-approved text or Planner rulings 1 and 7; the tests' brittleness is by design (a changed picture list or word is meant to fail).
  - `[low]` `reject` (blind-hunter, intent-alignment, edge-case) `50-for-developers.md` names two classes in prose against ruling 3 -- the draft's own B9 text, placed word for word; reported to the Planner in Design Notes.
  - `[false]` `reject` (blind-hunter) "about five seconds" and "ten seconds" have nothing behind them -- the Design Notes cite `Text/Press.cls:19` and `progress-line.component.ts:20`; the five seconds is the draft's own sentence (ruling 15).
  - `[low]` `reject` (edge-case) the backtick token and its link target are not compared by basename -- a mutant on the link path is red; a label/target swap is not a case the drafts have.
  - `[low]` `defer` (verification-gap) the prose counts ("five custom objects", "nine issue KPIs", "eight items", 80 readings) are pinned to the words, not to the code -- see `deferred:`.
  - `[false]` `reject` (intent-alignment) readings A to E: descriptive; the diff implements the assembled-README reading through `check_assembled` and `ci/readme.py check` on the release tree.
- U-303 (the Contest Planner's change, a binding patch item) applied: the last sentence of "How it was tested" is the Planner's two sentences ("This badge is a scheduled check that asks the online demo for its sign-in, its status and its four task checks. GitHub starts it every few hours."), pinned by `check_placed` (`BADGE_SENTENCES`) and `check_public_marks`; notes bullet 4, DW-857 and DW-866 are placed as proposed, which U-303 approved.

### 2026-12-20 -- Review pass (rework 1, the [CI] item)
- verdicts: 11 findings -- high 0, medium 0, low 3, false 2, maybe-false 0 (6 rejected as low or by design)
- findings:
  - `[low]` `patch` (blind-hunter) the header said any other call name "and the whole file is checked with no exemption": the code strips only the one line on a count of 1, so another call name is red either way -- header reworded; (f) now points at (a)'s one README exception (intent-alignment).
  - `[low]` `reject` (blind-hunter) the "hides a call on the exempt line" mutant appends a line, so the `$` anchor is not exercised -- the whole-line contract is stated and pinned by the count mutants; a rewrite-in-place mutant adds machinery to the mutant helper.
  - `[low]` `reject` (blind-hunter) the exemption repeats one line of README wording -- by design: a reworded row fails closed and names the file.
  - `[false]` `reject` (blind-hunter) the diff's spec fragments carry no file header -- they are the spec's own lines, written to the diff file as fragments.
  - `[low]` `reject` (edge-case) a stale exemption (line deleted, count 0) goes unnoticed -- harmless: with no call name in the file the rule is green, and the count-0 mutation is recorded in `## Verification`.
  - `[low]` `reject` (edge-case) the README row reflowed or CRLF endings make the exemption fail closed -- a red that names the file; Python text mode folds CRLF.
  - `[false]` `reject` (edge-case) the claim check found nothing falsified.
  - `[false]` `reject` (verification-gap) no gap: the repository pin and the five mutants are red against each named mutation; the mutation line is recorded.
  - `[low]` `reject` (intent-alignment) the exemption keys on the literal line, not on the README row -- by design (reading R1b); the word-for-word pins stay in `tests.test_readme_whole_entry`.
  - `[false]` `reject` (intent-alignment) the mutants run on the scanner's snapshot copy, not the real tree -- the repository pin runs on the real files.
  - `[false]` `reject` (intent-alignment) readings R1 to R4: descriptive; the diff implements R1b.

## Design Notes

**Rulings applied (planner-rulings.md):** 1 `LIMIT_WORDS` 6100 (estimate after the rulings: about 6,090; record the measured count); 2 `02a-` place; 3 class links only in the 02a table; 4 and 6 TL;DR without "No Undo" and without a pointer; 5 Sam step 1 says the data's day is a Friday; 7 B3 without the second-dataset sentences; 8 and 9 the note's paragraph and names; 10 badge first in 04b, "This badge"; 11 task 1's reason in the bullet (no link: `check_claims` allows only demo/local/repo links in `07`, and the draft itself leaves the link out there) and the reason with the bug report's address on the task's page `51-on-time.md` (optional line 1, the drafts' own text); 12 see listing below; 13 counts in task 5; 14 `80-second-dataset.md` unchanged (so `test_readme_second_dataset.py` does not move: run it as a loop check); 15 tour step 3 as drafted, no "half a minute".

**Optional lines outside the README parts (drafts.md:523-559):** placed 1 (51-on-time, ruling 11) and 3 (59-feed-health picture); not placed 2 (Tableau page line: 30.31's spec and the epic context say it is not to be placed; it would move `ci/tests/tableau-files.test.sh`, and the Bonus row's link already shows the picture).

**Checked against the screens changed in this run:** decision page and log (30.26, U-297): no README sentence describes the issue line; the TL;DR's "Each decision is one of the product's issues" and the 02a rows agree with it; nothing contradicted. Header and storm (30.29, U-298/U-299): no part quotes "List starts fresh", "Not due" or the withdrawn humid-period sentence; `09-online-demo.md:5` and `06-tour.md` keep "starts fresh" (U-298: unchanged); the B3 row's `labeled "recorded"` is still the catalog's `humidity.tile.recorded`. Dashboard (30.28): 02a's "shown as tiles and on an IRIS BI dashboard" agrees. Screen strings quoted by new text exist: "Still working. This can take up to a minute." (`Text/Press.cls:19`, shown after 10,000 ms, `progress-line.component.ts:20`).

**Needs Planner decision:** "Three labels on the screen have plainer words." (B10, notes bullet 4) | 30.29 changed two labels, both in the online demo's header (`src/OcuDocket/Text/Shell.cls:16-17`: "List starts fresh" -> "Demo resets", "Not due" -> "10 minutes after a change"), and added one sentence to the recorded storm warning (`strip.warning.sample`) | proposed NEW, placed meanwhile (deviation): "Two labels in the online demo's header have plainer words, and the recorded storm warning says that it comes from a recorded sample."

**OLD -> NEW sentences outside the drafts (veto window; placed as written):**
- DW-857, `docs/details/41-tested-on.md:13` (also built word for word by `ci/tests/tested-on.test.sh:282`; no other place): "Release run 50167149289, on December 17, 2026, installed the release tree, with the steps this release switches on, by this README's install commands ..." -> "Release run 50167149289, on December 17, 2026, installed a release tree of version 1.0.0, with the steps this release switches on, by this README's install commands ..." (rest unchanged). True because: the run's sha `09336225` has `module.xml` 1.0.0 and the same source as v1.0.0 apart from one test file; its records' `steps` are the steps this candidate's release tree takes. The 04b and 10-install sentences that cite the page stay as drafted.
- DW-866, `docs/details/59-feed-health.md`, new, after the picture line: "This picture is from a test install whose `.env` held the line `OCUDOCKET_WEATHER_SOURCE=https://weather-source.invalid`. That address never resolves, so each attempt failed with "No answer"." (no old words; evidence in the Code Map).
- Notes bullet 4, above.

**For the Planner (placed as drafted; no deviation):**
- Listing (ruling 12): no repository file holds the listing's text or its one-line description; `ci/listing-check.py` checks only the TL;DR, the demo address and markers, so the description changes in `collateral/ocudocket-oe-listing.md` (outside the repo) and GitHub's About line at the release. The listing's long text must now hold the three-paragraph TL;DR; `listing-check.py` now ignores the four hidden markers, so it may be pasted with or without them.
- B10's opening sentence ("OcuDocket turns a warehouse's ...") is the "What's new" text of the Open Exchange and GitHub releases; `notes.md` keeps its intro (pinned by DW-855's test) and gains only the section.
- 04b "every 15 minutes": the workflow is scheduled so (`demo-check.yml:13`); GitHub ran 11 scheduled runs between 2026-12-18T05:23Z and 2026-12-20T01:18Z, all successful (ruling 10's green check: no failure seen; whether one fell inside the demo's install is not shown).
- 50 "the screen's tests with `npm test`": `npm test` runs the Vitest component tests and the tools' tests; the gallery (`web/components`) and browser specs run by `npm run gallery` / `npm run browser` (`ci/tests/web.test.sh:91,94`), and 04b's count includes them.

**Decided in-stage:** notes intro kept (smaller change; DW-855 pins it); `listing-check.py` drops HTML comments on both sides (the TL;DR now carries markers; a listing pasted from the rendered README would otherwise fail); the badge sits on the line after `## How it was tested`; counts are static declaration counts (no runner needed, reproducible from a clone) and guarded by `check_counts`; `ci/release-check.sh` keeps its three screenshots (DW-867 is closed by the tier 1 layout test, which covers every linked picture in the same tree); dead `NOT_YET_PLACED` machinery removed (the file is edited, epic context).

**Survey and first-article rows (plan-time check):** placed in a scratch copy of HEAD after "Find a Bug": `test_readme_whole_entry` + `test_readme_layout` 29 OK, `ci/readme.py check` PASS (steps 0, and with the full step list 195 figures, 47 definitions); `TEMPLATE` already orders Find a Bug, Survey, First Article. No blocker. They go red first by entering `PLACED_ROWS` before the part.

**Architecture:** AD-21 (expected figures stated once; the TL;DR's markers; counts are not product figures), AD-22 (tier 1 checks, red first), AD-15 (quoted labels are catalog texts: `check_labels`), AD-17 (the IPM registry line), AD-24 (online demo; the badge's check). No conflict.

**Integration ACs (Rule 1/2):** no service or module. Consumes: `ci/release-tree.sh` (assembles the parts), `ci/readme.py`, the 30.31 pictures. Consumed-by: 30.30 (its test edits must update the 04b counts: `check_counts` fails otherwise), the Planner's listing and release text. Extends (Rule 2): `check_images` and `check_links` in place; `check_counts` beside `check_words`; no copy.

**Ledger inbox:** DW-855 task 4; DW-857 task 6; DW-866 task 6; DW-867 task 3.

**ETA (implement):** about 2.5 h: tests and texts 75 min, counts and details 20 min, (once) gates 60 min (static-checks.test.sh 15-30 min of it).

**U-303 (2026-12-20T05:12Z, the Contest Planner; recorded at code review):** the three proposals above (notes bullet 4, DW-857, DW-866) are approved as placed; the last sentence of "How it was tested" becomes "This badge is a scheduled check that asks the online demo for its sign-in, its status and its four task checks. GitHub starts it every few hours."; no "15 minutes" about that check and no `[CONFIRM AT RELEASE]` in public text. The 04b "every 15 minutes" item under "For the Planner" is settled by it.

## Verification

Shared surfaces: the README part list (`ORDER`, `NEW_PARTS`), the Bonus Table rows (`PLACED_ROWS`), the assembled word count, the linked-picture list, and the three test counts in 04b (any later story that adds or removes a test changes them; `check_counts` names it); and line 39 of `python/tests/readme_placed_lines.py` (the 02a row with the product's decision call), which `README_TEXT` in `ci/tests/issue-calls.test.sh` matches word for word, so a reworded or rewrapped row turns that test red. Every test added or changed passes on a fresh environment, in either order.

**Commands** (`cd ~/git/contests/contest-50/OcuDocket/.worktrees/epic-30`; `export TMPDIR=<session scratchpad>`; each one foreground call, `timeout: 600000`):
- (loop) `python3 ci/readme.py check` -- PASS
- (loop) `cd python && python3 -B -m unittest tests.test_readme_whole_entry tests.test_readme_layout` -- OK
- (loop) `cd python && python3 -B -m unittest tests.test_release_docs tests.test_readme_second_dataset tests.test_readme_feed_health tests.test_readme_on_time tests.test_readme_required_parts tests.test_second_dataset` -- OK
- (loop) `bash ci/tests/tested-on.test.sh` -- no FAIL line
- (loop) `bash ci/tests/issue-calls.test.sh` -- `issue_calls_fails=0`
- (once) `bash ci/tests/wording-readme.test.sh`; `bash ci/tests/readme.test.sh`; `bash ci/tests/tableau-files.test.sh` -- no FAIL line
- (once) `bash ci/tests/python-unit.test.sh > "$TMPDIR/e30-27-tier1.log" 2>&1; echo rc=$?` then `grep -E 'FAIL:|ERROR:' "$TMPDIR/e30-27-tier1.log"` -- rc=0, none
- (once) `bash ci/static-checks.sh` -- no FAIL
- (once) `ci/release-tree.sh "$TMPDIR/e30-27-tree" --steps "0 1 2a health-view 3 soft-goods back-test"` then `bash ci/release-check.sh "$TMPDIR/e30-27-tree"` and `python3 ci/readme.py check "$TMPDIR/e30-27-tree"` -- pass; README.md's section order as the first AC says
- (once, LAST) `bash ci/tests/static-checks.test.sh > "$TMPDIR/e30-27-sct.log" 2>&1; echo rc=$?` -- rc=0 (15-30 min; if the harness backgrounds it, wait for it)
- No stack is needed; `docker compose ls -a | grep ocd-epic-30` stays empty.

**Red first, counts, mutations:** the implement stage's record here was lost when it rewrote this file (cycle log `qa_complete`); what survives is in the cycle log's `dev_complete` line and in `## Auto Run Result`, and code review rebuilt the red-first record (`### Code review` below).
- Counts, task 5's three commands from the worktree root: `1329`, `1972`, `1491` (implement; recounted at code review, the same). 04b states 1,329, 1,972 and 1,491.
- Words: the assembled README is 6,129 words, over 6,100, so `LIMIT_WORDS = 6200` (the matrix's next hundred).
- Gates at implement (`dev_complete`): `ci/readme.py check`; whole-entry and layout 30 tests; the six modules 102; tested-on; wording 97; readme 65; tableau-files 21; tier 1 2143 tests; static checks; `release-check.sh` on the release tree (199 figures); `static-checks.test.sh` 105 PASS, run last.

### QA (Story 30.27)

Finding: a sweep of one-word mutants over the 68 lines the pass added to `docs/readme/`, `docs/details/` and `docs/release/notes.md` (the Python README tests) found the new parts `02a`, `04a`, `04b`, `50`, the placed lines of `03`, `06`, `07`, `10`, `11`, `30`, `35` and the 1.0.2 bullets of the release notes held only by structure, links and claims, not word for word (the TL;DR, "Why I built this", the Bonus rows and the badge sentences were). The detail pages `51`, `59` and `41` were red (the last in `ci/tests/tested-on.test.sh`).

Tests added (QA), none a new `def test_` (the three counts of "How it was tested" stay equal):
- `python/tests/readme_placed_lines.py` (data, no test): the placed lines, from the committed parts, which equal the approved drafts except the listed rulings and deviations.
- `python/tests/test_readme_whole_entry.py`: `check_placed_lines` (a new part holds exactly its lines; a changed part and the release notes hold each placed line) and `check_public_marks` (no `[OWNER`, `[COUNT`, `[CONFIRM AT RELEASE` and no sentence about a check, a badge or GitHub with "15 minutes" in any part, detail page or the notes), both run by `check_placed`.
- `python/tests/test_readme_layout.py`: `sco-issue-options.png` pinned to sha256 `b32578f3...ee2a8` beside the Tableau file.

mutation: one word of a placed line of 02a / 04a / 04b / 03 / 06 / 07 / 10 / 11 / 30 / 35 / 50 changed (13 mutants, 2 more for 03) -> `test_b_the_placed_texts_are_the_owner_approved_words` red
mutation: a line added to 04a -> `test_b_...` red
mutation: "have plainer words" and the "recorded sample" clause of notes bullet 4 changed -> `test_b_...` red
mutation: "every 15 minutes" added to the TL;DR -> `test_b_...` red (README-wide check)
mutation: `[CONFIRM AT RELEASE]` added to `59-feed-health.md`, `[OWNER: ...]` added to `10-install.md` -> `test_b_...` red
mutation: one byte appended to `docs/images/sco-issue-options.png` -> `test_e_...` of `test_readme_layout` red ("not the Planner's file")
mutation: "with the steps this release switches on" -> "the release" in `docs/details/41-tested-on.md` -> `ci/tests/tested-on.test.sh` red ("the part lacks")

Results after the QA changes: `python3 ci/readme.py check` PASS; `tests.test_readme_whole_entry tests.test_readme_layout tests.test_release_docs` 67 tests OK; `bash ci/static-checks.sh` 0 FAIL; `bash ci/tests/python-unit.test.sh` PASS (2143 tests).

### Code review (Story 30.27)

Red first, rebuilt at code review (the implement stage's record was lost): a scratch copy of HEAD `1e5c57b0` whose `docs/` and `ci/listing-check.py` are the story base's (`6c87e647`), holding this story's test files, gives:
- `tests.test_readme_whole_entry`: FAILED (failures=2, errors=5): `test_a_the_new_parts_come_first_in_name_order`, `test_m_...` fail; `test_b_...`, `test_c_...`, `test_d_...`, `test_e_...`, `test_o_...` error (the new parts are missing).
- `tests.test_readme_layout`: FAILED (failures=2, errors=1): `test_a_the_parts_are_in_the_order_of_the_brief`, `test_e_every_linked_picture_is_a_png_under_one_mebibyte`; `test_c_every_link_is_absolute_and_its_path_exists` errors.
- `tests.test_release_docs`: FAILED (failures=3, errors=1): `test_the_real_tldr_passes`, `test_a_changed_figure_of_the_tldr_fails_with_or_without_the_markers`, `test_the_repository_text_has_no_finding`; `test_the_section_of_this_version_is_above_the_published_one` errors.
- `tests.test_readme_on_time`: `test_the_first_sentence_gives_the_reason_for_the_two_raw_kpis` fails.
- `tests.test_readme_feed_health`: `test_the_picture_follows_the_live_counts_and_its_sentence_says_why_the_attempts_failed` fails.
- `ci/tests/tested-on.test.sh`: rc=1 ("the part lacks: Release run 50167149289 ... installed a release tree of version 1.0.0 ...", "the install part lacks: the command took between 2 min 18 s and 3 min 7 s in four installs").

Drafts comparison, byte for byte, at code review: every placed block equals its draft as amended by the rulings and U-303: 01 (`drafts.md:104-108` under `# OcuDocket` and `## TL;DR`, no badge), 02a (`:47-70`), 04a (`:196-209` with rulings 8 and 9), 04b (`:227`, the badge `:245`, then `:229` with the three counts and U-303's two sentences), 50 (`:470-474`), the Bonus rows B3, B4 and B5 (`:146`, `:166`, `:184`) and the Planner's survey and first-article rows, 03 (`:378`, `:410`), 06 (`:392`), 07 (`:342`, `:362`, `:428`), 10 (`:269-278`, `:290-292`), 11 (`:304-314`, `:320`), 30 and 35 (the port sentence taken out, `:431`), 51 (`:538`), 59 (`:554`, then DW-866's sentence), 41 (DW-857) and the notes (`:510-514`, bullet 4 as approved). No other difference.

Truth checks at code review: decision page and log (30.26, U-297): the notes' bullet 2 and the TL;DR's "Each decision is one of the product's issues" hold (`decision-detail.component.ts:96-100`, `log-entry.component.ts:45-47`, `Text/Log.cls:33`); header and storm (30.29, U-298, U-299): notes bullet 4 holds (`Text/Shell.cls:16-17`, `Text/Strip.cls:26`), and no part quotes "List starts fresh", "Not due" or the withdrawn sentence; dashboard (30.28, U-300): the 02a Task 4 row is looser than U-300's words, not false (DW-872). The badge sentence holds (`.github/workflows/demo-check.yml`: sign-in, status, task checks). Counts recounted: 1329, 1972, 1491.

mutation: `$343,457.50` -> `$343,457.51` in the TL;DR (`docs/readme/01-tldr.md`) -> `ci/tests/readme.test.sh` red ("the whole README with every step on: ... states $343,457.51, and expected/supplied/2026-12-11/stop-buying.json says 343457.50"); the worktree's own `ci/readme.py check` stays green, because its `release/steps` is `0`, so the every-step copy is AC 1's figure pin (AC 1)
mutation: `## How it uses Supply Chain Orchestrator` -> `## How it uses the product` in 02a -> `test_m_the_assembled_readme_opens_with_one_title_the_tldr_and_five_minutes_as_sam` red ("the first three sections are ...") (AC 1)
mutation: AC 2 is the red-first record above
mutation: the survey row and the first-article row swapped in `docs/readme/05-bonus-table.md` -> `test_c_the_bonus_table_follows_the_template` red ("a row is out of the template's order or repeated: Complete the Survey"); their words: `test_b_...` mutants (AC 3)
mutation: `1,329` -> `1,330` in 04b -> `test_o_the_test_counts_are_the_repository_counts` red ("1,330 ObjectScript test methods, but the repository holds 1,329") (AC 4)
mutation: the last byte of `docs/images/tableau-late-shipments.png` flipped -> `test_e_every_linked_picture_is_a_png_under_one_mebibyte` red ("is not the Planner's file") (AC 5)
mutation: AC 6 is a gate on scripts this story does not change: `ci/tests/release-check.test.sh` applies `release-check.sh`'s fixture mutants (a missing screenshot, a file that is no PNG, and the rest) and asserts each red; run at code review: rc=0, 50 PASS (AC 6)
mutation: the README-text exemption of `ci/tests/issue-calls.test.sh` (`README_TEXT`, one whole line of `python/tests/readme_placed_lines.py`) given a count of 0 instead of 1 -> the repository pin red ("only Issues.cls names a product issue call: python/tests/readme_placed_lines.py"); its five mutants (a second call name, the decision call on another line, a second copy of the exempt line, the exempt words put inside a code line in place of line 39, the exempt line in another file) each go red; applied in place with a copy in the scratchpad, restored, the sha of `git diff` unchanged
mutation (rework re-review 1): the anchors `^[ \t]*` and `[ \t]*$` removed from the `README_TEXT` pattern -> the mutant "the README text file puts the exempt words inside a code line" did not go red (`issue_calls_fails=1`), the other 42 checks green; restored with a copy, the sha of `git diff` unchanged
Each mutation was applied to the working tree, seen red and restored with a copy; `git status --short` and the sha of `git diff` were unchanged after each.

Review patches (see `### Review Findings`): `check_claims` walks "For developers" (mutants: a folder and a class renamed), `check_public_marks` takes the release marks and the interval in words (mutants: `[CHECK` in a detail page, "every fifteen minutes", "a 15-minute schedule"), `ci/listing-check.py` refuses `[COUNT` and `[CONFIRM AT RELEASE` (the marker test), the three `11-ipm` headings are pinned (mutant: "From the folder"); each mutant is asserted red inside its test.

Results after the review's patches (F-14): `python3 ci/readme.py check` PASS; `tests.test_readme_whole_entry tests.test_readme_layout` 30 OK; `tests.test_release_docs tests.test_readme_second_dataset tests.test_readme_feed_health tests.test_readme_on_time tests.test_readme_required_parts tests.test_second_dataset tests.test_reference_figures` 127 OK; `bash ci/tests/python-unit.test.sh` rc=0, 2143 tests, no `FAIL:` or `ERROR:` line; `bash ci/static-checks.sh` rc=0, 47 PASS, 0 FAIL; `bash ci/tests/wording-readme.test.sh` 97 PASS; `bash ci/tests/readme.test.sh` 65 PASS; `bash ci/tests/tested-on.test.sh` 71 PASS, no FAIL line. `ci/tests/static-checks.test.sh` is left to the lead's candidate gates.

## Auto Run Result

Status: done
Blocking condition: none

**Summary:** the owner-approved README pass of December 19 is placed word for word: four new parts (`02a`, `04a`, `04b`, `50`), nine changed parts (`01`, `03`, `05`, `06`, `07`, `10`, `11`, `30`, `35`), three detail pages (`41`, `51`, `59`), the 1.0.2 section of the release notes, the two Bonus rows (survey, first article) and the Planner's shortened `sco-issue-options.png` (sha256 `b32578f3...ee2a8` verified). U-303's change to the last sentence of "How it was tested" is applied and pinned. The three test counts are 1,329 ObjectScript test methods, 1,972 Python tests and 1,491 tests of the screen. The assembled README is 6,129 words (`LIMIT_WORDS = 6200`).

**Files changed:** `docs/readme/*` (parts above), `docs/details/{41-tested-on,51-on-time,59-feed-health}.md`, `docs/release/notes.md`, `docs/images/sco-issue-options.png`, `ci/listing-check.py` (drops hidden comments on both sides), `ci/tests/tested-on.test.sh` (DW-857 and the install-time range), `python/tests/test_readme_whole_entry.py`, `test_readme_layout.py`, `test_release_docs.py`, `test_readme_feed_health.py`, `test_readme_on_time.py`, and `python/tests/test_reference_figures.py` (footprint extension: the `EXAMPLES` entry for the TL;DR's three figures).

**Review:** four layers, 22 findings; 5 patched (1 medium, 4 low), 1 deferred (low), the rest rejected with their reasons in the Review Triage Log. Follow-up review recommended: false (patched: 0 high, 1 medium).

**Verification:** see `## Verification` (loop lines green; once lines green; `ci/tests/static-checks.test.sh` rc=0, 105 PASS, 0 FAIL, run last).

**Residual risks:** the three "For the Planner" items in Design Notes (class names in `50`, the install commands' tested version, "every few hours" against the 15-minute cron); the notes bullet 4 stays the proposed wording (U-303 approved it).

### Rework pass 1 (the [CI] item)

Status: done
Blocking condition: none

**Summary:** `ci/tests/issue-calls.test.sh` carries a narrow README-text exemption (`README_TEXT`): the one whole line of `python/tests/readme_placed_lines.py` that names `completeissueworkflow`, stripped from the call rule only while the file holds exactly one such line; five mutants (a second call name, the decision call on another line, a second copy of the line, a call hidden after the line, the line in another file) go red.
**Files changed:** `ci/tests/issue-calls.test.sh`; this spec (the item ticked, the mutation line).
**Review:** four layers, 11 findings; 1 patched (low, header wording), 0 deferred, 10 rejected (reasons in the Review Triage Log). Follow-up review recommended: false (patched: 0 high, 0 medium).
**Verification:** red first (`only Issues.cls names a product issue call: python/tests/readme_placed_lines.py`); then `bash ci/tests/issue-calls.test.sh` rc=0, 43 PASS, `issue_calls_fails=0`; `tests.test_readme_whole_entry tests.test_readme_layout` 30 OK; `python3 ci/readme.py check` PASS; `bash ci/static-checks.sh` rc=0, no FAIL.
**Residual risks:** none named.
