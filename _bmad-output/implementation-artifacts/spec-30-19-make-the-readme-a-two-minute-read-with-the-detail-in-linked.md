---
title: 'Story 30.19: Make the README a two-minute read, with the detail in linked docs'
type: 'chore'
created: '2026-12-16'
status: 'done'
baseline_revision: 'b51fc5d799c39c0c8a8564effd6dff332ca29db0'
baseline_commit: 'b51fc5d799c39c0c8a8564effd6dff332ca29db0'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
warnings: ['oversized']
---

<intent-contract>

## Intent

**Problem:** The assembled README.md has 13,115 words (`wc -w`, measured 2026-12-16 on a release-tree join of today's parts; the brief's 12,963 predates Stories 30.17 and 30.18), so a juror cannot see what OcuDocket does in two minutes. It has no screenshots, and the detail sits inline.

**Approach:** Keep the owner-approved parts and every runnable block in README.md, reorder the parts exactly as the brief lists them, trim the tour, and add three screenshots, "The four tasks" and "More detail". Move 19 parts by `git mv` into `docs/details/`, word for word plus one link-back line. Every link is absolute to the repository's main branch. `ci/readme.py`, the static checks and every test that reads a part follow the new paths, red first. The README comes to about 4,590 words.

## Boundaries & Constraints

**Always:**
- The README order is the brief's, and `ci/release-tree.sh` still joins `docs/readme/*.md` in C-locale name order (AD-23). The parts are, in order: `01-tldr.md`, `02-screenshots.md` (new), `03-five-minutes-as-sam.md`, `04-why-i-built-this.md`, `05-bonus-table.md`, `06-tour.md` (`git mv` from `02-tour.md`), `07-four-tasks.md` (new), `09-online-demo.md`, `10-install.md`, `11-ipm.md` (`git mv` from `40-ipm.md`, text unchanged), `20-reset.md`, `30-api.md`, `35-decisions.md`, `36-no-undo.md`, `45-mcp.md`, `70-back-test.md`, `80-second-dataset.md` (`git mv` from `12-second-dataset.md`, text unchanged) and `90-more-detail.md` (new).
- `01`, `03` and `04` stay byte-identical. `05` changes only in its BI row, where `(see "Tableau")` becomes `(see "[Tableau](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/16-tableau.md)")`, so the rendered words are the same. Every new public text is the exact text under Design Notes.
- Each moved part keeps its file name under `docs/details/`: `15-superset`, `16-tableau`, `37-remove-expired-stock`, `37-stop-buying`, `38-short-today`, `39-move-suppliers`, `39-order-short-parts`, `41-tested-on`, `50-what-the-data-supports`, `51-on-time`, `52-lots`, `53-humidity`, `54-pack-first`, `55-shipping-rule`, `56-chase-overdue-shipments`, `56-soft-goods`, `58-warehouse-kpis`, `59-feed-health` and `60-shippable-stock` (all `.md`). Each stays word for word, with its headings at the same level, and gains one change: a blank line and the link-back line (Design Notes) after its first line. There are two exceptions:
  - `41-tested-on.md`'s relative link target becomes absolute. Its words are unchanged.
  - From `52-lots.md`, three things move to `07-four-tasks.md` unchanged: the sentence "This command asks for Candy Canes (12 ct), part `PART001`:", the `api-next-expiring` ci-run marker with its block, and the line "If `./install.sh` printed another port, use that port in the address."
- Every Markdown link or image target in `docs/readme/` and `docs/details/` is an absolute URL. A link into the repository starts with the one prefix `https://github.com/jbrandtmse/OcuDocket/blob/main/`, so `30-api.md`'s relative contract link becomes absolute too. An image adds `?raw=true`.
- All 17 ci-run blocks stay in README.md word for word, with the same marker names. `docs/details/` holds no ci-run marker and no fenced sh or objectscript block.
- No new claim, figure or feature. Every moved figure marker is still read by `ci/readme.py`.
- The public-text rules hold: they/them, US English, no other entry named, no "only" or "first", no Undo as a feature, no class name or id beyond those the README already shows.
- The story shows every changed check red before it is fixed. No check is removed. Each changed check is named under Design Notes.

**Never:**
- Never commit a placeholder image. The three PNGs come from the Planner and the lead commits them; the implement stage never creates, copies or stubs a `docs/images/*.png` in the repository. Tests make throwaway PNG bytes in their own temp fixtures only.
- Never edit `README.md`, `install.sh` behavior, the planning artifacts, `epics.md`, the spine, `_bmad/` or `.claude/`. Never edit an owner-approved text beyond the BI-row link above.
- Never edit the Tableau source paths (`src/OcuDocket/BI/Tableau/**`, `src/OcuDocket/Ops/TableauReader*`, `bi/tableau/**`) or the Superset files. Moving `docs/readme/15-superset.md` and `16-tableau.md` is a README move, not an edit of those paths.
- Never start a hosted run. Never run the install-tier run on a dev slot.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Assembled README | `ci/release-tree.sh` on the story's tree | README.md runs in the order above and has at most 5,000 words (planned: about 4,590). `wc -w` is recorded in Verification. | `test_readme_layout` names the first wrong part, or the count. |
| Integration: install tier reads the moved block | `ci/install-tier.sh --tree <tree> --rehearsal docker --down` | It finds `api-next-expiring` in the assembled README (now from `07-four-tasks.md`). The block runs word for word and gives task check 2's lot. The install, `api-decision` and `reset` blocks run too. | The FAIL row is recorded. A missing block reads "no ci-run block named". |
| Integration: figure check reads moved docs | `python3 ci/readme.py check` | It reads `docs/readme/*.md` and then `docs/details/*.md`. Its PASS line counts the same figures and definitions as before the move. A wrong marker in a moved doc gives FAIL, naming `docs/details/<name>`. | A missing `docs/details` folder is skipped, as `docs/readme` is today. |
| Release without the screenshots | `ci/release-check.sh <tree>`, with a PNG missing or not a PNG | `FAIL docs/images/<name>.png is missing` or `... is not a PNG`, and exit 1. `ci/release-tree.sh` fails with it. | — |
| Link into the repository | Any `https://github.com/jbrandtmse/OcuDocket/blob/main/<path>` in a part or detail doc | `<path>`, without its `?` or `#` suffix, exists in the repository or is one the release tree generates (`README.md`, `contract/ocudocket-api.json`). The three image paths are checked by the image test. | FAIL names the file and the path. A relative target also gives FAIL. |
| Browser waiver | Any public Markdown text (below) | No sentence says OcuDocket was checked, tested, verified or run in Safari, on an iPad or in Firefox. A negated sentence ("not checked in Safari") passes. | FAIL names the file and the sentence. |

</intent-contract>

## Code Map

- `docs/readme/*.md`: the parts. The order, the renames, the moves and the new parts are listed above. Measured words: 02-tour 634, 40-ipm 672, 12-second-dataset 507, and 3,748 for the kept parts that are not trimmed.
- `ci/release-tree.sh:45-60`: joins `docs/readme/*.md` in name order and runs `ci/release-check.sh` when `web/package.json` exists (L77). The code stays; update the header comment (L2) to say that `docs/details/` is not assembled.
- `ci/readme.py:6-7,302-308`: `run()` lists `docs/readme` behind an `isdir` guard and labels lines `docs/readme/<name>`. Add a second pass over `docs/details/*.md` with the same guard, labeled `docs/details/<name>`, and fix the docstring.
- `ci/release-check.sh`: add the check on the three PNGs (path missing, or the first 8 bytes are not `\x89PNG\r\n\x1a\n`). Document it in the header list.
- `ci/static-checks.sh`:
  - L136: the absolute-path grep also covers `docs/details`.
  - L142-149: add a rule that `docs/details/*.md` holds no `<!-- ci-run:` line and no fenced sh/bash/shell/console/zsh/objectscript block.
  - L173 and L179: `40-ipm.md` becomes `11-ipm.md` (`ipm_file`).
  - L14: comment.
- `python/tests/test_readme_whole_entry.py` (Story 30.1/30.11/30.13 checks; the inventory is in Tasks):
  - `part()` and `headings()` read `docs/readme` only.
  - `NEW_PARTS`, `SAM_PARTS`, `EDITED_PARTS`, `LEAD_KEYS` and `LEAD_STEPS` are at L28-84, `PLACED_ROWS`' BI row at L153-158, `check_claims` at L358, `check_assembled_wording` at L497, `check_assembled` at L516 and `check_limit` at L624.
- `python/tests/test_readme_required_parts.py`:
  - `setUpClass` (L181) copies only `docs/readme`.
  - `required_parts` is at L49, the Task 2 block at L91-93, `MUTANTS` at L138-172, and the first-entry mutant at L231.
- `python/tests/test_readme_lots.py`:
  - `PART_FILE` is at L29.
  - The block and sentence tests (L145-152, L201-204) and `ReadmeDemoAccount` (L219-228) need `07-four-tasks.md`.
- `PART_FILE` path-only changes:
  - `test_readme_lots_calendar_ends.py:15`, `test_readme_on_time.py:16`, `test_readme_chase_overdue_shipments.py:18`, `test_readme_feed_health.py:19` (and its copy at L95), `test_readme_humidity.py:32`.
  - `test_readme_move_suppliers.py:21`, `test_readme_order_short_parts.py:19`, `test_readme_pack_first.py:17`, `test_readme_short_today.py:17`, `test_readme_stop_buying.py:17`, `test_remove_expired_stock.py:27`, `test_shipping_rule_qa.py:21`, `test_shipping_rule_readme.py:17`.
  - Renames: `test_not_ready_text.py:13` (11-ipm), `test_readme_second_dataset.py:25` (80-second-dataset), `test_second_dataset_claim.py:15` (80-second-dataset).
  - Scan scope: `test_second_expected.py:61` (`SCAN_TOPS` gets `docs/details`) and `test_reference_figures.py:226` (`SUFFIXES` gets the matching key).
  - `test_second_dataset.py:198` stays: `CLAIM_PLACES` remains README parts only, and no moved doc holds a claim.
- `ci/tests/`:
  - `wording-readme.test.sh`: L141/L145 loops; L222-224 copy; L111/L286 for 50; L318 for 56-chase; L205/L360 for 15; L169-184, L324-337 for 40 becoming 11.
  - `static-checks.test.sh:87-100,116,121`.
  - `readme.test.sh:76,184-190,228,234,261`.
  - `release-tree.test.sh:112-121` (the r5 fixture).
  - `release-check.test.sh:28-36,95-96`.
  - `web.test.sh:312-331` (the `rel_tree` fixture).
  - `tested-on.test.sh`: L130, L254-258 (ordering rule), L272-279, L404, L442, L462 (relative-link mutant), L494-502.
  - `tableau-files.test.sh`: L133-136 and L240-273 (Tableau-after-Superset in the assembled README).
  - `superset-report.test.sh:307`.
  - `shippable-readme.test.sh:27,37-38`, `soft-goods-readme.test.sh:28,39-40,177`, `warehouse-readme.test.sh:30,40-41`.
- `ci/tier2/lots.test.sh:30,273,295`: takes the block from `07-four-tasks.md` and greps the found sentence in `docs/details/52-lots.md` (two variables).
- Needs no change (verified by an inventory read of 2026-12-16): `ci/install-tier/*`, `ci/rehearsal.py`, `ci/tier2/backtest.test.sh`, `ci/tier2/decisions.test.sh`, `ci/tier3/*`, `mcp/test/*`, `web/browser/demo.spec.ts`, `src/OcuDocket/Ops/Backtest.cls`, `.github/`, `demo/`, `test_readme_backtest.py` and `stack-sh.test.sh:741`. They read blocks from README.md by name, or read parts that stay put.
- `.env.example:15` (DW-827), `docs/readme/10-install.md:23` (DW-828), `docs/handoff/ocudocket-bmad-handoff.md:40,42` (DW-829).
- Callers of full release-tree builds (`ci/stack.sh:391,398`, `demo/deploy.sh:439,445`, `ci/tier3/*`, `.github/workflows/ci.yml:241`) all run `release-check.sh`. Once its refusal lands, they need the three PNGs committed (see "For the lead").

## Tasks & Acceptance

**Execution:**
1. `python/tests/test_readme_layout.py` (new; tier 1; Rule 2: it imports `part`, `assembled_readme`, `norm`, `blocks` and the copy-and-mutant pattern from `test_readme_whole_entry.py` instead of copying them).
   - It holds one constant, `REPO = "https://github.com/jbrandtmse/OcuDocket/blob/main/"`, and the constants `ORDER`, `MOVED`, `BACK`, `ALTS` and `CI_RUN`.
   - Each check runs green on the repository and red on a one-change copy. The checks:
     - (a) the `docs/readme` names equal `ORDER`;
     - (b) `docs/details` holds exactly `MOVED`, and none of them is in `docs/readme`. Each one's line 1 is a `## ` heading, line 2 is blank and line 3 is `BACK`;
     - (c) the link rules of the matrix;
     - (d) `02-screenshots.md` holds the three images in order, with alt texts equal to `ALTS`;
     - (e) the three PNG files exist and carry the PNG signature (red until the lead commits them);
     - (f) `07-four-tasks.md` holds four bullets for tasks 1 to 4, linking `51-on-time`, `52-lots`, `53-humidity` and `58-warehouse-kpis` with link texts equal to those docs' headings. Its `api-next-expiring` block is exactly `curl -s -u sam:ocudocket "http://localhost:52773/ocudocket/api/v1/lots/next-expiring?part=PART001"`;
     - (g) the ci-run names across `docs/readme` equal `CI_RUN`, each named once. The 17 names: install, no-bash, ipm-manager, ipm-package, reset, api-status, api-decisions, api-decision, api-strip, api-log, mcp-packages, mcp-canned, backtest, generate-dataset, generate-another-dataset, generate-in-instance, api-next-expiring;
     - (h) `90-more-detail.md` links every `MOVED` doc exactly once, with link texts equal to the docs' headings;
     - (i) the assembled README (the `release-tree` join) has at most 5,000 words;
     - (j) the browser-waiver rule over every `*.md` under the root. It skips `.git`, `_bmad`, `_bmad-output`, `.claude`, `node_modules`, `irislib` and `irissys`, which covers the README parts, the detail docs and any release notes or listing text that Story 30.5 commits. A sentence fails when it names Safari, iPad or Firefox with checked|tested|verified|works|worked|ran|passed|supported and holds none of not|never|no|waived;
     - (k) DW-827, DW-828 and DW-829 (the tasks below).
   - Write the file first and record it red against today's tree.
2. `docs/readme/` and `docs/details/` (the moves): use `git mv` for the three renames and the 19 moves. Add the link-back line to each moved doc, make `41-tested-on.md`'s link absolute (`https://github.com/jbrandtmse/OcuDocket/blob/main/docs/rehearsal/49778391326/`) and make `30-api.md:12`'s link absolute (`https://github.com/jbrandtmse/OcuDocket/blob/main/contract/ocudocket-api.json`). Move the three `52-lots` items into `07-four-tasks.md`. Rationale: the moves and links of the ACs. `git diff -M` must show every move as a rename with only these changes.
3. `docs/readme/02-screenshots.md`, `06-tour.md`, `07-four-tasks.md` and `90-more-detail.md`: write them with the exact texts under Design Notes, and change `05-bonus-table.md`'s BI row as given above. Rationale: the new parts, placed word for word from the veto texts.
4. `ci/readme.py`: add the `docs/details` pass (Code Map). `ci/tests/readme.test.sh`: copy 51 and 53 from `docs/details` into the fixture's `docs/details`, retarget the mutant paths (L184-190, L234, L261), and add a mutant for a changed figure in a `docs/details` fixture part, which must FAIL naming `docs/details/`. Red first: that mutant fails before the `readme.py` change.
5. `ci/release-check.sh` and `ci/tests/release-check.test.sh`: add the PNG check. The `tree()` fixture writes three minimal PNG files (signature plus an IHDR chunk) at runtime, and new mutants cover a missing PNG and a non-PNG file. Keep the exact-FAIL-count assertions. Fix the fixtures of `ci/tests/release-tree.test.sh` r5 and `ci/tests/web.test.sh` `rel_tree` the same way, in the temp folder only. Red first: the new mutants pass, wrongly, before the script change.
6. `ci/static-checks.sh` and `ci/tests/static-checks.test.sh`: make the Code Map changes, and retarget the `40-ipm.md` mutants (L87-100, L116) to `11-ipm.md`, expected texts included. Give the L121 mutant's sed the `g` flag, since the line names the contract path twice. Add mutants for an absolute machine path in a `docs/details` doc, a fenced sh block in a `docs/details` doc, and a ci-run marker in a `docs/details` doc. Red first.
7. `python/tests/test_readme_whole_entry.py`:
   - (a) `part()` resolves a name in `docs/readme`, else in `docs/details`, and `headings()` reads both folders. A mutant that moves a part elsewhere must still go red.
   - (b) `NEW_PARTS` = 01, 02-screenshots, 03, 04, 05, 06-tour, 07-four-tasks, then `NEXT_PART` 09. The `test_a` mutant renames `06-tour.md` to `08-tour.md`.
   - (c) `SAM_PARTS` = 03, 06-tour. `check_labels` also covers `07-four-tasks.md`, which gets no figure ban.
   - (d) `EDITED_PARTS` lists 11-ipm, 80-second-dataset and 90-more-detail. Each moved entry resolves through `part()`.
   - (e) `LEAD_KEYS[0]` and its `LEAD_STEPS` key become `"puts back what it already changed"` (step 3).
   - (f) `check_claims`: a link starting with `REPO` passes when its path exists. A section quoted as `"[Text](REPO…)"` passes when the linked doc's heading is `Text`.
   - (g) `PLACED_ROWS`' BI row gets the linked text.
   - (h) `check_assembled`: `sections[:2] == ["TL;DR", "Five minutes as Sam"]`.
   - (i) `check_assembled_wording` counts over the assembled README followed by `docs/details/*.md`, giving 1, 1, 2, 0, 1. Its 864 mutant now adds the old limit sentence back into the tour, so it goes red on a count of 2.
   - (j) `check_limit`: the tour holds `puts back what it already changed (one limit is stated under "No Undo")` and no "This has one limit". The No Undo and move-suppliers clauses stay.
   - (k) `check_due`, `check_small_parts`, `check_feed_and_tableau` and `check_shipping_rule` follow the new paths. Every mutant naming `02-tour.md` names `06-tour.md`. The L789 mutant inserts "all or nothing" into a tour bullet.
8. `python/tests/test_readme_required_parts.py`:
   - Copy `docs/details` in `setUpClass`, and make `mutant()` resolve the folder.
   - `WHOLE_ENTRY_PARTS` and `required_parts` follow the renames. The Task 2 entry reads its block from `07-four-tasks.md`. A moved required part (51, 52, 53, 58, 59, 41) is satisfied by its `docs/details` doc together with its link in `90-more-detail.md`.
   - The first-entry check and the DW-288 check read the assembled README plus `docs/details`. Retarget mutants L138-172 and L231.
9. `python/tests/test_readme_lots.py`: the block and its lead-in sentence come from `07-four-tasks.md`, and the demo-account sentence from `docs/details/52-lots.md`. Then make the Code Map's path-only, rename and scan-scope edits to the 18 other Python test files.
10. `ci/tests/`: make the Code Map edits.
    - `wording-readme.test.sh`'s banned-word loops also scan `docs/details/*.md`. Its L318 mutant on 56-chase proves it.
    - `tested-on.test.sh`: the ordering rule (41 between 40 and 45) becomes "41-tested-on.md is in docs/details and not in docs/readme"; its L501/502 rename mutants are rewritten to suit; the L462 mutant uses the absolute link; the scans and `copy_tree` cover `docs/details`.
    - `tableau-files.test.sh` L240-273: the Tableau-after-Superset assertion becomes "the assembled README holds no `## Tableau` part, and `90-more-detail.md` and the Bonus row link `docs/details/16-tableau.md`".
    - The three per-part readme tests copy their part into the fixture's `docs/details`.
11. `ci/tier2/lots.test.sh`: use two variables, the block from `docs/readme/07-four-tasks.md` and the sentence grep in `docs/details/52-lots.md`.
12. `.env.example:15` (DW-827): change `# Tableau reads three SQL views over the instance's superserver port.` to `# Tableau reads two of OcuDocket's three read-only SQL views over the instance's superserver port.` This is a shared-file line that the lead's prompt names (item 8). Then run `bash ci/tests/weather-defaults.test.sh` and `bash ci/tests/superset-files.test.sh`, which read the file.
13. `docs/readme/10-install.md:23` (DW-828): change `` `.env.example` lists every value with its default. `` to `` `.env.example` lists these values and more that you can set. `` The as-of sentence after it stays unchanged.
14. `docs/handoff/ocudocket-bmad-handoff.md:40,42` (DW-829): replace them with the exact texts under Design Notes.
15. The decision log's figure lines (the Acceptance Criteria item "Planner ruling (B)"): extend `web/src/app/log/log-entry.component.html` and its component spec, red first. Find the sibling that renders the option's Effect line and the existing log browser spec first.
16. The Bonus Table's Community Idea row links its words 'Data feed health' to `docs/details/59-feed-health.md` (the U-280 AC), pinned in `test_readme_layout.py`. The decision-list alt text is the U-280 amendment's (the `02-screenshots.md` block under Design Notes already shows it).

**Acceptance Criteria:**
- Given the story's tree, when `ci/release-tree.sh` assembles it, then README.md has the parts of `ORDER` in that order, 01/03/04 byte-identical and 05 changed only in the BI-row link. `wc -w` gives at most 5,000 words, and the value is recorded (planned about 4,590, from 13,115).
- Given the trimmed tour, when it is read, then it is exactly the veto text: six lead bullets, the first saying a failed write is put back with the limit stated under "No Undo", six numbered steps and no "all or nothing".
- Given the 19 moved parts, when `git diff -M --stat` runs on the story's diff, then each shows as a rename into `docs/details/` that adds only the link-back line, plus `41`'s link target and `52`'s three moved items. `90-more-detail.md` links each one, and the BI row links the Tableau doc.
- Given every README part and detail doc, when `test_readme_layout` runs, then every link is absolute under `REPO` and its path exists in the release tree. (The links are checked live after the repository goes public, per the brief.)
- Given a release tree without the three PNGs, when `ci/release-check.sh` runs, then it FAILs, naming each missing file. With the lead's PNGs committed, it passes, and `test_readme_layout`'s image test turns green.
- Given every ci-run block, when the assembled README is read, then all 17 are there word for word. One local install-tier rehearsal runs install, api-next-expiring (from the new part), api-decision and reset from that README on a throwaway stack.
- Given the folded items, when the tests run, then `.env.example` says "two of OcuDocket's three read-only SQL views", `10-install.md` makes no "every value" claim, the handoff file makes no comparison with other entries, and no public Markdown says OcuDocket was checked in Safari, on an iPad or in Firefox (DW-789 is in the tour text).
- Given every check that reads a part, when the Verification commands run, then each is green (apart from image test (e), until the PNGs land), and each changed check was seen red first.
- [ ] U-280 (Planner, owner's delegation, answer_ref 2026-12-17T03:56:18Z#864: "keep, plus the offered option"): the Bonus Table's Community Idea row links its existing words 'Data feed health' to the moved docs page (`docs/details/59-feed-health.md`, absolute main-branch link), the same way as the BI row; words unchanged; pinned in `test_readme_layout.py`.
- [ ] Planner ruling (B), 2026-12-17, under the owner's delegation (the decision log does not show before and after): `web/src/app/log/log-entry.component.html` renders each of the entry's `figures` (already carried by `/v1/log`, `contract/log.json`) under the effect sentence, in the option's Effect-line form `<name>: <before> → <after>`, with the existing screen-reader "from X to Y" twin (extend the sibling that renders the option's Effect line; Rule 2). Red first: a component spec (and the log browser spec if one asserts the entry) fails before the template change; an entry with no figures shows no figure line. Then these texts are true as they stand and stay unchanged: `03-five-minutes-as-sam.md:9`, the trimmed tour's step 4, the decision-log.png alt text, `39-move-suppliers.md:29` (the log entry says what moved, with the value on order with unreliable suppliers before and after). No new public words (the Effect-line form exists).
- [ ] U-280 amendment (Planner, 2026-12-17): the decision-list.png alt text is, word for word: 'The decision list: the open decisions grouped by deadline under Today and This week, each with its deadline, money at risk and recommended option' (the shipped data as of December 11 has no Later group in the shot; the tour's step-1 sentence about "Later" stays). The decision-options.png and decision-log.png alt texts stay as approved.
- [ ] The three screenshots are committed by the lead at `docs/images/decision-list.png` (1280x730), `decision-options.png` (1280x1372), `decision-log.png` (1280x460), taken from candidate 2f5e8f59 on the gated demo (1280 px, guide hidden, en-US, Pacific time, light mode). decision-log.png is retaken by the Planner after this story lands (the figure lines); never edit or replace an image in this story.

### Review Findings

Code review 1, 2026-12-17: the full tier, with all four layers on `git diff -M b51fc5d7` plus QA's working tree. Rows: 45. Entries after grouping: high 1, medium 9, low 8, with 14 rejected.

Decision-needed (resolved by judgment under the unattended rules; Rule 15):
- [x] [Review][Decision] The log shows a confirmed job's and a minimum-days change's figure twice. Their effect sentence is built from the same lines (`Flow/Confirm.cls` EffectText, `Flow/MinimumDays.cls`), so "Expired stock: 8 lots → 1 lot." stands above the line "Expired stock: 8 lots → 1 lot". Approve entries are not doubled. A fix changes ruling B's rendering: `decision-pending` DW-839. Recommended: show figure lines only for an entry that names its decision.
- [x] [Review][Decision] `decision-log.png` shows no figure line, against its alt text, and nothing gates the Planner's retake before go-public: `decision-pending` DW-840 (`note=human=`).

Patch:
- [x] [Review][Patch] HIGH: QA's DW-838 edit changes moved text that a judge reads [docs/details/52-lots.md:9-11]. Reverted to the reviewed word-for-word text, together with QA's `check_lots_pointer` test. DW-838 stays open for the lead. QA's proposal is the Planner's veto question: add `With the account of a local install, the command is under "[The four tasks](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)" in the README.`, and change "Its `data` gives" to "The `data` of its answer gives".
- [x] [Review][Patch] MED: the task-check links in "The four tasks" were no longer checked against the routes [python/tests/test_readme_whole_entry.py:409]. `check_claims`' link loop now covers `07-four-tasks.md`, leaving fenced blocks out, with test_d mutants.
- [x] [Review][Patch] MED: `check_claims` accepted an unlinked quote of a moved section, because `headings()` reads the detail docs [test_readme_whole_entry.py:383]. It now reads the README parts' headings only, with a mutant.
- [x] [Review][Patch] MED (Rule 2): `LayoutTest` copied `WholeEntryTest`'s copy-and-mutant harness and `REPO` [python/tests/test_readme_layout.py]. Both classes now use the mixin `CopyAndMutant`.
- [x] [Review][Patch] MED (Rule 19, hermeticity): `check_waiver(ROOT)` read untracked local artifacts, such as `web/test-results/*/error-context.md` [test_readme_layout.py:92]. `SKIP` now leaves out test-results, playwright-report and release-tree, and files are read with `errors="replace"`.
- [x] [Review][Patch] LOW: stale comments and names: the comment on `fresh()` in `soft-goods-readme.test.sh`, the header of `release-tree.test.sh` (it named a screenshot case that it does not hold), the doc comment in `log-entry.component.ts` (which lines are muted), the name of `test_m`, and the `test_readme_required_parts` docstring (a missing detail doc raises).
- [x] [Review][Patch] LOW (Rule 14): literal U+2192 in `log-entry-figures.spec.ts`, now `→`.
- [x] [Review][Patch] LOW (Rule 19): neither `check_labels`' coverage of 07 nor `part()`'s fallback to `docs/details` was pinned. Added a test_f mutant on 07 and a test_a mutant that moves a part into `docs/details`.
- [x] [Review][Patch] LOW (Rule 19): mutation lines for AC 1's placed texts and for the BI-row link, under Verification.

Defer (Rule 15):
- [x] [Review][Defer] MED: the browser figure tests read entries that earlier serial tests make [web/browser/decision-log.spec.ts:390]. `escalated` DW-841: the fix risk is high, because the entries are one-shot between resets.
- [x] [Review][Defer] MED: the contract link targets a gitignored file that the release tree generates [docs/readme/30-api.md:12]. Occurrence on DW-36 (Story 30.5 publishes the release tree).
- [x] [Review][Defer] MED: "this README's figure" and "the README's figures" now point to figures on the task pages [03:10, 10-install.md:44, 06-tour.md:18]. `by-design` DW-842: the brief keeps 03 byte-identical, and the tour is U-280 text.
- [x] [Review][Defer] LOW: moved docs still refer to their old place in the README. 41-tested-on says "the two IPM steps above", and 52-lots' sample answer no longer names `PART001`. Occurrence on DW-838 (a change is a changed moved sentence).
- [x] [Review][Defer] LOW: the link-back lines open the README at its top. `by-design` DW-843: the spec fixes BACK's text.
- [x] [Review][Defer] LOW: the README no longer says that `./install.sh` starts Superset, with its second port and its Docker Hub and PyPI downloads. `by-design` DW-844: the brief moves the part, and no new text is allowed.
- [x] [Review][Defer] LOW (Rule 2): the log's figure lines repeat the option block's two-span markup. `wontfix-accepted` DW-845, with a `reopen_if`.

Rejected:
- low: the 07 curl block is not tied to Task 2. Its URL is the endpoint that the Task 2 bullet names, and the text is the veto text.
- low: the Approve sentence "stops taking changes until a reset" was dropped. The tour is the Planner-approved veto text, and the fix would be new public text.
- low: tour step 1 says "Later" while the screenshot does not show it. U-280's amendment keeps the sentence.
- low: the spec's records drift (the `deferred:` key, "Not run", "deferred 2"). The fix edits the spec under review.
- low: `check_four_tasks` and `heading()` raise when a doc is missing. The check fails loudly, so it is never falsely green.
- low: the bare `assert` in the short-today and move-suppliers helpers. Tests never run with `-O`.
- low: `check_links` accepts a target that is untracked. CI's clean checkout catches it, and the fix adds a git call.
- low: AC 2 pins the tour through its clauses rather than its whole text. Each enumerated clause has a mutation line, and a whole-text pin would be a second copy of the veto text.
- low: AC 3's word-for-word check has no test. The AC names `git diff -M` as its check, and this review ran it: 17 docs are word for word, 41 differs only in its link, and 52 differs only in its three moved items.
- low: ruling B's no-figure clause and its hidden twin have no mutation line of their own. Rule 19 asks for one per AC, and ruling B has three.
- low: `check_folded`'s "no comparison" strings are narrow. The exact pins of lines 40 and 42 catch the removed text.
- low: no red-first run for the fixtures of `web.test.sh` and `tier2/lots.test.sh`. They are red by construction: the PNG refusal is shown in `release-check.test.sh`, and the old path no longer exists.
- false: QA's changes are uncommitted. QA never commits; the lead's commit takes them.
- false: DW-837 and DW-838 read open. Adjudicating them is the lead's gate, not a code defect.

## Spec Change Log

- 2026-12-17, lead: added three tasks before implement: the Planner's ruling (B) that the decision log renders each entry's figures (so the texts claiming before-and-after are true); the U-280 amendment to the decision-list alt text; and the note that the three screenshots are committed (decision-log.png is retaken after this story).

- 2026-12-17, lead: U-280 answered keep (tour, alt texts and the other new text approved by the Planner on the owner's behalf), plus the offered option: the Community Idea row's 'Data feed health' links to its moved page (task added).

## Review Triage Log

### 2026-12-17 — Review pass
- verdicts: 26 findings (blind 9, edge 11, verification-gap 6; the rows below group duplicates) — high 0, medium 2, low 21, false 3, maybe-false 0
- findings:
  - `[low]` `reject` (blind) 41-tested-on says "this README" — the spec fixes the moved words and tested-on.test.sh pins them.
  - `[low]` `defer` (blind and edge) 52-lots "Its data"/"the whole command" after the command moved — recorded under `deferred:` (public text, the spec fixes the words).
  - `[low]` `reject` (blind) More detail grouping — the exact veto text.
  - `[low]` `reject` (blind) Superset not linked from 09/10 — new public text, no new claims allowed.
  - `[false]` `reject` (blind) lots.test.sh never run — the (once) line ran after the patches: all PASS.
  - `[low]` `reject` (blind, edge) PNG gate checks only the signature — the spec names the signature check; a size or IHDR check adds a branch.
  - `[low]` `reject` (blind, edge) browser-waiver negation and verbs — the rule is the spec's.
  - `[low]` `patch` (blind) spec Auto Run Result stale — rewritten at finalize.
  - `[low]` `patch` (blind) release-tree.sh header comment unwrapped — re-wrapped.
  - `[low]` `reject` (edge) --ref of an older ref without the PNGs fails — accepted in the spec's sequencing note; every candidate is built from a later ref.
  - `[low]` `reject` (edge) static-checks fence variants — a guard-adding fix for an unlikely doc shape.
  - `[low]` `reject` (edge, x2) link-scan variants and fenced links — the parts hold none; adds branches.
  - `[low]` `reject` (edge) handoff line numbers — pinned to the lines the spec names.
  - `[false]` `reject` (edge) 05 changes only the BI row — the U-280 AC adds the second link, by design.
  - `[low]` `reject` (edge, x2) SKIP list wording and "in this folder" — unchanged words by the spec.
  - `[medium]` `defer` (verification-gap) no Playwright assertion for the log figures — recorded under `deferred:`.
  - `[medium]` `patch` (verification-gap) test_a_moved_part... "without doc" half passed on a caught exception — now asserts FileNotFoundError.
  - `[low]` `patch` (verification-gap) missing mutation lines for (d), (f), (h) and the figure template — each mutation applied, seen red, restored; lines written.
  - `[low]` `reject` (verification-gap) mutant_move rows, fence languages, check_waiver tree walk — the mutants are mutation rows themselves; the others add guards.
  - `[low]` `reject` (verification-gap) lots.test.sh not run — it ran: all PASS.
  - Intent-alignment layer: no findings; its divergences (committed README.md is assembled from parts, links read the local tree, the log screenshot predates the figure lines and is retaken by the Planner) are stated in the spec.

## Design Notes

**ADs:**
- AD-23: the README is assembled from parts in name order, and every block CI runs carries a ci-run marker. The renames keep name order.
- AD-21: a figure lives only in `expected/`. Moved markers stay read by `ci/readme.py`.
- AD-2: no story edits `README.md`.
- AD-22: the install tier runs the README's blocks word for word.
- AD-24: the demo's restore, which the DW-789 line describes.

No AD Rule is contradicted. For the lead (Rule 20; stages never edit the spine): the Conventions row "README parts" and AD-2's table row "README text" still say only `docs/readme/`. Amend both to add "a part's detail page lives in `docs/details/NN-name.md`, linked from the README by an absolute link; `ci/readme.py` reads both folders".

**Integration ACs (Rule 1/2):** no service is introduced.
- Consumes: the install tier and `ci/rehearsal.py` read the ci-run blocks of the assembled README by name (matrix row 2), and `ci/readme.py` reads the moved markers (row 3).
- Consumed-by: Story 30.5 adds the release run id to `docs/details/41-tested-on.md`, places the IPM and Online Demo rows in `05`, and re-checks the links once the repository is public.

**Rule 2:** `test_readme_layout.py` extends `test_readme_whole_entry.py`'s helpers by import, and the PNG check extends `release-check.sh`. Nothing is copied.

**Ledger inbox (Rule 17):**
- DW-789: addressed by the tour's step 2 line (task 3).
- DW-827: addressed by task 12.
- DW-828: addressed by task 13. The sentence is narrowed rather than five lines added to `.env.example`: OCUDOCKET_STEPS, the FRESH settings and OCUDOCKET_DEMO are build and demo settings, not a reader's, and this keeps the shared-file edit to one line.
- DW-829: addressed by task 14.

**Exact new public texts (veto window; the lead sends them to the Planner).** The evidence for each claim is the part it comes from. The claims of the tour and the four tasks are carried over from today's `02-tour`, `01-tldr`, `51`, `52`, `53`, `58` and `09`, and the labels are catalog texts that `check_labels` verifies.

*Trimmed tour (veto text)*, `docs/readme/06-tour.md`, 442 words (from 634). The target was about 350. Pinned content sets the floor: the due-date sentence (U-263), six lead bullets that each say where they are seen, six numbered steps, and a demo and local link pair for each step.

```markdown
## A reviewer's three-minute tour

What OcuDocket does, and where to see it:

- Approve makes the real change in the product's data. If a write fails, OcuDocket puts back what it already changed (one limit is stated under "No Undo"). Step 3 approves a decision.
- Every decision is logged with its effect before and after, and it stands until a reset: there is no Undo. Step 4 opens the log.
- A decision that rests on the demand forecast says so and offers a "Cautious option". Step 2 opens one.
- The back-test of the arrival estimates is published: see the section "The back-test of the arrival estimates".
- An optional MCP server lets an MCP client read the list and approve a decision: see the section "MCP server".
- Five kinds of decisions sit on one list, grouped by deadline. Step 1 opens it.

The steps work on the online demo (press "Enter the demo") and on a local install (the account `sam`, the password `ocudocket`, and the port that `./install.sh` printed).

1. **The decision list.** Open https://demo.ocudocket.com/ocudocket/ (local: http://localhost:52773/ocudocket/): the open decisions sit under "Today", "This week" and "Later". When a part is short today, its decision is which of the lines due now ship whole and which wait: an order counts as due on the date the store requested, because OcuDocket takes the requested dates as the promise to the store and does not use the dataset's committed dates.
2. **One decision.** Open https://demo.ocudocket.com/ocudocket/#/decisions/stop-buying__all (local: http://localhost:52773/ocudocket/#/decisions/stop-buying__all), the decision the guide calls the largest. The main number of every decision opens the rows behind it: here "See the lines" opens the purchase order lines. The options include a "Cautious option", and the recommended option gives its reason. On the demo, if someone has already approved it, it is back once the list starts fresh (see "The online demo").
3. **Approve.** Press "Approve" on the recommended option and agree to the amount. The home view says "Done." with the value on order for the covered parts before and after, and the decision count shows "Changed".
4. **The decision log.** Open https://demo.ocudocket.com/ocudocket/#/log (local: http://localhost:52773/ocudocket/#/log): the approval is the newest entry, with its effect before and after.
5. **The four task checks.** With the guide on, each task check sets the README's figures beside the figures now and marks each row "Matches the README", "Changed since the last reset" or "Differs from the README". The section "The four tasks" links all four.
6. **Tableau.** On a local install with Tableau turned on, open `bi/tableau/OcuDocket.twb` in Tableau Desktop for the dashboard "Late shipments and the sales orders they hold up". See [Tableau](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/16-tableau.md).
```

DW-789 is decided as one line, for the demo only: "On the demo, if someone has already approved it, it is back once the list starts fresh (see "The online demo")."
- Why: on the shared demo, a juror can find the largest decision already approved. The restore puts back the saved copy, with every decision as it was (36-no-undo, 09-online-demo, the owner-fixed reset values).
- No number is given, because the tour's figure rule bans digits. The local case needs no line: `./reset.sh` is under "Reset", and a local tour starts fresh.

*Screenshots*, `docs/readme/02-screenshots.md` (the alt texts are veto text). The Planner takes each shot to match its alt text: the home view's list; the stop-buying decision with its options; the decision log after an approval.

```markdown
![The decision list: the open decisions grouped by deadline under Today and This week, each with its deadline, money at risk and recommended option](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/decision-list.png?raw=true)

![One decision: the money at risk, the deadline and the facts behind them, with its options and the recommended option's reason](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/decision-options.png?raw=true)

![The decision log: each approved decision with its effect before and after](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/images/decision-log.png?raw=true)
```

*The four tasks*, `docs/readme/07-four-tasks.md`. The last three paragraphs are moved from `52-lots.md` unchanged. The outer fence here has four backticks; the part itself holds the inner three-backtick `sh` fence.

````markdown
## The four tasks

With the guide on, each contest task has a task check under "The four tasks" on the home view, and each task has its own page with the figures it checks:

- **Task 1, the on-time KPI.** Each supplier's on-time share is a KPI of the product's KPI framework. Task check: "Supplier performance KPI", https://demo.ocudocket.com/ocudocket/#/supplier-kpi (local: http://localhost:52773/ocudocket/#/supplier-kpi). Page: [Task 1: the supplier performance KPI](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/51-on-time.md).
- **Task 2, the next-lot API.** `GET /ocudocket/api/v1/lots/next-expiring` answers with the lot of a part that expires next and can still ship. Task check: "Next-expiring lot API", https://demo.ocudocket.com/ocudocket/#/next-expiring-lot (local: http://localhost:52773/ocudocket/#/next-expiring-lot). Page: [Task 2: the next-expiring-lot API](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/52-lots.md).
- **Task 3, the humidity issue.** OcuDocket reads the weather forecast for the warehouse, and the product's own KPI raises one issue for each humid period: the storm warning. Task check: "Humidity alerts", https://demo.ocudocket.com/ocudocket/#/humidity-alerts (local: http://localhost:52773/ocudocket/#/humidity-alerts). Page: [Task 3, humidity alerts: the storm warning](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/53-humidity.md).
- **Task 4, the warehouse dashboard.** The warehouse KPIs, each defined over a cube, are tiles under the decision list. Task check: "Warehouse dashboard", https://demo.ocudocket.com/ocudocket/#/warehouse-dashboard (local: http://localhost:52773/ocudocket/#/warehouse-dashboard). Page: [Warehouse KPIs](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/58-warehouse-kpis.md).

This command asks for Candy Canes (12 ct), part `PART001`:

<!-- ci-run: api-next-expiring -->
```sh
curl -s -u sam:ocudocket "http://localhost:52773/ocudocket/api/v1/lots/next-expiring?part=PART001"
```

If `./install.sh` printed another port, use that port in the address.
````

*More detail*, `docs/readme/90-more-detail.md`. The link texts are the docs' own headings, and the group labels follow the brief's names.

```markdown
## More detail

Each of these sections has its own page.

The decision details:

- [Remove expired stock](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/37-remove-expired-stock.md)
- [Stop buying parts that are already covered](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/37-stop-buying.md)
- [Short today: pack the lines due now](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/38-short-today.md)
- [Move suppliers: move late-prone orders to the supplier most often on time](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/39-move-suppliers.md)
- [Order short parts: order what will run short](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/39-order-short-parts.md)

What the data supports:

- [What the data supports](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/50-what-the-data-supports.md)
- [Task 1: the supplier performance KPI](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/51-on-time.md)
- [Task 2: the next-expiring-lot API](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/52-lots.md)
- [Task 3, humidity alerts: the storm warning](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/53-humidity.md)
- [The pack-first list](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/54-pack-first.md)
- [The shipping rule decision](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/55-shipping-rule.md)
- [Chase overdue shipments](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/56-chase-overdue-shipments.md)
- [The storm warning's soft goods figure](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/56-soft-goods.md)
- [Warehouse KPIs](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/58-warehouse-kpis.md)
- [Data feed health](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/59-feed-health.md)
- [Shippable stock](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/60-shippable-stock.md)

Superset, Tableau and where the install was tested:

- [Superset](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/15-superset.md)
- [Tableau](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/16-tableau.md)
- [Tested on](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/41-tested-on.md)
```

*Link-back line* (`BACK`), the third line of each moved doc: `[Back to the README](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)`

*Bonus Table BI row* (owner-approved; this changes only how the existing pointer is written). `(see "Tableau")` becomes `(see "[Tableau](https://github.com/jbrandtmse/OcuDocket/blob/main/docs/details/16-tableau.md)")`. On GitHub the row still reads `see "Tableau"`; only the word Tableau becomes a link.

The "Implement an InterSystems Community Idea" row is kept word for word and not linked. It opens with "Data feed health", the health view's name, and that section now lives in `docs/details/59-feed-health.md`, which "More detail" lists. Owner option (veto): link it the same way as the BI row (recommended, since the rendered words stay the same). The brief authorizes only the BI row, so the plan does not.

*DW-828*, `10-install.md:23`: `` `.env.example` lists these values and more that you can set. `` This is true because `.env.example` lines 3-6 hold the four values of the block above it, and lines 7-22 add more.

*DW-829*, `docs/handoff/ocudocket-bmad-handoff.md`. Line 40 becomes:

> **What it builds on:** the product's own core, by its documentation, is what happens after a problem is found: analysis, options, a recommendation, a human decision, an action. OcuDocket builds that part, using the product's own issue records and issue workflow, on top of all four tasks.

Line 42 becomes:

> Update 2026-11-28: plan for strong decisions: real numbers from the dataset, an action that visibly changes the data, and plain statements of what the data cannot show.

*DW-827*, `.env.example:15`: see task 12. It now matches the owner-approved BI row (U-278).

**Changed checks (none removed).** Each change is forced by the brief's moves or its tour wording:
- `check_limit`'s tour clause is inverted, because the AC replaces the tour's limit sentence with the pointer to "No Undo".
- `check_assembled_wording` reads the assembled README plus `docs/details`. Its "one row changed" count goes from 2 to 1 (the tour no longer states it); the other counts are unchanged.
- `LEAD_KEYS[0]` is rekeyed.
- `check_assembled` expects the second section to be "Five minutes as Sam".
- `check_order` uses the new parts.
- In `tested-on.test.sh`, "41 sorts between 40-ipm and 45-mcp" becomes "41 is in docs/details and not in docs/readme".
- In `tableau-files.test.sh`, "the Tableau part follows Superset in the assembled README" becomes "the README has no Tableau part, and the More detail list and Bonus row link it".
- In `test_readme_required_parts`, a moved required part is satisfied by its detail doc together with its More detail link.

The brief counts 11 tests that read parts. The inventory finds 34 test files: 21 under `python/tests` and 13 under `ci/`, all listed in the Code Map.

**Decided in-stage:**
- The order is read positionally from the brief. Its item 5 order (40 before 20, 12 last) only makes sense that way, so the tour follows the Bonus Table, and the screenshots sit right under the TL;DR as stated. "More detail" goes last, which keeps the listed order unbroken.
- Name order is kept by three renames (02 to 06, 40 to 11, 12 to 80) rather than an order manifest, which would amend AD-23.
- There is one file per moved part, with the same name under `docs/details/`. The four tasks and "More detail" then link straight to each page, the tests follow by path alone, and word-for-word holds per file under `git diff -M`.
- Heading levels stay unchanged in the moved docs, which have fewer edits and fewer test changes. GitHub renders a page that starts at `##`.
- The link prefix for images is the same constant plus `?raw=true`. That GitHub redirects such a URL to the raw file, and a folder's `blob/` URL to its tree view, is an inference that the brief's post-public link check confirms.
- The moved `52-lots` block takes its lead-in sentence and port line with it, so that both texts still read whole.
- The refusal is in `ci/release-check.sh` rather than `release-tree.sh`. `release-tree.sh` already runs it on every full tree, and it has a fixture test.
- The README's word count gets a 5,000-word ceiling: the brief's "about 4,500" with room for Story 30.5's two rows and run id.
- (Implement stage) The Community Idea row is linked as the BI row is, with the quotes outside the link: `"[Data feed health](...59-feed-health.md)" implements the idea`. `PLACED_ROWS` holds both linked rows, because its words are compared whole.
- (Implement stage) `check_labels` leaves fenced blocks out before it reads quoted phrases, since `07-four-tasks.md` holds the curl command in a block. `first_paragraph` in `test_readme_required_parts.py` skips the link-back line of a detail doc.
- (Implement stage) `short-today` and `move-suppliers` pin line and paragraph numbers of their part; their `readme()` helpers drop the link-back line and its blank line (after asserting both), so the pins still read the part as it was. `tableau-files.test.sh`'s host rule leaves out the link-back line, whose host is github.com.
- (Implement stage) `test_readme_layout.py` writes the part id of the next-expiring command in two pieces, because `test_reference_figures` reads a whole `PART001` in a test source as a stated figure. `ci/static-checks.sh` also lists `docs/details` among the paths of the spine's source tree.
- (Implement stage, task 15) The decision log's figure lines reuse the catalog keys `decision-detail.effect.shown` and `decision-detail.effect.spoken` of the option's Effect line, so no catalog text is new. The lines stand in `div.figures` between `.effect` and `.by` and are muted like them.

**For the lead:**
- **Sequencing:** commit the three PNGs before dispatching the implement stage. This story changes no screen, so the Planner can take them from a candidate of today's head. From the moment `release-check.sh`'s refusal lands until the PNGs are committed, every full release-tree build fails: `ci/stack.sh up`, `demo/deploy.sh`, `ci/tier3/*`, ci.yml and Story 30.4's candidate stacks. If the PNGs are not there when the implement stage runs:
  - it still lands every task;
  - image test (e) stays red, which is recorded;
  - the install-tier run uses the tree that `release-tree.sh` leaves when release-check stops it at the three image FAIL lines (the tree is otherwise complete);
  - `ci/tier2/lots.test.sh` waits for the PNGs, and the stage reports it as not run.
- After committing the PNGs, run `cd python && python3 -B -m unittest tests.test_readme_layout` and `bash ci/tests/release-check.test.sh`.
- The spine rows above.
- The ETA impact on the 30.5 go is about one implement cycle (inference: 34 test files, mostly path edits).

**Footprint (paths outside earlier Epic 30 stories):**
- `.env.example`: a shared file, edited only at line 15 because the lead's prompt names DW-827.
- `docs/handoff/ocudocket-bmad-handoff.md`.
- `ci/release-check.sh` and `ci/tests/release-check.test.sh`.
- `ci/tests/web.test.sh`.
- `ci/tier2/lots.test.sh`.
- `ci/tests/tableau-files.test.sh` and `ci/tests/superset-report.test.sh` (test files only; the Tableau and Superset sources are untouched).
- No held file.

## Verification

`S=<tmp>/claude-501/s/521833193175/scratchpad`. Every file a command makes starts with `e30-1919`. Run Python unit tests from `python/` as `python3 -B -m unittest ...` (without `-I`: Story 30.18 found that `-I` drops `tests` from the path). Never `rm` a computed path.

**Commands:**
- `cd python && python3 -B -m unittest tests.test_readme_layout tests.test_readme_whole_entry tests.test_readme_required_parts tests.test_readme_lots tests.test_readme_lots_calendar_ends tests.test_not_ready_text tests.test_second_dataset_claim tests.test_readme_second_dataset` (loop). Expected: OK, except `test_readme_layout`'s image test until the PNGs land. Red first: the new file is run before any move.
- `python3 ci/readme.py check` (loop). Expected: PASS, with the same figure and definition counts as before the move (record both).
- `bash ci/tests/wording-readme.test.sh`, `bash ci/tests/readme.test.sh`, `bash ci/tests/release-tree.test.sh`, `bash ci/tests/tested-on.test.sh`, `bash ci/tests/release-check.test.sh` (loop, one per call). Expected: all PASS.
- `bash ci/tests/tableau-files.test.sh`, `bash ci/tests/superset-report.test.sh`, `bash ci/tests/shippable-readme.test.sh`, `bash ci/tests/soft-goods-readme.test.sh`, `bash ci/tests/warehouse-readme.test.sh`, `bash ci/tests/static-checks.test.sh`, `bash ci/tests/weather-defaults.test.sh`, `bash ci/tests/superset-files.test.sh` (loop, one per call). Expected: all PASS.
- `bash ci/tests/web.test.sh` (once). Expected: PASS.
- Tier 1 (once): `bash ci/tests/python-unit.test.sh > $S/e30-1919-py.log 2>&1; grep -E 'FAIL:|ERROR:' $S/e30-1919-py.log`. Expected: nothing, or only `test_readme_layout`'s image test before the PNGs land.
- `bash ci/static-checks.sh` (once). Expected: every line PASS.
- The word count (once): `wc -w` on the README of a scratch join. Build it the way `release-tree.test.sh` r2 does: a temp repository holding `ci/release-tree.sh` and `docs/readme/*.md`, with `release-tree.sh` run on its tree. Expected: at most 5,000 (planned about 4,590). Record the value.
- The install-tier run (once, ONE throwaway stack, after `docker compose ls -a | grep ocd-epic-30` shows nothing):
  1. `tree=$(GIT_INDEX_FILE=$S/e30-1919-index sh -c 'git read-tree HEAD && git add -A && git write-tree')`
  2. `TMPDIR=$S bash ci/release-tree.sh $S/e30-1919-tree --ref $tree > $S/e30-1919-tree.log 2>&1; echo rc=$?`
  3. `TMPDIR=$S OCD_STACK_ROOT=$S OCD_REHEARSAL_STEPS="0 1 2a health-view 3 soft-goods back-test" OCD_REHEARSAL_RECORD=$S/e30-1919-rehearsal.json bash ci/install-tier.sh --tree $S/e30-1919-tree --rehearsal docker --down > $S/e30-1919-rehearsal.log 2>&1; echo rc=$?`

  Expected: PASS rows for the install, the `Open:` address, api-next-expiring giving task check 2's lot, api-decision and reset. A browser-row failure caused by a missing local Playwright or Chromium is recorded as environment, not waived silently. The README project is gone afterward (`--down`). It runs past 180 s: wait for the completion notice.
- `TMPDIR=$S OCD_STACK_ROOT=$S bash ci/tier2/lots.test.sh > $S/e30-1919-lots.log 2>&1; echo rc=$?` (once, after the install-tier run is down, and only with the PNGs committed). Expected: every row PASS, including (b), the README command from `07-four-tasks.md` with its sentence found in `docs/details/52-lots.md`.

**Shared surfaces:** the README part list and order; the ci-run block set; the folders `ci/readme.py` scans and the folder names in its output lines; release-check's FAIL lines and counts (the fixtures in `release-check.test.sh`, `web.test.sh` and `release-tree.test.sh`); `PLACED_ROWS`' BI row; `LEAD_KEYS`; and the counts in `check_assembled_wording`. Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19), one per AC.** Restore each with `cp` from a scratchpad copy, and confirm that `git status --short` is unchanged.
- Order: rename `06-tour.md` to `08-tour.md`, and `test_readme_layout` (a) goes red. Word count: append 600 words to `09-online-demo.md`, and (i) goes red.
- Tour: insert "all or nothing" into the first bullet, and `check_public` goes red. Drop the put-back sentence, and `check_limit` goes red.
- Moves: delete one link-back line, and (b) goes red. Change one figure in `docs/details/58-warehouse-kpis.md`, and `python3 ci/readme.py check` FAILs, naming `docs/details/58-warehouse-kpis.md`.
- Links: make `41`'s link relative again, and (c) goes red.
- Images: drop one PNG from the `release-check.test.sh` fixture, and `release-check.sh` FAILs, naming it.
- ci-run: delete the block from `07-four-tasks.md`, and (g) goes red. Add a fenced sh block to `docs/details/16-tableau.md`, and `static-checks.sh` goes red.
- Folded items: revert `.env.example:15`, the DW-828 sentence or a handoff line, and (k) goes red. Append "OcuDocket was checked in Safari." to `docs/details/41-tested-on.md`, and (j) goes red.

### Implementation record (2026-12-16)

`wc -w` of the README assembled by `ci/release-tree.sh` from today's parts (a scratch repository as in `release-tree.test.sh` r2): **4,591** words (from 13,115), 17 ci-run markers, sections in the order TL;DR, Five minutes as Sam, Why I built this, Bonus Table, the tour, The four tasks, and so on to More detail. `python3 ci/readme.py check` with every step on (a scratch root): `PASS readme: 195 figures and 47 definitions match` (0 skipped), the same counts as at HEAD before the move (`readme.test.sh`'s whole-README row gives the same line on both trees). On the default root it reads 242 skipped markers before and after.

Results (all after the change; the PNGs were already committed, so image test (e) is green):
- `python3 -B -m unittest tests.test_readme_layout`: 12 tests OK. `bash ci/tests/python-unit.test.sh`: `PASS python/ unit tests pass on Python 3.12 (2097 tests)`.
- `readme.test.sh`, `release-check.test.sh` (34 PASS), `release-tree.test.sh`, `tested-on.test.sh`, `wording-readme.test.sh` (97 PASS), `tableau-files.test.sh`, `superset-report.test.sh`, `shippable-readme.test.sh`, `soft-goods-readme.test.sh`, `warehouse-readme.test.sh`, `static-checks.test.sh` (105 PASS), `weather-defaults.test.sh`, `superset-files.test.sh` and `web.test.sh` (34 PASS): all rc 0, no FAIL line. `bash ci/static-checks.sh`: 47 PASS, no FAIL.
- Web: `npx ng test --watch=false --include='src/app/log/*.spec.ts'`: 7 files, 79 tests OK (and `src/app/decisions/pack-list-hand-off.spec.ts`, 2 tests, which also renders the entry); `npm run lint` OK.
- Not run, as the lead's prompt directs: the install-tier run (steps 1-3 of the command list) and `ci/tier2/lots.test.sh`. `ci/tier2/lots.test.sh` was edited and passes `bash -n`; its block now comes from `docs/readme/07-four-tasks.md` and its sentence is grepped in `docs/details/52-lots.md`. No stack was started.

red-first (each run before the change that fixes it; logs in the scratchpad, `e30-1919-*`):
- red-first: `test_readme_layout`, run before any move: 6 failures and 5 errors of 12 (a, b, c, d, f, g, h, i, j, k and the bonus-row test red; only (e) green, as the PNGs were committed).
- red-first: `readme.test.sh` with the retargeted fixture and the new `docs/details` mutant, before the `ci/readme.py` change: 15 FAIL rows (the mutant reads rc 0 with no FAIL, "0 figures"). After: all PASS.
- red-first: `release-check.test.sh` with four new mutants and a three-screenshot row, before the script change: 5 FAIL rows (the mutants pass wrongly: "release-check: ok"). `release-tree.test.sh` r5 (fixture without PNGs) failed with the new refusal until its fixture made them.
- red-first: `static-checks.test.sh` with the three `docs/details` mutants and the `11-ipm.md` retarget, before the script change: every mutant row and the unchanged-copy row FAIL (the old script reads `40-ipm.md`). After: 105 PASS.
- red-first: the 20 Python test files that read a moved or renamed part, run before their path edits: 115 errors and 1 failure (`test_readme_*`, `test_not_ready_text`, `test_second_dataset_claim`, `test_reference_figures`, ...). `test_readme_whole_entry`, `test_readme_required_parts`, `test_readme_lots` (and the others) as they were at HEAD, run against the new tree: 5 failures and 77 errors of 70 tests.
- red-first: the old `tested-on`, `tableau-files`, `shippable-readme`, `soft-goods-readme`, `warehouse-readme`, `wording-readme` and `superset-report` tests, at HEAD, run against the new tree: each rc 1 (23, 1, 1, 1, 1, 30 and 1 FAIL rows).
- red-first: `web/src/app/log/log-entry-figures.spec.ts`, before the template change: 4 of 5 fail (the entry with no figures passes: it shows none). `decision-log.spec.ts`'s children-order test failed on the first entry's figure line until it was changed to expect `figures` where an entry has any.
- `web.test.sh`'s `rel_tree` fixture needs the three PNGs only because `release-check.sh` now refuses a tree without them (red-by-construction: the same refusal is shown by `release-check.test.sh`'s mutants).

mutation: (real tree, one change at a time, restored with `cp`, `git status --short` equal before and after; script `e30-1919-mut.py`)
- mutation: `06-tour.md` renamed `08-tour.md`: layout (a) red ("part 6 is 07-four-tasks.md, not 06-tour.md").
- mutation: 600 words appended to `09-online-demo.md`: layout (i) red ("5191 words, more than 5000").
- mutation: "all or nothing" in the tour's first bullet: `check_public` red. Put-back sentence dropped: `check_limit` red.
- mutation: link-back line deleted from `51-on-time.md`: layout (b) red. One figure changed in `docs/details/58-warehouse-kpis.md` (5,091 to 5,092, in a scratch root with every step on): `ci/readme.py check` FAIL, naming `docs/details/58-warehouse-kpis.md:19` and `:23`.
- mutation: `41-tested-on.md`'s link made relative: layout (c) red.
- mutation: a PNG dropped or not a PNG in `release-check.test.sh`'s fixture: `FAIL docs/images/decision-log.png is missing` / `... is not a PNG`, exactly one FAIL line each.
- mutation: the `api-next-expiring` marker removed from `07-four-tasks.md`: layout (g) red. A fenced sh block added to `docs/details/16-tableau.md` (and an absolute path, and a ci-run marker, in `static-checks.test.sh`'s mutants): `static-checks.sh` FAIL naming the doc.
- mutation: `.env.example:15`, the DW-828 sentence, handoff line 40 each reverted: layout (k) red. "OcuDocket was checked in Safari." appended to `41-tested-on.md`: layout (j) red (a negated sentence passes). The Data feed health link removed: the bonus-links test red.
- mutation: the decision-list alt text changed ("This week" to "Next week") in `02-screenshots.md`: layout (d) red. A link text changed in `07-four-tasks.md` ("Task 2: the next-expiring-lot API" to "Task 2 API"): layout (f) red. The `37-stop-buying.md` link deleted from `90-more-detail.md`: layout (h) red.
- mutation: `log-entry.component.html`'s figure line given the `decision-detail.effect.spoken` key where it shows `decision-detail.effect.shown`: `log-entry-figures.spec.ts` red (2 of 5 fail). Restored with `cp`; the diff stat is unchanged.
- review patch: `test_a_moved_part_needs_its_more_detail_link_and_its_doc` asserts that a missing detail doc raises `FileNotFoundError` (the check fails loudly) instead of catching it and asserting on a made-up finding.

### QA record (2026-12-17)

- (QA) `web/browser/decision-log.spec.ts` (DW-837): two tests (light and dark), "a log entry shows its figure line ... under the effect, with its screen-reader twin, and an entry with no figure shows none". For each entry: one `.figures .figure .shown` line per served figure as `<name>: <before> → <after>`, the `.spoken` twin as `<name>: from <before> to <after>`, and no `.figures` for an entry with none; for the first entry with figures: the line stands under `.effect` and above `.by`, the shown line is on screen, the twin's box is at most 2 px wide (spoken.css applied), and the ink equals the effect's and differs from the option's.
- (QA) `python/tests/test_readme_layout.py` `test_qa_the_lots_page_says_where_its_command_is` (DW-838): 52-lots.md says where the command is, no longer says "Its `data` gives", and 07-four-tasks.md holds the command.
- Run on ONE throwaway stack (`ci/stack.sh up --name e30q --from` the implement stage's release tree, staged as `ci/install-tier/log.sh` stages it, `OcuDocket.Test.Tier3.Flow.ApproveFlowTest.Stage(3, 1)`), then taken down. Green: 17 of 17 tests of the spec pass. Red first: the tree's `web/dist` replaced (in the stack's `/durable/iris/mgr/ocudocket/web`) by a build whose template has no figure block: test 7 fails (`toHaveText` on the shown lines: expected the figure lines, received none), 6 pass before it.
- The staged test decisions serve no figure (the Approve of `zz-test-decision__zz-t02` states only "Cancel half of the lines"), so the figure lines are read on the two entries that do: the Confirm of the test job ("Expired stock: 8 lots → 1 lot") and the Settings change (two figures). The spec also asserts the Approve entry serves none and shows none.

mutation: `log-entry.component.html` built without the `@if (entry().figures.length > 0)` block (DW-837 template) → `decision-log.spec.ts` test 7 red (6 earlier tests pass, 10 not run).
mutation: `log-entry.component.css` built without `.figures` in the muted selector → `decision-log.spec.ts` test 7 red ("the figure lines are muted as the effect is": rgb(68, 87, 110) expected, rgb(16, 40, 64) received); the jsdom specs cannot see this.
(Void since code review 1: QA's DW-838 text and its test `test_qa_the_lots_page_says_where_its_command_is` were reverted, so its three mutation lines no longer apply.)
(Each build mutation was made in the checkout, built to a scratchpad folder and restored with `cp`; `git status --short` shows only the three QA files.)

### Code review record (2026-12-17)

- The HIGH finding: `docs/details/52-lots.md` and `python/tests/test_readme_layout.py` were restored to HEAD (`git checkout --`), so 52-lots is word for word again apart from its three moved items. QA's copies are in the scratchpad, `e30-cr-30-19-qa-*`.
- red-first: the new test_d mutants of `check_claims` ran against the old code (detail headings known, link loop over `SAM_PARTS` only). A bare quote of "Warehouse KPIs" in the tour went undetected ("the mutant is not found by check_claims"), and so did the 07 link changed to `#/humidity-alertz` (line 825). Both are red on the new code. The test_f mutant on 07, with 07 taken out of `check_labels`' loop, also went undetected (line 865).
- mutation: `04-why-i-built-this.md` "stated rules" changed to "fixed rules" → `test_b_the_placed_texts_are_the_owner_approved_words` red ("the four paragraphs differ from the owner-approved text"). This covers AC 1's placed texts: `check_placed` pins 01, 04 and 05.
- mutation: the BI row's link put back to `(see "Tableau")` in `05-bonus-table.md` → `test_the_bonus_rows_link_their_moved_docs` red ("the BI row does not link Tableau"). Both mutations were restored with `cp`; `git status --short` was the same before and after.
- mutation: `07-four-tasks.md` moved into `docs/details` (a test_a mutant) → `check_order` red ("07-four-tasks.md"), although `part()` still finds the file.
- F-14, after the last patch:
  - tier 1: `PASS python/ unit tests pass on Python 3.12 (2097 tests)`, with no FAIL: or ERROR: line.
  - `bash ci/static-checks.sh`: 47 PASS, no FAIL.
  - `python3 ci/readme.py check`: PASS (242 skipped on the default root, as before).
  - Shell tests, all rc 0: `wording-readme.test.sh` 97 PASS, `readme.test.sh` 65 PASS, `soft-goods-readme.test.sh` 22 PASS, `release-tree.test.sh` 24 PASS, and `static-checks.test.sh`, run once and last, 105 PASS with 0 FAIL.
  - The eight README Python modules: 87 tests OK.
  - `ng test` on `log-entry-figures.spec.ts`: 5 OK; `npm run lint`: OK.
  - No stack was started.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The README is assembled to 4,591 words (from 13,115) from the brief's order: the three new screenshots, the trimmed tour, "The four tasks" and "More detail" are new parts; 19 parts moved by `git mv` into `docs/details/` with the link-back line; the three renames keep name order; every link is absolute under the main branch. `ci/readme.py` reads `docs/details`, `ci/release-check.sh` refuses missing or non-PNG screenshots, `ci/static-checks.sh` guards `docs/details`, and about 40 tests follow the new paths. The Community Idea row links "Data feed health". The decision log renders each entry's figures under the effect sentence (Planner ruling B). DW-827, DW-828 and DW-829 are folded in.

**Files.** `docs/readme/` (new 02-screenshots, 06-tour, 07-four-tasks, 90-more-detail; renamed 11-ipm and 80-second-dataset; 05, 10 and 30 edited), `docs/details/` (19 moved docs), `docs/handoff/ocudocket-bmad-handoff.md`, `.env.example`, `ci/` scripts and tests, `ci/tier2/lots.test.sh`, `python/tests/` (new `test_readme_layout.py` and path edits), `web/src/app/log/log-entry.component.*`, `log-entry-figures.spec.ts`, `decision-log.spec.ts`.

**Review.** 26 findings from the layers: patches applied 3 (the weak "without doc" half of a required-parts test, the release-tree.sh header comment, the missing mutation lines), deferred 2 (the log figures' Playwright assertions, the 52-lots wording), the rest rejected with their reasons in the Review Triage Log. Patched counts by verdict: high 0, medium 1, low 2. `followup_review_recommended: false`.

**Verification.** Loop lines green after the last patch: the eight Python test modules (87 tests), `ci/readme.py check` (195 figures and 47 definitions with every step on, equal to HEAD), and the shell tests wording-readme, readme, release-tree, tested-on, release-check, tableau-files, superset-report, shippable-readme, soft-goods-readme, warehouse-readme, weather-defaults and superset-files. Once lines: `web.test.sh` PASS; tier 1 PASS (2,097 tests); `ci/static-checks.sh` 47 PASS; README word count 4,591; install-tier run on one throwaway stack: all PASS rows (install, api-next-expiring, api-decision, task checks 1 to 4, guide-route-clean, reset), stack down; `ci/tier2/lots.test.sh` 24 PASS, lots_fails=0 (run on a throwaway stack with the tier.sh environment set by hand, since the script refuses to run without it; stack down); `ci/tests/static-checks.test.sh` 105 PASS, 0 FAIL.

**Residual risks.** The log screenshot predates the figure lines (the Planner retakes it). The link targets resolve on GitHub only after the repository is public (Story 30.5). The spine's README-parts rows need the `docs/details/` amendment (lead). `git diff -M` shows the tour as a delete plus an add (under 50% similar); the other 21 moves are renames.

## Decisions

- (QA, DW-838, veto text) `docs/details/52-lots.md` gains one paragraph after the demo-account sentence: `With the account of a local install, the command is under "[The four tasks](https://github.com/jbrandtmse/OcuDocket/blob/main/README.md)" in the README.` and "Its `data` gives" becomes "The `data` of its answer gives". The demo-account sentence stays word for word (it is true of task check 2 on the screen, and `test_readme_lots` pins it). Evidence: the command is in `docs/readme/07-four-tasks.md` (the README section "The four tasks"), and the local account in it is `sam`; the link is absolute like the others and `README.md` is a path the release tree generates.
- (QA, DW-837) The figure lines are read in the browser on the Confirm and Settings entries, because the staged test decisions serve none; the deferred item is closed.

## Known limit (added 2026-12-17 by the lead)

DW-841, accepted by the Contest Planner under the owner's delegation: the decision log's figure-line browser test in `web/browser/decision-log.spec.ts` depends on earlier tests in the same file, because the log entries it reads can be made only once between resets. No change before the release.
