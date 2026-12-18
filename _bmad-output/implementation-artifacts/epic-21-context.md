# Epic 21 Context: The second dataset and its generator

<!-- Generated from planning artifacts. Regenerate with compile-epic-context if planning docs change. -->

## Goal

A person installing OcuDocket picks a generated second dataset with one setting and sees a decision list for it. This shows the decisions come from rules and were not fitted to the supplied data, and it earns the "Build Your Own Dataset" bonus. The full FR-39 scope stands (the owner reversed U-238): the second dataset has `expected/` answers that were reviewed once (S-7), the tests reproduce them exactly, the two readers agree on it, and the install compares figures against them. Stories 21.1 to 21.7 delivered the generator, the committed dataset, the one-setting install, the retro fixes, the reviewed expected answers (extended to Epic 26's `chase-overdue-shipments` owner) and the README's recorded "checked" wording. S-7 is recorded: both review sheets were approved. Story 21.8, the last fix before the epic merges, makes the tooling keep both approved sheets exactly as approved and makes its text describe S-7 as recorded. This is planned work in step `second-dataset` and must never delay the must-ship steps.

## Stories

- Story 21.1: Generate a whole dataset from a seed and a snapshot date (done)
- Story 21.2: Commit one generated dataset with its manifest (done)
- Story 21.3: Install with the second dataset by one setting (done)
- Story 21.4: Epic 21 retro fixes (done)
- Story 21.5: Restore the second dataset's reviewed expected answers and its figure comparison (done)
- Story 21.6: Epic 21 burn-down: the second dataset's expected answers after Epic 26 (done)
- Story 21.7: Say that the second dataset's figures were checked, now that S-7 is recorded (done)
- Story 21.8: Keep both approved review sheets as the owner approved them

## Requirements & Constraints

- **What exists:** the generator (`python/ocudocket_tools/`, standard library only, byte-identical output per seed and date, runnable on the host and in the instance); `data/second/` (seed `1`, snapshot `2026-12-11`, 17 CSV files and a manifest: never hand-edit or regenerate it); `expected/second/2026-12-11/` (the ten original owner files plus `chase-overdue-shipments`; `second_expected compare` reports 205 of 205 matching); the main review sheet `review-sheet-second-dataset.md` and the delta sheet `review-sheet-second-dataset-delta-chase.md` in `_bmad-output/implementation-artifacts/`; the README part `docs/readme/12-second-dataset.md`; the `NoClaim` guard in the tier 1 tests.
- **S-7 as recorded (2026-12-14):** the Contest Planner, on the owner's explicit instruction, approved both sheets (main sheet as at `a678ddda`, 198 figures; chase delta as at `22189351`, 7 figures). The basis was an independent recompute from the `data/second` CSV files plus a review. Reviewed files and sheets are never regenerated without a new recorded review.
- **The recorded claim (21.7, amended):** a line saying the second (or generated) dataset's figures were checked or reviewed is allowed only in the README's own text (its parts under `docs/readme/` and the assembled `README.md`, where Story 30.1's Bonus Table may use the same words) and only in the recorded wording: "checked against the CSV files by an independent recompute and a review". Any other such line, and any "by hand" claim, fails `NoClaim`.
- **Story 21.8 must deliver:**
  - Neither approved sheet is rewritten by `second_expected sheet` or `sheet delta`: the delta sheet's bytes are pinned like the main sheet's, the writer refuses to change either existing approved sheet, and the test that asserted `sheet delta` rewrites the delta sheet now asserts the refusal.
  - The helper's docstring, the regeneration recipe and the test names describe S-7 as recorded: the approved owners' `PINS` entries and both sheets change only with a recorded new review; a new owner gets its own sheet and review, and the recipe names every pin that must change (including the hard-coded delta pins); a dropped owner's file is removed with `git rm`.
  - `NoClaim`'s docstring states that the planning and tooling folders are exempt.
  - No expected file, no `PINS` value and neither sheet's bytes change.
- **Out of scope:** the rounded-baskets wording condition from the S-7 review (DW-777) and the Bonus Table belong to Story 30.1; the wording pass on planning text that says "reviewed once by a person" is deferred to Epic 30.
- **The five-kinds check stays:** on `second`, each kind lists a decision or states its own no-decision reason, and no call answers 500.
- **Public text:** committed text is public; claim only what is true and recorded. US spelling.

## Technical Decisions

- **Expected-answer layout:** files live only at `expected/<dataset>/<as-of>/<owner>.json` as `{"figures": {"<name>": <value>}}`. Nothing else in the repository states an expected figure, including the README. ObjectScript reads them only through `Rules.Bridge`.
- **Rounding:** a figure matching its engine owner's `ROUNDED` pattern may differ by at most 1; every other figure, and the two readers' agreement, must match exactly.
- **One installer path (AD-12):** `dataset_fetch.generated()` is the one definition of a generated dataset; the `SKIP` line prints only for a generated dataset with no `expected/` folder for its as-of date.
- **Steps (AD-23):** never edit `release/steps`; tests pass steps in `OCUDOCKET_STEPS`.
- **README rules:** parts live under `docs/readme/`; `ci/readme.py check` validates them.
- **Footprint:** `expected/second/`, README part 12 and the second-dataset test helpers (`python/tests/second_expected.py`, `test_second_expected.py`, `test_second_dataset.py`) are this epic's own. Never touch `expected/supplied/`, the two approved sheets or the S-7-pinned files. Re-read the held-files list before touching anything outside the footprint (Epic 33 holds the install-tier scripts other than `second.sh`, the CI workflow, `docker-compose.yml`, `.gitignore` and `demo/**`).

## UX & Interaction Patterns

- On `second`, the four task checks show their figures with no marks, plus one muted line, verbatim: "The README's answers are for the supplied dataset as of Friday, December 11, 2026. This screen is on other data, so nothing is compared."

## Cross-Story Dependencies

- 21.8 comes from the whole-epic retrospective (`epic-21-retro-2026-12-14.md`, E21R-1 to E21R-4 and the E21R-9 docstring line); the retro's verdict and the epic's merge wait for it. It changes tooling guards, tests and text only, never the expected files, `PINS` values or sheet bytes.
- Story 30.1 owns the Bonus Table row for this bonus and DW-777; any public text there that claims the figures are checked must use 21.7's recorded wording.
