---
title: 'Story 2.6: Epic 1 deferred cleanup, part 3: the install tier and the installer in smaller files (move-only)'
type: 'refactor'
created: '2026-12-03'
status: 'done'
baseline_revision: '4a99d4be2058f7b779b8a1f2b1779a1c19465004'
baseline_commit: '4a99d4be2058f7b779b8a1f2b1779a1c19465004'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-retro-2026-12-03.md'
warnings: [oversized]
---

<intent-contract>

## Intent

**Problem:** `ci/install-tier.sh` is 4,880 lines, with 11 cases and every helper in one file (retro F-1, A-5). `OcuDocket.Ops.Installer` is 764 lines and holds the figure comparison and the command sequence of the step after the install next to the install's own steps (F-2, A-6). Every later epic adds an install-tier case or an install step to one of these two files.

**Approach:** Move each install-tier case into its own file under `ci/install-tier/`. Each case file sources one shared helper file, and `ci/install-tier.sh` keeps its command line and runs the case file the flags select. Add a line-count tripwire for `ci/` scripts to `ci/static-checks.sh`. Move the figure comparison into `OcuDocket.Ops.Figures` and the after-install command sequence into `OcuDocket.Ops.AfterInstall`; `Install` keeps its steps in the same order. This is a move: no behavior changes. Reviewers check the move map below, not every moved line.

## Boundaries & Constraints

**Always:** Every moved text is byte-identical, except for the substitutions the move map lists. `ci/install-tier.sh` accepts exactly the arguments it accepts today, with the same exit codes and usage text, and each flag runs the same checks. Every case keeps its PASS count, before and after, on throwaway stacks. `Install` keeps its 17 steps in the same order. Every pinned seam keeps its text; the one seam that moves (`check-lines` `FigureLine`) changes only its file, in both `ci/seams.txt` and the `SEAMS` table of `ci/signature.py`. `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`, `docker/after-start.cos`, `module.xml`, the README parts and the spine need no change. Install-tier, tier 2 and install runs use throwaway stacks only (`ci/stack.sh`, AD-22, AD-23). `TMPDIR` is the session scratchpad. Rule 22 applies to every removal.

**Never:** No change to any check, message, wait, step or ObjectScript behavior. No renamed method except `AfterInstall`'s body becoming `AfterInstall.Run()`. No re-indenting of moved shell bodies: their ObjectScript heredocs treat column 1 as a label. No edits to `demo/**`, `web/**`, `contract/**` or `python/**`. No new dependency. Never run `Install`, `Roles` or an install-tier case on slot A.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Each flag | `--tree T` plus none, `--no-bash`, `--stack`, `--rules`, `--adapter`, `--marker`, `--changes`, `--screen`, `--demo`, `--stops [figures\|after-install]`, `--ipm [cases]`, each with or without `--down` | The matching file runs (`default.sh` when no case flag is given). `ipm_cases` and `stops_cases` are the same as today (all nine IPM cases, or both stops cases, when none is named) | none |
| Bad command line | No `--tree`; two case flags; `--ipm after-install`; `--stops clean`; an unknown flag; a missing folder; a folder with no README.md | Exit 2, with exactly today's stderr text | nothing starts and no case file is sourced |
| PASS parity | Every case, run before and after the change on a fresh copy of the tree | `PASS` count after = `PASS` count before; `FAIL` count 0; the case's stacks are gone afterward | a different count is a defect in the move |
| Script size | A file under `ci/` named `*.sh` or `*.py` (tracked, or untracked and not ignored) has more than 1000 lines | `ci/static-checks.sh` prints `FAIL ci/<path> has <n> lines, over the limit of 1000 lines for a script under ci/` and exits 1. A file of exactly 1000 lines passes | none |
| Figure stop | An install whose figure differs, or a held instance with no figure to compare | Same stop text as today (`--stops figures`, `--ipm figures`, `--ipm unchecked`) | none |
| After-install | The Docker path (`after-start.cos` calls `Installer.AfterInstall()`) and the IPM path (`Installer.AfterInstallJob`) | The same `STEP` lines and the same `^OcuDocket.Config("afterInstall")` record as today | none |

</intent-contract>

## Code Map

- `ci/install-tier.sh` -- L1-L233 header (case docs), L234-L340 argument parsing and setup (`stack`, `dataset_py`, `contract_py` from `$(dirname "$0")`; `scratch`, `copy`, `custom`, `fails`, `projects`), L342-L1212 helpers (`pass`/`fail`, `cleanup` plus `trap cleanup EXIT` at L367, the `lu_*` helpers, `accounts_check`, `final_check`, `installer_text` L1172-L1201 which reads `$tree/src/OcuDocket/Ops/Installer.cls`). Cases are top-level `if [ "$flag" -eq 1 ]; then ... fi` blocks, each ending in `exit`; the default run is top-level code at L4280-L4880. `$0` stays this script when a file is sourced, so `$(dirname "$0")` paths keep working.
- `ci/tests/tier-checks.test.sh` -- cuts `accounts_check`, `lu_settle`, `lu_rise` and `lu_verdict` out of `${OCD_TIER_SCRIPT:-ci/install-tier.sh}` (L21, L34). L231 `story=` lists the files scanned for words kept out of public text, and `ci/install-tier.sh` is one of them.
- `ci/static-checks.sh` -- numbered checks with `pass`/`fail`; the header lists every check. Uses `git ls-files --cached --others --exclude-standard`.
- `ci/tests/static-checks.test.sh` -- `mutant <name> <FAIL text> <command>` on a copy of the tree (L45-L58).
- `src/OcuDocket/Ops/Installer.cls` -- `Install` L125-L178, with `..CheckFigures(held)` at L142, `..CompareFigures()` at L147 and `..ScheduleAfterInstall()` at L149.
- `src/OcuDocket/Test/Ops/InstallerTest.cls` -- `Source(method)` L15-L21 reads from Installer only. The step-order test (L55-L131) finds `..CheckFigures(held)` and `..CompareFigures()` in `Install`'s source; L93 measures the text between the scan and the figure gate. The figure tests are at L149-L194, `ChangesWait`/`StartChanges` at L198-L203 and `TestAfterInstallRunsItsPartsInOrder` at L207-L232 (16 `Test` methods).
- `src/OcuDocket/Test/Ops/AfterInstallTest.cls` -- calls `Installer.InstallCommands/SendInstallCommands/WaitListed/StartChanges`, `#NotEndedMessage`, `#InTransactionMessage` and `#CommandMessage` (L87-L188; 8 methods; runs in tier 2).
- `src/OcuDocket/Test/Flow/ChangesTest.cls` -- L307 `Installer.InstallCommands()` (12 methods).
- `ci/tests/install-sh.test.sh` -- L316 `installer_param` reads `ChangesWait`, `CommandWait` and `ListedWait` from `Installer.cls`; the L25 comment names them. `install.sh` L14-L15 comment names them as "Installer ...".
- `ci/seams.txt` L205 and `ci/signature.py` L280 -- `check-lines` pins `FigureLine` in `Installer.cls`. `after-install` (L199-L200 and L277) pins `Installer.AfterInstall()` and `AfterInstallJob(...)`; both stay.
- Read only, no change: `.github/workflows/ci.yml` (L176-L284 run `bash ci/install-tier.sh --tree "$TREE" <flag>`, and the tier 1 step globs `ci/tests/*.test.sh`), `ci/tests/package-files.test.sh` (reads those run lines and Installer's `Copies`, `ApiResource`, `AppRole`, `ScreenRole`, `Roles` and `Install`, all of which stay), `docker/after-start.cos`, `module.xml`, the spine rows L541 and L553 (still true).

## Tasks & Acceptance

**Move map A: `ci/install-tier.sh` (line numbers at `63dd932eed32b03b99228daaf1c4a7736f65bd28`):**

| Old lines | New file | What |
|---|---|---|
| L1-L6, L41, L232-L233 | `ci/install-tier.sh` (kept) | title, usage synopsis, `--down`, the folder-name and needs lines. Add one new paragraph saying where the cases and the helpers live |
| L234-L340 | `ci/install-tier.sh` (kept) | argument parsing and setup, verbatim. Then new dispatch lines that source exactly one `ci/install-tier/<case>.sh`. Use new variable names that no moved file uses (check with grep) |
| L342-L1212 | `ci/install-tier/lib.sh` | helpers, verbatim, after a short new header (sourced by every case file; needs the variables `ci/install-tier.sh` sets). One allowed change: `installer_text` reads the parameter from `Installer.cls`, `Figures.cls` or `AfterInstall.cls` of the tree's `src/OcuDocket/Ops/`, whichever declares it |
| doc L7-L40 + L55-L61; body L4280-L4880 | `ci/install-tier/default.sh` | default run and custom stack |
| doc L42-L44; body L1216-L1249 | `ci/install-tier/no-bash.sh` | `--no-bash` |
| doc L45-L54; body L1254-L1509 | `ci/install-tier/stack.sh` | `--stack` |
| doc L62-L75; body L1514-L1811 | `ci/install-tier/rules.sh` | `--rules` |
| doc L76-L94; body L1816-L2152 | `ci/install-tier/adapter.sh` | `--adapter` |
| doc L95-L100; body L2157-L2276 | `ci/install-tier/marker.sh` | `--marker` |
| doc L101-L118; body L2281-L2769 | `ci/install-tier/changes.sh` | `--changes`. Allowed change: L2690, L2696 and L2700 call `OcuDocket.Ops.AfterInstall).WaitListed` |
| doc L119-L136; body L2774-L2983 | `ci/install-tier/screen.sh` | `--screen` |
| doc L199-L231; body L2988-L3717 | `ci/install-tier/demo.sh` | `--demo` |
| doc L137-L155; body L3722-L3829 | `ci/install-tier/stops.sh` | `--stops` |
| doc L156-L198; body L3834-L4276 | `ci/install-tier/ipm.sh` | `--ipm` |
| L341, L1213-L1215, each block's `fi`, blank, separator and next `if` line, L4277-L4279 | dropped | layout and the `if`/`fi` wrappers |

Case file layout: the moved doc lines verbatim, then exactly the line `. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"`, then the moved body verbatim, with its two-space indent kept.

**Move map B: `src/OcuDocket/Ops/Installer.cls` (line numbers at the same revision). Each member moves with its `///` doc, declaration and body verbatim:**

| Old member (lines) | New home | Allowed change |
|---|---|---|
| Parameters `FigureMessage`, `DifferDetail`, `NotWorkedDetail`, `NoFiguresDetail`, `ExpectedMessage`, `WorkedMessage`, `FigureLine` (L32-L52) | `OcuDocket.Ops.Figures` | none |
| `FigureStop` L362-L367, `CheckFigures` L369-L390, `Owners` L392-L401 (Private), `CompareFigures` L403-L429, `DifferenceDetail` L431-L438 | `OcuDocket.Ops.Figures` | `..#PluginMessage` (L376, L411) becomes `$Parameter("OcuDocket.Ops.Installer", "PluginMessage")` |
| Parameters `CommandWait`, `ListedWait`, `ChangesWait`, `NotRunningMessage`, `ChangesMessage`, `CommandMessage`, `FailedMessage`, `UnreadableMessage`, `NotListedMessage`, `InTransactionMessage`, `NotEndedMessage` (L57-L65, L69-L91) | `OcuDocket.Ops.AfterInstall` | none |
| `AfterInstall` doc and body L529-L557 | `OcuDocket.Ops.AfterInstall` as `ClassMethod Run() As %Status` | only the declaration line |
| `Show` L559-L566, `Say` L568-L573, `RecordAfterInstall` L575-L586 (Private), `StartChanges` L588-L609, `InstallCommands` L611-L635, `SendInstallCommands` L637-L657, `HeadObjects` L659-L669, `WaitListed` L671-L710, `CountRows` L712-L727 | `OcuDocket.Ops.AfterInstall` | none |
| `JobPolls` L66-L67, `ScheduleAfterInstall` L729-L740, `AfterInstallJob` L742-L762, every other member | stay in `Installer` | `AfterInstall()` keeps its pinned declaration. Its body becomes `Quit ##class(OcuDocket.Ops.AfterInstall).Run()`, with a two-line doc. `Install` L142 and L147 call `##class(OcuDocket.Ops.Figures).CheckFigures(held)` and `.CompareFigures()`. The `Install` doc L110 and L114 name `Figures.CheckFigures` and `Figures.CompareFigures` |

**Execution:**
- `ci/install-tier/*.sh` (12 new files) and `ci/install-tier.sh` -- apply move map A. -- A-5
- `ci/tests/install-tier-cli.test.sh` (new, tier 1, hermetic) -- Copy `ci/install-tier.sh` into a temporary `ci/` and add stub `ci/install-tier/<case>.sh` files that print `CASE <name> down=<down> ipm=<ipm_cases> stops=<stops_cases>` and exit 0. Run with `TMPDIR` inside the test's own folder, against a fixture tree that holds only README.md. Pin every row of the first two matrix rows (the flag-to-file map, the default IPM and stops case lists, every exit-2 vector and its stderr). Then check that the real `ci/install-tier/` holds exactly the 11 case files plus `lib.sh`, and that the first line of each case file that is not a comment is the `lib.sh` source line. The test removes only its own temporary folder, in its own trap. -- AC 1 pin
- `ci/static-checks.sh` -- Add check 8: every `*.sh` and `*.py` under `ci/` (`git ls-files --cached --others --exclude-standard -- ci`) has at most 1000 lines (`wc -l`). Print the FAIL line from the matrix, one per file. Add a header bullet. `ci/tests/static-checks.test.sh` -- add the mutant "a ci script over the line limit": `ci/zz-long.sh` with 1001 lines, expecting `ci/zz-long.sh has 1001 lines, over the limit of 1000`. Add one check that a copy with a 1000-line `ci/zz-edge.sh` prints no size FAIL. Update the header. -- A-5
- `src/OcuDocket/Ops/Figures.cls`, `src/OcuDocket/Ops/AfterInstall.cls` (new, `Extends %RegisteredObject`, class doc of 1-2 lines each) and `src/OcuDocket/Ops/Installer.cls` -- apply move map B. -- A-6
- `ci/seams.txt` L205 and `ci/signature.py` L280 -- the `check-lines` `FigureLine` entry's file becomes `src/OcuDocket/Ops/Figures.cls` (`OPS + "Figures.cls"`). The line text is unchanged. -- the seam records the move
- `src/OcuDocket/Test/Ops/InstallerTest.cls` -- `Source(method, class = "OcuDocket.Ops.Installer")`. In the step-order test, the needles are the full calls `##class(OcuDocket.Ops.Figures).CheckFigures(held)` and `.CompareFigures()`, including in the `For step = ...` list, and the "between scan and figure gate" text ends before the full call. The figure tests read `OcuDocket.Ops.Figures`. `ChangesWait`, `StartChanges` and the sequence order read `OcuDocket.Ops.AfterInstall` (`Source("Run", ...)`). Add one assertion that `Installer.AfterInstall` calls `AfterInstall).Run()`. The test methods and their count do not change.
- `src/OcuDocket/Test/Ops/AfterInstallTest.cls`, `src/OcuDocket/Test/Flow/ChangesTest.cls` -- point the moved members at `OcuDocket.Ops.AfterInstall`. `Installer.AfterInstall()` and `AfterInstallJob` calls stay.
- `ci/tests/tier-checks.test.sh` -- default `tier` is `ci/install-tier/lib.sh` (and the "not in" message names it). Add the 12 files of `ci/install-tier/` and the two new classes to `story=`.
- `ci/tests/install-sh.test.sh` L25 and L316, and the `install.sh` L14-L15 comment -- the three waits are read from and named as `AfterInstall` (comment and source path only).

**Acceptance Criteria:**
- Given the split, when the mechanical move check runs (Verification), then every row of move maps A and B matches its baseline text except the allowed changes, and every baseline line of `ci/install-tier.sh` is kept, moved or dropped exactly once.
- Given `ci/tests/install-tier-cli.test.sh`, when it runs, then each flag runs its case file and every bad command line exits 2 with today's text.
- Given each case of the parity table, when it runs on a fresh copy of the release tree before any edit and again after the change, then its PASS count is equal, it has no FAIL, and `bash ci/stack.sh ls` lists none of its stacks. That includes the default run with `--down`, `--demo`, `--stops` and every `--ipm` case (the default, demo and IPM installs pass).
- Given an over-limit script, when `ci/static-checks.sh` runs, then it fails naming the file and the limit (pinned by the static-checks test mutant).
- Given the moved classes, when `ci/signature.py check` and `InstallerTest` run, then every seam passes with only the one `check-lines` file change in `ci/seams.txt`, and `Install`'s step order holds.

### Review Findings

Code review 2026-12-03 (first review; full-opus tier; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, all run on a scoped diff of the non-move lines after the reviewer re-ran an independent mechanical move check: map A and map B match their baseline rows except the allowed changes, and every baseline line L1-L4880 is kept, moved or dropped exactly once). 25 raw rows, 8 entries after grouping, all low and patched in this pass (each patch's mutation is under `## Verification`); 10 rejected; nothing deferred, no ledger entry. No AD mismatch (AD-12 step order, AD-17 scheduling, AD-22 throwaway stacks, AD-23 seam pin all hold). Rule 3: CI tooling and an internal refactor, exempt; the install-tier runs and tier 2 are real-runtime evidence all the same.

- [x] [Review][Patch] The guard "Install() never runs the step itself" looked only for `..AfterInstall()`, so `Install` calling the new `OcuDocket.Ops.AfterInstall` class (or `Installer).AfterInstall(`) would pass (AD-17 ordering) [src/OcuDocket/Test/Ops/InstallerTest.cls:227] (acceptance-auditor+verification-gap+blind-hunter; fix-risk low: two source-text assertions in an existing method)
- [x] [Review][Patch] `Figures` reads `Installer`'s `PluginMessage` by name at run time and no test pins it: a rename compiles and both figure steps' plug-in stop silently lose their prefix [src/OcuDocket/Ops/Figures.cls:42,77] (edge-case-hunter+verification-gap+blind-hunter; fix-risk low: extends the `DemoSettingTest` pin of `Installer`'s `UserRole`)
- [x] [Review][Patch] Variant 2 of the figure-stop test passes even if its `$Parameter` lookup returns "" (`$Find(text, "")` is 1); variants 1 and 3 have an exact-text assertion, variant 2 none [src/OcuDocket/Test/Ops/InstallerTest.cls:157] (edge-case-hunter; fix-risk low: one equality assertion)
- [x] [Review][Patch] `installer_text` on a tree without `Figures.cls` or `AfterInstall.cls` dies with a traceback and empty stdout, so `grep -qF "$expected"` matches anything and the `--stops` and `--ipm figures` rows pass falsely, against the helper's own contract (a line no install output holds, exit 1) [ci/install-tier/lib.sh:842] (edge-case-hunter; fix-risk low: skip a class file the tree does not hold, plus one hermetic row)
- [x] [Review][Patch] The `installer_text` row "a parameter no class declares is named and fails" checks the text only, not exit 1 [ci/tests/tier-checks.test.sh:265] (edge-case-hunter+verification-gap+blind-hunter; fix-risk low)
- [x] [Review][Patch] `install-tier-cli.test.sh` never pins that a case's non-zero exit reaches the caller (CI's red depends on it), and its header says the stubs "exit 0" though they only print [ci/tests/install-tier-cli.test.sh:3,35] (blind-hunter; fix-risk low: stubs exit with an optional code, one row)
- [x] [Review][Patch] The size tripwire is tested only at the top of `ci/`; the file nearest the limit (`ci/install-tier/lib.sh`, 875 lines) is nested [ci/tests/static-checks.test.sh:122] (blind-hunter; fix-risk low: one mutant)
- [x] [Review][Patch] The Mutations list labels the criteria wrongly ("AC 1 (command line)" is AC 2, "AC 2 (tripwire)" is AC 4, "AC 3 (step order)" and "AC 3 (seam)" are AC 5), so read by label AC 4 has no mutation line [spec ## Verification] (verification-gap; Rule 19 tracking fix, the sanctioned spec edit)

**Rejected:**
- `low` --no-bash ran nothing in either layout (designed SKIP, port 52773 taken on this host) and the parity AC has no mutation line (acceptance-auditor, verification-gap): already the spec's recorded residual risk; the moved body is byte-identical (move check, whose own mutation is recorded under AC 1) and CI runs `--no-bash` at `.github/workflows/ci.yml:260`; a run here would only SKIP again, and the lead ruled out re-running parity cases.
- `false` The QA rows and spec lines are uncommitted (acceptance-auditor): the normal pipeline state; QA and review never commit, the lead does.
- `low` A missing case file leaks the scratch folder (edge-case-hunter): unreachable, since `install-tier-cli.test.sh` pins that the folder holds exactly the 11 case files and `lib.sh`; a guard adds code for no reachable case.
- `low` `no such folder: ` prints an empty name (edge-case-hunter): pre-existing and moved verbatim; the spec requires exactly today's stderr.
- `low` A case file run alone has no variables (edge-case-hunter): the files are mode 100644 and sourced only, and `lib.sh` says so; a guard would break the fixed case-file layout.
- `false` A parameter declared in two of the classes resolves to Installer's (edge-case-hunter): no parameter name is declared twice in `Installer`, `Figures` and `AfterInstall` (checked); it becomes real only when one is.
- `low` `wc -l` misses a last line with no newline (edge-case-hunter): the spec names `wc -l`; repository scripts end with a newline.
- `low` A `ci/` path that git C-quotes is skipped (edge-case-hunter): no such path exists and repository paths are ASCII; the fix adds complexity.
- `low` A long `ci/` script with another suffix escapes the tripwire (edge-case-hunter): the spec scopes the check to `*.sh` and `*.py`.
- `low` An exported `CDPATH` could misdirect `cd "$(dirname "$0")"` (edge-case-hunter): the same pattern as the moved setup lines L111-L113, pre-existing; unlikely, and a fix adds code.

## Spec Change Log

- 2026-12-03, lead at spec validation (decide; build time on the gate epic's critical path): the parity runs are narrowed. Before-and-after runs only for `--down` (the default case), `--stack`, `--demo` and `--ipm clean`: their PASS counts must match. Every other case (including the other IPM cases) runs once, after the change, and must pass with no FAIL and no stack left. The mechanical move check (byte-identical moved text, every original line accounted for once) carries the rest of the parity argument. This overrides the parity row of the I/O matrix, the parity AC under Tasks & Acceptance and the two parity lines under Verification wherever they say "every case before and after" or "the same 20 runs".

## Review Triage Log

### 2026-12-03 — Review pass
- verdicts: 20 findings — high 0, medium 0, low 13, false 7, maybe-false 0
- findings:
  - `[false]` `[reject]` Blind Hunter 1: `Figures` reads `Installer`'s `PluginMessage` by `$Parameter`, a back-reference — the spec's Design Notes decide this ("no compile-time cycle", `DemoSetting` pattern); not a defect.
  - `[false]` `[reject]` Blind Hunter 2: the mechanical move check is not committed — the spec states it is a scratchpad script, and the verification-gap layer re-ran its own check of map A and found every row matching.
  - `[low]` `[reject]` Blind Hunter 3: no hermetic `bash -n` of the case files — loop verification ran `bash -n` on all 12 and the install-tier runs source each one; a syntax error cannot reach a merge unseen. Fix adds a new check, not worth it.
  - `[low]` `[reject]` Blind Hunter 4: no hermetic test of the dispatcher and `lib.sh` variable contract; the `lib.sh` header omits `ipm_cases` and `stops_cases` — both read the same dispatcher variables the Docker runs exercise (all 11 cases ran green); a header wording nit.
  - `[low]` `[reject]` Blind Hunter 5: `--no-bash` printed its own SKIP (port 52773 taken on this host) so its body never ran after the move — designed behavior of the case; its text is covered by the move check. Recorded as a residual risk.
  - `[low]` `[reject]` Blind Hunter 6 (also verification-gap 3): `no such folder: ` prints an empty path and the CLI test pins it — the spec requires exactly today's stderr text; pre-existing.
  - `[low]` `[reject]` Blind Hunter 7: names and the `installer_text` failure message still say "Installer" — the spec requires byte-identical moved text.
  - `[false]` `[reject]` Blind Hunter 8: tests for the moved classes stay in `InstallerTest` and `AfterInstallTest` — the spec fixes the method counts (16, 8, 12) and the test locations.
  - `[low]` `[reject]` Blind Hunter 9: `lib.sh` is 875 of 1000 lines — not a defect; the tripwire is meant to raise this later.
  - `[low]` `[reject]` Blind Hunter 10: no flag-to-file list in the dispatcher header — the header names the folder and the usage line is unchanged; each case file carries its own documentation.
  - `[false]` `[reject]` Blind Hunter 11 (and Edge Case 1): a missing case file leaks the scratch folder — `install-tier-cli.test.sh` pins that the folder holds exactly the 11 case files plus `lib.sh`, so a missing file is not reachable in a release tree.
  - `[low]` `[defer]` Verification gap 1: `installer_text` (the one changed helper in `lib.sh`) has no hermetic test; the after-tree `--stops` (14/0) and `--ipm figures` (6/0) runs exercise it. Deferred as a follow-up test for Story 2.3.
  - `[low]` `[patch]` Verification gap 2: the word scan's `story=` list named the 12 case files one by one, so a new case file escaped the scan — patched: `tier-checks.test.sh` lists `ci/install-tier/*.sh` by glob. mutation: a new `ci/install-tier/zz-mut.sh` holding a kept-out word -> `tier-checks.test.sh` went red (`a word kept out of public text is in: ci/install-tier/zz-mut.sh`), file removed, tree as before; the test passes with 38 PASS.
  - `[low]` `[patch]` Verification gap 5: the CLI test's real-folder rows had no recorded mutation — closed in-pass, see the Mutations list.
  - `[false]` `[reject]` Verification gap 4: the parity criterion has no mutation line — it is pinned by runs, not a test; the move check and CLI mutation lines cover the move.
  - `[false]` `[reject]` Verification gap 6: move check not committed (duplicate of Blind Hunter 2).
  - `[low]` `[reject]` Edge Case 2: `installer_text` has no guard for a missing class file — the tree always holds the three files; theoretical.
  - `[low]` `[reject]` Edge Case 3: a parameter declared in two of the concatenated classes — none is; theoretical.
  - `[low]` `[reject]` Edge Case 4: `wc -l` misses a last line with no newline — the spec names `wc -l`; repository scripts end with a newline.
  - `[false]` `[reject]` Intent alignment (descriptive, no finding): the audit lists readings A to F; the diff implements the textual-move reading with the command-line and seam checks and the runtime parity runs the spec asks for; no divergence needs action.

## Design Notes

**Decided in-stage:**
- Folder `ci/install-tier/`, with one file per flag (`default.sh` when no case flag is given) and `lib.sh`. Each case file sources `lib.sh` itself, as the AC says. `ci/install-tier.sh` parses and sets up exactly as today, then sources one case file, so the run order (setup, helpers and trap, case) is the same.
- Bodies keep their two-space indent. Re-indenting would move ObjectScript heredoc lines into column 1, where they read as labels, and would defeat the byte comparison.
- The limit is 1000 lines for `*.sh` and `*.py` under `ci/`. After the split the largest file is `lib.sh` at about 875 lines; today the largest other one is `ci/tests/stack-sh.test.sh` at 654.
- The pinned entry points stay in `Installer`: `AfterInstall()` (called by `docker/after-start.cos`, named by spine row L541 and addendum E-115) delegates to `AfterInstall.Run()`. `ScheduleAfterInstall`, `AfterInstallJob` and `JobPolls` stay with it, because `AfterInstallJob`'s pinned signature uses `..#JobPolls` and `Install` schedules the job. So the `after-install` seam, `after-start.cos`, the spine and the addendum stay unchanged. What moves is the command sequence A-6 names.
- `FigureLine` moves with the comparison that writes it, and the `check-lines` seam records the move (the epic context allows this for Story 2.6). `PluginMessage` stays in `Installer`, because `CheckPlugins` uses it. `Figures` reads it at run time with `$Parameter`, the pattern `DemoSetting` already uses for `Installer`, so there is no compile-time cycle between the two classes.
- Method names are kept, so the move map reads as name-for-name. The one exception is `Run`, because a class named `AfterInstall` with a method `AfterInstall` would read badly.
- One new tier 1 test pins the command line without Docker. Today only install-tier runs that take minutes would show a flag wired to the wrong file, and Story 2.3 adds cases next.

**Rule 2 (extend, don't copy):** nothing is copied. The two classes are moves, and `lib.sh` is the one copy of every helper. The new test follows the `mutant`/fixture style of `ci/tests/static-checks.test.sh`.

**ADs:** AD-12 (the installer's step order), AD-17 (one installer; nothing starts in the production until the package manager's transaction has ended, so `ScheduleAfterInstall` is unchanged), AD-22 (tiers; install-tier runs on throwaway stacks), AD-23 (the signature test pins seams; `ci/stack.sh` is the only way a test starts a stack).

**Integration ACs (Rule 1):** no new service. The existing consumers exercise the moved code on real stacks: module.xml's `Install` (default, `--ipm` and `--stops` runs: figure lines and stops), `docker/after-start.cos` and `AfterInstallJob` (`STEP` lines in the default run, `--changes` and `--ipm clean`). Consumes: Stories 1.1 to 1.17. Consumed-by: Story 2.3 (adds install-tier cases as small files), Stories 2.1 and 2.2 (the real step 1 figures reach `Figures.CompareFigures`).

**Footprint extensions (Rule 11):** `ci/install-tier.sh`, `ci/install-tier/**`, `ci/static-checks.sh`, `ci/seams.txt`, `ci/signature.py`, `ci/tests/{install-tier-cli,static-checks,tier-checks,install-sh}.test.sh`, `install.sh` (comment only), `src/OcuDocket/Ops/{Installer,Figures,AfterInstall}.cls`, `src/OcuDocket/Test/Ops/{InstallerTest,AfterInstallTest}.cls`, `src/OcuDocket/Test/Flow/ChangesTest.cls`. No `demo/**`. Epic 18's branch touches none of these files (checked at plan time).

**Ledger inbox:** none.

## Verification

Export `TMPDIR` as the session scratchpad. Make folders only with `mktemp -d "$TMPDIR/ocd.XXXXXX"` and never remove them (Rule 22). Build one release tree per side, then `cp -R` it to a new folder name for every run (the folder name is the compose project). The before tree is `bash ci/release-tree.sh "$TMPDIR/before" --ref HEAD`, built before the first edit. The after tree is built from the working tree with `git write-tree` under a `GIT_INDEX_FILE` in the scratchpad, then `ci/release-tree.sh --ref <tree>`. Each command runs in its own foreground call with `timeout: 600000`, one stateful run at a time. A run the harness moves to the background is waited for (common.md), never started again.

**Commands:**
- (once, before the first edit) `git diff --quiet 63dd932eed32b03b99228daaf1c4a7736f65bd28 HEAD -- ci/install-tier.sh src/OcuDocket/Ops/Installer.cls`. Expected: exit 0; if not, recompute the move-map line numbers first. Then the before parity runs, one per call, with each log in the scratchpad and `grep -c '^PASS '` and `grep -c '^FAIL '` recorded in a parity table in this section: the default run with `--down`, `--no-bash`, `--stack`, `--rules`, `--adapter`, `--marker`, `--changes`, `--screen`, `--demo`, `--stops`, and `--ipm <case>` for each of the nine cases. That is 20 runs. Estimate: 3-6 minutes each (inference).
- (loop) `bash -n ci/install-tier.sh` and `bash -n` on each `ci/install-tier/*.sh`. Expected: exit 0.
- (loop) The mechanical move check, a scratchpad script that is not committed. Set `B=63dd932eed32b03b99228daaf1c4a7736f65bd28`.
  - For each row of map A, compare `git show $B:ci/install-tier.sh | sed -n 'a,bp'` with the new file's text after the source line (the body) and before it (the doc). For `changes.sh`, apply the WaitListed substitution to the old text first. Compare `lib.sh` from its line `pass() { echo "PASS $1"; }` onward, with `installer_text` as the only difference.
  - Check that the kept, moved and dropped ranges cover L1-L4880 exactly once.
  - For map B, compare each member block (`///` lines, declaration, body to the closing `}`) between `git show $B:src/OcuDocket/Ops/Installer.cls` and the new class. Check that the remaining `Installer.cls` diff holds only the removed members and the listed changes.
  - Expected: no other difference.
- (loop) `bash ci/tests/install-tier-cli.test.sh`, then `bash ci/static-checks.sh`, then one call each for `bash ci/tests/static-checks.test.sh`, `tier-checks.test.sh`, `install-sh.test.sh`, `signature.test.sh` and `package-files.test.sh`. Expected: all pass. `python3 -I ci/signature.py print | diff - ci/seams.txt` prints nothing, and `git diff ci/seams.txt` changes only the `check-lines` `FigureLine` line's file.
- (loop) Slot A: first `iris_server_info` (`server: "ocudocket-slot-a"`), which must report 2026.1 on port 1960. Then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`) of `Installer`, `Figures`, `AfterInstall`, `InstallerTest`, `AfterInstallTest` and `ChangesTest`. Then one `iris_execute_tests` call for `OcuDocket.Test.Ops.InstallerTest`. Expected: 16/16.
- (loop) `bash ci/tier.sh 2 --from "$D"` on a fresh copy of the after tree. Expected: pass, with 34 classes and 261 methods as in Story 2.5's run (`AfterInstallTest` 8 and `ChangesTest` 12 among them), and `status_fails=0`.
- (once) The after parity runs: the same 20 runs on fresh copies of the after tree, with the same commands. Expected: every PASS count equals its before count, FAIL is 0, and `bash ci/stack.sh ls` lists none of their stacks. Then every other `ci/tests/*.test.sh`, one call per file. Expected: pass.

**Shared surfaces:** the install-tier command line (`.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`, the stage prompts; unchanged); `ci/seams.txt` (one line's file); the helpers' file that `ci/tests/tier-checks.test.sh` cuts functions from, and its word-scan list; the source of the three waits that `ci/tests/install-sh.test.sh` reads; `InstallerTest`'s source-text needles; the method counts of `InstallerTest` (16), `AfterInstallTest` (8) and `ChangesTest` (12), and the tier 2 totals (34 classes, 261 methods). Every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; apply each, observe red, revert with `git checkout --` or `cp`, check `git status --short`):**
- AC 2 (command line): the dispatch maps `--marker` to `adapter.sh` -> `install-tier-cli.test.sh` goes red. mutation: applied, red (the two `--marker` rows fail, down=0 and down=1), reverted from a scratchpad copy, `cmp` equal.
- AC 1 (same bodies): one line of `rules.sh`'s body deleted -> the mechanical move check goes red. mutation: applied (line 40 deleted), red (`FAIL rules.sh: text differs from the baseline rows`), reverted, `cmp` equal.
- AC 2 (real case files, review pass): a line `tier_x=1` put before the `lib.sh` source line in `ci/install-tier/rules.sh` -> `install-tier-cli.test.sh` goes red. mutation: applied, red (`FAIL rules.sh: its first line that is not a comment is 'tier_x=1'`), reverted from a scratchpad copy, `cmp` equal.
- AC 4 (tripwire): the size check's limit raised to 100000 -> the static-checks mutant "a ci script over the line limit" goes red. mutation: applied (`script_limit=100000`), red (the mutants for 1001-line `.sh` and `.py` files and the 1000-line edge row fail), reverted, `cmp` equal.
- AC 5 (step order): `Install`'s `Figures).CheckFigures(held)` and `EnsureUser` lines swapped -> `InstallerTest`'s step-order test goes red on slot A. mutation: applied, red (3 assertions of `TestInstallRecordsItsEndLast` fail on slot A), reverted, 16/16 again.
- AC 5 (seam): `FigureLine`'s text changed in `Figures.cls` -> `ci/signature.py check` goes red on `check-lines`. mutation: applied (`CHECKED`), red (`FAIL seam check-lines: src/OcuDocket/Ops/Figures.cls: expected ... found ...`), reverted, `cmp` equal.
- AC 5 (delegation, QA): `Installer.AfterInstall`'s body changed to `Quit $$$OK` on slot A -> `InstallerTest` `TestAfterInstallRunsItsPartsInOrder` goes red (15/16, assertion "Installer.AfterInstall() runs the step of OcuDocket.Ops.AfterInstall"). mutation: applied from a scratchpad copy, red, the repository file untouched, the real class reloaded and recompiled, 16/16 again.
- AC 1 (`installer_text`, QA): `"Figures"` dropped from the helper's class tuple in a scratchpad copy of `lib.sh` (run through `OCD_TIER_SCRIPT`) -> `tier-checks.test.sh` goes red (`installer_text: Figures' parameter read as ...` and the `--figure` row); `"AfterInstall"` dropped -> the AfterInstall row goes red. mutation: both applied to scratchpad copies only, red, `ci/install-tier/lib.sh` untouched.
- AC 3 (parity): pinned by the install-tier runs in the Results table, not by a test; no mutation of a moved body was run on a stack (the lead ruled out re-running parity cases). Its text-level guard is AC 1's move check, whose mutation is above.
- AC 1 (`installer_text`, review): the helper as committed (`HEAD`'s `lib.sh`, which reads a missing class file with a traceback and empty stdout) through `OCD_TIER_SCRIPT` -> `tier-checks.test.sh` goes red on the row for a tree that holds only `Installer.cls` (`exit 1, stdout ''`); a copy whose missing-parameter branch exits 0 -> both exit-status rows go red. mutation: applied to scratchpad copies only, red, `ci/install-tier/lib.sh` untouched.
- AC 2 (exit code, review): the dispatcher's last line made `( . "$tier_dir/$tier_case.sh" ) || true` in a scratchpad copy -> `install-tier-cli.test.sh` goes red on both "a case that exits 3" rows (rc 0). mutation: applied to a scratchpad copy only, red, `ci/install-tier.sh` untouched.
- AC 4 (nested script, review): the size check's listing narrowed to the top of `ci/` (`grep -E '^ci/[^/]+\.(sh|py)$'`) in a scratchpad copy of the tree that holds a 1001-line `ci/install-tier/zz-long.sh` -> the check prints `PASS no script under ci/ has more than 1000 lines` instead of the FAIL line, so the mutant "a nested ci script over the line limit" goes red while the two top-level mutants stay green. mutation: applied to the scratchpad copy only, `ci/static-checks.sh` untouched.
- AC 5 (delegation and the plug-in stop, review): a scratchpad copy of `Installer.cls` with `PluginMessage` renamed `PluginStop` (both places) and `If 0 Do ##class(OcuDocket.Ops.AfterInstall).Run()` put before `..ScheduleAfterInstall()`, loaded and compiled on slot A -> `InstallerTest` 14/16 (`TestAfterInstallRunsItsPartsInOrder`: "nor calls any part of OcuDocket.Ops.AfterInstall"; `TestTheFigureStepsStopWhatTheyShould`: "the plug-in stop of both figure steps is a parameter the installer declares"). mutation: applied on slot A only, red, the repository file untouched, the real class reloaded and recompiled, 16/16 again.

**QA additions (2026-12-03).** `ci/tests/tier-checks.test.sh` gains five hermetic `installer_text` rows (a parameter of each of the three classes, `--figure` wrapping, a parameter no class declares); 38 PASS became 43 PASS, FAIL 0. This closes the deferred item of the implement stage (the helper had no hermetic test). `mutations_demonstrated=2`.

**Code review (2026-12-03).** An independent mechanical move check (reviewer's scratchpad script) agrees with the implement stage's: map A and map B match their baseline rows except the allowed changes, and L1-L4880 are each kept, moved or dropped once (re-run after the review patch: `lib.sh` still differs only inside `installer_text`). After the review patches: `install-tier-cli.test.sh` 61 PASS, `tier-checks.test.sh` 44 PASS, `static-checks.test.sh` 65 PASS, `ci/static-checks.sh` no FAIL (`lib.sh` 876 lines), `signature.test.sh` 45, `install-sh.test.sh` 24, `package-files.test.sh` 16, `release-check` 22, `release-tree` 24 and `tier` 25 PASS (the last six before the patches, which touch none of their inputs); `InstallerTest` 16/16 on slot A (IRIS 2026.1); `ci/tier.sh 2 --from` a fresh release tree of `HEAD` (before the test-only `InstallerTest` patch): 34 classes, 261 methods, 1 script, `status_fails=0`, no stack left.

**Results (implement stage, 2026-12-03).** The before tree was built from HEAD `4a99d4b` (the baseline text of the two files is unchanged since `63dd932`, `git diff --quiet` exit 0); the after tree from the working tree through a scratchpad `GIT_INDEX_FILE`. Per the Spec Change Log, before and after runs only for `--down`, `--stack`, `--demo` and `--ipm clean`; every other case once, after.

| Run | Before PASS / FAIL | After PASS / FAIL |
|---|---|---|
| default, `--down` | 97 / 0 | 97 / 0 |
| `--stack` | 27 / 0 | 27 / 0 |
| `--demo` | 48 / 0 | 48 / 0 |
| `--ipm clean` | 26 / 0 | 26 / 0 |
| `--no-bash` | not run | 0 / 0 (printed `SKIP no-bash: the default port 52773 is taken on this host`, exit 0) |
| `--rules` | not run | 26 / 0 |
| `--adapter` | not run | 28 / 0 |
| `--marker` | not run | 6 / 0 |
| `--changes` | not run | 32 / 0 |
| `--screen` | not run | 69 / 0 |
| `--stops` | not run | 14 / 0 |
| `--ipm hash` | not run | 6 / 0 |
| `--ipm unreachable` | not run | 6 / 0 |
| `--ipm manifest` | not run | 6 / 0 |
| `--ipm loaded` | not run | 12 / 0 |
| `--ipm other` | not run | 8 / 0 |
| `--ipm unchecked` | not run | 7 / 0 |
| `--ipm nobom` | not run | 7 / 0 |
| `--ipm figures` | not run | 6 / 0 |

Every run exited 0 and `bash ci/stack.sh ls` listed none of its stacks afterward.

- Mechanical move check (scratchpad `movecheck.py`, not committed): every row of move map A matches the baseline text (`changes.sh` with the three `AfterInstall).WaitListed` substitutions), `lib.sh` differs only inside `installer_text`, the kept `install-tier.sh` head and setup lines match, every baseline line L1-L4880 is kept, moved or dropped exactly once; the members of map B are verbatim in `Figures.cls` and `AfterInstall.cls` (with the `PluginMessage` and `Run` changes), and `Installer.cls` equals the baseline minus the moved members plus the listed edits.
- `bash -n` on `ci/install-tier.sh` and the 12 files of `ci/install-tier/`: exit 0. `ci/tests/install-tier-cli.test.sh`: 59 PASS. `ci/static-checks.sh`: no FAIL. `python3 -I ci/signature.py print | diff - ci/seams.txt`: no difference. All 27 `ci/tests/*.test.sh` pass (`static-checks` 64, `tier-checks` 38, `install-sh` 24, `signature` 45, `package-files` 16).
- Slot A (IRIS 2026.1): the six classes loaded and compiled in `SC`; `OcuDocket.Test.Ops.InstallerTest` 16/16.
- `ci/tier.sh 2 --from <fresh after tree>`: 34 classes, 261 methods, 1 script, `status_fails=0`.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Move-only refactor. `ci/install-tier.sh` (4,880 lines) is now a 145-line dispatcher that sources one of 11 case files in `ci/install-tier/` (each sourcing `lib.sh`); `OcuDocket.Ops.Figures` and `OcuDocket.Ops.AfterInstall` hold the moved figure comparison and after-install command sequence, and `Installer` keeps its steps in order and delegates `AfterInstall()` to `AfterInstall.Run()`. `ci/static-checks.sh` has a new check 8 (1000-line limit for `ci/` scripts).

**Files changed.** `ci/install-tier.sh` (dispatcher); `ci/install-tier/*.sh` (12 new: 11 cases and `lib.sh`); `ci/tests/install-tier-cli.test.sh` (new, 59 PASS); `ci/static-checks.sh` and `ci/tests/static-checks.test.sh` (size check and mutants); `ci/seams.txt`, `ci/signature.py` (the `FigureLine` file); `ci/tests/tier-checks.test.sh` (lib.sh path, glob for the word scan); `ci/tests/install-sh.test.sh`, `install.sh` (waits read from and named as `AfterInstall`); `src/OcuDocket/Ops/{Figures,AfterInstall}.cls` (new), `src/OcuDocket/Ops/Installer.cls` (members removed, delegations); `src/OcuDocket/Test/Ops/{InstallerTest,AfterInstallTest}.cls`, `src/OcuDocket/Test/Flow/ChangesTest.cls` (pointed at the moved members).

**Review.** 20 findings from the four layers: 2 patched (word-scan glob; CLI-test mutation line), 1 deferred (hermetic test of `installer_text`, low), 17 rejected with recorded reasons (spec-bound, by design, theoretical or already covered); see the triage log. Follow-up review recommended: false (no high, fewer than two medium patched).

**Verification.** See the Results block under Verification (parity table, move check, tier 2: 34 classes, 261 methods, `status_fails=0`; slot A `InstallerTest` 16/16). After the review patch: `ci/tests/tier-checks.test.sh` 38 PASS, `ci/tests/install-tier-cli.test.sh` and `ci/static-checks.sh` pass, `ci/signature.py print` equals `ci/seams.txt`.

**Residual risks.** `--no-bash` printed its designed SKIP (port 52773 taken on this host), so its moved body ran in neither layout; the move check covers its text. `lib.sh` is 875 of 1000 lines.
