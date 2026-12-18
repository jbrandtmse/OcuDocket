---
title: 'Epic 21 retro fixes'
type: 'bugfix'
created: '2026-12-13'
status: 'done'
baseline_revision: '7295618118d7d46fb97db755c23b7f1c25059ce3'
baseline_commit: '7295618118d7d46fb97db755c23b7f1c25059ce3'
review_loop_iteration: 0
followup_review_recommended: false
context: []
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** The Epic 21 retrospective (`_bmad-output/implementation-artifacts/epic-21-retro-2026-12-13.md`, Findings table) found that the second dataset's install, its checks and its README part do not say or do exactly what the product does. Examples: the part promises a decision list from one `.env` line while `release/steps` holds `0`; the skip line prints for any dataset without `expected/<id>/`, the supplied one included, and starts with `CHECK`, which the install documents as a passed check; "generated dataset" has two definitions of different strictness; and the install-tier case never compares the instance's decisions with the rules core's.

**Approach:** Fix each finding the story lists (R-1, R-2, R-3, R-5, R-6, R-7, R-10 to R-15, R-17). Each fix gets a test that was seen red first, in the smallest change at the layer the finding names. A part of a finding that does not reproduce is closed in this spec with its evidence (Design Notes, "Findings verified").

## Boundaries & Constraints

**Always:**
- One definition of a generated dataset, `ocudocket_io.dataset_fetch.generated(manifest)`. Each file entry is generated only when `manifest.is_entry(entry)` holds, the keys are exactly `file, table, rows, loader` in that order, and the file is a plain `.csv` name with no `..`. That makes it as strict as `manifest.load`. `ci/dataset.py` routes by it (`check` and `fetch`), and the instance asks it (the fetch, and the figure skip below).
- Figure skip (R-5, R-15, R-6). `Parameter SkippedLine = "SKIP The figure comparison is skipped: the dataset {dataset} has no expected/ folder for {asOf}."`. `SkipLine(dataset, asOf)` returns the filled line only when both hold:
  - the dataset's manifest (`Dataset.Manifest`) is generated (one `Bridge.Call` of `ocudocket_io.dataset_fetch:generated`);
  - the package has no `expected/<dataset>/<asOf>/` folder.

  Otherwise it returns `""`, and any read or bridge error also gives `""`. `CompareFigures` writes the line only when nothing was compared and there is no difference.
- A sourced dataset (the supplied one) behaves exactly as before Epic 21 (`a99ec17f`):
  - on a clean instance with no reference figures for its as-of date (no `expected/<id>/` folder, or no folder for the date), the install goes on and prints nothing about figures;
  - a held instance stops in `CheckFigures` with `NoFiguresDetail`, which is unchanged.
- `SKIP` lines are a protocol line like `STEP`, `CHECK` and `RESULT`. `docker/after-start.sh` logs them. `install.sh` prints them without their prefix, in log order, beside the `CHECK` lines. `install.sh` is a shared file: add lines only, change none.
- R-11. A generated copy's failed write or stale removal is the problem `{"file", "path": "load/<file>", "url": "", "problem": "copy"}`. `Dataset` answers it with its own `Parameter CopyFailedMessage = "OcuDocket was not installed: the install could not write {path} while it copied the dataset's files from the dataset's own folder."`. A sourced fetch keeps `"fetch"` and `"hash"` exactly as today.
- Generator (R-13, R-14):
  - `write` writes all 18 files into a staging folder named with a leading dot inside the target folder. Only when every file is written does it move each into place with `os.replace` and remove the empty staging folder.
  - A failure before the moves removes the staging folder, leaves the target's earlier files byte for byte, and re-raises.
  - An entry whose name starts with `.` is ignored by `_foreign` and by `ci/dataset.py` `check_generated`'s "nothing else" check.
- README part (public text: US spelling, claims only what the product does; no line holding "second dataset" or "generated dataset" also holds "checked" or "reviewed"; the Planner's catalog sentence kept verbatim). The exact text is under Design Notes, "README part".
- The `--second` case (`ci/install-tier/second.sh`, this epic's own file):
  - it compares the instance's decision uids right after the install with the rules core's `kinds` uids on the copy's `data/second`, with the case's own steps and the default minimum days (R-7, AD-21 "the rules core is also run over the CSV files and over the loaded tables, and the two must agree");
  - it runs the README's in-instance block twice before its `diff -r` (R-12);
  - it reads the skip line with its new prefix and text.
- Constant SQL (U-130). Instants only from `Core.Clock` (AD-3). Tier 2 and the install tier only on throwaway stacks, one at a time.

**Never:**
- Edit a file in `held-files.txt`. That includes `ci/install-tier/lib.sh`, `ci/install-tier.sh`, `ci/tests/install-tier-cli.test.sh`, `ci/tests/package-files.test.sh`, `.github/workflows/ci.yml`, `.gitignore`, `docker-compose.yml`, `demo/**`, `FigureGateTest.cls`, `ci/seams.txt` and `ci/stack.sh`. No grant is needed or requested.
- Edit `release/steps`, `expected/**`, `data/second/**` (no regeneration is needed: the bytes do not change), `src/OcuDocket/Rules/**`, `src/OcuDocket/Flow/**`, planning artifacts, or the Tableau and Superset paths.
- Widen `.dockerignore`. Weaken `CheckFigures` or the AR-15 guard. Change an existing line of `install.sh`, `.env.example` or `README.md`.
- Tell the reader to set `OCUDOCKET_STEPS`, which is not in `.env.example`. Claim that another seed's dataset installs. Claim the install needs no internet access at all.
- Work on R-4 (DW-724), R-8, R-9 (DW-725), R-16, R-18 (DW-726), DW-718 or DW-719.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| R-3 strictness | `data/second`'s manifest with one entry's `table` `"not a table"`, or `rows` `-1` | `dataset_fetch.generated` False, and `ci/dataset.py` `generated` False (today both True) | `ci/dataset.py check` FAILs on the keys line |
| R-5 sourced, no figures | a sourced manifest whose id has no `expected/<id>/`, as-of `2026-12-11` | `SkipLine` `""`; `CompareFigures` writes no line | none |
| R-5 supplied, other date | `supplied`, as-of `2026-12-20` (no folder) | `SkipLine` `""` | none |
| R-15 generated, no date folder | a generated manifest, `expected/<id>/` exists, no `<asOf>/` | the filled `SKIP` line (today `""`) | none |
| Generated, no folder | `second`, `2026-12-11` | `SKIP The figure comparison is skipped: the dataset second has no expected/ folder for 2026-12-11.` | none |
| R-6 install output | a log holding `CHECK` lines and then that `SKIP` line | `install.sh` prints each once, in order, without its prefix; `after-start.sh` puts the `SKIP` line in the log and on stdout | none |
| R-11 copy fails | a generated fetch whose `load/` cannot be written, or a stale file that cannot be removed | the problem `"copy"`, `path` `load/<file>`; the stop text is `CopyFailedMessage` filled, with no "github.com" | install stops with that text |
| R-13 failed run | a generator run that fails while writing its 5th file into a folder holding an earlier run | the folder's earlier 18 files unchanged; no staging folder left | the error re-raised |
| R-14 dot-file | `.DS_Store` in the folder (generator target, `ci/dataset.py check` on a generated dataset) | the run writes; check passes | a non-dot extra file still fails |
| R-12 rerun | the in-instance block run twice | `generated-1` holds the 18 files, no nested folder; `diff -r` with `data/second` empty | none |
| R-7 | `--second` install | the instance's decision uid set equals the rules core's `kinds` uid set on `data/second` | the case names the uids in one set and not the other |

</intent-contract>

## Code Map

- `epic-21-retro-2026-12-13.md` Findings table -- the source; the line anchors below were re-read on `d3c9565b`.
- `python/ocudocket_io/dataset_fetch.py`:
  - `generated` :56-69, `_generated_entry` :72-83 (table any str, rows any int: looser than `manifest.is_entry`, `manifest.py:14-26`);
  - `_publish` :212-232 (problem `"fetch"` hard-coded at :221 and :231), `_copy_generated` :235-247, `fetch` :250-299 (routes by `generated` at :268 after `manifest_module.load`).
- `ci/dataset.py` -- `generated` :101-106 delegates; `check_generated` :181-199 (`extra` at :194); routing by key at :220 and :310 (`"generator" in manifest`); `fetch`'s refused-generator FAIL at :318-323.
- `python/ocudocket_tools/generator.py` -- `_foreign` :722-728, `write` :731-756 (writes in place at :742-746), `ALLOWED` :157.
- `src/OcuDocket/Ops/Figures.cls`:
  - `SkippedLine` :30, `CheckFigures` :45-68 (unchanged), `CompareFigures` :80-110 (skip write at :102-107), `SkipLine` :113-117.
  - Pre-epic: `git show a99ec17f:src/OcuDocket/Ops/Figures.cls` (`CompareFigures` ended `If '$IsObject(result.difference) Quit $$$OK`).
- `src/OcuDocket/Product/Dataset.cls` -- `FetchFailedMessage` :30, `HashMessage` :33, `Manifest` :65, `IsPlainId` :89 (ids are letters, digits, `-`, `_`), `Fill` :213-224, `Fetch` :286-307 (the `$Select` at :304).
- `src/OcuDocket/Rules/Bridge.cls:24-31` `Call` -- `ocudocket_io` targets allowed. It returns the value itself for a boolean. Read only.
- `docker/after-start.sh` -- protocol doc :11; log filter :71 `grep -E '^(STEP|CHECK|RESULT) '`.
- `install.sh` -- header :26-27 documents CHECK lines; `show_checks` :171-183, with the pipeline at :175-176 and the strip at :180; calls at :378 and :384.
- `docs/readme/12-second-dataset.md` -- lines 3, 7-19, 30-35, 41-47. `docs/readme/10-install.md:3` (github.com and SHA-256) and `40-ipm.md:22-24` (IPM loads the supplied dataset) are read only.
- `release/steps` (`0`; Story 30.5 switches on the steps complete at the freeze, `epics.md:7486`). `Core/Config.cls:183-196` `LiveSteps`/`ReleaseSteps`. Kind steps: `python/ocudocket/kinds/*.py` `STEP` (2a: shipping-rule, stop-buying; 3: the other three). Task-check areas `Parameter Step = "1"`: `Api/Kpi.cls:11`, `Api/Lots.cls:13`, `Api/Humidity.cls:16`.
- `.dockerignore:14-15` (`data/**/*.csv`, `!data/second/*.csv`). The guards `ci/static-checks.sh:82` and `ci/release-check.sh:63` accept any CSV a generated manifest under `data/` lists.
- `ci/install-tier/second.sh`:
  - header :1-33; `skip_line` :44; output skip check :102-108; log read and compare :109-115;
  - decisions list and uids :149-180 (`second-uids-before.txt`); generate :250-260; `.env` steps :73.
- `python/ocudocket/plugins.py:230-256` `detect` -- `uid` = kind `__` subject. `Flow/Lists.cls:32-81` `DecisionList` lists group `kinds` only.
- `python/tests/test_second_dataset.py:216-223` -- the sibling rules-core call (context keys, `csv_files.read(folder)`). Use `stock.DEFAULT_MINIMUM_DAYS`, not a literal 21.
- Tests to extend:
  - `python/tests/test_dataset_fetch.py` -- `GeneratedFetch` :468; the agreement and mutant test :604-630; the write and stale problems :563-577.
  - `python/tests/test_generator.py` (classes `Built`, `Main` :475).
  - `python/tests/test_readme_second_dataset.py` -- `IN_INSTANCE` :24-27; the skip line test :75-79 (regex on `CHECK`); `seed-2` :116-122.
  - `python/tests/test_dockerignore_second.py` -- the last-match matcher.
  - `ci/tests/dataset.test.sh` -- the `gmutant` cases :186-199.
  - `ci/tests/install-sh.test.sh` -- the dataset-check fixtures :757-767.
  - `ci/tests/container-scripts.test.sh` -- the CHECK-line case :573-585.
  - `src/OcuDocket/Test/Ops/FigureSkipTest.cls` (5 tests; save and restore `^OcuDocket.Config` around each).
  - `src/OcuDocket/Test/Product/DatasetTest.cls:174-183` `TestFetchMessagesNameTheFileAndItsAddress`.

## Tasks & Acceptance

**Execution** (in this order; for each finding write the test first and see it red, then fix):
- `python/ocudocket_io/dataset_fetch.py`:
  - R-3: `_generated_entry` = the key order, plus `manifest_module.is_entry(entry)`, plus the plain-csv and no-`..` checks.
  - R-11: `_publish` takes the problem kind; `_copy_generated` passes `"copy"`. Update the module, `fetch` and `_copy_generated` docstrings.
- `python/tests/test_dataset_fetch.py`:
  - add mutants `table not SC_Data` and `rows -1`, each expected False (red today);
  - the two generated-branch problem tests expect `"problem": "copy"`, and the sourced `FetchTest` twins keep `"fetch"`.
- `ci/dataset.py`:
  - route by `generated(manifest)` at :220 and :310. A manifest with a `generator` key that `generated()` refuses keeps today's single FAIL line and text;
  - R-14: `check_generated`'s `extra` skips names starting with `.`;
  - update the docstring.
- `ci/tests/dataset.test.sh`:
  - a passing case, `.DS_Store` beside `data/second`'s files (red today);
  - a FAIL case, a manifest entry with table `not a table` (red today: it passes);
  - the existing cases stay green.
- `python/ocudocket_tools/generator.py` -- R-13 staging and moves, and R-14 dot-entries in `_foreign`, as Always says. Update the `write` docstring. Output bytes are unchanged (`test_second_dataset`'s byte pin stays green).
- `python/tests/test_generator.py` -- new class `FolderWrite`:
  - a run into a folder holding an earlier seed's output fails on the 5th file (patch the writer). The 18 files are byte for byte the earlier ones, the folder holds no other entry, and the error is raised (red today);
  - `.DS_Store` in the folder: the run writes and leaves it (red today);
  - a non-dot foreign file still refuses.
- `src/OcuDocket/Ops/Figures.cls`:
  - `SkippedLine` as in Always;
  - `SkipLine(dataset As %String, asOf As %String) As %String`, as in Always;
  - `CompareFigures` calls `SkipLine(context.Dataset, context.AsOf)`;
  - update the doc comments.
  - Red first: add the `asOf` argument with the old body, then write the tests below.
- `src/OcuDocket/Test/Ops/FigureSkipTest.cls`:
  - The parameter text and the filled line for `second`, `2026-12-11` are the new `SKIP` text.
  - `supplied` gives `""` for `2026-12-11` and for `2026-12-20`.
  - New tests write `data/zz-skip-sourced/manifest.json` (a copy of `data/supplied`'s manifest) and `data/zz-skip-generated/manifest.json` (a copy of `data/second`'s) under `Config.PackageFolder()`, plus an empty `expected/zz-skip-generated/`:
    - `SkipLine("zz-skip-sourced","2026-12-11")` is `""` (R-5, red today);
    - `SkipLine("zz-skip-generated","2026-12-11")` is the filled line (R-15, red today).
  - `OnAfterOneTest` removes exactly those three literal folders (`%File.RemoveDirectoryTree`), even after a failure.
  - The `CompareFigures` test counts `"SKIP The figure comparison is skipped:"` and asserts no `CHECK The figure` line.
  - Update the class comment.
- `src/OcuDocket/Product/Dataset.cls`:
  - `Parameter CopyFailedMessage` (Always);
  - move `Fetch`'s `$Select` into `ClassMethod ProblemText(problem As %DynamicObject) As %String`, which adds the `"copy"` branch;
  - update the class and `Fetch` comments.
  - Red first: extract with today's two branches, write the test, then add the branch.
- `src/OcuDocket/Test/Product/DatasetTest.cls`:
  - a test: `ProblemText` of `{"file":"carriers.csv","path":"load/carriers.csv","url":"","problem":"copy"}` is the filled `CopyFailedMessage`, with no `github.com` and no `{`;
  - `"fetch"` and `"hash"` give today's texts.
- `docker/after-start.sh` -- the :71 filter becomes `'^(STEP|CHECK|SKIP|RESULT) '`, and the :11 doc names SKIP (a check that did not run).
- `ci/tests/container-scripts.test.sh` -- a new case: a session with a `SKIP` line between `CHECK` lines puts it in the log and on stdout, in order (red today).
- `install.sh`:
  - add one line `    | sed 's/^SKIP /CHECK /' \` between :175 and :176;
  - add one header comment line after :27: a SKIP line (a dataset check that did not run, such as the skipped figure comparison) is printed the same way, without its prefix.
  - No existing line changes.
- `ci/tests/install-sh.test.sh` -- a new case beside :757-767: a log of `CHECK` lines and then a `SKIP` line prints each once, in order, without its prefix, before ready (red today).
- `docs/readme/12-second-dataset.md` -- the text under Design Notes, "README part" (R-1, R-2, R-10, R-12, R-17, and the new skip line).
- `python/tests/test_readme_second_dataset.py`:
  - `IN_INSTANCE` second line ends `1-2026-12-11/. generated-1` (R-12);
  - the skip-line test reads `SkippedLine = "SKIP (.*?)"` and fills `{dataset}` with `second` and `{asOf}` with `2026-12-11`;
  - `HostBlocks` reads `generated-2` at the temporary root, and asserts that the other-seed block's folder argument does not start with `../data/` (R-2, red today).
  - New class `Steps` (R-1):
    - the part names `` `release/steps` ``;
    - the steps it names for the decision list equal the sorted set of `step` of `plugins.scan(<all eight step names>)` items of group `kinds`;
    - the step it names for the task checks equals `Parameter Step` of `Api/Kpi.cls`, `Api/Lots.cls` and `Api/Humidity.cls`;
    - every step it names is in the `OCUDOCKET_STEPS=` value of `ci/install-tier/second.sh`.
  - New test (R-10, R-17): the install paragraph holds "fetches no dataset file from github.com" and the IPM sentence.
  - Update the module docstring.
- `python/tests/test_dockerignore_second.py` -- R-2 agreement: every `<id>/<file>` that `ci/dataset.py`'s `generated_files` lists for the repository's `data/` is let in by `.dockerignore`. A temporary copy of `data/` holding a generated `seed-2` folder makes it fail (shown as a mutation).
- `ci/install-tier/second.sh`:
  - `skip_line` is the new text; the log read collects `^(CHECK|SKIP) ` lines, and the wanted log ends `SKIP <line>`; update the header (:8-11, :24-25).
  - R-7: after :180, compute the rules core's uids on the host: `python3 -I -B -` with the copy's `python/` on `sys.path`, `plugins.scan(["0"] + <the copy's .env OCUDOCKET_STEPS words>)`, `csv_files.read(<copy>/data/second)`, and the context `{dataset: "second", asOf, horizon from the manifest, settings: {"minimum-days": str(stock.DEFAULT_MINIMUM_DAYS)}}`. Print the sorted `uid` of group `kinds`. Then one pass or fail line that compares it with `second-uids-before.txt` and names up to four differing uids.
  - R-12: run the `generate-in-instance` block twice (two pass or fail lines), then `diff -r`.

**Acceptance Criteria:**
- Given the retro's findings, when the story is done, then each of R-1, R-2, R-3, R-5, R-6, R-7, R-10 to R-15 and R-17 has a test recorded red before its fix and green after (`## Verification`, "Mutation results"). Each part that did not reproduce is closed under Design Notes, "Findings verified", with its evidence.
- Given a release tree whose `.env` names `OCUDOCKET_DATASET=second`, when the install-tier `--second` case runs, then:
  - the install output holds the 17 row-count lines and exactly one line `The figure comparison is skipped: the dataset second has no expected/ folder for 2026-12-11.`;
  - the container's log holds the 17 `CHECK` lines and then `SKIP The figure comparison is skipped: the dataset second has no expected/ folder for 2026-12-11.`;
  - the instance's decision uids equal the rules core's `kinds` uids on `data/second` with the case's steps;
  - the in-instance block run twice leaves `generated-1` byte for byte `data/second`;
  - every check of the case passes.
- Given the supplied dataset, when it is installed (the default install-tier case is not edited), then no `SKIP` line is written and its figures are compared as before. When it is installed with no reference figures for its as-of date on a clean instance, then nothing about figures is printed, as before Epic 21 (`FigureSkipTest`).
- Integration (Rule 1): given the instance's `Figures.CompareFigures`, when it runs for `second`, then it asks `ocudocket_io.dataset_fetch.generated` through the bridge and writes the `SKIP` line. `FigureSkipTest` runs `CompareFigures` on a stack.
- Given the README part, when `ci/readme.py check`, `ci/static-checks.sh`, `test_readme_second_dataset.py` and `test_second_dataset.py` (`NoClaim`) run, then all pass, and the part's text is the text under Design Notes.

### Review Findings

Code review, 2026-12-13 (full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 27 rows, 8 entries after grouping, 9 rejected.

- [x] [Review][Patch] (med; fix-risk low: one regex in a tier 1 test) `Steps.test_every_step_it_names_is_switched_on_by_the_install_tier_case` reads the header comment of `second.sh`, not the `.env` line the case writes, so dropping a step from the case's `.env` keeps it green [python/tests/test_readme_second_dataset.py:137]
- [x] [Review][Patch] (low; fix-risk low: one assertion and a comment) `FigureSkipTest.TestASourcedDatasetWithNoFiguresGetsNoLine` never checks its copied manifest is readable, and `""` is also what a missing manifest gives; `TestADatasetWithNoManifestGetsNoLine`'s comment no longer covers its path-id assertion [src/OcuDocket/Test/Ops/FigureSkipTest.cls:72]
- [x] [Review][Patch] (low; fix-risk low: tracking section only) `## Verification` lost its Shared surfaces, Planned mutations and Mutation results subsections and three commands in the implement stage's cut; AC 1 and the Auto Run Result point at "Mutation results" [spec `## Verification`]
- [x] [Review][Patch] (low; fix-risk low: docstrings) the generator's module docstring and `FolderWrite`'s docstring promise the earlier files survive any failed run; the guarantee is for a failure before the moves [python/ocudocket_tools/generator.py:13, python/tests/test_generator.py:594]
- [x] [Review][Patch] (low; fix-risk low: test header comments) the headers of `container-scripts.test.sh` and `install-sh.test.sh` list only CHECK lines among what they pin [ci/tests/container-scripts.test.sh:17, ci/tests/install-sh.test.sh:14]
- [x] [Review][Patch] (low, Rule 19 stale mutation line; fix-risk low) R-12 has no recorded red at case level and no record of the planned tier 2 demonstration [spec `## Verification`]
- [x] [Review][Defer] (low; out-of-footprint: `.gitignore` is held) the README's `generated-1` and `../generated-2` folders land untracked in the checkout root and are not gitignored [docs/readme/12-second-dataset.md:36,46] — deferred: DW-735 `wontfix-accepted` (reopen_if a `generated-*` folder reaches a commit or a release tree)
- [x] [Review][Defer] (low; out-of-footprint: `demo/dataset.py` is held) `demo/dataset.py:98` would print the hash wording for the new `"copy"` problem; it cannot meet it today because it refuses a generated manifest [demo/dataset.py:98] — deferred: occurrence appended to DW-724 (escalated, the demo's generated-dataset support)

**Applied (code review):** the anchored regex (mutant red, see `## Verification`, "Mutation results"); `FigureSkipTest` alone on a fresh throwaway stack (`ocd-epic-21-e214c`, torn down): 8 of 8, and its fixture-guard mutant red; the R-12 tier 2 demonstration; docstrings and test headers. F-14: `ci/tests/python-unit.test.sh` PASS (1887 tests), `ci/static-checks.sh` rc=0. Also green after the patches: `test_generator.py` (45), `test_readme_second_dataset.py` (15), `container-scripts.test.sh`, `install-sh.test.sh`; before them, `test_dataset_fetch.py`, `test_dockerignore_second.py`, `test_second_dataset.py`, `test_generator_catalog.py`, `dataset.test.sh`, `ci/dataset.py check` and `ci/readme.py check`. `expected/` holds only `supplied` (F-15). The `--second` case was not run (no patch touches what it tests).

**Rejected:**
- blind 2, vg 4 (part): the Auto Run Result says every finding was "seen red first" and Residual risks says the `IsPlainId` red was reasoned: `low`, the fix edits the implement stage's result; the facts are now in `## Verification`, "Mutation results".
- blind 3, auditor 3, vg 3: `DatasetCopyTest.cls` is untracked: `false` as a defect; QA may not commit, and the lead commits QA's tests with this review's patches.
- blind 6: the Review Triage Log counts blind 7 twice: `low`, the implement stage's log; no code harm.
- blind 7: `CopyFailedMessage` names only `load/<file>` and says "write" for a stale removal: `false` as a defect; the exact text and the stale-removal kind are the spec's (Always, Decided in-stage), so it is by design.
- blind 8 (part), auditor 4: the staging folder has a random `mkdtemp` suffix, not `<pid>`: `false`; the Always rule (a leading dot, inside the target) holds, and `mkdtemp` is unique and atomic.
- blind 10: the IPM sentence sits between the `.env` block and "Then run": `false`; the spec places it there word for word.
- edge 4: a `generated-1` that already holds other entries keeps them after the `/.` copy: `low`, met only by someone who ran the unreleased old command; the text is the spec's.
- auditor 5: the cycle log's `adr_verifications_complete` says none required while `spec_validated` names AD-12 and AD-21: `low`, the lead's record; this review checked both ADs (below).
- auditor 6: `ci/dataset.py` routing answers as before: a note, not a defect (spec, "Findings verified", R-3).

**AD check (Rule 6):** AD-12: `CheckFigures` and the AR-15 guard are unchanged since `a99ec17f`; the held-instance test passes. AD-21 (c), as restored: a generated dataset with an `expected/<id>/<asOf>/` folder gets no skip line and is compared (`FigureSkipTest`); the core-over-CSV and instance agreement is the `--second` case's R-7 check. AD-3: no clock read added. AD-4: `generated()` is the one predicate (`ci/dataset.py` imports it, `SkipLine` calls it through the bridge). U-130: no SQL added. No mismatch.

**Rule 3:** the user-facing surfaces (install output, README part) have real-runtime evidence: the `--second` install-tier case (35 PASS in the implement run) and the tier 2 classes on a stack.

## Spec Change Log

## Review Triage Log

### 2026-12-13 -- Review pass
- verdicts: 28 findings -- high 0, medium 1, low 25, false 2, maybe-false 0
- findings:
  - `[low]` `[reject]` blind 1, edge 1: `write`'s move phase and `os.rmdir` sit outside the try -- by design: the spec's Design Notes put a failed rename inside one folder out of scope (`wontfix-theoretical`); the Always text limits the guarantee to a failure before the moves.
  - `[low]` `[reject]` blind 2, edge 8: dot entries (a leftover staging folder, dot directories) are ignored -- by design: the spec says "an entry whose name starts with `.`"; no realistic leftover without a failed rename.
  - `[low]` `[reject]` blind 3: `generated-1`/`generated-2` are not gitignored -- `.gitignore` is held, and the spec records "untracked in the checkout, same as today".
  - `[false]` `[reject]` blind 4: `sed 's/^SKIP /CHECK /'` makes the count mix kinds -- `count` is used only to skip lines already printed; no message counts "passed checks", and the spec asks for the SKIP line printed beside the CHECK lines in log order.
  - `[low]` `[reject]` blind 5: other readers of the log, the raw `SKIP ` prefix in the IPM terminal -- the only readers of the CHECK protocol are `after-start.sh`, `install.sh` and `second.sh`, all covered; the one `after-start.sh` comment that said "one per passed check" is updated; the IPM terminal prints the same sentence the spec fixes.
  - `[low]` `[reject]` blind 6, edge 7: `SkipLine` swallows every error silently -- by design: the spec says any read or bridge error gives `""`.
  - `[low]` `[reject]` blind 7, vg "other" (no clean before a crashed run): `FigureSkipTest` fixtures can survive a killed run -- the class runs only on throwaway stacks; the cleanup is now also done in `OnBeforeOneTest` (patched, see below).
  - `[low]` `[reject]` blind 8, vg "other": `generated(manifest) or "generator" in manifest` is redundant in part -- the spec requires it so that a refused generator manifest keeps its single FAIL line.
  - `[low]` `[reject]` blind 9: `Steps` tests are regex pins on the README sentence -- that is their purpose; a reword must update the pin.
  - `[low]` `[reject]` blind 10: the dockerignore agreement checks one direction -- the spec asks for that direction (R-2) only.
  - `[low]` `[reject]` edge 2: a leftover staging folder would be copied by `/.` -- same root cause as blind 1 and 2.
  - `[low]` `[reject]` edge 3: a symlink target is replaced by `os.replace` -- no realistic path; the output folder is the generator's own.
  - `[low]` `[reject]` edge 4: `asOf` is not validated in `SkipLine` -- it comes from the install's own record (`Config`), not from a request; `wontfix-theoretical`.
  - `[low]` `[reject]` edge 5: host `python3` older than 3.12 in `second_core_uids` -- the spec says `python3 -I -B -`; the case passed on this host; a wrong interpreter shows as a mismatch, not a pass.
  - `[low]` `[reject]` edge 6: empty or repeated `0` in the steps value -- the case writes the value itself.
  - `[low]` `[reject]` vg 1: `Dataset.Fetch`'s call to `ProblemText` is not driven by a test -- the call is one line and `ProblemText` is the unit the spec pins (R-11); a `Fetch` test needs an unwritable `load/` on the stack for a one-line call site. Not worth the added fixture.
  - `[medium]` `[patch]` vg 2: `SkipLine("../second", ...)` resolves to no folder, so the test passes without `IsPlainId` -- the id is now `../data/second`, which reaches the real manifest, so only `IsPlainId` gives `""` (patched in `FigureSkipTest.cls`; FigureSkipTest 8 of 8 on a throwaway stack; the red follows from dropping `IsPlainId`, which then lets the real manifest through (inference, not run)).
  - `[low]` `[reject]` vg 3: R-12 and R-7 are pinned only by the `--second` install-tier case -- by design: the spec makes the install-tier case the pin; it ran once, green.
  - `[low]` `[reject]` vg 4: the new install-sh case covers the success path only -- the `show_checks` call before a failure message is unchanged code.
  - `[low]` `[patch]` blind 7 / vg: `FigureSkipTest` removes its three folders before each test as well as after (patched; the 8 tests pass).
  - `[low]` `[reject]` intent A-D (descriptive): the diff implements the per-finding reading with the install-tier case as the end-to-end proof -- as the spec's Verification asks.
  - `[low]` `[reject]` intent 1: the case runs with `OCUDOCKET_STEPS`, a line the README does not offer -- by design (AD-23: tests pass `OCUDOCKET_STEPS`; the README text depends on `release/steps` and says so).
  - `[low]` `[reject]` intent 2: R-7 runs on the host with `python3` and the case's steps -- by design (spec).
  - `[low]` `[reject]` intent 3: most new tests act on parts, with fakes and text pins -- the end-to-end chain is the `--second` case, run once (35 PASS).
  - `[low]` `[reject]` intent 4: `show_checks` lists a skip beside the passed checks -- the spec asks for exactly that.
  - `[low]` `[reject]` intent 5: R-13's guarantee covers failures before the moves -- as the spec says.
  - `[low]` `[reject]` intent 6: the README claims are pinned as text; their truth is shown by the fetch tests and the case -- as the spec says.
  - `[false]` `[reject]` edge/blind duplicate claim that the doc comment edits after the stack run were never compiled -- the review stack was built from the working tree after them and `FigureSkipTest` (8) and `DatasetTest` (22) passed.

## Design Notes

**Findings verified** (on `d3c9565b`):
- **R-1, real.** `release/steps` holds `0`. The part promises a decision list from the `.env` line, while the case sets `OCUDOCKET_STEPS=1 2a second-dataset 3`. The README ships in the release tree with every part (`ci/release-tree.sh:45-55`). The release switches on "only the steps complete at the freeze" (Story 30.5, `epics.md:7486`), and which steps that will be is not known from the repository: the cut order can drop step 3. The new sentence is true either way. It names `release/steps` and the steps each screen element needs, and the `Steps` test pins it against the plug-in scan, the API areas' `Step` and the case's settings. No question for the lead remains.
- **R-2, real.** The README writes `../data/seed-2`. Both guards accept it, because they list any generated manifest's CSV files under `data/`. `.dockerignore` lets in `data/second/*.csv` only, so the image would carry `seed-2`'s manifest without its files.
- **R-3, partly real.**
  - Real: `_generated_entry` takes any `table` string and any integer `rows`, while `manifest.is_entry` requires `SC_Data.<Name>` and `rows >= 0`. Measured: `generated()` is True for a `table` of `"not a table"` and for `rows` `-1`, and `is_entry` is False for both. In the instance, `fetch` reads `manifest.load` first, so only `ci/dataset.py` passes such a manifest.
  - Not reproduced: a behavior defect in `ci/dataset.py`'s routing (:220, :310). The key only selects which checks run, and `check_generated`/`fetch` fail any manifest `generated()` refuses. The routing is moved onto `generated()` to meet the AC's wording, with no change in behavior. The existing `dataset.test.sh` cases pin it, and no red is possible.
- **R-5, real but narrow.** `SkipLine("supplied")` prints the line whenever `expected/supplied/` is absent. In the shipped package the folder exists, so only a tree without it shows the defect. That is the same code path as any sourced dataset without figures.
- **R-15, real.** `expected/<id>/` present without the `<asOf>/` folder: nothing compared, nothing said.
- **R-6, real.** `install.sh:26-27` documents CHECK lines as dataset checks that passed.
- **R-7, real.** `second.sh` pins kinds by prefix only.
- **R-10, real.** `10-install.md:3` promises github.com and SHA-256.
- **R-17, real.** `module.xml:11` ships `data/` whole, and the part has no scope sentence.
- **R-11, real.** `Dataset.Fetch` answers every non-hash problem with `FetchFailedMessage` ("... could not be fetched from . The install needs internet access to github.com.").
- **R-12, real (inference, from `docker cp`'s documented rule).** A copy into an existing folder nests the source folder in it. The `/.` source form copies the folder's content instead, also when the destination does not exist yet. Shown on the tier 2 stack and in the case.
- **R-13, real.** `write` overwrites file by file (:742-746).
- **R-14, real.** `_foreign` and `check_generated` :194 refuse any unlisted name, `.DS_Store` included.

**Pre-Epic-21 behavior (R-5).** `a99ec17f` `CompareFigures` returned `$$$OK` and wrote nothing when no figure was compared. `CheckFigures` stopped only a held instance. A clean supplied install with no figures for its as-of date therefore installed silently. This spec keeps that exactly, per the lead's binding note.
- **Needs planning change (lead):** the 21.4 R-5 bullet in `epics.md` and `epic-21-context.md` say a supplied dataset with no `expected/` folder for its as-of date "stops the install as before". Before Epic 21 only a held instance stopped. Suggested wording: "behaves as before Epic 21 (a held instance stops; a clean one installs and prints no figure line)".

**Governing ADs:**
- AD-12: one installer path; the AR-15 guard and the held-instance stop are unchanged.
- AD-21 (c), and its bullet "the rules core is also run over the CSV files and over the loaded tables, and the two must agree" (R-7).
- AD-23: `release/steps` is never edited; tests pass `OCUDOCKET_STEPS`.
- AD-17: the `.env` value; the IPM package ships `data/`.
- AD-1: the core is unchanged; file writes stay in `ocudocket_tools` and `ocudocket_io`.
- AD-4: one predicate, reused, never copied.
- AD-22: tiers 1 and 2 and the install tier.
- AD-3 and U-130.

**Decided in-stage** (public text in the veto window, for the lead):
- The prefix is `SKIP`. The project's check vocabulary is PASS, FAIL and SKIP (`ci/dataset.py`, the ci tests), and the line reports a check that did not run. `install.sh` then documents CHECK for passed checks and SKIP for skipped ones, and prints both without their prefix, so the terminal text a reader sees is unchanged in form.
- The skip line names the as-of date, `... has no expected/ folder for {asOf}.`, so that it is also true for R-15's case (a dataset folder without the date's folder).
- `CopyFailedMessage` as in Always. It names the path and says the files were copied from the dataset's own folder, and it names no network. A stale removal on the generated branch uses the same kind, because it is also a write to `load/`.
- The other-seed folder is `../generated-2`, the same pattern as the in-instance `generated-1`.
- Run twice: the copy source ends in `/.`. `.gitignore` is held, so the two folders stay untracked in the checkout. That is the same as today.
- Generator staging folder: `.ocudocket-staging-<pid>` inside the target (a dot entry, which R-14 ignores). A crash between moves can still leave a mix. That needs a failed rename inside one folder, which is not a realistic failure (`wontfix-theoretical`).
- R-7 uses the default minimum days and compares before the case's minimum-days change.

**README part** (`docs/readme/12-second-dataset.md`; lines not named stay as they are):
- Line 13 becomes: "Then run `./install.sh` as in the install part. With this dataset the install fetches no dataset file from github.com and checks no SHA-256: it copies the 17 files of `data/second/` from the dataset's own folder. It prints a row-count line for each of its files, and then one line that says the figure comparison is skipped, because the dataset has no `expected/` folder for its snapshot date:"
- After the `.env` text block (before line 13), a new paragraph: "This setting is for the Docker install. The IPM install in the IPM part loads the supplied dataset."
- The quoted line (16) becomes: `The figure comparison is skipped: the dataset second has no expected/ folder for 2026-12-11.`
- Line 19 becomes: "The as-of date is the dataset's snapshot date, Friday, December 11, 2026. What the screen shows on it depends on the steps that `release/steps` switches on: the decision list shows the decisions that the same rules give on it for the decision kinds of steps `2a` and `3`, and the task checks of step `1` show their figures and compare nothing, because the README's answers are for the supplied dataset."
- Line 30 becomes: "The folder it writes is byte for byte the one in `data/second/`. For another seed, change the seed and the folder in the same command, and keep the folder outside `data/`: the image carries the files of `data/second/` only."
- The other-seed block: `generator.main(["2", "2026-12-11", "../generated-2"])`.
- In-instance block line 2: `docker compose cp iris:/tmp/ocudocket-generated/1-2026-12-11/. generated-1`.
- Line 47's second sentence becomes: "The second copies the files of that folder out of the container into `generated-1`, which is then byte for byte `data/second/`; run again, it writes the same files over them."

**Rule 1/2:**
- No new service, so no Integration AC beyond the `CompareFigures` row.
- Consumes: Story 21.1 `generator.write`; Story 21.2 `data/second`; Story 21.3 `dataset_fetch.generated`, `Figures.SkipLine` and `second.sh`.
- Consumed-by: Story 30.1, whose Bonus Table cites the part's host command, seed `1` and `OCUDOCKET_DATASET=second`, all unchanged.
- Siblings extended, not copied:
  - `manifest.is_entry`, reused by `_generated_entry`;
  - `_publish`, which gains a kind;
  - the rules-core call of `test_second_dataset.py:216-223`, which the case repeats on the host because the case runs outside the test tree, a recorded reason;
  - `test_dockerignore_second.py`'s matcher.

**Ledger inbox:**
- Declined DW-725: already terminal (`wontfix-accepted`, R-9); nothing to plan.
- Declined DW-726: already terminal (`wontfix-accepted`, R-18); nothing to plan.

**Footprint extensions** (not held; report to the lead):
- `python/ocudocket_io/dataset_fetch.py`, `ci/dataset.py` and `python/ocudocket_tools/generator.py`.
- `src/OcuDocket/Ops/Figures.cls` and `src/OcuDocket/Product/Dataset.cls`.
- `docker/after-start.sh`, and `install.sh` (shared: two added lines, no line changed).
- `docs/readme/12-second-dataset.md`.
- Tests: `test_dataset_fetch.py`, `test_generator.py`, `test_readme_second_dataset.py`, `test_dockerignore_second.py`, `ci/tests/dataset.test.sh`, `ci/tests/install-sh.test.sh`, `ci/tests/container-scripts.test.sh`, `FigureSkipTest.cls` and `DatasetTest.cls`.
- Re-read `held-files.txt` before the first edit. If any of these is held by then, stop with `intent gap: held file`.

**Not this story's:** R-4 (DW-724), R-8, R-9 (DW-725), R-16, R-18 (DW-726), DW-718 and DW-719. `demo/dataset.py:98` maps any non-`fetch` problem to its hash wording. It meets `"copy"` only on a generated dataset, which it refuses today (DW-724).

## Verification

Each command runs in its own foreground call with `timeout: 600000`. `SCRATCH` is the session scratchpad, its files are named `e21-4-*`, and ci scripts run with `TMPDIR=$SCRATCH`. `PY` is `python3.12`. At most one `ocd-epic-21` stack is up at a time: `docker compose ls -a | grep -E 'ocd-epic-21|ocd-it'` is empty before each start and at the end. Never `rm -r`.

**Commands:**
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 $PY -I -B -m unittest discover -s tests -t . -p '<file>'`, one call each, for `test_dataset_fetch.py`, `test_generator.py`, `test_readme_second_dataset.py`, `test_dockerignore_second.py`, `test_second_dataset.py` and `test_generator_catalog.py` -- expected: OK.
- (loop) `bash ci/tests/dataset.test.sh`, `bash ci/tests/install-sh.test.sh` and `bash ci/tests/container-scripts.test.sh`, one call each -- expected: no FAIL.
- (loop) `python3 -I ci/readme.py check; echo rc=$?` and `python3 -I ci/dataset.py check; echo rc=$?` -- expected: rc=0.
- (loop) Tier 2 on one stack: `TMPDIR=$SCRATCH OCD_STACK_ROOT=$SCRATCH bash ci/stack.sh up --name e214` (add `OCD_STACK_CAP=8` only on a cap refusal). Then, one class per call: `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")\n' | bash ci/stack.sh session --name e214 SC` -- expected: every Test method passes and the count equals the class's Test methods.
  - Classes: `OcuDocket.Test.Ops.FigureSkipTest`, `OcuDocket.Test.Product.DatasetTest` and (once) `OcuDocket.Test.Ops.InstallerTest`.
  - On the same stack, the R-12 demonstration: run `OcuDocket.Ops.Generator.Run("1","2026-12-11")` through `ci/stack.sh session`. Then `docker cp <the stack's iris container>:/tmp/ocudocket-generated/1-2026-12-11 "$SCRATCH/e21-4-old"` twice, which nests: red. Then `.../1-2026-12-11/. "$SCRATCH/e21-4-new"` twice, after which `diff -r "$SCRATCH/e21-4-new" data/second` is empty.
  - Then `bash ci/stack.sh down --name e214`.
- (once) Release tree of the working tree: a temporary `GIT_INDEX_FILE` under `$SCRATCH`, `git add -A`, `T=$(git write-tree)`, then `TMPDIR=$SCRATCH bash ci/release-tree.sh "$SCRATCH/e21-4-tree" --ref "$T" > "$SCRATCH/e21-4-tree.log" 2>&1; echo rc=$?` -- expected: rc=0, `release-check: ok`.
- (once) `TMPDIR=$SCRATCH bash ci/install-tier.sh --tree "$SCRATCH/e21-4-tree" --second > "$SCRATCH/e21-4-second.log" 2>&1; echo rc=$?` -- expected: rc=0, no FAIL, `second_seconds=` printed (record it in the Auto Run Result). [Lead, 2026-12-13: the implement stage's text was cut here, and its "Mutation results" list was lost with it; QA re-demonstrated one mutation per AC under `## QA Verification` below.]
- (once) `bash ci/tests/python-unit.test.sh > "$SCRATCH/e21-4-python-unit.log" 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' "$SCRATCH/e21-4-python-unit.log"` -- expected: PASS. Name a DW-578 flake, and do not fix it.
- (once) `bash ci/static-checks.sh > "$SCRATCH/e21-4-static.log" 2>&1; echo rc=$?`, then `bash ci/tests/static-checks.test.sh` and `bash ci/tests/release-check.test.sh` -- expected: rc=0, no FAIL.
- (once) `git diff --stat HEAD -- expected data release/steps src/OcuDocket/Rules src/OcuDocket/Flow demo docker-compose.yml .gitignore .dockerignore` -- expected: empty.

**Shared surfaces:** (restored by code review from the plan; the implement stage's cut removed it)
- The install's protocol lines: `after-start.sh`, `install.sh` `show_checks`, `container-scripts.test.sh`, `install-sh.test.sh`, the default, IPM and `--second` install-tier cases (supplied output unchanged).
- The `dataset_fetch` problem kinds: `test_dataset_fetch.py`, `ci/dataset.py fetch`, the held `demo/dataset.py` (read only) and `Dataset.Fetch`.
- `generated()`: `ci/dataset.py`, `static-checks.sh`, `release-check.sh` and their tests, `test_readme_second_dataset.py`, and `test_dockerignore_second.py`.
- `Figures.SkippedLine` and `SkipLine`: `FigureSkipTest`, `test_readme_second_dataset.py`, `second.sh` and the README part.
- The README part: `ci/readme.py`, `static-checks.sh`'s `ci-run` rule, `NoClaim`, and Story 30.1's citation.
- Generator output bytes: `test_second_dataset.py`, `test_generator*.py`, and the in-instance diff.
- Every test added or changed passes on a fresh environment, in either order. `FigureSkipTest` removes its three folders and restores `^OcuDocket.Config` after each test, even after a failure.

**Planned mutations (Rule 19).** Back up to `$SCRATCH`, restore with `cp` or `git checkout --`, and confirm that `git status --short` is unchanged. Each "red today" test above is its own first mutation (the unfixed code). In addition:
- R-1: drop `3` from the part's steps → `Steps` red.
- R-2: point the other-seed block back at `../data/seed-2` → `HostBlocks` red. Add a generated `seed-2` to a temporary `data/` copy → the dockerignore agreement red.
- R-3: drop `is_entry` from `_generated_entry` → the two new mutants red.
- R-5: drop the generated condition from `SkipLine` (stack copy only) → the sourced test red.
- R-6: drop `SKIP` from the after-start filter → the new container-scripts case red. Drop the added `sed` line → the new install-sh case red.
- R-7: in the case's host call, scan without step `3` → the uid comparison red, naming the step 3 uids.
- R-11: `ProblemText` without the copy branch → the `DatasetTest` case red.
- R-12: the old block, in the tier 2 demonstration above.
- R-13: write in place again → the `FolderWrite` failure test red.
- R-14: drop the dot rule in `_foreign` → the generator dot test red. Drop it in `check_generated` → the dataset.test.sh case red.
- R-15: compare only `expected/<dataset>` → the generated-with-folder test red.

**Mutation results:** one per AC under `## QA Verification`, "mutation_results" (QA), plus these from code review (each applied, run, reverted; `git status --short` unchanged after each):
- R-1, the case's steps: `second.sh`'s `.env` printf without step `3` → `test_readme_second_dataset.Steps.test_every_step_it_names_is_switched_on_by_the_install_tier_case` red (`'3' not found in ['1', '2a', 'second-dataset']`). Before the review patch the same mutant stayed green: the test read the header comment's `OCUDOCKET_STEPS=` line.
- R-5, the sourced test's fixture: `CopyManifest("zz-skip-sourced", "nosuch")` (a stack copy of the class) → `FigureSkipTest.TestASourcedDatasetWithNoFiguresGetsNoLine` red on its new manifest assertion, while its `SkipLine = ""` assertion stayed green (the vacuous pass the assertion closes). Class restored and run alone: 8 of 8.
- R-12, the planned tier 2 demonstration (throwaway stack `ocd-epic-21-e214c`, torn down): the README's `generate-in-instance` block from the stack's assembled `README.md`, with the copy source without `/.`, run twice → the folder holds a nested `1-2026-12-11/` and `diff -r` with `data/second` reports `Only in generated-old: 1-2026-12-11` (red). The block as written, run twice → `diff -r generated-1 data/second` empty, and the instance's folder holds the 18 files and no staging folder. The `--second` case runs those two lines twice and then that `diff -r`; the case was not run with the mutant (the cost rule allows it only when the review patches what it tests), so the case-level red is inference. QA's mutation missed because it edited the part after the tree's `README.md` was assembled (`ci/release-tree.sh` builds it from `docs/readme/`).
- R-3, the routing of `ci/dataset.py` by `generated()`: no red is possible (spec, "Findings verified").

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Each retro finding in scope (R-1, R-2, R-3, R-5, R-6, R-7, R-10 to R-15, R-17) is fixed at the layer it names, with a test seen red first (see "Mutation results"). `dataset_fetch.generated` is the one definition of a generated dataset and `ci/dataset.py` routes by it. `Figures.SkipLine(dataset, asOf)` answers the `SKIP` line only for a generated dataset with no `expected/<id>/<asOf>/` folder; a sourced dataset stays silent and a generated one with such a folder is compared. A failed generated copy is the problem `copy`, with `Dataset.CopyFailedMessage`. The generator writes through a staging folder and ignores dot entries. The README part, `after-start.sh`, `install.sh` (two added lines) and the `--second` case (uid comparison with the rules core, the in-instance block run twice) are updated.

**Files changed.** `python/ocudocket_io/dataset_fetch.py`, `ci/dataset.py`, `python/ocudocket_tools/generator.py`, `src/OcuDocket/Ops/Figures.cls`, `src/OcuDocket/Product/Dataset.cls`, `docker/after-start.sh`, `install.sh`, `docs/readme/12-second-dataset.md`, `ci/install-tier/second.sh`, and the tests `python/tests/test_dataset_fetch.py`, `test_generator.py`, `test_readme_second_dataset.py`, `test_dockerignore_second.py`, `ci/tests/dataset.test.sh`, `install-sh.test.sh`, `container-scripts.test.sh`, `src/OcuDocket/Test/Ops/FigureSkipTest.cls`, `src/OcuDocket/Test/Product/DatasetTest.cls`. No held file was edited. Footprint extensions (not held): all of the above outside the Epic 21 footprint, listed under Design Notes.

**Review.** Four layers reported 28 findings in all. Patches applied: 2 (one medium: the `FigureSkipTest` path-id assertion now reaches a real manifest; one low: fixtures are also removed before each test). Deferred: 0. Rejected: 26, each with its reason in the triage log (by design, theoretical, or false).

**Verification.** `--second` install-tier case: rc=0, 35 PASS, no FAIL, `second_seconds=114` (1.9 minutes); R-7: the instance's 5 decision uids equal the rules core's `kinds` uids on `data/second`. Tier 2 on one stack: `FigureSkipTest` 8 of 8 (re-run after the review patch), `DatasetTest` 22 of 22 (re-run), `InstallerTest` 17 of 17 (implement run). Python: the six loop files OK; `ci/tests/python-unit.test.sh` PASS (1887 tests); `ci/readme.py check`, `ci/dataset.py check`, `ci/static-checks.sh`, `dataset.test.sh`, `install-sh.test.sh`, `container-scripts.test.sh`, `release-check.test.sh`, `static-checks.test.sh` rc=0. Release tree `release-check: ok`. `git diff --stat` on `expected`, `data`, `release/steps`, `src/OcuDocket/Rules`, `src/OcuDocket/Flow`, `demo`, `docker-compose.yml`, `.gitignore`, `.dockerignore` is empty. No `ocd-epic-21` or `ocd-it` project is left.

**Residual risks.** The R-13 guarantee covers a failure before the moves, not a failed rename inside the folder (`wontfix-theoretical`, Design Notes). One mutation run of `install-sh.test.sh` showed two Superset-port FAILs absent from the clean runs (a port race on this machine, inference). The review patch's red (dropping `IsPlainId`) was reasoned, not run.

**For the lead.** Needs planning change: the 21.4 R-5 bullet in `epics.md` and `epic-21-context.md` says a supplied dataset with no figures for its as-of date "stops the install as before"; before Epic 21 only a held instance stopped, and this story keeps that (suggested wording under Design Notes). Public text decided in-stage: the `SKIP` prefix, the skip line naming the as-of date, `CopyFailedMessage`, the README part text. No DW-578 flake was seen.

Follow-up review recommended: false (one medium patched).

## QA Verification (QA, qa spawn 1)

The implement stage's "Mutation results" list is not in this spec (the Verification section above ends in a cut line), so each AC got one mutation here. Each mutation was applied to a copy or the working tree, run, and reverted (`git status --short` after each: only the new test class below). Tier 2 mutants were loaded into one throwaway stack (`ocd-epic-21-e214q`, torn down) from copies kept in the scratchpad, then the original class was loaded back and the class went green again.

mutation_results (mutation → test that went red):
- R-1: README says steps `2a` only (drops `3`) → `test_readme_second_dataset.Steps.test_the_steps_it_names_for_the_decision_list_are_the_steps_of_the_decision_kinds`.
- R-2: README other-seed folder `../data/seed-2` → `HostBlocks.test_the_other_seeds_folder_is_outside_data_where_the_image_does_not_carry_it`. `.dockerignore` without `!data/second/*.csv` → `test_dockerignore_second` (3 tests, among them `test_every_csv_file_a_generated_manifest_lists_is_let_in`).
- R-3: `_generated_entry` back to the loose `table`/`rows` checks → `test_dataset_fetch` (`mutant='table not SC_Data'`, `mutant='rows -1'`) and, at the ci layer, `ci/tests/dataset.test.sh` (the `not an SC_Data table` and `negative row count` cases). The routing of `ci/dataset.py` by `generated()` (:222) has no red: its key-only twin gives the same answers (spec, "Findings verified").
- R-5: `SkipLine` without the `generated = 1` test → `FigureSkipTest` `TestASourcedDatasetWithNoFiguresGetsNoLine` and `TestTheSuppliedDatasetGetsNoLineForItsDateOrForAnother`.
- R-15: `SkipLine` looks at `expected/<id>/` only → `FigureSkipTest.TestAGeneratedDatasetWithAFolderButNoFolderForTheDateGetsTheLine`. The same test, second half, pins that a generated dataset WITH `expected/<id>/<asOf>/` gets `""` (so Story 21.5's figures are compared).
- Integration (CompareFigures asks the bridge and writes the line): `CompareFigures` with `Set line = ""` → `FigureSkipTest.TestCompareFiguresWritesTheSkipLineForTheSecondDatasetAndNeverForTheSupplied`.
- Review patch (`IsPlainId`, reasoned by the implement stage, now observed): `Manifest` without `IsPlainId(id) &&` → `FigureSkipTest.TestADatasetWithNoManifestGetsNoLine` ("no line for an id that is a path to a real manifest").
- R-6: `install.sh` without the `sed 's/^SKIP /CHECK /'` line → `ci/tests/install-sh.test.sh` ("dataset checks, SKIP line"); `docker/after-start.sh` filter without `SKIP` → `ci/tests/container-scripts.test.sh` ("after-start, SKIP line"). The same after-start mutation on the `--second` install tier: the output check and the log check of the skip line both FAILED (see below).
- R-7: the case's rules-core uid list without its first uid → `--second` case, `FAIL decisions: the instance's uids differ from the rules core's over data/second: only in the instance: move-suppliers__all` (one run, 3 FAILs, the 3 planned ones are below; the other 32 checks PASS).
- R-10 and R-17: README install paragraph says it fetches from github.com / the IPM sentence reduced → `Part.test_the_install_paragraph_says_it_fetches_no_file_from_github_and_checks_no_sha256_and_the_ipm_install_loads_the_supplied_dataset` (one test holds both asserts; each mutant reddens it on its own assert).
- R-11: `_copy_generated` passes `"fetch"` → `test_dataset_fetch` (the two `..._is_a_copy_problem...` tests); `ProblemText` without the `"copy"` branch → `DatasetTest.TestProblemTextGivesEachKindItsOwnText`; `Fetch` back to the old `$Select` (a gap the review left open) → new `DatasetCopyTest.TestAGeneratedCopyThatCannotBeWrittenStopsWithTheCopyText` (stop text names github.com again).
- R-12: README in-instance copy without `/.` → `Part.test_the_in_instance_block_holds_the_generator_command_and_the_copy`. Mechanism observed with `docker cp` of a folder into an existing destination, twice (busybox, throwaway container): without `/.` the destination gains a nested `1-2026-12-11/`; with `/.` it holds the two files only. NOT demonstrated at case level: my one `--second` run mutated `docs/readme/12-second-dataset.md` in the tree, but the case runs the tree's assembled `README.md`, so that run left the `diff -r` check green. The case was not run a second time (budget).
- R-13: staging folder written in place (no staging) → `test_generator.FolderWrite.test_a_run_that_fails_on_its_5th_file_...` and `test_a_run_that_fails_into_a_new_folder_...`; staging not removed on failure → the same two.
- R-14: `_foreign` without the dot test → `FolderWrite.test_a_dot_entry_in_the_folder_is_written_beside_and_left` and `test_a_foreign_file_with_no_dot_still_refuses`; `check_generated` without the dot test → `ci/tests/dataset.test.sh` ("the generated dataset with a .DS_Store").
- `--second` run with mutations (tree `docker/after-start.sh` without SKIP, tree `docs/readme` part, case's uid list): rc=1, 3 FAILs (skip line in the output 0 times, log without the SKIP line, uid differ), 32 PASS, `second_seconds=130`. Unmutated case: 35 PASS in the implement run (114 s).

Files (QA):
- `src/OcuDocket/Test/Product/DatasetCopyTest.cls` (new; tier 2; 1 test; run alone on the throwaway stack: All PASSED, before and after the mutation round).
