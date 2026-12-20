---
title: 'Story 30.24: Take in the published 1.0.1 changes and move the version to 1.0.2'
type: 'chore'
created: '2026-12-19'
status: 'done'
baseline_revision: '2654903d895a6cb553f7154ddaebd1507e020ac9'
baseline_commit: '2654903d895a6cb553f7154ddaebd1507e020ac9'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
warnings: ['oversized']
deferred:
  - summary: >-
      No test pins the release notes' intro version or the published "What changed in 1.0.1" section, and the notes' upgrade bullet names only a 1.0.0 volume.
    evidence: |-
      docs/release/notes.md line 3 names 1.0.2 and python/tests/test_release_docs.py check_notes has no version literal; deleting the 1.0.1 heading leaves every test green (found by the diff loop only). docker/after-start.sh refuses any volume whose saved package version differs, so a 1.0.1 volume is refused by 1.0.2 as well, and the bullet says nothing of it. Story 30.27 writes the 1.0.2 notes and can pin both.
    location: >-
      docs/release/notes.md:3, python/tests/test_release_docs.py check_notes
    severity: low
---

<intent-contract>

## Intent

**Problem:** `main` carries two published commits the build branch lacks (`8594acf`, and `d6ab4ab` = tag `v1.0.1`): the IPM Package Deployment and Online Demo bonus rows with their test, and version 1.0.1 in every version place and pin. The next release tree, built from this branch, would undo them, and it must ship as 1.0.2.

**Approach:** Apply `git diff v1.0.0 v1.0.1` to the branch, leaving out the files the release tree generates (`web/dist/`, `contract/ocudocket-api.json`, and `README.md`, see Design Notes). Then move every version place and every pin from 1.0.1 to 1.0.2 (pins first, red; then the values, green), the package-version mutant one past (1.0.3). Keep "What changed in 1.0.1" as published; write no 1.0.2 notes.

## Boundaries & Constraints

**Always:**
- The patch's text is placed as published, byte for byte (the build branch has not moved in any of its files since `3810984b`, so every hunk applies cleanly; see Design Notes).
- A version edit changes only the package's own version: `module.xml` `<Version>`, each `contract/*.json` `info.version` (10 files), `mcp/` and `web/` `package.json` `version` and each lock's line-3 root `version` and line-9 `packages[""].version`, the `McpServer` version in `mcp/src/server.ts`, and the intro sentence of `docs/release/notes.md`. Edit each by exact line, never by a file-wide replace.
- Every pin moves alike: the literal, its test names and its header comments.

**Never:**
- Never touch a dependency's version: `web/package-lock.json` holds `flru` 1.0.2 (line ~4790), `is-potential-custom-element-name` 1.0.1 (~5062) and two 1.0.0 entries; `web/package.json` holds `jsdom` 31.0.1.
- Never edit "What changed in 1.0.1" (its heading and three bullets) or add a 1.0.2 section to `docs/release/notes.md`: Story 30.27 places the owner-approved 1.0.2 notes.
- Never write `README.md` (one-line stub on this branch; the release tree assembles it), `web/dist/` or `contract/ocudocket-api.json` (both generated, untracked here).
- Never touch `docs/release/procedure.md`, `python/tests/test_release_docs.py` (their `v1.0.0` is the owner's first-release procedure, unchanged by 1.0.1), `docs/rehearsal/**` (records), `superset/**` (`version: 1.0.0` is the export format), `web/license-exceptions.json` (`BlueOak-1.0.0`), `ci/tests/superset-report.test.sh`, `ci/tests/web.test.sh`, `web/tools/checks.test.mjs`.
- No new public sentence; the only public-text change beyond the published rows is the version number in the notes' intro.
- No push, no tag, no hosted run, no stack (no pin needs an instance).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Patch applies | `$S/e30-24-main.patch` on HEAD | `git apply --check --exclude=README.md` rc 0; after apply, `git diff v1.0.1 --stat` over the patched paths is empty | README.md hunk rejected by design (stub); any other reject: stop, record, resolve toward main's text |
| Pins at 1.0.2, values at 1.0.1 | after Task 3 | package-version, package-files and server-version tests FAIL naming each 1.0.1 place | red is the expected evidence |
| Everything at 1.0.2 | after Task 4 | all three green; mutant "module.xml at 1.0.3" fails naming `module.xml Version is '1.0.3', not '1.0.2'` | none |
| Release tree | `ci/release-tree.sh` of the working tree | differs from `v1.0.1` only in version lines and `_bmad-output/` | any other difference: record in Verification with cause |

</intent-contract>

## Code Map

- `$S/e30-24-main.patch` -- `git diff --binary v1.0.0 v1.0.1 -- . ':(exclude)web/dist' ':(exclude)contract/ocudocket-api.json'`; 23 files. Planning dry run (temporary `GIT_INDEX_FILE`, `git apply --cached --exclude=README.md`): every hunk applied; the index then equals `v1.0.1` everywhere except generated or redacted files (`README.md`, `contract/ocudocket-api.json`, `web/dist/**`, `release/steps`, `docs/handoff/ocudocket-bmad-handoff.md`) and `_bmad-output/`.
- `README.md` -- on this branch the one line `# OcuDocket` (initial commit); the patch's hunk does not apply. `ci/release-tree.sh` (lines ~120-133) assembles `<out>/README.md` from `docs/readme/*.md`, so `docs/readme/05-bonus-table.md` carries the two rows into it.
- `docs/readme/05-bonus-table.md` -- patch adds the IPM Package Deployment and Online Demo rows (published text).
- `python/tests/test_readme_whole_entry.py` -- patch: `NOT_YET_PLACED = []` (line 74), two `PLACED_ROWS` entries, changed reds in `test_b` (~line 786) and `test_c` (~812).
- `ci/tests/package-version.test.sh` -- version pin: lines 2-3, 27 (comments), 36 (`want`), 63, 66, 73-74, 78 (bundle check), 115-120 (mutants; the module.xml mutant is "one past").
- `ci/tests/package-files.test.sh` -- line 3 comment, line 94 `("Version", ...)`.
- `mcp/test/server-version.test.mjs` -- lines 1, 10, 16; run with `node --test` from `mcp/` (no npm script; `ci/mcp-tests.sh` runs all mcp tests).
- `module.xml` line 6; `contract/{common,decisions,feeds,humidity,kpis,log,lots,settings,status,strip}.json` line 5; `mcp/package.json` line 3; `mcp/package-lock.json` lines 3, 9; `mcp/src/server.ts` line 32; `web/package.json` line 3; `web/package-lock.json` lines 3, 9; `docs/release/notes.md` line 3 -- the version places.
- `ci/contract.py bundle` -- builds `contract/ocudocket-api.json` with `info` from `contract/common.json`, so the bundle carries 1.0.2 (pinned by package-version's `bundle_check`).
- `ci/release-tree.sh` -- header: `<out> [--ref <tree-ish>] [--steps "<names>"]`; `v1.0.1:release/steps` is `0 1 2a health-view 3 soft-goods back-test`. It runs `npm ci` and `npm run build` in `<out>/web`, then `ci/release-check.sh`.

## Tasks & Acceptance

**Execution:**
1. `$S/e30-24-main.patch` -- generate it with the Code Map command; `git apply --check --exclude=README.md --whitespace=nowarn` must print nothing. Record the per-file result.
2. `python/tests/test_readme_whole_entry.py` -- red first: `git apply --include=python/tests/test_readme_whole_entry.py --whitespace=nowarn $S/e30-24-main.patch`; run it (Verification); expect FAIL naming IPM Package Deployment and/or Online Demo; record. Then `git apply --exclude=README.md --exclude=python/tests/test_readme_whole_entry.py --whitespace=nowarn $S/e30-24-main.patch`; the test is OK. Run the three version pins: all green at 1.0.1. Confirm `git diff v1.0.1 --stat -- <the 22 applied paths>` prints nothing.
3. `ci/tests/package-version.test.sh`, `ci/tests/package-files.test.sh`, `mcp/test/server-version.test.mjs` -- move every 1.0.1 to 1.0.2; "(the entry's release after 1.0.0)" becomes "(the entry's release after 1.0.1)" (lines 2, 27); the module.xml mutant becomes `version_mutant "module.xml at 1.0.3" module.xml "<Version>1.0.2</Version>" "<Version>1.0.3</Version>" "module.xml Version is '1.0.3', not '1.0.2'"`; the mcp header becomes "(Story 30.1; release 1.0.2)". Run the three: red; record the FAIL lines.
4. The version places of the Code Map -- 1.0.1 to 1.0.2, by exact line. `docs/release/notes.md`: only line 3 ("OcuDocket 1.0.1 is" to "OcuDocket 1.0.2 is"). Run the three pins: green.
5. Run the full Verification; record each result and the release-tree comparison in `## Verification`.

**Acceptance Criteria:**
- Given the published `v1.0.1`, when this story lands, then the patch is applied (minus `web/dist/`, `contract/ocudocket-api.json` and the stub `README.md`), and `git diff v1.0.1` over the tracked source (outside `_bmad-output/` and the generated or redacted files) shows only version lines moved to 1.0.2 and the pins' mutant at 1.0.3.
- Given the new head, when the three version pins run, then they pass at 1.0.2, and they failed at 1.0.1 (recorded).
- Given `docs/release/notes.md`, when diffed with `v1.0.1`, then the one changed line is the intro's version; "What changed in 1.0.1" is byte-identical.
- Given the release tree of the working tree, when compared with `v1.0.1`, then it differs only by the version move (including the bundle's `info.version`) and `_bmad-output/`; tier 1, `ci/static-checks.sh`, the package and README checks pass.

### Review Findings

Code review 2026-12-19 (tier full-opus: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 22 raw findings, 4 entries after grouping: 0 high, 2 med, 2 low; 9 rejected. Reviewer's own checks: `git diff v1.0.1 169e7a0c` over the files present in both (outside `_bmad-output/`, `README.md`, `docs/handoff/`, `release/steps`) shows only 1.0.1 to 1.0.2 lines plus the 1.0.3 mutant; no file was added on the branch, and only `web/dist/**` and `contract/ocudocket-api.json` are absent; all 22 non-generated files that `v1.0.0..v1.0.1` changed are in the diff; both locks change only lines 3 and 9; "What changed in 1.0.1" is byte-identical to the tag; `docs/readme/*.md` assembled as `ci/release-tree.sh` does is byte-identical to `v1.0.1:README.md`; `ci/contract.py bundle` differs from `v1.0.1`'s bundle only in `info.version`; package-version 6 PASS, package-files 99 PASS, server-version pass 1, `test_readme_whole_entry` 16 OK. Rule 3: exempt (version chore; the MCP server's version is checked on a started server). Rule 6: AD-14, AD-17, AD-18, AD-25 hold. Rule 2: no new helper.

- [x] [Review][Patch] AC 2: `server-version.test.mjs` had no `mutation:` line [mcp/test/server-version.test.mjs:16] — mutation applied, red observed, restored; line written in `## Verification`.
- [x] [Review][Defer] `docs/release/procedure.md` still walks the 1.0.0 release (tag, publish, GitHub release and redeploy name `v1.0.0`), and line 226 calls the two rows not yet placed [docs/release/procedure.md:88] — deferred: DW-856 `escalated owner=burndown` (unchanged since v1.0.1; the owner's release text; this spec's Never list keeps it).
- [x] [Review][Defer] "Tested on" says release run 50167149289 installed "the release tree, with the steps this release switches on", and 1.0.2 has no hosted run planned [docs/details/41-tested-on.md:13] — deferred: DW-857 `routed owner=30-27` (its "How it was tested" cites the page).
- [x] [Review][Defer] `test_readme_whole_entry` keeps its not-yet-placed machinery: a dead `check_bonus` branch, a stale comment, and the "repeated" and `check_placed` mutants no longer pin what they did [python/tests/test_readme_whole_entry.py:830] — deferred: DW-858 `wontfix-accepted` (AC 1 holds the file to v1.0.1's bytes; reopen_if a story edits it).

Rejected:
- false: the notes intro change was not a Planner veto item. The epic AC ("1.0.2 in every place 1.0.1 now is", from the Planner's brief) orders it, and 30.27 replaces the intro with the approved text.
- false: AC 4 depends on `--steps`. `procedure.md:20` and this spec both pass the release's steps, and `release/steps` (`0`) on the build branch is by design.
- false: the IPM row's `IsReady()` check names no namespace or wait. The row points to "Install into your own instance with IPM", which names the `SC` namespace and the background step at `11-ipm.md:38`; the row is the owner-approved published text.
- false: the header comments of package-version and package-files claim every version place. Each comment lists its places; that the notes intro has no pin is DW-855.
- low: the notes open with 1.0.2 over "What changed in 1.0.1" only, the upgrade bullet names a 1.0.0 volume, and nothing pins them (four layers). This is the known DW-855 (routed to 30.27, whose approved 1.0.2 notes cover any earlier version); no new instance.
- low (maybe-false): the notes say nothing about an IPM upgrade. The only version refusal in the code is the Docker after-start check, which "Moving from an earlier version" covers. An IPM 1.0.1 to 1.0.2 upgrade on a throwaway instance would settle it; at most low.
- low: the IPM row's repository guard covers only "no repository yet". Unlikely; the fix rewrites owner-approved published text.
- low: no check that the headings "The online demo" and "Install into your own instance with IPM" exist. No draft renames them; the fix adds checks to a file AC 1 holds byte-identical.
- low: the class regex in `test_readme_whole_entry` does not match the row's `Write ##class(...).IsReady()`. A rename is unlikely and would also break `11-ipm.md`; the fix adds regex complexity.

## Spec Change Log

## Review Triage Log

### 2026-12-19 — Review pass
- verdicts: 14 findings — high 0, medium 0, low 8, false 6, maybe-false 0
- findings:
  - `[low]` `[reject]` Blind: notes carry a 1.0.2 intro over only a "What changed in 1.0.1" section — the intent says to write no 1.0.2 notes (Story 30.27 places them); the fix is outside the intent.
  - `[low]` `[reject]` Blind: `docs/release/procedure.md` still names 1.0.0 — the spec's Never list leaves it (owner's release text, Story 30.5); the diff does not touch it.
  - `[false]` `[reject]` Blind: IPM row describes an install path the README body does not test — the row text is byte-identical to the published v1.0.1 (`git diff v1.0.1 -- docs/readme` is empty); this story does not change it.
  - `[low]` `[reject]` Blind: version literals are hand-edited in 20 places — the story's point is the exact-line edit and the pins; a single-source refactor is more than a direct correction and is not needed for one release.
  - `[false]` `[reject]` Blind: placing the last rows drops `NOT_YET_PLACED` coverage and relabels a mutant — `test_readme_whole_entry.py` is byte-identical to v1.0.1's; the published test is the contract.
  - `[low]` `[defer]` Verification-gap: the notes intro version has no pinning test — real; deferred to Story 30.27 (it edits the same file; see frontmatter `deferred:`). The diff loop and the notes mutation below cover this story.
  - `[low]` `[patch]` Verification-gap: the Rule 19 mutations carry no `mutation:` lines — recorded in `## Verification` in that form with observed results.
  - `[low]` `[defer]` Verification-gap: AC 3 (notes) has no automated pin — same root as the notes-intro finding; one deferred item.
  - `[false]` `[reject]` Verification-gap: AC 4 has no mutation — the AC is the release-tree comparison itself; its run is recorded below and the notes mutation shows the diff loop catches a changed line.
  - `[false]` `[reject]` Verification-gap: the "repeated" mutant is weak — the test is byte-identical to the published v1.0.1 test.
  - `[false]` `[reject]` Verification-gap: `check_bonus` has a branch no test fires with `NOT_YET_PLACED = []` — published test and code, unchanged here.
  - `[low]` `[reject]` Verification-gap: procedure.md names 1.0.0 — duplicate of the second finding.
  - `[low]` `[defer]` Verification-gap: the notes' upgrade bullet does not say a 1.0.1 volume is refused by 1.0.2 — the published sentence is kept as is; Story 30.27 writes the 1.0.2 notes; part of the one deferred item.
  - `[false]` `[reject]` Intent-alignment (descriptive, no finding): tests exercise source files, not the release tree — the release-tree comparison in `## Verification` runs that surface.
- Edge-case layer: no findings.

## Design Notes

- **Governing ADs:** AD-17 (`module.xml` is the one package; an installed volume of another package version is refused, by digest, not by a literal), AD-14 (one contract, bundled for publication: the bundle's `info` comes from `common.json`), AD-25 (the MCP server announces its version), AD-18 (`web/dist` built outside the tree), AD-22 (tiers).
- **Decided in-stage:**
  - `README.md` is left out of the patch like `web/dist/`: on this branch it is the one-line stub and the release tree assembles it from `docs/readme/`, so the published rows reach it through `05-bonus-table.md`. The comparison proves it (README.md identical to `v1.0.1`'s).
  - Conflicts: none. `git diff --stat 3810984b HEAD` touches only `_bmad-output/`, so every patched file is still the `v1.0.0` text.
  - The mutant moves to **1.0.3** (one past 1.0.2, as 1.0.2 was one past 1.0.1).
  - The notes' intro ("OcuDocket 1.0.1 is a Monday-morning decision list ...") states the current version, so it moves to 1.0.2; no check needs a 1.0.2 heading, so none is written. Until 30.27, the notes open with 1.0.2 above "What changed in 1.0.1" (intended).
  - `docs/release/procedure.md`'s `v1.0.0` and its line 226 ("The IPM and Online Demo rows are not made by this route alone ...") stay: 1.0.1 published them unchanged, and the procedure is the owner's release text (Story 30.5); a change would be a new public sentence.
  - `web/dist` is expected byte-identical to `v1.0.1`'s: `v1.0.0` to `v1.0.1` moved `web/package.json` and changed no `web/dist` file (inference until the comparison runs).
- **Public text:** no new or changed visitor sentence except the version number in the notes' intro; the two bonus rows are the published text. No veto item.
- **Integration ACs / Consumes:** no service or module is introduced. Consumes: tag `v1.0.1` (`origin/main`). Consumed-by: Stories 30.25-30.32 (build on 1.0.2), Story 30.27 (adds "What changed in 1.0.2"), Story 30.5 (release).
- **Rule 2:** no new helper. **Rule 17:** ledger inbox empty.
- **Footprint:** every path is named by the AC; no extension. Not touched: `README.md`, `install.sh`, `.claude/`, `_bmad/`.

## Verification

`S` is the implement session's scratchpad; every file you create starts with `e30-24`. Export `TMPDIR=$S` for `ci/` scripts. One command per tool call, `timeout: 600000`; a run past about 180 s moves to the background: wait for its notice, never start a second copy. Never `rm` a computed path (Rule 22). No stack.

**Red first:** Task 2 (test_readme_whole_entry before its rows) and Task 3 (pins at 1.0.2, values at 1.0.1); record each FAIL line here.

**Commands:**
- `cd python && python3 -B -m unittest tests.test_readme_whole_entry` (loop) -- OK, 16 tests.
- `bash ci/tests/package-version.test.sh` (loop) -- 6 PASS, 0 FAIL, the module.xml mutant named "at 1.0.3".
- `bash ci/tests/package-files.test.sh` (loop) -- every line PASS (99 at planning).
- `cd mcp && node --test test/server-version.test.mjs` (loop) -- pass 1, fail 0.
- `git diff v1.0.1 --stat -- . ':(exclude)_bmad-output' ':(exclude)README.md' ':(exclude)web/dist' ':(exclude)contract/ocudocket-api.json' ':(exclude)release/steps' ':(exclude)docs/handoff'` and `git diff -U0 v1.0.1 -- <same pathspecs> | grep '^[-+][^-+]'` (loop) -- 20 files (module.xml, 10 contract files, 4 mcp, 2 web, 2 ci/tests, notes.md); every `-`/`+` line pair is a 1.0.1 to 1.0.2 move, plus the mutant line (1.0.2 to 1.0.3 in v1.0.1) and the two "(the entry's release after 1.0.0)" comments.
- `bash ci/tests/python-unit.test.sh > $S/e30-24-py.log 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' $S/e30-24-py.log` (once) -- rc=0, nothing.
- `bash ci/static-checks.sh` (once) -- exit 0.
- `python3 ci/readme.py check` (once) -- PASS, counts equal to HEAD's.
- `bash ci/tests/wording-readme.test.sh`, `bash ci/tests/readme.test.sh` (once, one per call) -- 0 FAIL.
- `bash ci/mcp-tests.sh` (once) -- `PASS mcp: <n> tests`.
- `bash ci/tests/web.test.sh > $S/e30-24-web.log 2>&1; echo rc=$?` (once) -- rc=0.
- Release-tree comparison (once): (1) `tree=$(GIT_INDEX_FILE=$S/e30-24-index sh -c 'git read-tree HEAD && git add -A && git write-tree')`; (2) `bash ci/release-tree.sh $S/e30-24-tree --ref $tree --steps "0 1 2a health-view 3 soft-goods back-test" > $S/e30-24-tree.log 2>&1; echo rc=$?` -- rc=0, `release-check: ok`; (3) `mkdir $S/e30-24-v101 && git archive v1.0.1 | tar -x -C $S/e30-24-v101`; (4) `diff -rq $S/e30-24-v101 $S/e30-24-tree | grep -v '/_bmad-output/'` -- exactly the 20 files above plus `contract/ocudocket-api.json`; `diff -r -x _bmad-output $S/e30-24-v101 $S/e30-24-tree` shows only version lines (the bundle's `info.version` 1.0.2). `README.md`, `web/dist/**` and `release/steps` identical. Record anything else with its cause.
- `bash ci/tests/static-checks.test.sh > $S/e30-24-static-test.log 2>&1; echo rc=$?` (once, last; 15 to 30 minutes) -- rc=0.

**Shared surfaces:** the package version (pinned by package-version, package-files and server-version tests; read by nothing else); the bonus table's rows (`test_readme_whole_entry` `NOT_YET_PLACED`/`PLACED_ROWS`, the README checks and `static-checks.test.sh` mutants that read README lines). Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19), one per AC; apply, observe red, restore by `cp` or `git checkout --`, confirm `git status --short` unchanged, record here:**
- Version: `module.xml` back to `<Version>1.0.1</Version>` -> package-version (version check) and package-files red.
- Rows: delete the Online Demo row from `docs/readme/05-bonus-table.md` -> `test_readme_whole_entry` `test_b`/`test_c` red.
- Notes kept: delete the "What changed in 1.0.1" heading -> the `git diff -U0 v1.0.1` loop check shows a non-version line.
- Bundle: `contract/common.json` back to 1.0.1 -> package-version `bundle_check` red.

**ETA:** implement about 1 h 15 min (edits and loop checks 15 min; python-unit, web.test.sh, release tree and `static-checks.test.sh` most of the rest).

### Implement results (spawn 1)

Red first (recorded):
- Task 2, `test_readme_whole_entry` with the patch's test file applied and the rows not yet placed: `FAILED (failures=2)`; `test_b`: `['Bonus row IPM Package Deployment: missing', 'Bonus row Online Demo: missing'] != []`; `test_c`: `the mutant is not found by check_bonus`. After applying the rest of the patch: 16 tests OK.
- Patch: 23 files, `git apply --check --exclude=README.md` printed nothing (rc 0); applied minus README.md; `git diff v1.0.1 --stat` over the 22 applied paths was empty; the three pins were green at 1.0.1 (package-version 6 PASS, package-files 99 PASS, server-version pass 1).
- Task 3, pins at 1.0.2, values at 1.0.1: package-version `FAIL version: ... are all 1.0.2: module.xml Version is '1.0.1', not '1.0.2'; contract/common.json info.version is '1.0.1', not '1.0.2'; ...` and `FAIL the published contract bundle ... announces info.version 1.0.2: the bundle's info.version is '1.0.1', not '1.0.2'` (the four mutants also FAIL "the edit itself failed", the pinned literals no longer being in the files); package-files `FAIL module.xml: ... Version is '1.0.1', not '1.0.2'`; server-version `fail 1`, expected '1.0.2', actual '1.0.1'.

Green after Task 4 (loop lines): `tests.test_readme_whole_entry` OK, 16 tests; package-version 6 PASS 0 FAIL (module.xml mutant named "at 1.0.3"); package-files 99 PASS 0 FAIL; server-version pass 1 fail 0. `git diff v1.0.1 --stat` (the spec's pathspecs): 20 files, 37 insertions, 37 deletions; every `-`/`+` pair is a 1.0.1 to 1.0.2 move, plus the mutant line and the two "(the entry's release after 1.0.1)" comments. `docs/release/notes.md`: one changed line (the intro); "What changed in 1.0.1" untouched. No dependency version, README.md, web/dist or contract/ocudocket-api.json touched. The (once) lines and Rule 19 mutations are left to the lead.

### Lead verification and Rule 19 results (2026-12-19)

- (loop) lines after review: `test_readme_whole_entry` OK, 16 tests; package-version 6 PASS 0 FAIL (mutant "at 1.0.3": `module.xml Version is '1.0.3', not '1.0.2'`); package-files 99 PASS 0 FAIL; server-version pass 1 fail 0; the `git diff v1.0.1` pathspec check shows 20 files, every pair a 1.0.1 to 1.0.2 move.
- (once): python-unit rc=0, 2129 tests, no `FAIL:`/`ERROR:`; `ci/static-checks.sh` exit 0; `python3 ci/readme.py check` PASS (0 figures, 0 definitions, nothing new: no figure-bearing file changed); `wording-readme.test.sh` rc=0, 0 FAIL; `readme.test.sh` rc=0, 0 FAIL; `ci/mcp-tests.sh` PASS mcp: 162 tests; `web.test.sh` rc=0.
- Release tree of the working tree (`ci/release-tree.sh`, rc=0, `release-check: ok`) against `git archive v1.0.1`: `diff -rq` outside `_bmad-output/` lists exactly the 20 files plus `contract/ocudocket-api.json` (the bundle's `info.version`); `README.md`, `web/dist/**` and `release/steps` are identical; `diff -r` shows only 1.0.1 to 1.0.2 and 1.0.2 to 1.0.3 lines.
- mutation: `module.xml` at `<Version>1.0.1</Version>` -> red: package-version `module.xml Version is '1.0.1', not '1.0.2'` and package-files `Version is '1.0.1', not '1.0.2'`; restored by `cp`.
- mutation: delete the Online Demo row (line 12 of `docs/readme/05-bonus-table.md`) -> red: `test_b` `['Bonus row Online Demo: missing'] != []`; restored by `cp`.
- mutation: delete the "What changed in 1.0.1" heading from `docs/release/notes.md` -> the `git diff -U0 v1.0.1` loop shows the non-version line `-## What changed in 1.0.1`; restored by `cp`.
- mutation: `contract/common.json` line 5 at 1.0.1 -> red: package-version `contract/common.json info.version is '1.0.1', not '1.0.2'` and the bundle check `the bundle's info.version is '1.0.1', not '1.0.2'`; restored by `cp`.
- mutation: `mcp/src/server.ts` line 32 at `version: '1.0.1'` -> red: `server-version.test.mjs` fail 1, actual '1.0.1', expected '1.0.2'; restored by `cp` (byte-identical to HEAD), then pass 1 (code review, 2026-12-19).
- `bash ci/tests/static-checks.test.sh` (once, last): rc=0, 0 FAIL.
- After the mutations `git status --short` equals its state before them.

## Auto Run Result

Summary: applied the published 1.0.0 to 1.0.1 diff (23 files, minus `README.md`, `web/dist/` and `contract/ocudocket-api.json`), then moved every package version place and pin to 1.0.2 (module.xml, ten contract files, mcp and web package files and locks, the MCP server version, the notes intro) with the package-version mutant at 1.0.3. Red first recorded in `## Verification`.

Files changed: `docs/readme/05-bonus-table.md` (published IPM and Online Demo rows), `python/tests/test_readme_whole_entry.py` (published test), `docs/release/notes.md` (published 1.0.1 section; intro line to 1.0.2), `module.xml`, `contract/{common,decisions,feeds,humidity,kpis,log,lots,settings,status,strip}.json`, `mcp/package.json`, `mcp/package-lock.json`, `mcp/src/server.ts`, `web/package.json`, `web/package-lock.json` (version moves), `ci/tests/package-version.test.sh`, `ci/tests/package-files.test.sh`, `mcp/test/server-version.test.mjs` (pins at 1.0.2).

Review findings: 14 (edge-case layer 0): patches applied 1 (Rule 19 `mutation:` lines recorded); deferred 1 item covering three findings (notes intro and upgrade bullet unpinned, Story 30.27); rejected 9 with reasons in the triage log. No footprint extension.

Follow-up review recommended: false (no patch was high or medium).

Verification: all (loop) and (once) lines green; see `## Verification`.

Residual risks: none known; the notes name 1.0.2 above the published 1.0.1 section until Story 30.27.

Status: done
Blocking condition: none
