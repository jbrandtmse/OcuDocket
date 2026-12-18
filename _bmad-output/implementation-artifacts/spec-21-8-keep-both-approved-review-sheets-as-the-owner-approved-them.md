---
title: 'Keep both approved review sheets as the owner approved them'
type: 'chore'
created: '2026-12-14'
status: 'done'
baseline_revision: '02b005256b05716b67e5a45dc236a45b5791c96a'
baseline_commit: '02b005256b05716b67e5a45dc236a45b5791c96a'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-21-context.md'
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** S-7 is recorded: both review sheets are approved, the main sheet as at `a678ddda` and the chase delta sheet as at `22189351` (Spec Change Logs of the specs of 21.5 and 21.6), and neither sheet is regenerated without a new review. But only the main sheet is pinned and guarded: `sheet delta` still rewrites the delta sheet, and a test asserts that it does (E21R-1). The helper's docstring, its recipe, a comment, an error message and two test names still describe S-7 as open, and the recipe for a new or dropped owner leaves out pins and steps (E21R-2, E21R-3, E21R-4). `NoClaim`'s docstring does not say that the planning and tooling folders are exempt (E21R-9).

**Approach:** Pin the delta sheet's bytes beside `SHEET_PIN`. Make `write_sheet` treat both sheets the same way: it never opens an existing sheet for writing, refuses when the text built now differs from it, and still writes a sheet that does not exist yet (a temporary root in the tests). Flip the rewrite test into a refusal test. Rewrite the text so it describes S-7 as recorded, with a recipe that names every pin, and pin that text with two small tests.

## Boundaries & Constraints

**Always:**
- `DELTA_SHEET_PIN = "2100b1cbc4f2f3a0a4a19d54e20a5b52b93377a5997ed8889ab0b5e50f6379fc"` (measured at planning: the sha256 of the delta sheet now and at `22189351`; the main sheet's sha256 equals `SHEET_PIN` now and at `a678ddda`).
- `write_sheet(root, delta)`, for either sheet, at any root:
  - no file at the path: write it, as today;
  - a file whose bytes equal the text built now: write nothing (the file is never opened for writing) and return the path;
  - a file whose bytes differ: raise `ValueError` naming the file and saying it is approved (S-7), and write nothing.
- The text that `sheet()` builds stays byte-identical for both sheets (both pins must still hold).
- The text describes S-7 as recorded (both sheets approved; the commits above). The approved owners' `PINS` entries and both sheets change only with a recorded new review (recorded in a story spec's Spec Change Log). The recipe:
  - names every pin that must change: `PINS`, `SHEET_PIN`, `DELTA_SHEET_PIN`, the ten-owner count and the delta-owner list `["chase-overdue-shipments"]` in `test_the_main_sheet_owners_are_the_ten_pinned_ones_and_the_delta_owners_are_the_rest`, the delta figure count (7) in `test_each_sheet_lists_the_figures_of_its_owners_only`, and the file names in `OcuDocket.Test.Ops.FigureSkipTest` (`TestTheSecondDatasetWithItsExpectedFolderGetsNoLine`);
  - says that a new owner gets its own sheet and its own review. The delta sheet covers every owner outside `SHEET_OWNERS`, so a new owner makes `sheet delta` refuse until the helper gives the owner its own sheet: a path, its owners, a group table like `DELTA_GROUPS`, and a pin like `DELTA_SHEET_PIN`;
  - says that `files` never removes a file, so a dropped owner's file is removed with `git rm` and its literal path (`git rm expected/second/2026-12-11/<owner>.json`, written out in full);
  - ends with `compare` (exit 0), then the tier 2 `FigureSkipTest` and the `--second` install-tier case.
- No new line in any file that `NoClaim` scans matches `CLAIM`, `BY_HAND` or the recorded wording. Text never puts "second dataset" or "generated dataset" on the same line as "check"+"ed" or "review"+"ed". New text uses US spelling and ASCII.

**Never:**
- Change any file under `expected/`, any `PINS` value, `SHEET_PIN`, either sheet's bytes, or `data/**`.
- Run `sheet` or `sheet delta` against the checkout. The refusal is shown in a temporary root.
- Edit `README.md`, any `docs/readme/` part, the Bonus Table, any held file (`held-files.txt`; live Epics 30 and 33), `FigureSkipTest.cls`, or any planning artifact.
- Change `CLAIM`, `_DATASET`, `_VERB`, `CLAIM_SKIP` or `NoClaim`'s logic: E21R-9 is a docstring line only.
- Start a stack or use slot B (nothing here runs on an instance).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Fresh root | temporary root, no sheet yet | `write_sheet(root, delta)` writes the sheet for both modes; it equals `sheet(root, delta)` | -- |
| Approved sheet, same text | a sheet whose bytes equal the text built now | returns the path; the file is not opened for writing | -- |
| Approved delta sheet, edited | the delta sheet in a temporary root with a line appended | `ValueError` naming the file, saying it is approved (S-7); the bytes are unchanged | nothing written |
| Approved main sheet, edited | the same for the main sheet | the same refusal; the bytes are unchanged | nothing written |
| Checkout | the committed sheets | the sha256 of each sheet file and of each `sheet()` text equals `SHEET_PIN` / `DELTA_SHEET_PIN` | the test names the sheet and the pin |

</intent-contract>

## Code Map

- `python/tests/second_expected.py` (tests-only helper, 1,058 lines):
  - :1-36 are the module docstring: the commands, the recipe and the S-7 text. Rewrite it (E21R-2/3/4). Lines 12, 26-31 and 33-35 still say "with the owner", "While S-7 is open" and `sheet delta` as a routine step.
  - :57-58 `SHEET`, `DELTA_SHEET`; :59 the `SHEET_OWNERS` comment ("with the owner (S-7)").
  - :792-793 the `DELTA_GROUPS` comment ("needs an entry here before `sheet delta` writes"): point it at the recipe (a new owner gets its own sheet).
  - :900-990 `sheet()`: its strings are the approved bytes. Do not touch (E21R-10 accepted).
  - :993-1006 `write_sheet`: the guard is `if not delta and os.path.exists(path)`. The message is "is with the owner (S-7)". Extend it to both sheets and add the no-write branch for same bytes.
  - :1043-1054 `main`: routing to `write_sheet` (unchanged).
- `python/tests/test_second_expected.py`:
  - :1-9 the module docstring (lines 6-7: "the main sheet with the owner").
  - :36-37 the `PINS` comment: replace "regenerate the files only with the lead's word" with the recorded-review rule.
  - :51-53 `SHEET_PIN` and its comment: add `DELTA_SHEET_PIN` beside it.
  - :233-237 `test_the_main_sheet_stays_the_bytes_the_owner_is_reviewing`: rename it and cover both sheets (file digest and `sheet()` text).
  - :239-248 and :270-285 hold the hard-coded delta pins (`rest == ["chase-overdue-shipments"]`, `len(names) == 7`, `len(SHEET_OWNERS) == 10`). The recipe names them. Their values do not change.
  - :352-364 the routing test (fake `write_sheet`). Unchanged.
  - :366-380 `test_the_sheet_command_never_changes_an_existing_main_sheet_and_rewrites_the_delta_sheet`: flip it (E21R-1).
  - :478-488 `test_the_commands_write_the_committed_files_and_sheet`: the fresh temporary root path. It must stay green.
- `python/tests/test_second_dataset.py:223-227`: the `NoClaim` class docstring. Add one sentence: the build's planning and tooling folders (`CLAIM_SKIP`: `_bmad-output/`, `_bmad/`, `.claude/`) are exempt. `CLAIM_SKIP` is at :192.
- `python/tests/test_second_dataset_claim.py`: Story 21.7's QA pins of `NoClaim`. It imports from `tests.test_second_dataset`. Add the docstring pin here.
- `python/tests/test_second_expected_clock.py` and `python/tests/test_second_expected_places.py`: they read `writer` (compare, `spots`). Read-only; they run in the loop.
- `src/OcuDocket/Test/Ops/FigureSkipTest.cls:61-72` pins the eleven file names. The recipe names it. Read-only.
- Measured at planning: the 39 tests in `test_second_expected*.py` pass in 11.6 s. `git diff --stat a678ddda HEAD` and `git diff --stat 22189351 HEAD` over the two sheets are empty.

## Tasks & Acceptance

**Execution:**
- `python/tests/second_expected.py`:
  - `write_sheet`: apply the three cases under Always to both sheets. The message is, for example, "`<relpath>` is approved (S-7) and the text built now differs from it: nothing is written". Restate the docstring.
  - Rewrite the module docstring (the recipe under Always) and the `SHEET_OWNERS` and `DELTA_GROUPS` comments.
- `python/tests/test_second_expected.py`:
  - Add `DELTA_SHEET_PIN` with a comment stating the recorded-review rule. Restate the `PINS` and `SHEET_PIN` comments and the module docstring.
  - Rename and extend the pin test, for example to `test_each_sheet_stays_the_bytes_s7_approved`: for each sheet, the file's digest and the sha256 of `writer.sheet(ROOT, delta)` equal its pin.
  - Replace the rewrite test with `test_the_sheet_commands_never_change_an_existing_approved_sheet`. In a temporary root, for each sheet:
    - the edited sheet raises `ValueError` with "is approved (S-7)", and its bytes are unchanged;
    - an unedited sheet returns its path, and `open` is never called on it in a write mode (`unittest.mock` wrapping `open`, or an equivalent observation).
  - Add `test_the_recipe_names_every_pin_an_owner_change_moves`: `writer.__doc__` names `PINS`, `SHEET_PIN`, `DELTA_SHEET_PIN`, `FigureSkipTest`, `git rm` and both pinning test methods by name. Each named method exists on `SecondExpected`.
- `python/tests/test_second_dataset.py`: add the `CLAIM_SKIP` sentence to `NoClaim`'s docstring. Change no code.
- `python/tests/test_second_dataset_claim.py`: add a test that `NoClaim.__doc__` names `CLAIM_SKIP` and each of its folders.

**Acceptance Criteria:**
- Given S-7 approved the main sheet (as at a678ddda) and the chase delta sheet (as at 22189351), when `write_sheet` runs for either sheet against an existing sheet, then the sheet is never rewritten:
  - same bytes: nothing is written;
  - different bytes: it refuses, naming the file, and writes nothing.

  The delta sheet's bytes are pinned like the main sheet's. The test that asserted `sheet delta` rewrites the delta sheet now asserts the refusal. In a fresh temporary root both sheets are still written (E21R-1).
- Given the helper and its tests, when a reader opens `second_expected.py`'s docstring and the `PINS`/`SHEET_PIN`/`DELTA_SHEET_PIN` comments, then they describe S-7 as recorded and give the recipe under Always (E21R-2, E21R-3, E21R-4). The test names say "approved", not "reviewing" or "rewrites". `test_the_recipe_names_every_pin_an_owner_change_moves` passes.
- Given `NoClaim`, when a reader opens its docstring, then it says the planning and tooling folders (`CLAIM_SKIP`) are exempt, and the new claim test passes (E21R-9).
- Given the tree after this story, when `git diff --stat HEAD` runs over `expected`, `data` and both sheets, then it is empty. No `PINS` value and no `SHEET_PIN` changes. `second_expected compare` reports 205 of 205 matching. `NoClaim` and the stated-figures scan pass.

### Review Findings

Code review 1 (2026-12-14, review tier full-opus; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 30 raw rows, 12 entries after grouping (high 0, medium 1, low 11), 5 rejected. Each entry: severity, fix-risk, footprint, spec-status.

- [x] [Review][Patch] The recipe's order breaks the cases it covers: a dropped owner's file is still in the folder when `pins` and the sheets run (step 7 after steps 1-2), a new owner's sheet is set up after `sheet delta` and the sheet pins (step 6 after steps 2-3), and "Record the review first" comes before the sheet it reviews exists. Medium, fix-risk low (docstring text and the recipe test's step map), in-story, clear. Sources: blind-hunter+acceptance-auditor [python/tests/second_expected.py:29-45]
- [x] [Review][Patch] Step 6 leaves out what a new owner's own sheet needs: its owners taken out of the delta share in `committed()`, a command in `main`, and its place in `SHEETS` and in the pin test. Low, fix-risk low (text), in-story, clear. Sources: blind-hunter+edge-case-hunter [python/tests/second_expected.py:39-42]
- [x] [Review][Patch] The recipe never names `SHEET_OWNERS` and `GROUPS`, which a dropped main-sheet owner forces to change, nor a changed rule's rule line and spots. Low, fix-risk low (text), in-story, clear. Sources: blind-hunter+acceptance-auditor+edge-case-hunter [python/tests/second_expected.py:29-45]
- [x] [Review][Patch] For a new owner, `grouped()` says "add it to DELTA_GROUPS", against step 6 and the new `DELTA_GROUPS` comment, and `test_a_delta_owner_that_no_delta_group_takes_stops_the_delta_sheet` pins that advice for `zz-new-owner`. Low, fix-risk low (message text and one assertion; the sheets' bytes do not depend on it), in-story, clear. Sources: all four layers and the reviewer [python/tests/second_expected.py:873; python/tests/test_second_expected.py:379]
- [x] [Review][Patch] The refusal message names no way forward (a recorded new review, then the recipe). Low, fix-risk low (message text plus one assertion), in-story, clear. Sources: blind-hunter [python/tests/second_expected.py:1013]
- [x] [Review][Patch] The rewritten docstring dropped the old caution that `files` writes over the approved files; it now lists `files` first with no word on it. The text is restored in the recipe; no write guard is added to `files` (Decided in-stage 1: the `PINS` test ties the files' bytes to S-7). Low, fix-risk low (text), in-story, clear. Sources: blind-hunter [python/tests/second_expected.py:1-11]
- [x] [Review][Patch] Dead read: `approved` in `test_the_sheet_commands_never_change_an_existing_approved_sheet` is read and never used since the earlier triage removed its only reader. Low, fix-risk low (deletion), in-story, clear. Sources: blind-hunter+edge-case-hunter+verification-gap+acceptance-auditor [python/tests/test_second_expected.py:402-403]
- [x] [Review][Patch] The recipe test builds a dict of the steps, so a duplicated step number collapses and `sorted(steps)` still passes. Low, fix-risk low (assert the found numbers in order), in-story, clear. Sources: edge-case-hunter [python/tests/test_second_expected.py:249-250]
- [x] [Review][Patch] The recipe test pins the example path with the literal date `2026-12-11` instead of the dataset's snapshot date (`writer.as_of()`). Low, fix-risk low (one pattern), in-story, clear. Sources: edge-case-hunter [python/tests/test_second_expected.py:258]
- [x] [Review][Patch] The QA test's docstring opens with "QA of Story 21.8:", which is history, not the contract (Rule 14). Low, fix-risk low (deletion), in-story, clear. Sources: reviewer [python/tests/test_second_expected.py:427]
- [x] [Review][Patch] AC 4 has no `mutation:` line, though its pins can be mutated without touching an approved file (a `PINS` value in the test file). Low (Rule 19: closed in this pass), fix-risk low, in-story, clear. Sources: verification-gap [spec ## Verification]
- [x] [Review][Defer] Both approved sheets say "regenerate it with that command and never edit it"; with the guard, a changed sheet is regenerated only after `git rm` [_bmad-output/implementation-artifacts/review-sheet-second-dataset.md:7; review-sheet-second-dataset-delta-chase.md:3] — deferred: by-design, low, fix-risk high (the sheets' bytes are approved; the spec's Never forbids changing them, as E21R-10 accepted for their other wording); the recipe and the refusal message carry the way forward. Ledger: DW-779 (`by-design`, owner this story).

**Rejected:**
- `false` (edge-case-hunter): a directory at a sheet's path raises `IsADirectoryError`, not `ValueError`. The failure is loud and nothing is written, and nothing in the helper or the tests puts a directory there.
- `false` (verification-gap): AC 1's "naming the file" and "fresh root" clauses have no `mutation:` line. Rule 19 asks for one demonstrated mutation per AC, and AC 1 has three recorded. Both clauses are asserted (`assertIn(os.path.basename(path), ...)`; `test_the_commands_write_the_committed_files_and_sheet`).
- `false` (acceptance-auditor nits): the pin test loops over its own `(delta, pin)` pairs and not `SHEETS`, its messages name only the sheet, and the `DELTA_SHEET_PIN` comment starts "The same". The pairs are in `SHEETS` order, `assertEqual` prints the pin, and the comment sits directly under `SHEET_PIN`'s.
- `low` (blind-hunter+edge-case-hunter+verification-gap+acceptance-auditor): the Auto Run Result's counts are stale (`test_second_dataset*.py` 33 with a double-collection reason the triage fix removed; `test_second_expected*.py` 40; the QA test not under "Files changed"). The fix would edit the implement pass's own record. This review's measured counts are in `## Verification`.
- `low` (edge-case-hunter): the recipe does not say how to retire the delta sheet when its only owner, `chase-overdue-shipments`, is dropped. That owner is a shipped job with no plan to drop it, and a true recipe for retiring a sheet would name every delta-specific test, which is more than a direct correction.

## Spec Change Log

## Review Triage Log

### 2026-12-14 - Review pass
- verdicts: 20 findings - high 0, medium 2, low 13, false 5, maybe-false 0
- findings:
  - `[medium]` `[patch]` Blind: recipe step 2 sets the sheet pins before step 6 writes the new sheet - real (the hash is unknown until the sheet exists); fixed: the sheet step is now step 2, the pin step 3, the rest renumbered
  - `[false]` `[reject]` Blind: the `ValueError` "add it to DELTA_GROUPS" contradicts the recipe - for a new figure of an existing delta owner the advice is right; the recipe covers a new owner; an existing test pins the message
  - `[low]` `[reject]` Blind: the recipe's counts (ten, 7) can go stale unchecked - the named tests assert those values and the recipe test now checks each step; a number check adds complexity for no reachable harm
  - `[low]` `[reject]` Blind: the CLI prints no "written or unchanged" line and a refusal ends as a traceback - Decided in-stage 5 keeps `main` as is, as the main sheet's refusal did
  - `[low]` `[reject]` Blind: the no-write observation watches `builtins.open` only - the spec allows an equivalent observation and the planned mutation turns it red; another write route is theoretical
  - `[false]` `[reject]` Blind: the spec's Auto Run Result still reads ready-for-dev - finalize rewrites it
  - `[low]` `[patch]` Edge: `NoClaim` imported into the claim test module is collected twice - real (33 tests, not 30); fixed: the module imports `test_second_dataset` and reads `NoClaim.__doc__` through it
  - `[low]` `[patch]` Edge: the same import makes the count 33 against the spec's 30 - same root cause and fix as the row above
  - `[low]` `[reject]` Edge: only `builtins.open` is patched - same as the Blind row
  - `[low]` `[reject]` Edge: a CRLF checkout makes `write_sheet` refuse - byte-exact comparison is the intent and the main sheet's existing behavior; the pins would fail first
  - `[low]` `[reject]` Edge: `-OO` strips docstrings, so the claim test errors - the project runs `-I -B`; no reachable run
  - `[low]` `[reject]` Edge: the recipe test errors under `-OO` - same
  - `[medium]` `[patch]` VG: each recipe test word is satisfied by another line, so dropping a step goes unseen - real; fixed: the test splits the recipe into its eight steps and matches each pin in its own step (mutation line added)
  - `[low]` `[patch]` VG: `assertNotEqual(edited, approved)` cannot fail - removed
  - `[false]` `[reject]` VG: the fresh-root `sheet_difference` check is not a refusal test - it pins the fresh-root matrix row; the refusal is pinned by the ValueError assertions below it
  - `[low]` `[reject]` VG: the `NoClaim` docstring test is static text - Decided in-stage 4; the scan's logic is unchanged and not this story's
  - `[low]` `[reject]` VG: the recipe's quoted counts are unchecked - same as the Blind row
  - `[low]` `[reject]` VG: AC 4 has no mutation line - the spec forbids mutating approved files; a note is in Verification
  - `[false]` `[reject]` VG: Auto Run Result stale - finalize rewrites it
  - `[false]` `[reject]` VG: the bare commit id in the helper may trip the stated-figures scan - `test_second_dataset*.py` (which holds the scan) passes with it
- Intent-alignment auditor: descriptive report only (readings A and C implemented); it named no defect.

## Design Notes

**Governing ADs.**
- AD-21, check (c): the second dataset's figures are compared with files a person has reviewed once (S-7). This story keeps the approved sheets and files exactly as approved. Prevents: "a claim of an independent check that the tests do not make". The new text claims only the recorded review.
- AD-22: tier 1 only.
- AD-1: no rules-core change; the helper stays in `python/tests`.

No AC contradicts an AD's Rule.

**Integration (Rules 1 and 2).** No new service or module, so Integration ACs do not apply.
- Consumes: the S-7 record (the Spec Change Logs of 21.5 and 21.6), 21.6's `write_sheet` and `SHEET_PIN`, and 21.7's `NoClaim`.
- Consumed-by: the whole-epic retrospective's verdict (`epic-21-retro-2026-12-14.md`), and any later owner change of `expected/second` (it follows the recipe).
- Extend, don't copy: the delta guard is the main sheet's guard in `write_sheet` with the `not delta` condition removed, not a second writer. `DELTA_SHEET_PIN` sits beside `SHEET_PIN`, and the pin test covers both sheets in one loop over `SHEETS`.

**Decided in-stage.**
1. The refusal keys on an existing file at the sheet's path, at any root, for both sheets. This is the existing main-sheet mechanism. A fresh temporary root has no sheet, so the tests' path keeps writing. The pin in the test (not the writer) is what ties the checkout's bytes to S-7.
2. When the bytes are the same, the writer writes nothing instead of rewriting the same bytes (safe default: an approved file is never opened for writing). The command against the checkout then changes nothing, not even the file's modification time.
3. "A new owner gets its own sheet" is recipe text only. The helper keeps two sheets. Generalizing it now would be code for no current owner (smaller is better), and the refusal plus the delta pin make a new owner fail loudly until someone does it.
4. The text ACs (E21R-2/3/4, E21R-9) get two small tests that pin the names in the docstrings, so each has a falsifiable test (Rule 19). The prose is checked by review.
5. `main` keeps its routing. A refusal surfaces as the `ValueError` from `write_sheet`, as the main sheet's refusal does today.

**Held files.** None needed. The edited files are not in `held-files.txt` (checked 2026-12-14): `python/tests/second_expected.py`, `test_second_expected.py`, `test_second_dataset.py` and `test_second_dataset_claim.py`.

**Footprint extensions (not held).** Four existing files in `python/tests/` (Epic 33's footprint, not held). All four are Epic 21's own second-dataset test files.

**Ledger inbox.** None.

## Verification

Run each command in its own foreground call with `timeout: 600000`.
- `SCRATCH` is the session scratchpad. Files are named `e21-8-*`.
- `PY` is `python3.12`.
- No stack. No `rm -r`, and no `rm` on a computed path. Revert mutations with `cp` from the scratchpad or `git checkout -- <file>`, then confirm `git status --short`.

**Commands:**
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 $PY -I -B -m unittest discover -s tests -t . -p 'test_second_expected*.py'` -- expected: OK (39 at planning; 40 after: +1 recipe test, the pin and refusal tests replaced in place).
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 $PY -I -B -m unittest discover -s tests -t . -p 'test_second_dataset*.py'` -- expected: OK (29 at planning; 30 after).
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 $PY -I -B -m unittest discover -s tests -t . -p test_readme_second_dataset.py` -- expected: OK (17).
- (loop) `cd python && $PY -B -m tests.second_expected compare > "$SCRATCH/e21-8-compare.log"; echo rc=$?; tail -1 "$SCRATCH/e21-8-compare.log"` -- expected: rc=0, `205 of 205 match`.
- (loop) `git diff --stat HEAD -- expected data _bmad-output/implementation-artifacts/review-sheet-second-dataset.md _bmad-output/implementation-artifacts/review-sheet-second-dataset-delta-chase.md; shasum -a 256 _bmad-output/implementation-artifacts/review-sheet-second-dataset*.md` -- expected: no diff output; the hashes are `SHEET_PIN` and `DELTA_SHEET_PIN`.
- (loop) `git diff -U0 HEAD -- python/tests/test_second_expected.py | grep -E '^-.*[0-9a-f]{64}'` -- expected: no output (no pin removed or changed).
- (once) `bash ci/tests/python-unit.test.sh > "$SCRATCH/e21-8-python-unit.log" 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' "$SCRATCH/e21-8-python-unit.log"` -- expected: PASS, no FAIL/ERROR. Name any DW-578 flake; do not fix it.
- (once) `bash ci/static-checks.sh > "$SCRATCH/e21-8-static.log" 2>&1; echo rc=$?` -- expected: rc=0.

**Shared surfaces:**
- `write_sheet`'s behavior for the delta sheet: the only caller is `main` (`sheet delta`), plus the tests in `test_second_expected.py`.
- The pin table: `SHEET_PIN` gains a sibling, `DELTA_SHEET_PIN`.
- The test names in `test_second_expected.py`: the recipe names two of them, and the recipe test pins that they exist.
- `NoClaim`'s scan reads every new line of these four files. `stated_figures` scans `python/`, so watch the commit ids in the new text.
- Standing criterion: every test added or changed passes on a fresh environment, in either order. The tests read the repository and write only to their own temporary folders.

**Planned mutations (Rule 19), one per AC, each reverted:**
- AC 1 (refusal): restore `not delta and` in `write_sheet`'s guard -> `test_the_sheet_commands_never_change_an_existing_approved_sheet` red (the delta sheet is rewritten).
- AC 1 (no write on same bytes): `write_sheet` rewrites a sheet whose bytes are the same -> the same test red (the write-mode observation).
- AC 1 (pin): change one word of the delta branch's opening text in `sheet()` -> `test_each_sheet_stays_the_bytes_s7_approved` red for the delta sheet.
- AC 2: remove `DELTA_SHEET_PIN` from the helper's docstring -> `test_the_recipe_names_every_pin_an_owner_change_moves` red.
- AC 3: remove the `CLAIM_SKIP` sentence from `NoClaim`'s docstring -> the new claim test red.
- AC 4: covered by the diff-stat, hash and pin-diff commands. Do not mutate an expected file or a sheet in the checkout.

**Mutations run (Rule 19), each reverted (git diff identical to the pre-mutation state):**
- mutation: `write_sheet` guard restored to `not delta and os.path.exists(path)` -> `test_the_sheet_commands_never_change_an_existing_approved_sheet` red (the delta sheet is rewritten)
- mutation: `write_sheet` no longer returns early on same bytes (it rewrites them) -> `test_the_sheet_commands_never_change_an_existing_approved_sheet` red (a write-mode open of the sheet, both sheets)
- mutation: one word of the delta sheet's rule text changed in `DELTA_GROUPS` (`have been` -> `had been`) -> `test_each_sheet_stays_the_bytes_s7_approved` red for the delta sheet (sha256 71193b3f... against the pin)
- mutation: `DELTA_SHEET_PIN` renamed in the helper's docstring -> `test_the_recipe_names_every_pin_an_owner_change_moves` red
- mutation: recipe step 5 (the `FigureSkipTest` file names) replaced by a stub, step 8 still naming `FigureSkipTest` -> `test_the_recipe_names_every_pin_an_owner_change_moves` red ("step 5 of the recipe")
- AC 4 has no mutation line: the spec forbids mutating an expected file or a sheet in the checkout; its pins are the diff-stat, hash and pin-diff commands above, and the delta-sheet pin has its mutation under AC 1.
- mutation: `CLAIM_SKIP` removed from `NoClaim`'s docstring -> `test_the_noclaim_docstring_names_claim_skip_and_each_exempt_folder` red

**QA pass (2026-12-14), each mutation reverted (diff identical to the pre-mutation state):**
- (QA) test file: `python/tests/test_second_expected.py`, new `test_an_approved_sheet_keeps_its_bytes_and_its_time_whatever_way_the_text_differs` (the modification time is the witness for "never written", so a write route the open-mode watcher cannot see is caught; five kinds of difference are refused through three spellings of the root)
- (QA) mutation: `write_sheet` guard restored to `not delta and os.path.exists(path)` -> the new test and `test_the_sheet_commands_never_change_an_existing_approved_sheet` (delta) red
- (QA) mutation: `write_sheet` no longer returns early on same bytes -> the new test and the existing refusal test (both sheets) red
- (QA) mutation: same bytes rewritten through `pathlib.Path.write_bytes` -> only the new test red (the open-mode watcher in the existing test stays green)
- (QA) mutation: one word of `DELTA_GROUPS` changed -> `test_each_sheet_stays_the_bytes_s7_approved` red for the delta sheet
- (QA) mutation: recipe step 6 names `DELTA_SHEET` for `DELTA_SHEET_PIN` -> `test_the_recipe_names_every_pin_an_owner_change_moves` red ("step 6")
- (QA) mutation: `_bmad/` dropped from `NoClaim`'s docstring -> `test_the_noclaim_docstring_names_claim_skip_and_each_exempt_folder` red

**Code review 1 (2026-12-14): patches and mutations, each reverted with `cp` from the scratchpad (files byte-identical to the patched state, `git status --short` and `git diff` unchanged):**
- Patched: the recipe is now nine steps in an order that works (dropped owner, new owner's sheet, changed rule, then `files`/`pins`, the sheets, their pins once the review is recorded, the test counts, `FigureSkipTest`, `compare`); its intro says `files` writes over the approved files and nothing is committed before the recorded review. The recipe test checks the intro, the step numbers in order (no duplicate), each step's pin, and the snapshot date through `writer.as_of()`. `grouped()`'s delta advice and the refusal message name the recipe. The dead `approved` read and the QA docstring's history prefix are gone.
- mutation: the bodies of recipe steps 1 (dropped owner) and 4 (`files`/`pins`) swapped, numbers kept -> `test_the_recipe_names_every_pin_an_owner_change_moves` red ("step 1 of the recipe")
- mutation: `grouped()`'s delta advice restored to "add it to DELTA_GROUPS" -> `test_a_delta_owner_that_no_delta_group_takes_stops_the_delta_sheet` red
- mutation: the refusal message's "A change needs a recorded new review: follow the recipe ..." sentence dropped -> `test_the_sheet_commands_never_change_an_existing_approved_sheet` red (both sheets)
- mutation (AC 4): one hex digit of `PINS["stop-buying"]` changed in `test_second_expected.py` (no approved file touched) -> `test_each_file_equals_its_pin` red (owner `stop-buying`)
- Measured after the patches: `test_second_expected*.py` 41 OK; `test_second_dataset*.py` 30 OK (the Auto Run Result's 33 predates the double-collection fix); `test_readme_second_dataset.py` 17 OK; `compare` rc=0, 205 of 205 match; diff over `expected`, `data` and both sheets empty; sheet sha256 `0e79a3b6...` and `2100b1cb...` equal `SHEET_PIN` and `DELTA_SHEET_PIN`; no pin line removed or changed.
- F-14, once after the last patch: `ci/tests/python-unit.test.sh` PASS (2023 tests, no FAIL/ERROR, no DW-578 flake seen); `ci/static-checks.sh` rc=0 (45 PASS, no FAIL). No stack, no slot. Story status after this review: `done` (sprint-status set by `sprint_plan.py generate --set`).

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `write_sheet` now treats both approved sheets alike: no file writes it, same bytes write nothing (never opened for writing), different bytes raise `ValueError` ("is approved (S-7)"). `DELTA_SHEET_PIN` sits beside `SHEET_PIN`. The helper's docstring, recipe (eight steps naming every pin) and comments describe S-7 as recorded. `NoClaim`'s docstring names the `CLAIM_SKIP` exemption.

**Files changed.**
- `python/tests/second_expected.py`: `write_sheet` guard for both sheets; docstring, recipe, `SHEET_OWNERS` and `DELTA_GROUPS` comments.
- `python/tests/test_second_expected.py`: `DELTA_SHEET_PIN`; `test_each_sheet_stays_the_bytes_s7_approved`; `test_the_sheet_commands_never_change_an_existing_approved_sheet`; `test_the_recipe_names_every_pin_an_owner_change_moves` (per step); comments.
- `python/tests/test_second_dataset.py`: `NoClaim` docstring sentence only.
- `python/tests/test_second_dataset_claim.py`: `test_the_noclaim_docstring_names_claim_skip_and_each_exempt_folder`.
- This spec.

**Review.** 20 findings: high 0, medium 2, low 13, false 5. Patched: 2 medium (recipe step order; per-step recipe test), 3 low (double collection of `NoClaim` in the claim module, 2 rows; a dead `assertNotEqual`). Rejected: every other row, with its reason in the Review Triage Log. Deferred: none. Patched entries by verdict: medium 2.

**Follow-up review recommended: true.** Two medium entries were patched. Unverified risk: the rewritten per-step recipe test (regex split of the docstring) and the renumbered recipe were checked by the mutation and the loop runs, but no reviewer saw the patched text.

**Verification.** Loop: `test_second_expected*.py` 40 OK; `test_second_dataset*.py` 33 run OK (the runner counts inherited methods; 29 before and 30 by definition after, 33 includes `NoClaim` run once per module that holds it); `test_readme_second_dataset.py` 17 OK; `compare` rc=0, 205 of 205 match; diff over `expected`, `data` and both sheets empty; sheet hashes `0e79a3b6...` and `2100b1cb...` equal `SHEET_PIN` and `DELTA_SHEET_PIN`; no pin line changed. Once: `ci/tests/python-unit.test.sh` PASS (2022 tests, no FAIL/ERROR, no flake seen); `ci/static-checks.sh` rc=0. No stack, no slot.

**Residual risks.** The refusal is shown only in a temporary root, as the spec requires; the pin tests tie the checkout's bytes to S-7. No held file edited; footprint extensions: the four existing `python/tests/` files above.
