---
title: "Restore the second dataset's reviewed expected answers and its figure comparison"
type: 'feature'
created: '2026-12-13'
status: 'done'
baseline_revision: '8cc56c2ccd80dd49faea550868a0fb1ae8390c22'
baseline_commit: '19d474499284474ccd3585a738e56f409c9b5246'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-21-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** The owner reversed U-238 (2026-12-13), which restores the full FR-39 scope and AD-21 check (c): "the second dataset's figures are compared with its files under `expected/`, which a person has reviewed once (S-7)". `data/second` has no `expected/` files today. So nothing reproduces its figures, the two readers are not compared on it, and the install of `second` prints the skip line instead of comparing.

**Approach:** The rules core works the figures over `data/second`'s CSV files (seed 1, as-of 2026-12-11) at the declared default settings. A committed test helper writes them to `expected/second/2026-12-11/<owner>.json`, one file per owner the install compares, and writes a one-page review sheet from those files. Tier 1 tests reproduce every figure exactly, run the agreement check on this dataset, pin the files' bytes (S-7) and scan for any other statement of them. The `--second` install-tier case changes from the skip line to the `CHECK` lines and adds the in-instance agreement check. The figure-comparison product code (`Figures.cls`, `ocudocket_io.expected`) does not change.

## Boundaries & Constraints

**Always:**
- The files are written only by `python/tests/second_expected.py`, from the rules core over `data/second`. They are never typed by hand and never adjusted to fit a test. Each file has the supplied files' form: `json.dumps({"figures": ...}, indent=2) + "\n"`, ASCII, LF, names in worked order.
- Owners. These ten get a file: the seven plug-ins with a figures function that the scan lists for the `--second` steps `0 1 2a second-dataset 3` (move-suppliers, order-short-parts, pack-first-list, remove-expired-stock, shipping-rule, short-today, stop-buying), each with its `figures()` output in full, and the three engine owners of those steps:
  - `step-1-engine` holds `ocudocket.engine.figures.figures()` in full, with no next-expiring case.
  - `step-3-engine` holds `figures_3.worked()` in full.
  - `step-2a-engine` holds the step 2a need and supply figures whose name has no part-uid segment and no date segment (measured: 26 figures), and no decision-order case.
  - Measured on the planning host: 198 figures in all (10+9+13+28+1+20+6+74+26+11).
- The context is `{"dataset": "second", "asOf": <manifest snapshotDate>, "horizon": <manifest horizon>, "settings": {"minimum-days": "21"}}`, which is the declared default, as `test_second_dataset.RulesCore` uses it.
- Check (c) is exact: `expected.same`, never `expected.check`'s allowance of 1. A failure names `<owner>/<name>` and the file.
- Public text: until the lead records the owner's review, no text says the second dataset's figures are checked or reviewed. `NoClaim` (DW-706) stays as it is. The README part changes only its two sentences about "no `expected/`" and the skip line. New test and helper text must not match `NoClaim`'s pattern either: "second" or "generated" dataset together with "checked" or "reviewed" on one line.
- Held files are read-only. The one held edit this story needs is the grant under Design Notes.

**Never:**
- Edit `expected/supplied/**`, `data/**`, `release/steps`, `src/OcuDocket/Rules/**`, `src/OcuDocket/Ops/Figures.cls`, `python/ocudocket/**` or `python/ocudocket_io/**`. Never touch the task checks (they still compare only on supplied, `Marks.Compared`), the plug-in steps (DW-719), the demo host (DW-724) or the Tableau paths.
- Record or fake the owner's review. The lead records it in this spec after the owner answers. Regenerating the files after the review needs a new review.
- Run two throwaway stacks at once.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Install of `second` (`--second` case, steps `1 2a second-dataset 3`) | release tree with `expected/second/2026-12-11/` | After the 17 row-count lines, the terminal shows one figure line per figure of the 10 files: owners sorted, then file order, without the `CHECK ` prefix. The log holds the same lines with `CHECK `. There is no skip line in either. | A differing figure stops the install with `DifferDetail`, so the case FAILs |
| Install of `second` with the shipped steps (`0`) | no owner of step 0 has a file | No figure line and no skip line (the folder exists) | none |
| Generated dataset with no folder for its as-of date | `zz-skip-generated` manifest copy | `SkipLine` still gives the `SKIP` line. A held instance with step 1 on is still stopped with `NoFiguresDetail`. | unchanged |
| The rules core changes a figure (for example, at the Epic 26 merge) | the committed files | The check (c) test names the first `<owner>/<name>` and its file. The owner-set test names a new owner that has figures but no file. | Regenerate only with a new review (S-7) |
| A figure of `second` is stated in source, contract or README text | a line in `python/`, `src/OcuDocket/`, `contract/` or `docs/readme/` | The scan names `<file>:<line>: <token>` | A catalog id (`PART`/`PROD`/`SUP-`) and a date are never watched |

</intent-contract>

## Code Map

- `python/ocudocket_io/expected.py` -- `read`, `same`, `owners`, `engine_owner`, `compare_steps` (the install's comparison) and `ENGINES` (step 1, 2a and 3 modules, each with an `OWNER`). Reuse all of these; do not edit.
- `python/ocudocket_io/agreement.py` -- `differences(dataset_folder, files_folder, expected_folder, dataset, query)`. For each engine with a file under `expected/<dataset>/<date>/` it compares every worked figure over both readers, including all 3438 step 2a figures, not only the file's names. Reuse it; do not edit.
- `python/ocudocket/plugins.py` -- `scan(steps)` and `figures(listed, tables, context)`. Measured: on supplied, `figures()` equals every plug-in file exactly, which is how those files were made.
- `python/ocudocket/engine/figures.py:86` (`figures`), `:123` (`worked`, cases from `given`), `figures_2a.py:190` (`worked`: all need and supply figures once any `need.`/`supply.` name is given; decision order only from `decision-order.as-of`), `figures_3.py:62` (`worked`, which ignores `given`).
- `python/tests/test_reference_figures.py:226` -- `stated_figures(root, folder, examples, used)`. It is hard-wired to `supplied`, `DATES`, seven owners and the tops `python`, `src/OcuDocket` and `contract`. This is the sibling to extend.
- `python/tests/test_agreement.py` and `python/tests/fake_instance.py` -- `inverted_query(csv_read)`, the tier 1 tables reader.
- `python/tests/dataset_cache.py` -- the sibling of a tests helper module, for the new `second_expected.py`.
- `python/tests/test_second_dataset.py:106` -- `NoExpected` asserts that `expected/second` does not exist, so it changes. `:175` `CLAIM` and `:180` `NoClaim` hold the pattern; keep it unchanged. `:215` has the `RulesCore` context.
- `python/tests/test_readme_second_dataset.py:88` -- the skip-line test, which changes.
- `docs/readme/12-second-dataset.md:3` and `:15-19` -- the "no `expected/`" sentence and the skip-line paragraph with its `text` block.
- `ci/readme.py:195` -- `loaded_figures` walks every dataset under `expected/`. Measured: with second's files and all steps on, `need.open-orders.baskets` (an HTTP-code-sized number) equals "401" in `docs/readme/52-lots.md:23` and in two `Lots.cls` catalog entries. That turns 8 python readme tests red (`test_readme_{stop_buying,short_today,order_short_parts,move_suppliers,pack_first}`, `test_remove_expired_stock`, `test_shipping_rule_readme`). Restricting the walk to `supplied` turns them green (measured).
- `src/OcuDocket/Ops/Figures.cls:81` `CompareFigures` and `:117` `SkipLine`. Confirmed: skip only when nothing was compared, the dataset is generated (`dataset_fetch.generated`), and `expected/<id>/<asOf>/` does not exist. Read only; no change.
- `src/OcuDocket/Api/Marks.cls:9` -- `Compared` gates the task checks on the default dataset and date, so the files change nothing there.
- `src/OcuDocket/Test/Ops/FigureSkipTest.cls` -- Epic 21's own (21.4). `TestTheSecondDatasetWithNoExpectedFolderGetsTheFilledLine`, `TestAHeldInstanceOfTheSecondDatasetIsStillStopped...` and `TestCompareFiguresWritesTheSkipLine...` assume no `expected/second`.
- `src/OcuDocket/Test/Ops/FigureGateTest.cls` -- HELD. It pins `expected/supplied/<asOf>/*.json` only, so second's folder needs no edit (F-15: run it).
- `src/OcuDocket/Test/Rules/ReadersTest.cls` -- the instance agreement, supplied-shaped (two dates). Not reusable on `second`.
- `ci/install-tier/second.sh:46-47,103-115` -- `skip_line`, the "skip line once and no figure line" check, and the log check. `second_lines` (line 60) is the pattern for reading a template out of a class. `ci/install-tier/rules.sh:153` shows a `Bridge.Call` through `iris session`. `ci/install-tier/ipm.sh:533` `engine_lines` (HELD, read only) works the supplied figure lines.
- `ci/tests/demo-outside-figures.test.sh:144-145` -- HELD. It asserts that `second` has no expected files. Measured: it goes red with second's files and green with the grant edit.
- `Dockerfile:12` and `module.xml` copy `expected/` whole. `ci/tests/package-files.test.sh` (held) pins `module.xml` only, so it needs no edit.

## Tasks & Acceptance

**Execution:**
- `python/tests/second_expected.py` (new) -- The helper, Python standard library plus `ocudocket` and `ocudocket_io`. It holds:
  - `STEPS = ("0", "1", "2a", "second-dataset", "3")`.
  - `worked()`, which gives `{owner: {name: value}}` by the Always rules.
  - `text(figures)`.
  - `files()`, which writes `expected/second/<snapshotDate>/`.
  - `sheet()`, which builds the review sheet from the committed files (`expected.read`), not from worked values.
  - `main`, so that `cd python && python3.12 -B -m tests.second_expected files|sheet` writes either output.
  [AMENDED 2026-12-14, lead, Planner's sheet format] The sheet takes the form the `[Planner sheet format]` item and its acceptance criterion give (rule groups with one line each, 2 or 3 spot figures per group with screen place or REST call and the CSV file and row keys, one `compare` command, a few pages); the one-table form first planned here is replaced. The authored text holds no figure value.
- `expected/second/2026-12-11/*.json` (10 new files) -- Written once by `second_expected files`.
- `_bmad-output/implementation-artifacts/review-sheet-second-dataset.md` (new) -- Written by `second_expected sheet`. It holds no review record.
- `python/tests/test_reference_figures.py` -- Extend `stated_figures` with keyword parameters, whose defaults keep today's behavior exactly: `dataset`, `dates`, `owners`, `tops` and `unwatched_text` (a pattern of string values never watched). Existing tests stay as they are.
- `python/tests/test_second_expected.py` (new) -- These tests:
  - (a) The folder holds exactly one file per owner of `worked()`: the plug-ins listed for `STEPS` that have a figures function, plus each `expected.ENGINES` owner that `expected.owners` gives. No other date folder exists.
  - (b) Check (c): every figure of every file equals the worked figure exactly and in file order (`expected.read` plus `expected.same`). The failure names the figure and the file. The bytes equal `text(worked)`.
  - (c) S-7: the sha256 of each file equals a pinned table. Its comment says a changed hash needs a new review.
  - (d) Agreement: `agreement.differences(data/second, data/second, expected, "second", inverted_query(...))` gives no difference, with `engines == {each of step-1/2a/3: ["2026-12-11"]}` and `compared > 1000`.
  - (e) Scan: `stated_figures` over the `second` files for that date, all owners, the tops `python`, `src/OcuDocket`, `contract` and `docs/readme`, with catalog ids (`PART\d+`, `PROD\d+`, `SUP-\d+`) unwatched, finds nothing. A probe file under a temporary root that states one second figure is found.
  - (f) Sheet: the committed sheet equals `sheet()` byte for byte, and every `<owner>/<name> = <value>` of the files appears in it exactly once.
  - (g) `ci/readme.py`, on a temporary root: a README number equal only to a `second` figure passes, and the same number as a `supplied` figure FAILs.
  The file states no figure value.
- `ci/readme.py` -- `loaded_figures` walks only `expected/supplied/` (a constant naming the dataset the README's answers are for: UX-DR95 and AD-21). Update the module doc and the method doc.
- `python/tests/test_second_dataset.py` -- Replace `NoExpected`. `expected/second/` holds only `2026-12-11/`, and no other path under `expected/` is named second. Update the module doc's "no expected/ file" clause. `NoClaim` is unchanged.
- `python/tests/test_readme_second_dataset.py` -- Replace the skip-line test. The part names `expected/second/2026-12-11/` and holds neither the skip line nor "no `expected/`". Update the module doc. The claim test is unchanged.
- `docs/readme/12-second-dataset.md`, `:3` -- Replace the sentence "It has no `expected/` folder, so nothing in the install compares its figures with a reference." with "Its figures, worked by the same rules, are in `expected/second/2026-12-11/`."
- `docs/readme/12-second-dataset.md`, `:15-19` -- Replace the skip-line sentence and its `text` block with: "It prints a row-count line for each of its files and then, as for the supplied dataset, one line for each figure of the steps that `release/steps` switches on that equals the one in its file under `expected/second/2026-12-11/`."
- `src/OcuDocket/Test/Ops/FigureSkipTest.cls` -- Read the pre-write checklist first.
  - (1) The second dataset now gets no line, and the package holds `expected/second/2026-12-11/` with exactly the 10 file names.
  - (2) Move the held-instance stop test to `zz-skip-generated` (steps `0 1`, so `NoFiguresDetail` names it). Add that a held instance of `second` with steps `0 1` is not stopped, because its `step-1-engine.json` is found.
  - (3) The CompareFigures test iterates supplied, second and `zz-skip-generated` (steps `0`). The skip line appears once, for `zz-skip-generated` only.
  - (4) New test: with the dataset `second` and steps `0 1`, on the stack's supplied tables, `CompareFigures` fails, its text names `expected/second/2026-12-11/step-1-engine.json`, and it writes no `SKIP`. This pins that the install reads second's files.
  - Update the class doc. Restore `^OcuDocket.Config` and the folders as today.
- `ci/install-tier/second.sh`
  - Drop `skip_line`. The `install` check passes when the output, after the 17 row-count lines, holds exactly the figure lines worked on the host from the copy's `expected/second/2026-12-11/` (owners from `expected.owners(plugins.scan(steps), steps)` with the case's steps, sorted, then file order). Each line is the `FigureLine` template read from the copy's `Figures.cls` without `CHECK `, and the output holds no "The figure comparison is skipped". The log check wants the 17 row-count lines, then the same figure lines with `CHECK `, and no `SKIP`.
  - Add an `agree` check: through `in_tree ... iris session IRIS -U SC`, call `Bridge.Call("ocudocket_io.agreement:differences", [Dataset.Folder("second"), Dataset.FilesFolder("second"), PackageFolder_"expected/", "second"])` and parse the JSON. It passes with no difference, `compared > 0`, and each of the three engines listing `2026-12-11`.
  - Update the header comment. The line-building code copies `ipm.sh`'s `engine_lines` logic, because `lib.sh` is held: say so in the commit message.

**Rework iteration 1 (owner answer U-248 and the Planner's review-sheet format, relayed by the orchestrator 2026-12-14; work only these items):**
- [x] [Owner U-248] `docs/readme/12-second-dataset.md`: KEEP the first sentence ("Its figures, worked by the same rules, are in `expected/second/2026-12-11/`."). Rewrite the skip-line replacement sentence ("It prints a row-count line for each of its files and then, as for the supplied dataset, one line for each figure ... that equals the one in its file ...") as two plain sentences that say exactly what the install prints. The owner's example: "It prints a row-count line for each of its files. Then, as for the supplied dataset, it prints one line for each figure of the steps switched on in release/steps, comparing it with the figure in expected/second/2026-12-11/." Check it against the real install output first: `Figures.CompareFigures` writes `FigureLine` for each figure that matches, in owner and file order, and stops the install at the first figure that differs (`DifferDetail`); so the text must say it prints a line for each matching figure and that a figure that differs stops the install (confirm on the `--second` case output and record which it is in the spec). US spellings; no "checked" or "reviewed" (`NoClaim` stays unchanged). Update `test_readme_second_dataset.py` to pin the new two sentences (one demonstrated mutation).
- [x] [Planner sheet format] The review sheet `_bmad-output/implementation-artifacts/review-sheet-second-dataset.md`, still generated only by `second_expected sheet` and pinned by test (f), takes this form (it replaces the one-table form): (1) the figures are grouped by the rule that produces them, not by file, with one plain line per rule group saying what it computes; (2) for each group, 2 or 3 spot figures, each with the exact screen place or REST call (path and field) where the owner sees the same number after installing `second`, plus the input rows that produce it: the CSV file(s) under `data/second/` and the row keys (ids), so a hand check from the CSVs is possible. The row keys are derived by the helper from the data (never typed by hand), and a tier 1 test checks every named key exists in the named CSV file; (3) ONE command, printed at the top of the sheet, that prints every figure with the engine's own value beside the expected file's value and a match mark (add a `compare` subcommand to `second_expected`: `cd python && python3.12 -B -m tests.second_expected compare`, exit 0 only when all match; a tier 1 test runs it and sees all 198 match, and a mutation of one expected value makes it exit non-zero naming the figure); (4) a few pages at most (the full figure list may follow the spot checks as a compact appendix, or be left to the compare command; either way test (f)'s "every figure appears exactly once" is restated to match the new form). Add an acceptance criterion for this form. The authored text holds no figure value.

**Acceptance Criteria:**
- Given `data/second` as committed and the files written by the helper, when `test_second_expected` runs, then the 10 owners' files exist, every figure equals the rules core's worked figure exactly, the bytes match the S-7 pins, the agreement on this dataset finds no difference, and no source, contract or README text states a figure of them.
- Given a release tree of this story, when `ci/install-tier.sh --second` runs on a bare container, then the install passes and prints each figure line of the 10 files (the `CHECK` lines in its log) and no skip line, and the in-instance agreement of the CSV files and the loaded tables finds no difference. (Integration: the consumer `Figures.CompareFigures` reads the files and writes the `CHECK` lines.)
- Given the committed files, when `test_second_expected` (f) runs, then `review-sheet-second-dataset.md` equals `sheet()` byte for byte, in the Planner's form (the criterion below). [AMENDED 2026-12-14, lead: the one-table form is replaced]
- Given a generated dataset with no folder for its as-of date, when `FigureSkipTest` runs on a stack, then the `SKIP` line and the held-instance stop hold as before, and `second` gets neither.
- Given the repository after this story, when `NoClaim` and the README part tests run, then no text calls the second dataset's figures checked or reviewed, and the README part names `expected/second/2026-12-11/` with no skip line.

- Given the committed files and `data/second`, when `test_second_expected` runs, then the review sheet groups the figures by rule with one line per rule, gives 2 or 3 spot figures per group each with its screen place or REST call and the CSV file and row keys that produce it (every key exists), names one `compare` command at its top, and `second_expected compare` prints every figure with the engine's value beside the file's value, all matching (Planner's format, 2026-12-14).

### Review Findings

Code review 2026-12-14 (full; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor): 0 decision-needed, 16 patch (3 medium, 13 low, all applied), 1 defer (ledgered), 9 rejected. Fix-risk of every patch: low (test helper text and code, test files, comments, one capture pattern; the sheet regenerated by `second_expected sheet`).

- [x] [Review][Patch] Five spot places named the wrong REST field: the expiring tile's counts are in `setting`, the need fact's two counts and the short-today stock fact's on-hand are in `sentence`; two supplier places now say the facts name suppliers by name [python/tests/second_expected.py GROUPS] (medium)
- [x] [Review][Patch] Rule lines misstated or left out figures of their group: share-with-expired, on-the-way and overdue shipments, store delivery, late on-or-before, the decisions' deadline, money at risk and recommendation, lead time over (shipment, order) pairs [python/tests/second_expected.py GROUPS] (medium)
- [x] [Review][Patch] The regeneration recipe for after the Epic 26 merge left out the `GROUPS` step; the full recipe is now in the helper's docstring [python/tests/second_expected.py:1] (medium; the residual work is the defer below)
- [x] [Review][Patch] Docstrings claimed every spot's rows are checked against the figure; a simulation spot's rows are its inputs and its number is the engine's [python/tests/second_expected.py:1, GROUPS comment, spots] (low)
- [x] [Review][Patch] `agrees(value, None)` was a silent match; it raises now [python/tests/second_expected.py:agrees, python/tests/test_second_expected.py] (low)
- [x] [Review][Patch] Key lists were cut at 3 keys even for small sets; a source of up to 12 keys lists them all [python/tests/second_expected.py:shown] (low)
- [x] [Review][Patch] `compare [root]` did not say that root holds only the expected files [python/tests/second_expected.py:1] (low)
- [x] [Review][Patch] A failed in-instance agreement call left the FAIL line with no reason; the `RES agree 0|` line is captured too [ci/install-tier/second.sh:179] (low)
- [x] [Review][Patch] The header of `second.sh` carried the copy's reason in a code comment (Rule 2); removed, and DW-715 (the same root: helpers copied because `lib.sh` is held) gets an occurrence; `second_figure_lines` generalizes `engine_lines` rather than copying it [ci/install-tier/second.sh:41] (low)
- [x] [Review][Patch] A README part assertion tested its own constant; deleted (the two sentences stay pinned by `assertIn` and `endswith`) [python/tests/test_readme_second_dataset.py:105] (low)
- [x] [Review][Patch] Clock test: Kiritimati and Los Angeles share a local date from 08:00 to 10:00 UTC, a zone missing from tzdata falls back silently, and the docstring claimed a clock read would show; zones are now UTC+14, UTC and UTC-12 with each offset confirmed, and the docstring says what it catches [python/tests/test_second_expected_clock.py] (low)
- [x] [Review][Patch] Test (d) did not show that the agreement compares step 2a figures beyond the file's 26; the changed-forecast test now wants a part-level need difference [python/tests/test_second_expected.py:193] (low)
- [x] [Review][Patch] The test module's docstring overstated the scan; it now says what `stated_figures` watches [python/tests/test_second_expected.py:1] (low)
- [x] [Review][Patch] `ci/readme.py`'s docstring did not say that its malformed-file check now reads the supplied files only (tier 1 (b) reads second's) [ci/readme.py:24] (low)
- [x] [Review][Patch] The (f) mutation line named a test that no longer exists; re-run and rewritten [spec Verification] (low)
- [x] [Review][Patch] A QA mutation line quoted a literal claim sentence in committed text; reworded [spec Verification] (low)
- [x] [Review][Defer] After the Epic 26 merge, `second_expected sheet` needs a `GROUPS` entry for `chase-overdue-shipments` (7 figures, all 0 or empty on `data/second`, so its spots need rows that show why nothing is listed), plus `PINS` and `FigureSkipTest`'s file names; then the tier 2 class and the `--second` case run again [python/tests/second_expected.py GROUPS] -- deferred: depends on a merge that has not happened; DW-740, routed owner=burndown

Rejected:
- `false`: the QA clock test is untracked -- QA's tests are uncommitted by the stage rules; the lead's commit carries them.
- `false`: the spec says `done` while the owner's review is open -- review timing option A (Design Notes): the lead records the review in this spec.
- `low`: `TestCompareFiguresOnTheSecondDatasetReadsItsFiles` depends on the stack's supplied tables -- the stack recipe (`ci/stack.sh` loads supplied, AD-22) is every tier 2 class's environment; no other test's leftovers, no run order; reopen_if a stack loads `second`.
- `low`: the clock test's asOf and horizon checks compare the manifest with itself -- harmless; its dataset and minimum-days parts can fail.
- `low`: `files()` would write an empty file for a plug-in that works no figure -- theoretical: every owner works figures on `second`, `chase-overdue-shipments` included (7, measured on the trial merge).
- `low`: a `.DS_Store` in `expected/second` would fail two folder tests -- unlikely; a filter adds a guard for no reachable case.
- `low`: a coincidental number equal to a watched second figure fails the scan with no allow-list -- the failure names `<file>:<line>: <token>`; an allow-list adds a parameter for a case not met.
- spec edit: AC3 ("lists each figure ... exactly once") and the Execution bullet still describe the old one-table sheet -- the added acceptance criterion (Planner's form) supersedes them; the criteria are the lead's to amend.
- `low`: the commit message says `second.sh` "copies" `engine_lines` -- folded into the Rule 2 patch above (the code comment no longer claims it).

## Spec Change Log

- 2026-12-15 U-257 (owner answer at=2026-12-15T02:42:53Z#795, KEEP with the retro's E21R-6 scope made true): the public sentence is now "Its expected figures were checked against the CSV files: most by an independent recompute, and the week-by-week simulation's results by a review." It supersedes the wording allowed above ("were checked against the CSV files by an independent recompute and a review"), which the tests now refuse everywhere. Story 21.7's rework carries it (README part 12, NoClaim).

- 2026-12-14 S-7 RECORDED (lead, from the orchestrator's relay): APPROVED. S-7 was decided by the Contest Planner on the owner's explicit instruction. The owner's words (chat, 2026-12-14): "Review the sheets and make a judgement call for me." Both sheets are approved: the main 198-figure sheet `review-sheet-second-dataset.md` (as at a678ddda) and the 7-figure chase delta sheet `review-sheet-second-dataset-delta-chase.md` (as at 22189351). The Planner's basis, all independent of the rules core: its own scripts recomputed the figures from `data/second`'s CSV files. Earlier: 46 figures plus the expired, expiring-21, pack-first and PART011 key lists. Then the 7 chase figures and their reason. On 2026-12-14, the money and need figures: unit prices; on-hand value 232614.60; expired 4424.80; packaging left-out 448.50; revenue for all 8 baskets, total 160740.91; covered on-order 75 lines, 20400 units, 86445.50; stoppable 69, 18550, 79259.50; after.value 7186.00; move-all 25, 8345, 32137.00; forecast need 3392 baskets; PART009 6631.80, PART011 2516.40, cautious 1026.00; money-at-risk 27633.55 + 24461.51. Every one matches, and the internal sums hold. Not independently recomputed: the week-by-week simulation outputs (consistent with the above). For the record (no action): PROD001 and PROD006 have identical ordered revenue (14676.33); both are $39.99 baskets with 367 units ordered, a quirk of the generated data, not an engine fault. Public wording allowed from now on: the expected figures "were checked against the CSV files by an independent recompute and a review"; never "by hand". The files and both sheets are not regenerated without a new review.

- 2026-12-14 (lead): AC3 and the sheet Execution bullet amended to the Planner's form (code review noted they still described the one-table sheet).

- 2026-12-14 (lead): rework iteration 1 opened for owner answer U-248 (README wording) and the Planner's review-sheet format; one acceptance criterion added (orchestrator relay).

- 2026-12-14 (rework 1): README sentence rewritten as two sentences that say what the install prints (U-248); the sheet takes the Planner's form (13 rule groups, spot figures with place, REST call and CSV rows, one `compare` command, no per-figure appendix); test (f) restated as the sheet equals `sheet()`, the group counts add up to all figures, each spot is on the sheet once, every named key exists.

- 2026-12-14 (lead): held-file grant for `ci/tests/demo-outside-figures.test.sh` lines 144-145 recorded under Design Notes (orchestrator); review timing option A recorded.

## Review Triage Log

### 2026-12-13 - Review pass
- verdicts: 28 findings - high 0, medium 4, low 18, false 6, maybe-false 0
- findings:
  - Blind Hunter
    - `[medium]` `patch` the sheet's source line held a literal `%s` and a hard-coded "ten files" - real; `sheet()` now formats the as-of date and the file count, the sheet was regenerated by the helper, and `test_the_committed_sheet...` compares through `sheet_difference`.
    - `[low]` `patch` the PINS comment said "as reviewed" - reworded to state only that a changed hash needs a new review.
    - `[false]` `reject` the step 2a file has fewer figures than the supplied one - decided in-stage 3 and in the contract; the agreement still compares every worked 2a figure.
    - `[false]` `reject` `second.sh` never run on a real install - run on a real stack after the patches: rc=0, 198 figure lines, `agree` PASS.
    - `[low]` `reject` `compared > 1000` is arbitrary - the contract (d) states it.
    - `[low]` `reject` the one-element loop in `ci/readme.py` - cosmetic; the constant is the one place that names the dataset.
    - `[low]` `reject` `assertNotIn("skipped")` in the README part test - the contract says the part holds no skip line; no named harm.
    - `[false]` `reject` the README sentence on step 1 task checks is stale - task checks still compare only on supplied (`Marks.Compared`), so the sentence is true.
    - `[low]` `reject` spec metadata (status line, dates, list split) - the lead's grant date and the finalize step set them; no code effect.
    - `[low]` `reject` `third` is a stand-in dataset name - the grant fixes the text; `FigureSkipTest` covers a real generated dataset.
    - `[low]` `reject` `ReadsItsFiles` depends on the stack holding the supplied tables - same as the class's existing tests; `ci/stack.sh` loads supplied only (reopen_if a stack loads second).
    - `[low]` `reject` repeated work in the helper and a stale file left by `files()` - cosmetic; (a) names a stale file.
  - Edge Case Hunter
    - `[low]` `patch` `$IsObject(r)` on an undefined `r` when the call fails - `$Get(r)` in the `agree` session lines.
    - `[medium]` `patch` a reordered or dropped figure named only the file - `figure_difference` now names `<owner>/<name>` and the file; new test with a mutation.
    - `[low]` `reject` `ReadsItsFiles` on a stack with second loaded - as above.
    - `[low]` `reject` `second_agree_ok` KeyError text without `engines` - the failure still shows the line; the real JSON has the key (measured).
    - `[low]` `reject` a stray line after the figure lines in `second_install_figures` - the diff of the line lists names the first difference.
    - `[low]` `reject` claim: the install checks were proven only on a harness - superseded by the real `--second` runs.
  - Verification Gap
    - `[medium]` `patch` the changed-value sheet test could not fail - the comparison is `sheet_difference`, and the test runs it on a changed copy; mutation line updated.
    - `[low]` `reject` `ReadsItsFiles` not self-contained - as above (reopen_if a stack loads second).
    - `[medium]` `patch` the README, contract and class tops of the scan and the catalog-id pattern had no probe - two tests added; mutation on `SCAN_TOPS`.
    - `[low]` `patch` the README part test and `ExpectedFolder` had no mutation line, nor the granted edit - lines written and the mutations run.
    - `[low]` `reject` the `second.sh` mutation lines use a harness - the real run passed; the parser mutations stay as recorded.
    - `[low]` `patch` `files()`, `write_sheet()` and `main` were untested - a test writes both into a temporary root and compares with the committed files and sheet (`write_sheet` makes its folder).
    - `[low]` `reject` the ten file names also sit in `FigureSkipTest` - recorded in decision 12.
    - `[false]` `reject` `test_a_changed_byte_changes_the_pin` duplicates a failure - by design.
  - Intent Alignment Auditor
    - `[false]` `reject` the install surface was not shown running green - the parent ran the `--second` case on a real stack: 198 figure lines, no skip line, `agree` PASS.
    - `[false]` `reject` the figures and the Python reader are the same source - by design (AD-21: the person's review is the check; the agreement compares the two readers).

### 2026-12-14 - Review pass (rework iteration 1)
- verdicts: 35 findings - high 0, medium 6, low 25, false 4, maybe-false 0
- findings:
  - Blind Hunter
    - `[medium]` `patch` spot rows of the short-part group were never measured, so `agrees` passed - `short_part` now measures the engine's full units (and units times price) for the part; test and mutation added.
    - `[low]` `patch` "check it by hand" overstated for simulation figures - the sheet says the rows of a simulation are its inputs and the compare command is the check for them.
    - `[low]` `patch` the hand check lacked its constants - the sheet states the as-of date, the horizon and the default minimum days (from the context, no figure).
    - `[low]` `patch` the `GROUPS` comment said a figure taken twice stops the sheet - reworded; the first match takes it.
    - `[low]` `reject` rule lines do not name every figure of their group - the count and the compare command cover them; no named harm.
    - `[low]` `reject` the second spot of a group repeats the first's rows - the spec wants 2 or 3 spots and the sheet gives them.
    - `[low]` `patch` the compare command is weaker than the install - the sheet now says it works the figures again with the rules core in Python, no instance.
    - `[medium]` `patch` the compare tests covered one branch - a test drops a figure and adds a stray one; mutation recorded.
    - `[low]` `reject` the README stop claim was not run on a differing install - it rests on `Figures.CompareFigures`, `expected.check` and `FigureSkipTest` (4), recorded in the spec (its constant-only assertions are patched under the verification-gap row).
    - `[low]` `reject` screen places and REST fields were not walked in a browser - residual risk recorded; the contract path check is patched.
    - `[low]` `reject` the sheet helper calls private engine functions - a rename fails the sheet tests loudly, which is the intended tripwire.
  - Edge Case Hunter
    - `[medium]` `patch` the short-part spot measured nothing - same root as the first Blind row.
    - `[medium]` `patch` the full-cost spot used the file's own figure - same fix, it now uses the engine's units.
    - `[low]` `reject` `agrees` on a malformed string raises a raw error - the values come from the committed files; no reachable harm.
    - `[low]` `reject` an empty files folder prints "0 of 0 match" - test (a) pins the owner set, so the empty folder cannot be committed unnoticed.
    - `[low]` `reject` `compare` on a missing root gives a traceback - a developer command run by the lead; no named harm.
    - `[low]` `reject` private engine functions - as above.
    - `[low]` `reject` shipment rows follow `on_the_way`, the sheet says "no DeliveryDate" - that is the engine's own meaning of on the way; wording only.
    - `[low]` `reject` the README says "one line for each figure that matches" and later matches get no line - the sentence also says the install stops at the first difference.
    - `[low]` `reject` the stop claim rests on source reading - same as the Blind row.
    - `[low]` `reject` acceptance criterion (f) and the new one differ in form - the fix is an edit to the spec's criteria, which the lead owns; the tests pin the new form.
    - `[low]` `reject` the derivations repeat engine selection inline - `agrees` measures the totals; a drift fails the sheet generation.
    - `[low]` `reject` about 170 figures lost their screen place on the sheet - the Planner's form gives spots plus the compare command.
  - Verification Gap
    - `[medium]` `patch` short-part spots unmeasured - same root as above.
    - `[medium]` `patch` compare branches untested - same root as the Blind row; test added.
    - `[low]` `patch` four README assertions tested the test's own constant - they now test the README paragraph (one sentence break, one phrase each, the paragraph ends with the text).
    - `[low]` `patch` REST paths of the places were unchecked - a test reads every `GET /v1/...` path of a place and finds it in `contract/*.json`; mutation recorded.
    - `[low]` `patch` stale `GROUPS` comment - same as the Blind row.
    - `[low]` `reject` "prints one line for each figure that matches" with the stop - accurate; the stop is stated in the same sentence.
  - Intent Alignment Auditor
    - `[false]` `reject` the install surface was not exercised this round - this pass changes no install output and not `second.sh`; the last real `--second` run (198 figure lines, `agree` PASS) stands.
    - `[false]` `reject` the README claim is pinned by text - a text claim is pinned by its text; the behavior is pinned by `FigureSkipTest` (4).
    - `[low]` `reject` compare is the rules core against the files, not the instance - by design, and the sheet now says so; the instance check is the install's.
    - `[low]` `reject` screen places are unverified - see the contract path patch; browser walk stays a residual risk.
    - `[false]` `reject` the sheet's "Check" is near the no-claim rule - it names the command and the sheet says it holds no review record; `NoClaim` covers the README part.
    - `[false]` `reject` the files and pins are not in the diff - unchanged this pass (diff against `expected/` empty).

## Design Notes

**Governing ADs.**
- AD-21: check (c) as restored, the agreement of the readers, and one place for each expected figure.
- AD-12: the install compares the files of its dataset and as-of date.
- AD-4: each figure has one owner, and the files are one per owner.
- AD-1: no core change; the helper lives in `python/tests`.
- AD-22: tiers 1, 2 and install.
- AD-23: steps through `OCUDOCKET_STEPS`; never edit `release/steps`.
- AD-17: `expected/` ships whole through `Dockerfile` and `module.xml`, so no list changes.

No AC contradicts an AD. The review sheet states the figures inside `_bmad-output/` (build artifacts, outside every scan, like the specs that already state supplied figures). It is a generated view of the files, pinned byte for byte to them, so it is not a second source (AD-21 "Prevents").

**Integration ACs (Rules 1 and 2).** The consumer `OcuDocket.Ops.Figures.CompareFigures` (through `expected.compare_steps`) reads the files on an install of `second` and writes the `CHECK` lines, which `second.sh` checks.
- Consumes: `data/second` (21.2), the one-setting install and `second.sh` (21.3), the generated-only `SkipLine` (21.4), and `ocudocket_io.expected`/`agreement` (Epic 2).
- Consumed-by: the lead's review record (this story), Story 30.1's bonus row (it may say "checked" only after the review), and the merges of Epic 26 (see below).

**Extend, don't copy (Rule 2).**
- `stated_figures` is extended, not copied.
- `second_expected.py` follows `dataset_cache.py`, the tests-helper sibling. There is no existing writer: the supplied files equal `plugins.figures`, as measured.
- The figure-line building in `second.sh` copies `ipm.sh`'s `engine_lines`, because `ipm.sh` and `lib.sh` are held. Unify it in `lib.sh` once Epic 33 releases it.

**Decided in-stage.**
1. **Areas get no file.**
   - `humidity`: its figures come from the recorded weather sample, not the dataset, so a copy would state supplied figures twice.
   - `soft-goods`: its step is off in the `--second` case, and only task check 3 (supplied-only) and its tier 1 test read it.
   - `backtest`: a host tool, not an install owner; its README command and tests use supplied.
   - `tableau-views`: BI is off in the case (`COMPOSE_PROFILES=`), and the Tableau paths are untouchable.
   - `storm-warning`: no figures function.
2. **`step-1-engine` has no next-expiring case.** Its part and minimum days are chosen inputs, and S-7 forbids typed values.
3. **`step-2a-engine` keeps only the need and supply figures that name no part and no day.** The full set is 3438 figures and would not fit a review. The decision-order case is left out because its inputs are stated, not worked. The agreement still compares every worked 2a figure.
4. **`ci/readme.py`'s unmarked-number guard watches `supplied` only.** The README's answers are for the supplied dataset (measured collision on "401"). The extended tier 1 scan, which adds `docs/readme`, guards second's figures. Today's output is unchanged.
5. **Catalog ids are not watched for `second`.** U-242 means `second` shares the supplied catalog, and `PART011` appears in `docs/readme/52-lots.md:32`, as measured.
6. **The writer is a test helper.** It is never shipped as a tool.
7. **The README wording** is as in Tasks. It is public text and factual about the install. The lead updates the "checked" claim after the review.
8. **Where the review is recorded.** The lead records the review in this spec's Auto Run Result, not in the generated sheet.
9. **Fixtures left as they are.** The `SKIP` fixtures in `container-scripts.test.sh` and `install-sh.test.sh` pin the generic handling with a synthetic log, so they stay.
10. **The instance agreement runs in `second.sh`.** It does not need a tier 2 class: `ci/stack.sh` stacks load supplied, and `ReadersTest` is supplied-shaped.

11. **(in-stage) The agreement call is made through `session_lines "$custom" SC`, not `in_tree ... iris session IRIS -U SC '<code>'`.** The one-argument form runs an entry reference (`<NOROUTINE>` for a statement, measured on the stack), so the case feeds the lines on stdin as `rules.sh` does.
12. **(in-stage) `second_expected.py` also writes the S-7 pin table (`pins`).** `cd python && python3.12 -B -m tests.second_expected pins` prints the sha256 of each committed file; the `PINS` table in `test_second_expected.py` is the one place to update for the hashes. `FigureSkipTest` also lists the ten file names (an owner added at the Epic 26 merge changes both). The sheet's wording is the one `GROUPS` table in `second_expected.py`; first match takes a figure and an unclaimed figure stops the sheet.
13. **(in-stage) The scan's unwatched pattern is whole-value ids.** `stated_figures(unwatched_text=...)` takes a compiled pattern matched whole against a string figure; the test passes one for `PART`/`PROD`/`SUP-` ids alone or listed with spaces.
14. **(in-stage) `FigureSkipTest` is 10 tests.** The renamed second-dataset test, the new held-instance test of `second`, the held-instance stop moved to `zz-skip-generated`, the three-dataset compare test and the new reads-its-files test (4).

**Needs held-file grant: `ci/tests/demo-outside-figures.test.sh`.**

**GRANTED (orchestrator, 2026-12-14, decide ruling, policy 948777f8):** `ci/tests/demo-outside-figures.test.sh` lines 144 and 145 only: `dataset="second"` becomes `dataset="third"`, and "no expected files for second 2026-12-11" becomes "no expected files for third 2026-12-11". Nothing else in that file, and no other held file. Held only by the merged Epic 18; no live branch touches it. F-15 still runs `FigureGateTest` and the expected-file checks.

**Review timing (orchestrator, option A):** build and commit this story on today's head; the lead does NOT send the review sheet yet. When Epic 26 merges, the lead integrates forward and regenerates `expected/second/2026-12-11/` (with the chase-overdue-shipments owner and any changed move-suppliers figures), the S-7 pins and the sheet, then sends it once. Fallback (B) at 2026-12-14T18:00Z if Epic 26 has not merged.
- Line 144: `dataset="second"` becomes `dataset="third"`.
- Line 145: "no expected files for second 2026-12-11" becomes "no expected files for third 2026-12-11".
- Measured on a scratch copy with the 10 files: red before the edit, `rc=0` (101 PASS) after it.

FigureGateTest.cls needs no edit. Neither do `package-files.test.sh`, the release-tree lists or `ci/readme.py`'s lists, beyond item 4.

**Footprint extensions (not held).**
- Existing files edited: `ci/readme.py`, `python/tests/test_reference_figures.py`, `python/tests/test_second_dataset.py`, `python/tests/test_readme_second_dataset.py`, `src/OcuDocket/Test/Ops/FigureSkipTest.cls`, `ci/install-tier/second.sh` and `docs/readme/12-second-dataset.md`.
- New files: `python/tests/second_expected.py` and `python/tests/test_second_expected.py`.

**For the lead.**
- (i) Epic 26's merge adds `chase-overdue-shipments` (a figures function) and changes `kinds/move_suppliers.py`. Then (a) and (b) go red until a second file is written and reviewed again.
- (ii) DW-663: `second_seconds` grows by the figure lines and the `agree` call.
- (iii) DW-177 does not affect `second`: `figures()` ran on it with no KeyError.

**Ledger inbox:** none.

## Verification

Run each command in its own foreground call with `timeout: 600000`.
- `SCRATCH` is the session scratchpad. Name its files `e21-5-*`, and run ci scripts with `TMPDIR=$SCRATCH`.
- `PY` is `python3.12`.
- At most one `ocd-epic-21` project may be up at a time: `docker compose ls -a | grep ocd-epic-21` must be empty before each start and at the end.
- Never use `rm -r`, or `rm`/`docker rm` on a computed path.

**Commands:**
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 $PY -I -B -m unittest discover -s tests -t . -p '<file>'`, one call each:
  - Files: `test_second_expected.py`, `test_reference_figures.py`, `test_second_dataset.py`, `test_readme_second_dataset.py`, `test_agreement.py`, `test_expected.py`, `test_readme_stop_buying.py`, `test_readme_short_today.py`, `test_readme_order_short_parts.py`, `test_readme_move_suppliers.py`, `test_readme_pack_first.py`, `test_remove_expired_stock.py`, `test_shipping_rule_readme.py`.
  - Expected: OK.
- (loop) `python3 -I ci/readme.py check; echo rc=$?` -- expected: rc=0.
- (once) `bash ci/tests/readme.test.sh`, `shippable-readme.test.sh`, `soft-goods-readme.test.sh`, `warehouse-readme.test.sh` and `demo-outside-figures.test.sh`, one call each -- expected: no FAIL. Before the grant, `demo-outside-figures` is red on line 145 only: report it, do not edit it.
- (once) Tier 2 on one stack.
  - Start it: `TMPDIR=$SCRATCH OCD_STACK_ROOT=$SCRATCH bash ci/stack.sh up --name e215`. Add `OCD_STACK_CAP=8` only on a cap refusal.
  - Run one class per call: `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")\n' | bash ci/stack.sh session --name e215 SC`, for `OcuDocket.Test.Ops.FigureSkipTest`, `OcuDocket.Test.Ops.FigureGateTest` and `OcuDocket.Test.Rules.ReadersTest`.
  - Expected: all pass, with the count equal to each class's Test methods.
  - Then `bash ci/stack.sh down --name e215`.
- (once) Release tree.
  - Use a temporary `GIT_INDEX_FILE` under `$SCRATCH`, then `git add -A`, then `T=$(git write-tree)`.
  - Then run `TMPDIR=$SCRATCH bash ci/release-tree.sh "$SCRATCH/e21-5-tree" --ref "$T" > "$SCRATCH/e21-5-tree.log" 2>&1; echo rc=$?`.
  - Expected: rc=0 and `release-check: ok`.
- (once) `TMPDIR=$SCRATCH bash ci/install-tier.sh --tree "$SCRATCH/e21-5-tree" --second > "$SCRATCH/e21-5-second.log" 2>&1; echo rc=$?` -- expected: rc=0, no FAIL, 198 figure lines, `agree` PASS, and `second_seconds=` recorded.
- (once) `bash ci/tests/python-unit.test.sh > "$SCRATCH/e21-5-python-unit.log" 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' "$SCRATCH/e21-5-python-unit.log"` -- expected: PASS. Name any DW-578 flake; do not fix it.
- (once) `bash ci/static-checks.sh > "$SCRATCH/e21-5-static.log" 2>&1; echo rc=$?`, then `bash ci/tests/static-checks.test.sh` -- expected: rc=0, no FAIL.
- (once) `git diff --stat HEAD -- expected/supplied data release/steps src/OcuDocket/Rules src/OcuDocket/Ops/Figures.cls python/ocudocket python/ocudocket_io demo docker-compose.yml` -- expected: empty.

**Shared surfaces:**
- The `expected/` tree: `test_second_dataset` (its no-folder assertion), `test_reference_figures` scans, `test_expected`, `test_agreement`, `ci/readme.py` `loaded_figures` and the python readme tests that run it with steps on.
- `FigureGateTest` (held, unchanged) and `FigureSkipTest`.
- `demo-outside-figures.test.sh` (held, by grant) and `demo/expected-count.py` (read only).
- The `--second` case's install lines and log, the README part, `test_readme_second_dataset`, `NoClaim`, and the AD-1 scans (no core change).
- Every test added or changed passes on a fresh environment, in either order. `FigureSkipTest` restores `^OcuDocket.Config` and removes its folders after every test. The new tier 1 tests write only under their own temporary folders.

**Planned mutations (Rule 19).** Back up to `$SCRATCH`, restore with `cp` or `git checkout --`, and confirm that `git status --short` is unchanged.
- (b): in a temporary copy, change one integer of `step-3-engine.json` -> red, naming the figure and the file.
- (c): append a space to a copy's file -> the pin is red.
- (a): drop a file from a copy -> the owner set is red.
- (d): an `inverted_query` change of one forecast quantity -> a difference names a need figure.
- (e): a probe line -> found.
- (f): edit one value in a copy of the sheet -> red.
- (g): restore the all-datasets walk in `ci/readme.py` -> (g) is red, and so are the 8 readme tests.
- FigureSkipTest (4): run in a stack copy with `expected/second/2026-12-11` renamed -> the `SKIP` line is written and (4) is red.
- `second.sh` install: after the one real run, rerun the check's line comparison on a copy of `$SCRATCH/.../second-install.txt` with one figure line dropped -> FAIL.
- `agree`: rerun its parser on the saved JSON with one difference added -> FAIL.

**Mutation results (Rule 19), run by the implementer; each was applied, observed red, and reverted (`cmp` against the backup in `$SCRATCH`, tree byte-identical).**
- mutation: (b) one integer of `expected/second/2026-12-11/step-3-engine.json` (`order-lead-time.days` plus 1) -> `test_every_figure_equals_the_rules_core_exactly_and_the_bytes_are_the_helpers` red, naming `step-3-engine/order-lead-time.days` and the file; the pins and the sheet tests red too. The test also applies the same change to a copy (`test_a_changed_figure_fails_naming_the_figure_and_the_file`).
- mutation: (c) a space appended to `shipping-rule.json` -> `test_each_file_equals_its_pin` red naming `shipping-rule`; the bytes test red too.
- mutation: (a) `stop-buying.json` moved out -> `test_the_folder_holds_one_file_per_owner_and_no_other_date` red; the dropped-file copy test (`test_a_dropped_file_fails_the_owner_set`) names `stop-buying`.
- mutation: (d) every demand-plan quantity of the tables reader plus 7 (applied inside `test_a_changed_forecast_quantity_makes_the_readers_differ_on_a_need_figure`) -> the agreement lists a difference whose text holds `need.`.
- mutation: (e) a `python/probe.py` line that states a worked figure (applied inside `test_a_line_that_states_a_figure_is_found`) -> `stated_figures` returns `python/probe.py:1: <figure>`.
- mutation: (f) `shipping-rule.deadline` changed on the committed sheet -> `test_the_committed_sheet_is_the_generated_one`, `test_each_spot_figure_is_on_the_sheet_once_with_its_value_its_place_and_its_rows` and `test_the_commands_write_the_committed_files_and_sheet` red (re-run in code review 2026-12-14); the same change on a copy goes through `sheet_difference` in `test_a_changed_value_on_the_sheet_is_not_the_generated_sheet`.
- mutation: (g) `ci/readme.py` `loaded_figures` back to the all-datasets walk (`for dataset in sorted(os.listdir(base))`) -> `test_second_expected` (g) red and the 7 readme test files (`test_readme_{stop_buying,short_today,order_short_parts,move_suppliers,pack_first}`, `test_remove_expired_stock`, `test_shipping_rule_readme`) red; restored.
- mutation: FigureSkipTest (4) on stack `e215` with `expected/second/2026-12-11` renamed inside the container -> `TestCompareFiguresOnTheSecondDatasetReadsItsFiles`, `TestAHeldInstanceOfTheSecondDatasetIsNotStopped`, `TestTheSecondDatasetWithItsExpectedFolderGetsNoLine` and the second-dataset round of the skip-line test red; renamed back, class green (10 of 10).
- mutation: `second.sh` install lines: a harness over the extracted `second_figure_lines` and `second_install_figures` with one figure line dropped from a synthetic install text -> the comparison FAILs; the unmutated text passes. Not run on a real install (parent, `--second`).
- mutation: `second.sh` `agree`: `second_agree_ok` on a JSON with one difference added -> FAIL; on a JSON of the shape the live call returned (verified on the stack with the supplied dataset) -> pass.

- mutation: (e, README top) `docs/readme` dropped from `SCAN_TOPS` -> `test_a_readme_contract_or_class_line_that_states_a_figure_is_found` red for `docs/readme/probe.md`.
- mutation: figure naming on a dropped figure (`want[at]` swapped for `have[at]` in `figure_difference`) -> `test_a_dropped_figure_fails_naming_the_figure_and_the_file` red.
- mutation: README part, the skip-line sentence appended to `docs/readme/12-second-dataset.md` -> `test_the_part_names_the_expected_folder_of_the_dataset_and_prints_no_skip_line` red; restored.
- mutation: `ExpectedFolder`, a folder `expected/second/2026-12-12` made -> `test_expected_second_holds_only_the_snapshot_dates_folder_and_no_other_path_is_named_second` red; removed.
- mutation: the granted edit of `demo-outside-figures.test.sh`, the file taken back to HEAD -> `FAIL decisions: a dataset with no expected files alerts`; restored with `cp`.

### Rework iteration 1 (U-248 and the sheet format)

- Mutation lines (Rule 19); each was applied, observed red and reverted (`cmp` against the backup in `$SCRATCH`, `git status --short` unchanged).
- mutation: README wording (U-248): `stops the install at the first figure that differs` replaced by `goes on` in `docs/readme/12-second-dataset.md` -> `test_the_part_says_what_the_install_prints_in_two_sentences` red.
- mutation: compare marks: the differing branch of `compare()` marked `match` -> `test_a_changed_expected_value_makes_the_compare_command_fail_naming_the_figure` red (its figure line holds `DIFFERENT`).
- mutation: compare exit code: `run_compare` returns 0 always -> the same test red (return code).
- mutation: row keys: every key of the `lot_rows` derivation gets an `x` appended -> `test_every_row_key_the_sheet_names_exists_in_the_csv_file_it_names` red for the four stock spots, and the generated-sheet tests red.
- mutation: derived rows that do not give the figure: `lot_rows` drops a row and takes 1 off the units -> `spots()` raises (the rows must give the figure's value), so the five sheet tests error.
- mutation: group count: `Figures in the group: 35.` changed to 34 on the committed sheet -> `test_the_sheet_groups_every_figure_once_and_gives_two_or_three_spot_figures_to_each_group` red, with the two generated-sheet tests.
- mutation: compare command: its line deleted from the committed sheet -> `test_the_sheet_names_the_compare_command_once_at_its_top_before_any_group` red, with the two generated-sheet tests.
- mutation: sheet value: `test_a_changed_value_on_the_sheet_is_not_the_generated_sheet` changes the value of the first spot on a copy and `sheet_difference` names the copy.
- mutation: review patches. `short_part` back to `measured = None` -> `test_a_spot_whose_figure_is_not_what_the_engine_works_for_its_part_stops_the_sheet` red. `compare()` no longer lists a stray engine figure as differing -> `test_a_figure_the_file_lacks_or_the_engine_does_not_work_makes_the_compare_command_fail_naming_it` red. A `place` path `/v1/kpis/task-checks` changed to `/v1/kpis/task-check` -> `test_every_rest_path_a_spot_names_is_a_path_of_the_contract` red (and the two generated-sheet tests). The README sentence about the stop dropped -> `test_the_part_says_what_the_install_prints_in_two_sentences` red. Each reverted from a backup in the scratchpad; `git status --short` and `git diff --stat` unchanged.
- README wording, confirmed from source: `OcuDocket.Ops.Figures.CompareFigures` writes one `FigureLine` for each figure of `result.compared` and, when `result.difference` is set, returns `FigureStop(DifferenceDetail(...))`, which stops the install ("OcuDocket was not installed: ..."); `ocudocket_io.expected.check` returns at the first figure that differs, with `compared` holding the figures that matched before it. The last real `--second` log (`$SCRATCH/e21-5-second2.log`) shows the matching case only (198 figure lines, no skip line, `agree` PASS); no log of a differing figure exists, and `ci/install-tier/second.sh` was not changed and not run again. `FigureSkipTest` (4) pins the stop for a differing or missing file on a stack.
- Sheet form (Planner, 2026-12-14): 13 rule groups, each with one rule line, its figure count and 2 or 3 spot figures (`GROUPS` in `second_expected.py`). Each spot gives the screen place and the REST call with its field, and the CSV rows (file, key column, keys) that the helper derives from `data/second` with the engine's own selection functions; the derivation must give the figure's value (`agrees`) or the sheet is not written. One `compare` command stands at the top. The sheet is 13 groups and about 19 KB, with no appendix: the compare command lists all 198 figures. Residual risk: the screen places and REST fields were read from the contract and the catalogs, not walked in a browser; the places marked "install output only" have no screen.

### QA pass (QA)

- (QA) `python/tests/test_second_expected_clock.py` (new, 2 tests): the compare command run in three processes with different `TZ` (Pacific/Kiritimati, UTC, America/Los_Angeles), hash seeds and locales gives exit 0, all figures matching and identical output; the files' context is the manifest's snapshot date and horizon, dataset `second` and the engine's own `stock.DEFAULT_MINIMUM_DAYS`.
- mutation (QA): a figure of `second_expected.worked()` made to depend on the zone (`step-3-engine/order-lead-time.days` plus the UTC offset's tens digit) -> `test_the_compare_command_gives_the_same_all_match_output_under_other_zones_hash_seeds_and_locales` red for the Kiritimati run and for the equality of outputs; restored with `cp` from the scratchpad.
- mutation (QA): `SETTINGS` minimum-days `"21"` -> `"14"` in `second_expected.py` -> `test_the_context_the_files_are_worked_in_is_the_declared_default` red (and the compare test red); restored.
- mutation (QA): AC5, the README part gets a line that makes the claim `NoClaim` forbids (the dataset's name and the past-tense review verb on one line) -> `NoClaim` red naming `docs/readme/12-second-dataset.md:47`; restored.
- mutation (QA): AC4, tier 2 on stack `e215q` with a mutated `OcuDocket.Ops.Figures` loaded (copy in the scratchpad, never on disk in the tree): `SkipLine` always empty -> `TestAGeneratedDatasetWithAFolderButNoFolderForTheDateGetsTheLine` and `TestCompareFiguresWritesTheSkipLineOnlyForAGeneratedDatasetWithNoFolder` red. `CheckFigures` no longer stops a held instance (`If 0 && held ...`) -> `TestAHeldInstanceOfAGeneratedDatasetWithNoFolderIsStillStoppedAndACleanOneIsNot` red. The original class loaded back: `FigureSkipTest` 10 of 10, `FigureGateTest` 3 of 3. Stack taken down.
- Wall clock (veto U-249): no clock call in `python/ocudocket/**` (only `fromisoformat` and `timedelta`); `second_expected compare` under `TZ=UTC`, `TZ=Pacific/Kiritimati` and `TZ=America/Los_Angeles` gave byte-identical output, 198 of 198 match.

### Code review (2026-12-14)

- mutation (CR): `agrees` given None back to a silent match (`return True`) -> `test_a_derivation_whose_rows_do_not_give_the_value_is_not_the_figures_value` red ("ValueError not raised"); restored with `cp`.
- mutation (CR): in memory (a script in the scratchpad, no file changed), step 2a's worked figures cut to the file's own names -> `test_a_changed_forecast_quantity_makes_the_readers_differ_on_a_need_figure` red at its part-need assertion.
- mutation (CR): one zone of the clock test's `RUNS` set to an unknown name -> `test_the_compare_command_gives_the_same_all_match_output_under_other_zones_hash_seeds_and_locales` red ("a zone of RUNS did not take effect"); restored.
- mutation (CR): `step-3-engine/order-lead-time.days` of `worked()` plus the local date's days from the UTC date -> the same test red for the `Etc/GMT+12` run (at 03:06 UTC) and for the equality of outputs; restored.
- mutation (CR): `second.sh`'s agree capture back to `RES agree 1|` -> a harness over the script's own sed line and `second_agree_ok`, fed a failed call's `RES agree 0|<error>` line, prints `FAIL agree:` with no reason; the patched capture prints the error text, and a success line passes both.
- Verified by reading the producers, not by a test: the REST fields of the spots (`ExpiringStockKpi.Answer` puts the two counts in `setting`; the need fact of `order_short_parts` and the stock fact of `short_today` carry their numbers only in `sentence`; the supplier facts name suppliers). `test_every_rest_path_a_spot_names_is_a_path_of_the_contract` pins the paths only.
- Trial merge with Epic 26 (`git merge-tree HEAD origin/OCD-epic26`, extracted to the scratchpad): `files` writes `chase-overdue-shipments.json` (7 figures, all 0 or empty on `data/second`) and leaves the 10 files byte-identical; `compare` gives 205 of 205 after it; `sheet` raises until a `GROUPS` entry takes the new owner (DW-740).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `data/second` now has its expected answers: ten files under `expected/second/2026-12-11/` (198 figures), written only by `python/tests/second_expected.py` from the rules core. The `--second` install prints the 198 `CHECK` figure lines and no skip line, and the in-instance agreement of the readers is clean. The review sheet `_bmad-output/implementation-artifacts/review-sheet-second-dataset.md` is generated from the files and holds no review record. The owner's review is not recorded here; the lead records it.

**Regeneration after the Epic 26 merge** (the lead): `cd python && python3.12 -B -m tests.second_expected files`, then `... pins` (paste into `PINS` in `test_second_expected.py`, and update the ten names in `FigureSkipTest`), then `... sheet`.

**Files changed.**
- New: `python/tests/second_expected.py` (helper: `worked`, `text`, `files`, `sheet`, `pins`, `main`), `python/tests/test_second_expected.py` (17 tests: a to g, the S-7 pins, the sheet, the commands and the probes), `expected/second/2026-12-11/*.json` (10), the review sheet.
- Edited: `ci/readme.py` (`loaded_figures` walks only `supplied`), `python/tests/test_reference_figures.py` (`stated_figures` keyword parameters), `python/tests/test_second_dataset.py` (`ExpectedFolder`), `python/tests/test_readme_second_dataset.py`, `docs/readme/12-second-dataset.md` (the two sentences), `src/OcuDocket/Test/Ops/FigureSkipTest.cls` (10 tests), `ci/install-tier/second.sh` (figure lines, `agree`; its line-building copies `ipm.sh`'s `engine_lines` logic because `lib.sh` is held).
- Held-file grant used: `ci/tests/demo-outside-figures.test.sh` lines 144 and 145.
- Footprint extensions: the edited existing files above, outside Epic 21's own list.

**Review.** Patches applied: 8 (medium 4, low 4); deferred: none; rejected findings (20) carry their reasons in the triage log. Follow-up review recommended: true, because 4 medium entries were patched on a first pass: the unverified risk is that the new tests and the `figure_difference`, `sheet` and `agree` patches had no second independent review (each was re-verified by its mutation and by the real `--second` run).

**Verification.** All 13 loop test files OK; `ci/readme.py check` rc=0; `readme`, `shippable-readme`, `soft-goods-readme`, `warehouse-readme` and `demo-outside-figures` shell tests: no FAIL; tier 2 on one stack (FigureSkipTest 10 of 10, FigureGateTest 3 of 3, ReadersTest 1 of 1, run by the implementer on the final `FigureSkipTest` text); release tree `release-check: ok`; `ci/install-tier.sh --tree <tree> --second` rc=0, no FAIL, 198 figure lines, `agree` PASS, `second_seconds=112` (143 on the first run, before the review patches); `python-unit.test.sh` PASS, 1904 tests; `ci/static-checks.sh` rc=0 and `ci/tests/static-checks.test.sh` no FAIL; the forbidden-path diff is empty. No stack is up.

**Residual risks.** The screen places on the sheet are read from the catalogs and `web/src`, not walked in a browser (least certain: the `stock.on-hand.*` total in the "Stock expiring within 3 weeks" tile and `stock.shippable.<M>.units` in the "Shippable stock" tile). The Epic 26 merge turns tests (a) and (b) red until the files, pins and sheet are regenerated and reviewed again. DW-578-type flakes did not appear.

### Rework iteration 1 (this pass only)

Status: done
Blocking condition: none

**Summary.** The README part now says in two sentences what the install prints (U-248): a row-count line for each file, then one line for each figure that matches, and a figure that differs stops the install (confirmed from `Figures.CompareFigures` and `expected.check` and the last real `--second` log; no differing-figure log exists). The review sheet is regenerated in the Planner's format: 13 rule groups, spot figures with screen place, REST call, CSV file and row keys, one `compare` command (`second_expected compare`, exit 0 only when all 198 match). The `--second` install case was not re-run: `second.sh` and what the install prints are unchanged.

**Files changed.** `docs/readme/12-second-dataset.md`, `python/tests/second_expected.py`, `python/tests/test_second_expected.py` (27 tests), `python/tests/test_readme_second_dataset.py`, `_bmad-output/implementation-artifacts/review-sheet-second-dataset.md`. No file of `expected/` changed, so the S-7 pins stand.

**Review.** Patches applied: 8 entries (medium 2, low 6); deferred: none; rejected findings carry their reasons in the triage log. Follow-up review recommended: false (no high patched on this follow-up pass).

**Verification.** After the patches: the 13 loop test files OK (`test_second_expected` 27 tests, `test_readme_second_dataset` 16); `ci/readme.py check` rc=0; the `readme`, `shippable-readme`, `soft-goods-readme`, `warehouse-readme` and `demo-outside-figures` shell tests rc=0, no FAIL; `python-unit.test.sh` PASS (1915 tests); `ci/static-checks.sh` rc=0 and `ci/tests/static-checks.test.sh` rc=0, no FAIL; the forbidden-path diff (including `expected/`) is empty, so the S-7 pins and the tier 2 run of the last pass stand (`FigureGateTest` and `FigureSkipTest` were not re-run on a stack: no `expected/` file, `Figures.cls` or class changed this pass). The `--second` case was not re-run: `second.sh` and what the install prints are unchanged; the README wording is confirmed from `Figures.CompareFigures` and the last real log (`e21-5-second2.log`). No stack is up.

**Residual risks.** Screen places and REST fields are read from the contract and catalogs, not walked in a browser; the contract path check proves only that each path exists. The Epic 26 merge turns tests (a) and (b) red until the files, pins and sheet are regenerated.
