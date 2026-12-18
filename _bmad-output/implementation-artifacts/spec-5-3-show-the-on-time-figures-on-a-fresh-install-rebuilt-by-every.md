---
title: 'Story 5.3: Show the on-time figures on a fresh install, rebuilt by every recompute'
type: 'feature'
created: '2026-12-04'
status: 'done'
baseline_revision: '392cf902d4bf33e082ca0a783356e5e42b0c7b0f'
baseline_commit: '392cf902d4bf33e082ca0a783356e5e42b0c7b0f'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-5-context.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** Story 5.1 proved the on-time tile only with tests that build the cube `OcuDocketOnTime` themselves (`KpiFixture.Declared()`). Nothing yet proves that the production path alone, a fresh install and the change item's recompute, leaves the cube built and the tile's six rows equal to `expected/`, on the default as-of date and on the Monday date.

**Approach:** Proof, no new production code. Epic 3's recompute (`OcuDocket.Flow.Recompute.Apply` → `BuildOwnCubes`) already builds every loaded cube declaration with `OverCandidates` 0, and `OnTimeCube` is one (Step "1", `OverCandidates` 0). Add a tier 2 class that kills the cube and shows each recompute sent to the change item rebuilds it, and a new install-tier case `--on-time` that does two fresh installs with step 1 on (`OCUDOCKET_STEPS=1`; the second also `OCUDOCKET_AS_OF=2026-12-14`) and checks `GET /v1/kpis` and the home view against the engine owner's file of each date, with no test building the cube.

## Boundaries & Constraints

**Always:**
- The cube is built only by the production path: the install's first recompute (`Ops.AfterInstall.SendInstallCommands`, `Recompute` has `InstallOrder` 1) and any `Recompute` sent through `Flow.Gate` to the change item. The fresh-install checks (AC2, AC3) call nothing that builds: no `Product.Cubes.Build`, `KpiFixture.Declared`/`Load`, `Recompute.BuildCubes`/`BuildOwnCubes`, and no command sent by the test.
- A fresh install is `ci/stack.sh up --env OCUDOCKET_STEPS=1` (AD-23: an instance switches on a step that is not yet released through its configuration; `release/steps` stays as it is). The Monday install adds `--env OCUDOCKET_AS_OF=2026-12-14`: the as-of date is set at install only (owner-fixed), so the Monday case is its own install, never a date change on a running instance.
- Expected answers are the existing engine owner's files `expected/supplied/2026-12-11/step-1-engine.json` and `expected/supplied/2026-12-14/step-1-engine.json` (`on-time.<uid>.delivered|on-time|share`). Both already hold the six suppliers' on-time figures (identical: PRD addendum §1.2 gives one table, the as-of date does not move these counts). A check picks the file by the install's own dataset and as-of date.
- Shares are the server's (worked from the two counts to one decimal by `KpiDeclaration`/`Formatter`); a test compares texts and values, never works a share. Tests are self-contained: they put back the step list they change and leave the on-time cube built.
- Comments state the contract, never the history; ASCII only in source (Rule 14). Before writing ObjectScript, follow `.claude/rules/iris-mcp-objectscript-pre-write.md`.

**Never:**
- Add or change production code to build the cube: no edit of `src/OcuDocket/Flow/**`, `Product/Cubes.cls`, `Ops/OnTimeCube.cls`, `Ops/OnTimeKpi.cls`, `BI/OnTime.cls`, any installer step, or `release/steps`.
- Add, edit or copy an `expected/` file (none is needed); touch `expected/**backtest*` or any contended path (common.md).
- Change what one failing KPI declaration does to `/v1/kpis` (retro A-5 / F-5), or the KPI definitions' labels (DW-171, owner's decision sheet).
- Run a stack named `tier2` or `tier3`, or touch a stack this session did not start, or a dev slot.
- `git commit`, `git push`, `git reset`, `git rebase`, or anything that mutates a remote or triggers CI.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Every recompute rebuilds | tier 2 stack (step 0 install), steps "0 1", declarations run, cube killed (0 facts) | each `Recompute` sent through the gate ends `applied` and leaves one fact per supply shipment (1,777); twice, killed between | a recompute not applied, or 0 facts after it, fails the test |
| Step 1 off | steps "0" | `OnTimeCube` is not among the loaded cube declarations, so a recompute builds no on-time cube | none |
| Fresh install, default date | `ci/stack.sh up --env OCUDOCKET_STEPS=1`, nothing run after it | `GET /v1/kpis` as sam: 200, contract-valid, `OcuOnTime` with six rows in uid order equal `expected/supplied/2026-12-11/step-1-engine.json` (e.g. Golden Oven Bakery 63.7%, 186 of 292); the cube holds 1,777 facts; the step-after-install record is `passed` with the line `STEP install-commands sent OcuDocket.Flow.Recompute applied` | any FAIL line fails the case |
| Fresh install, Monday | as above plus `--env OCUDOCKET_AS_OF=2026-12-14` | status `asOf` 2026-12-14; the same tile, six rows equal `expected/supplied/2026-12-14/step-1-engine.json` | as above |
| Integration: the Kpi area and the home view | each fresh stack, Chromium | the home view's on-time tile reads six rows `<name> <share>% (<on-time> of <delivered>)` equal to the expected file of the install's as-of date | spec fails, or is skipped, and the case fails |

</intent-contract>

## Code Map

- `src/OcuDocket/Flow/Recompute.cls` L38-63 `Apply` (bridge call, then `BuildOwnCubes`, then the candidate writer), L84-109 `BuildOwnCubes`/`BuildCubes(over)` (loaded `CubeDeclaration` subclasses with `OverCandidates` = over, `%GetCubeName`, `Product.Cubes.Build`, 20005 retry). Read only: the seam this story relies on. `Flow/Reconcile.cls` L47 builds only `BuildCubes(1)`.
- `src/OcuDocket/Ops/AfterInstall.cls` L58-82 `Run` (items, then `SendInstallCommands`, then `WaitListed`; records `^OcuDocket.Config("afterInstall")` = passed|failed and `("afterInstall","line",i)`), L183-226 `InstallCommands`/`SendInstallCommands` (Recompute first, waits for `applied`). Read only.
- `src/OcuDocket/Ops/OnTimeCube.cls` (Step "1", `CubeClass` `OcuDocket.BI.OnTime`, `OverCandidates` inherited 0), `Ops/CubeDeclaration.cls` L21-23. `Core/Subclasses.cls` `Loaded(base)` filters by the steps that are on. Read only.
- `src/OcuDocket/Core/Config.cls` L47-54 `AsOf()`, L97-100 `Dataset()`, L114-118 `Steps()`, L131-137 `IsOn`, L188-215 `Record()` (`OCUDOCKET_AS_OF`, `OCUDOCKET_STEPS` recorded at install).
- `src/OcuDocket/Ops/Installer.cls` L233 `RunDeclarations()` (service account, then `Declaration.Run(1, 7)`: applies definitions and grants, builds nothing).
- `src/OcuDocket/Test/Flow/RecomputeTest.cls` -- pattern for a recompute sent through the gate (`Run` L380-389: `Flow.Gate.Send(##class(OcuDocket.Flow.Recompute).%New(), .outcome, 120)`), the install guard and `^OcuDocket.Config` save/put-back (L127-151, L163-177); `Facts(cubeClass)` L362-367 is a ClassMethod to reuse (`SELECT COUNT(*) FROM <schema>.Fact`; `OcuDocket_BI_OnTime.Fact` measured).
- `src/OcuDocket/Test/BI/OnTimeTest.cls` -- ClassMethods to reuse: `Count(where)` L60, `Suppliers()` L68, `Engine()` L89 (the engine file for the instance's recorded dataset and as-of, through `Api.Marks.Expected`), `Tile()` L102 (the `OcuOnTime` tile of `Api.Kpi` `List` through `Test.Api.Capture.Call`); the tile row assertions L296-321 are the pattern. Unchanged.
- `ci/tier2/on-time.test.sh` -- 5.1's HTTP test: step switch plus `KpiFixture.Declared()` L49-60; session helper L27; the checks block L84-136 hard-codes `expected/supplied/2026-12-11/step-1-engine.json` (L84).
- `ci/install-tier.sh` L5 and L15 usage, L17-104 flag parse, L109 one-case rule, L120-142 case dispatch. `ci/install-tier/screen.sh` L20-56 is the pattern for a case that starts its own stack under `$scratch/stacks` (`OCD_STACK_ROOT`), traps its `down`, and reads `project|dir|port|url` with `stack_field`; L212-226 the Playwright run with `OCD_SCREEN_*`, checked for exit 0, the spec name and no "skipped". `ci/install-tier/lib.sh` has `pass`, `fail`, `stack_field`, `json`, `http`, `checkout_web`.
- `ci/tests/install-tier-cli.test.sh` L5-12, L28 (`cases=` list), L38 (usage text), L78 row pattern; it pins exactly eleven case files.
- `.github/workflows/ci.yml` L193-235 `install-probes` (comment L196-198 states the timeout's basis; `timeout-minutes: 45`; steps end with `--screen`). `ci/tests/package-files.test.sh` L18-24 (header: job modes and timeouts), L275-276 (timeout pins), L441-442 (`cut_timeout "  install-probes:..." 45 20` mutant), and the per-job mode-order check (search `rules, adapter, marker, changes, screen` and the Ruby that lists each install job's modes).
- `web/browser/stack.ts` -- `stackName`, `address`, `user`, `password`, `root`, `session(lines)`, `signIn`. `web/browser/kpi-tiles.spec.ts` L55-83 `openHome` (watching GET /v1/kpis answers), L84-85 `fill`/`words`, L162-184 the on-time tile test: the pattern for the new spec. `ci/catalogs.py dump` gives `kpis.tile.counts`.
- Measured at plan (throwaway stack `p53m`, `--env OCUDOCKET_STEPS=1 --env OCUDOCKET_AS_OF=2026-12-14`, taken down): `up` 66 s; `Config.AsOf()` 2026-12-14, `Steps()` "0 1"; `afterInstall` passed with `STEP install-commands sent OcuDocket.Flow.Recompute applied`; 1,777 facts = 1,777 supply shipments; `GET /v1/kpis` six rows equal the Monday file; status `asOf` 2026-12-14, `asOfText` "Monday, December 14, 2026". `%KillCube("OcuDocketOnTime")` → 0 facts; a `Recompute` through `Flow.Gate.Send` → `applied`, `Changed` 0, 0.25 s → 1,777 facts.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Test/BI/OnTimeRecomputeTest.cls` -- NEW tier 2 class (AC1). `OnBeforeAllTests`: stops with a failed assertion when no install has ended (`Config.InstallEnded()`); saves `^OcuDocket.Config("steps")` (`$Data` and value), sets "0 1", runs `Ops.Installer.RunDeclarations()` (assert OK). `OnBeforeOneTest` sets "0 1". `OnAfterAllTests`: when the cube holds no fact, sends one more `Recompute` through the gate (so a failed test leaves the cube built by the production path), then puts the step list back as found. Tests: (1) with steps "0" `Core.Subclasses.Loaded("OcuDocket.Ops.CubeDeclaration")` does not hold `OcuDocket.Ops.OnTimeCube`; with "0 1" it does, its `OverCandidates` is 0 and its cube class's `%GetCubeName()` is `OcuDocketOnTime`; (2) twice: `%DeepSee.Utils.%KillCube("OcuDocketOnTime")`, assert `RecomputeTest.Facts("OcuDocket.BI.OnTime")` is 0, send `Recompute` through `Flow.Gate.Send(..., .outcome, 120)`, assert status OK and `outcome.Outcome` "applied", assert facts equal `OnTimeTest.Count()`; then (3) the Kpi area's tile (`OnTimeTest.Tile()`) has six rows, each row's name, share and two counts equal to `OnTimeTest.Suppliers()`/`Engine()` in uid order. Header comment states what it pins and that it runs only on an installed stack.
- `ci/tier2/on-time.test.sh` -- (AC2, AC3) read the install's dataset and as-of date in a session (`Config.Dataset()`, `Config.AsOf()`) and give the checks block `$root/expected/<dataset>/<as-of>/step-1-engine.json` instead of the fixed 2026-12-11 path (both modes; fail when the file is missing). Add the fresh mode, `OCD_ON_TIME_FRESH=1`: it writes no step list and calls nothing that builds; instead it asserts in a session that step 1 is on as installed (`Config.IsOn("1")`), that `^OcuDocket.Config("afterInstall")` is "passed" and one of its lines is `STEP install-commands sent OcuDocket.Flow.Recompute applied`, and that the cube's fact count (`SELECT COUNT(*) FROM OcuDocket_BI_OnTime.Fact`) equals `SELECT COUNT(*) FROM SC_Data.SupplyShipment` and is above 0; the rest of the checks are the same. The trap still puts the step list back (a no-op in fresh mode). Update the header.
- `web/browser/on-time.spec.ts` -- NEW Chromium spec (AC2, AC3, Integration). Skipped when `OCD_SCREEN_STACK` is empty. It changes nothing on the stack. One test: read the install's dataset, as-of date and the suppliers (`uid|name` in uid order) with `session` from `stack.ts`; load `expected/<dataset>/<as-of>/step-1-engine.json` from `root`; collect page problems with `watchProblems` (`watch.ts`), go to `${address}#/` and `signIn` (`stack.ts`); the grid tile whose `.name` is "On-time share by supplier" shows the muted line "Delivered shipments only, against the requested delivery date.", and its six `.row` texts (cells joined, whitespace collapsed, as `kpi-tiles.spec.ts` L177 reads them) are, in uid order, `<name> <share>% <kpis.tile.counts filled with on-time and delivered>` from the file (`kpis.tile.counts` from `ci/catalogs.py dump`, as `kpi-tiles.spec.ts` L24 reads it); when the as-of date is 2026-12-11 they contain "Golden Oven Bakery 63.7% (186 of 292)"; no page problems. It needs no API watcher, so nothing of `kpi-tiles.spec.ts` is copied or moved. Header comment says what it pins and that it needs a fresh step 1 install.
- `ci/install-tier/on-time.sh` -- NEW case `--on-time` (sources `lib.sh` first, like the other cases; follows `screen.sh`'s stack pattern). For each of two stacks, in order and one at a time: `on$$a` with `--env OCUDOCKET_STEPS=1` (expected as-of 2026-12-11) and `on$$m` with `--env OCUDOCKET_STEPS=1 --env OCUDOCKET_AS_OF=2026-12-14` (expected 2026-12-14), both `--from "$tree"`: up (pass/fail with its seconds); `GET /v1/status` as sam answers 200 with that `asOf`; `OCD_ON_TIME_FRESH=1 OCD_TIER_STACK=<name> OCD_TIER_URL=<url> OCD_TIER_ROOT=<checkout root> bash ci/tier2/on-time.test.sh` exits 0; `web/browser/on-time.spec.ts` in Chromium with `OCD_SCREEN_STACK`, `OCD_SCREEN_URL` (`<base>/ocudocket/`), sam's account passes with the spec named in the output and nothing skipped; down. The trap downs both stacks on any exit. It prints `on_time_seconds=`. Its header documents the case like the other case files.
- `ci/install-tier.sh` -- add `--on-time` (variable, flag parse, the one-case sum, dispatch to `on-time`, both usage texts, header).
- `ci/tests/install-tier-cli.test.sh` -- add `on-time` to `cases`, the usage text, a row like L78, and twelve case files in the header and the file-set check.
- `.github/workflows/ci.yml` -- `install-probes`: one more step after `--screen`, `run: bash ci/install-tier.sh --tree "$TREE" --on-time`, named for what it checks (the on-time tile on two fresh step 1 installs). Raise `timeout-minutes` from 45 by the measured `--on-time` time rounded up to the next 5 minutes, and state that basis in the comment (DW-121 rule, common.md).
- `ci/tests/package-files.test.sh` -- the install-probes modes end `screen, on-time`; the timeout pin, the `cut_timeout` mutant's `from` value and the header follow the new value.

**Acceptance Criteria:**
- AC1: Given Story 5.1's cube declaration on a tier 2 stack with step 1 on and the declarations run, when a `Recompute` is sent through the gate to the change item, then it ends applied and rebuilds `OcuDocketOnTime` to one fact per supply shipment, each time (twice, with the cube killed before each), and the Kpi area then serves six rows equal to the engine owner's file; and no code this story adds calls a build (`Product.Cubes.Build`, `BuildOwnCubes`, `BuildCubes`, `KpiFixture.Declared` or `KpiFixture.Load`; the Verification's `rg` finds only 5.1's `Declared` call in `on-time.test.sh`'s tier 2 mode, which the fresh mode skips).
- AC2: Given a fresh install of the supplied dataset with step 1 on at the default as-of date and nothing run after it, when `GET /ocudocket/api/v1/kpis` is called as sam and the home view opens in Chromium, then the `OcuOnTime` tile is contract-valid with six rows in UX order equal to `expected/supplied/2026-12-11/step-1-engine.json`, each share worked by OcuDocket from the two counts to one decimal, and the cube was built by the install's recompute (afterInstall passed with the Recompute applied; facts equal supply shipments).
- AC3: Given a fresh install with step 1 on and `OCUDOCKET_AS_OF=2026-12-14`, when the status call answers and the tile shows, then `asOf` is 2026-12-14 and the same `OcuOnTime` tile from the same cube and KPI has six rows equal to `expected/supplied/2026-12-14/step-1-engine.json`, the `expected/` file for the Monday date.
- AC4: Given `.github/workflows/ci.yml`, when `ci/tests/package-files.test.sh` and `ci/tests/install-tier-cli.test.sh` run, then `install-probes` runs `--on-time` after `--screen` with its timeout raised by the measured time, and both tests pass and pin it.

### Review Findings

Code review 2026-12-05, first review, tier full-opus: blind-hunter, edge-case-hunter, verification-gap and acceptance-auditor, plus the reviewer's own Rule 2, 3 and 6 checks. 25 rows became 10 entries (high 0, med 0, low 10): 7 patch, 3 defer, 8 rows rejected. Rule 3: met; the user-facing surface (the tile on a fresh install) has real-runtime tests (`on-time.spec.ts` in Chromium, and `on-time.test.sh` over HTTP). Rule 6: no AD mismatch (AD-4, AD-5, AD-10, AD-12, AD-21, AD-22, AD-23 checked).

- [x] [Review][Patch] `OnAfterAllTests` re-sends its put-back Recompute under whatever step list the last test left, so a lone run of the step-1-off test leaves the cube with 0 facts (observed on `o53r`) [src/OcuDocket/Test/BI/OnTimeRecomputeTest.cls:36] — fixed: it sets "0 1" before the fact check and the send.
- [x] [Review][Patch] Comments say the fresh mode sets no step list and runs nothing that writes data, but the tier 2 exit trap writes back the value it read [ci/install-tier/on-time.sh:5, ci/install-tier/on-time.sh:57, ci/tier2/on-time.test.sh:13, ci/tier2/on-time.test.sh:63] — fixed: the comments now say the exit trap writes the step list back unchanged.
- [x] [Review][Patch] The `install-probes` timeout comment describes history (what 45 covered) and adds a local time to hosted minutes, with no hosted factor and no headroom stated for 50 [.github/workflows/ci.yml:195, ci/tests/package-files.test.sh:20] — fixed: slow case about 32 min, with `--on-time` taken at twice its local time (hosted installs ran 1.5 to 2.1 times local, addendum E-126); 50 leaves about 55 percent. The value is unchanged.
- [x] [Review][Patch] `--on-time` prints `on_time_seconds=` but does not append it to `$GITHUB_STEP_SUMMARY`, unlike the other timed cases [ci/install-tier/on-time.sh:95] — fixed: appended under "### On-time tier".
- [x] [Review][Patch] Both stacks write one status file, so when the Monday status call fails, the failure text shows the default stack's stale `asOf` [ci/install-tier/on-time.sh:50] — fixed: one file per stack name.
- [x] [Review][Patch] The first tile wait uses Playwright's default 5 s, the row poll 30 s; the grid shows tiles only once `GET /v1/kpis` has answered [web/browser/on-time.spec.ts:59] — fixed: 30 s.
- [x] [Review][Patch] AC1's no-build-call clause (the Verification's `rg`) has no `mutation:` line (Rule 19) [spec ## Verification] — mutation applied, red observed, reverted; line written under Verification.
- [x] [Review][Defer] `on-time.spec.ts` states the figure "Golden Oven Bakery 63.7% (186 of 292)", and AD-21 says only `expected/` states an expected figure [web/browser/on-time.spec.ts:65] — deferred: by-design. The spec's Execution item requires the UX's Fixed example row at the default date, AD-22 lets a test name Fixed wording, and `kpi-tiles.spec.ts:176` does the same. DW-229.
- [x] [Review][Defer] `fill`, `words` and the row reader are copied from `kpi-tiles.spec.ts`, though the Design Notes say nothing of it is copied (Rule 2, weak reason) [web/browser/on-time.spec.ts:23-24, web/browser/on-time.spec.ts:63] — deferred: occurrence of DW-46 (wontfix-accepted). Three one-liners; eight spec files define `words` locally; a shared home would be Story 4.3's `stack.ts`.
- [x] [Review][Defer] The Playwright run-and-check block in `on-time.sh` is a near-copy of `screen.sh`'s per-spec block (Rule 2; the stated reason is "follows `screen.sh`") [ci/install-tier/on-time.sh:71-83] — deferred: occurrence of DW-163 (wontfix-accepted; its `reopen_if` names a fifth block in `screen.sh` and has not fired).

Rejected:
- Blind: the browser spec's choice of engine file is not pinned. `false`: both files hold the same on-time figures, so the choice cannot decide pass or fail today; once they differ, a wrong file turns the Monday stack red. The status `asOf` check and the tier 2 path grep pin the date.
- Blind: the count guard tests the two counts joined. `low`, rejected: an empty count still lands in the FAIL branch, so only the message text suffers, and the fix is one more guard (also rejected in the implement self-review).
- Blind: the Review Triage Log's counts disagree with its rows. Rejected: the fix edits the spec under review.
- Blind: the Auto Run Result predates QA's fourth test and calls the review patches on-time-only. Rejected: the fix edits the spec under review; `package-files.test.sh` passes on the current tree (rerun here).
- Acceptance: the spec's record disagrees with itself. Rejected: same as the two rows above.
- Edge: a renamed `OCD_ON_TIME_FRESH` would run the building branch and still pass. `low`, rejected: it needs a future edit of the variable's name, and the fix is a new guard.
- Verification-gap, second half: pin the AC1 `rg` in a CI test. `low`, rejected: it needs a future build call in the on-time files. The AC names the Verification's `rg` as its check, and this review adds that check's mutation line.
- Verification-gap: the class has not run in CI's full tier 2 order. `false`: the class creates every state it asserts on (step list, declarations, killed cube). Its two assertions on inherited state, the supply shipment count and the tile rows against the engine file, are the ones `OnTimeTest` made at the same place in the last full tier 2 run, where all 48 classes passed. Each later consumer builds the cube itself.
- Reviewer: when `RunDeclarations` fails in `OnBeforeAllTests`, the step list stays "0 1", because `%UnitTest.Manager` skips `OnAfterAllTests` after a setup error. `low`, rejected: it happens only on a setup failure, which is already red, the fix adds a branch, and `OnTimeTest` has the same shape.

## Spec Change Log

## Review Triage Log

### 2026-12-04 — Review pass
- verdicts: 20 findings — high 0, medium 0, low 8, false 0, maybe-false 0 (12 rejected or merged as low/duplicate: see rows)
- findings:
  - `[low]` `[patch]` Blind: stale "and 45 left about 60 percent" wording in the `install-probes` timeout comment — comment reworded in `.github/workflows/ci.yml`.
  - `[low]` `[patch]` Blind: fresh mode reads the raw `afterInstall` global instead of `Config.AfterInstallOutcome()` (no install-stamp check) — `on-time.test.sh` now prints `AfterInstallOutcome()`.
  - `[low]` `[patch]` Blind, Edge, Verification-gap: header claims fresh mode "writes no step list" though the exit trap writes the step list back — headers in `on-time.test.sh` and `on-time.sh` reworded.
  - `[low]` `[reject]` Blind: only one `afterInstall` line asserted — the cube-built claim rests on the fact count equal to the shipments, which is asserted; more lines add no failure the count misses.
  - `[low]` `[reject]` Blind, Verification-gap, Edge: no dev-slot guard in `OnTimeRecomputeTest` — the spec fixes the guard as `InstallEnded()` (same as `RecomputeTest`), and the class runs only through the tier 2 stack by convention.
  - `[low]` `[reject]` Blind: cube name and `OverCandidates` assertions repeat `OnTimeTest` — a restatement under the new loaded-declaration test; no named harm.
  - `[low]` `[reject]` Blind: `spec_rc` and `left` not declared `local`; fewer CLI refusal rows — both are reassigned before each read; the mutual-exclusion sum is pinned by the existing row.
  - `[low]` `[patch]` Blind, Verification-gap: Monday file selection not pinned (the two engine files are identical) — fresh mode now prints the file path it read and the case greps for `expected/supplied/<as-of>/step-1-engine.json is there`; mutation recorded and observed red.
  - `[low]` `[patch]` Verification-gap: AC4's CLI half has no `mutation:` line — mutation applied (`on_time` dropped from the one-case sum), red observed, recorded.
  - `[low]` `[patch]` Verification-gap, Edge: a stale process-private saved flag could restore the step list after a run that failed the install guard — `OnBeforeAllTests` now kills the flag first.
  - `[low]` `[reject]` Verification-gap: install timing assumed (`up` returns after the install's recompute) — `ci/stack.sh up` returns after the install ends and the check fails, never falsely passes, when early.
  - `[low]` `[reject]` Edge: non-numeric facts or shipments counts in fresh mode print a shell error — the run still fails; message quality only.
  - `[low]` `[reject]` Edge: `OnAfterAllTests` does not check the re-sent recompute's outcome — it is a best-effort put-back; a failure leaves later tests red.
  - `[low]` `[reject]` Edge: the tile row loop has no size guard — a missing row fails the test (observed red under the AC1 mutation).
  - `[low]` `[reject]` Edge, Blind: the 60 percent headroom claim rests on a local `--on-time` time — the comment states the figure is local; the bump follows the spec's DW-121 rule.
  - `[low]` `[reject]` Intent-alignment (descriptive): five readings enumerated; the diff implements the one the spec states, none diverges in surface. Three observations (indirect proof of "built by the install's recompute", contract validation in the shell tier, local timing) are within the spec's design and ACs.

## Design Notes

**Architecture decisions.** AD-5 (OcuDocket builds its own cubes with a full build in every command that recomputes, after the recompute; one build method, called only by the change item; a KPI read serves the install's as-of date), AD-10 (the install's first recompute is a command to the one change item), AD-12 (the installer sends the first recompute and reconcile once the production is up; the as-of date is part of the install), AD-21 (expected answers only under `expected/`, for the snapshot date and the Monday date), AD-22 (tier 2 for the instance check, browser in Chromium, the install tier from the release tree), AD-23 (`release/steps` unedited; an instance switches a step on through its configuration; stacks only through `ci/stack.sh`), AD-4 (shares from the two raw counts). No AC contradicts an AD.

**Integration ACs and linkage (Rules 1, 2).** Integration: the Kpi area (`OcuDocket.Api.Kpi`, `GET /v1/kpis`) and the home view's grid read the cube the install's recompute built and serve the six rows (AC2, AC3, `on-time.test.sh` fresh mode and `on-time.spec.ts`).
- Consumes: Story 5.1 (`OnTimeCube`, `OnTimeKpi`, `OcuDocket.BI.OnTime`, `OnTimeTest` helpers, `ci/tier2/on-time.test.sh`); Epic 3 Story 3.1 (`Flow.Recompute.Apply`, `BuildOwnCubes`/`BuildCubes`, `Ops.AfterInstall.SendInstallCommands`, `RecomputeTest.Facts`); Epic 4 (the KPI read path, the tile); Story 2.2's engine files.
- Consumed-by: Story 5.2 (task check 1 on a fresh install reads every row "Matches the README" from the cube the install built; it can run its fresh-install browser test on the `--on-time` case's stacks).
- Extend, don't copy: the tier 2 class calls `OnTimeTest`'s and `RecomputeTest`'s class methods; its three-line gate send repeats `RecomputeTest.Run`'s, which is an instance method with assertions and cannot be called from another class. The fresh mode is a switch in `on-time.test.sh`, not a second script. The case file follows `screen.sh`; the browser spec uses `stack.ts`'s `session`/`signIn` and `watch.ts`'s `watchProblems`, and reads the tile from the DOM, so it needs no copy of `kpi-tiles.spec.ts`'s `openHome`.

**Decided in-stage.**
- No new `expected/` file and no new owner: both dates' `step-1-engine.json` already hold the six suppliers' on-time figures (5.1's choice, `OnTimeKpi` `ExpectedOwner "step-1-engine"`); the Monday file is the AC's "an `expected/` file for the Monday date".
- No production change and no build call: the seam statements relied on are `Recompute.Apply` calling `BuildOwnCubes()` before the candidate writer, `BuildCubes(0)` over `Subclasses.Loaded("OcuDocket.Ops.CubeDeclaration")`, `OnTimeCube`'s `OverCandidates` 0, and `AfterInstall.SendInstallCommands` sending `Recompute` first and waiting for `applied` (all measured on `p53m`).
- A fresh install with step 1 on is the stack's `.env` (`OCUDOCKET_STEPS=1`), because the release's `release/steps` holds only 0 and no story edits it (AD-23). The CI tier 2 stack is a step 0 install, so the fresh-install proof is an install-tier case, and the tier 2 class proves the every-recompute rebuild by killing the cube first (a recompute over a built cube would prove nothing).
- The new case runs in `install-probes` (it holds the screen's browser specs) after `--screen`; the timeout is raised by the measured `--on-time` time rounded up to the next 5 minutes (inference before measurement: about 5 minutes, so 50).
- A separate browser spec, not a test in `kpi-tiles.spec.ts`: `screen.sh` runs that whole file and fails on any skipped test, and its tests load the fixture, which builds the cube.
- Ledger inbox: none for this story key (Rule 17).
- Retro A-5 / F-5 is not met: on a fresh step 1 install every declaration's definitions exist, and a built cube answers. DW-171 is not touched.

**Footprint extensions (none contended):** `src/OcuDocket/Test/BI/OnTimeRecomputeTest.cls`, `ci/tier2/on-time.test.sh`, `web/browser/on-time.spec.ts`, `ci/install-tier/on-time.sh`, `ci/install-tier.sh`, `ci/tests/install-tier-cli.test.sh`, `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`.

## Verification

Run every command from `~/git/contests/contest-50/OcuDocket/.worktrees/epic-5` with `export TMPDIR=<session scratchpad>`. Each command is its own foreground call with `timeout: 600000`; a call the harness moves to the background is waited for, never started twice. Runtime checks run only on throwaway stacks this session starts and takes down (`o53`: no `--env`, the shape of CI's tier 2; the install tier's own stacks), never on `tier2`/`tier3` stacks or a dev slot. No temporary folder or index file is deleted (Rule 22).

Shared surfaces: the built state of the cube `OcuDocketOnTime` (`OnTimeTest`, `KpiAreaTest`, `KpisTest`, `StepOneAreasTest`, `on-time.test.sh`, `kpi-tiles.spec.ts`: the new class leaves it built); `^OcuDocket.Config("steps")` (put back); the install-tier case list (`ci/tests/install-tier-cli.test.sh`); the install jobs' modes and timeouts (`ci/tests/package-files.test.sh`); the `on-time.test.sh` checks (tier 2 and the new case). Every test added or changed passes on a fresh environment, in either order.

**Commands:**
- (loop) `python3 -I ci/layers.py check && python3 -I ci/clock.py check && python3 -I ci/catalogs.py check && python3 -I ci/steps.py check && bash ci/static-checks.sh` -- expected: green.
- (loop) `rg -n 'Cubes\)\.Build|BuildOwnCubes|BuildCubes|Declared\(|KpiFixture\)\.Load' src/OcuDocket/Test/BI/OnTimeRecomputeTest.cls ci/tier2/on-time.test.sh web/browser/on-time.spec.ts ci/install-tier/on-time.sh; echo rc=$?` -- expected: exactly one line, `on-time.test.sh`'s tier 2 mode call of `KpiFixture).Declared()` (5.1's, skipped in the fresh mode) (AC1, AC2).
- (loop) `bash ci/tests/install-tier-cli.test.sh`, then `bash ci/tests/package-files.test.sh`, one call each -- expected: no FAIL line, exit 0.
- (loop) `bash ci/stack.sh up --name o53 > "$TMPDIR/o53.log" 2>&1; echo rc=$?` -- expected: rc=0 (after a change: `bash ci/stack.sh reload --name o53`).
- (loop) One call per class, in this order: `OcuDocket.Test.BI.OnTimeRecomputeTest`, `OcuDocket.Test.BI.OnTimeTest`, `OcuDocket.Test.Flow.RecomputeTest`: `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")\n' | bash ci/stack.sh session --name o53 SC` -- expected: all pass; the count equals the class's `Test` methods.
- (loop) `eval "$(bash ci/stack.sh info --name o53 | grep -E '^url=')"; OCD_TIER_STACK=o53 OCD_TIER_URL="$url" OCD_TIER_ROOT="$PWD" bash ci/tier2/on-time.test.sh` -- expected: `on_time_fails=0`.
- (loop) `bash ci/stack.sh down --name o53` -- expected: `ci/stack.sh ls` no longer lists it.
- (loop) Release tree of the working tree: `export GIT_INDEX_FILE="$TMPDIR/ocd53.idx"; git read-tree HEAD && git add -A && T=$(git write-tree); unset GIT_INDEX_FILE; bash ci/release-tree.sh "$TMPDIR/rt53-<n>" --ref "$T" > "$TMPDIR/rt53-<n>.log" 2>&1; echo rc=$?` (a new `<n>` each time) -- expected: rc=0; the real index is untouched (`git status --short` unchanged).
- (loop) `time bash ci/install-tier.sh --tree "$TMPDIR/rt53-<n>" --on-time > "$TMPDIR/it-on-time.log" 2>&1; echo rc=$?` -- expected: rc=0, no FAIL line, both stacks' checks and `on-time.spec.ts` passed with none skipped; the elapsed time sets the `install-probes` timeout.
- (once) The three classes in reverse order on a fresh `o53`, then down -- expected: green (Rule 19, either order).
- (once) `bash ci/install-tier.sh --tree "$TMPDIR/rt53-<n>" --screen > "$TMPDIR/it-screen.log" 2>&1; echo rc=$?` -- expected: rc=0 (the screen case is unchanged by the new spec).
- (once) every other `ci/tests/*.test.sh` in two halves, one call each -- expected: green.

**Planned mutations (Rule 19; apply, observe red, revert by copy, confirm `git status --short` and `git diff --stat` unchanged, and record each as `mutation: ... -> ...`).**
- AC1: `Set sc = ..BuildOwnCubes()` removed from `Flow.Recompute.Apply` (temporary; Flow is not contended) -> `OnTimeRecomputeTest` "facts equal supply shipments" red on `o53` after reload.
- AC2: the same mutation in the release tree -> the `--on-time` case red on the default-date stack (no rows or a fact count of 0).
- AC3: the Monday stack's `--env OCUDOCKET_AS_OF=2026-12-14` dropped in `on-time.sh` -> its "asOf is 2026-12-14" check red.
- AC4: the `--on-time` step removed from `install-probes` -> `package-files.test.sh` red on the mode list.

**Mutations run (Rule 19; each reverted by `cp` from a scratchpad copy, `git status --short` and `git diff --stat` identical before and after).**
- mutation: AC1: `Set sc = ..BuildOwnCubes()` and its error line removed from `Flow.Recompute.Apply`, `ci/stack.sh reload --name o53` -> `OcuDocket.Test.BI.OnTimeRecomputeTest` red: "first recompute", "second recompute" and "recompute before the tile: the recompute rebuilt one fact for each supply shipment" failed (cube left with 0 facts), and the tile test ended in `<SUBSCRIPT>`.
- mutation: AC2: the same removal in a release tree built from the working tree (`rt53-2`) -> `ci/install-tier.sh --on-time` red on the default-date stack: "the cube holds 0 facts for 1777 supply shipments", "the rows are []", and `on-time.spec.ts` timed out waiting for six rows.
- mutation: AC3: `--env OCUDOCKET_AS_OF=2026-12-14` dropped from the Monday stack's `up` in `ci/install-tier/on-time.sh` -> "Monday date: GET /v1/status answered 200 with asOf 2026-12-11, not 2026-12-14" red.
- mutation: AC4: the `--on-time` step removed from `install-probes` in `.github/workflows/ci.yml` -> `ci/tests/package-files.test.sh` red: "install-probes job order: ... modes [[\"--rul..." on the workflow check.
- mutation: AC4 (CLI): `on_time` dropped from the one-case sum in `ci/install-tier.sh` -> `ci/tests/install-tier-cli.test.sh` red: "--on-time with --screen: rc 0 ... wanted exit 2".
- mutation: AC3 (file selection): `expected_file` in `ci/tier2/on-time.test.sh` fixed to `expected/supplied/2026-12-11/step-1-engine.json` -> `ci/install-tier.sh --on-time` red: "Monday date: the checks did not read the engine owner's file of the as-of date 2026-12-14". A rerun after the review patches measured 129 s (within the same 5-minute rounding as the 135 s above).
- (QA) Added `TestARecomputeWithStepOneOffBuildsNoOnTimeCube` to `src/OcuDocket/Test/BI/OnTimeRecomputeTest.cls` (matrix row "Step 1 off": steps "0", cube killed, a `Recompute` through the gate ends `applied` and the cube still holds 0 facts); the class now has four `Test` methods, all passed on a fresh `o53q` stack, and the class, `OnTimeTest` and `RecomputeTest` also passed in the order RecomputeTest, OnTimeTest, OnTimeRecomputeTest.
- (QA) mutation: `Flow.Recompute.BuildCubes` iterates a fixed list holding `OcuDocket.Ops.OnTimeCube` instead of the loaded declarations (step 1 off still builds the cube) -> `OcuDocket.Test.BI.OnTimeRecomputeTest` `TestARecomputeWithStepOneOffBuildsNoOnTimeCube` red ("step 1 off: the recompute builds no on-time cube"); the other three tests stayed green.
- (QA) mutation: AC1 re-demonstrated: `Set sc = ..BuildOwnCubes()` and its error line removed from `Flow.Recompute.Apply`, fresh `o53q` -> `OnTimeRecomputeTest` "first recompute", "second recompute" and "recompute before the tile: the recompute rebuilt one fact for each supply shipment" red, tile test `<SUBSCRIPT>`.
- (QA) mutation: AC2 re-demonstrated: the same removal in a release tree of the working tree -> `ci/install-tier.sh --on-time` red on both stacks ("the cube holds 0 facts for 1777 supply shipments", "the rows are []", `on-time.spec.ts` failed; 4 checks failed, 187 s).
- (QA) mutation: AC3 re-demonstrated: `--env OCUDOCKET_AS_OF=2026-12-14` dropped from the Monday stack's `up` in `ci/install-tier/on-time.sh` -> "Monday date: GET /v1/status answered 200 with asOf 2026-12-11, not 2026-12-14" and "the checks did not read the engine owner's file of the as-of date 2026-12-14" red.
- (QA) mutation: AC4 re-demonstrated: the `--on-time` step removed from `install-probes` in `.github/workflows/ci.yml` -> `ci/tests/package-files.test.sh` red on the workflow check; `on_time` dropped from the one-case sum in `ci/install-tier.sh` -> `ci/tests/install-tier-cli.test.sh` red ("--on-time with --screen: rc 0 ... wanted exit 2").
- (QA) Every mutation reverted by `cp` from a scratchpad copy; `git status --short` and `git diff --stat` identical before and after. Unmutated `--on-time` run on a release tree of the working tree: rc=0, 135 s.
- Measured: `ci/install-tier.sh --on-time` passes in 135 s (two fresh installs of about 59 s each, the tier 2 fresh mode and one browser spec each), so `install-probes` goes from 45 to 50 minutes (rounded up to the next 5).
- (CR) mutation: AC1 (no build call): `Set sc = ##class(OcuDocket.Test.Product.KpiFixture).Declared()` added to the fresh-mode session in `ci/tier2/on-time.test.sh` -> the Verification's build-call `rg` red: 2 lines (`on-time.test.sh:65` and `:86`), not exactly one; reverted by `cp`, tree byte-identical.
- (CR) After the review patches: on a fresh `o53r` (no `--env`), `OnTimeRecomputeTest` ran 4 of 4 `Test` methods, all passed, leaving 1777 facts for 1777 supply shipments and the step list "0" as found. A lone run of `TestARecomputeWithStepOneOffBuildsNoOnTimeCube` left 0 facts before the `OnAfterAllTests` patch and 1777 after it. `ci/install-tier.sh --on-time` on a release tree of the working tree: rc=0, every check passed on both stacks, `on_time_seconds=136`, and the step summary held "### On-time tier". `install-tier-cli.test.sh` (65 PASS), `package-files.test.sh` (22 PASS), `kpi-one-reader.test.sh` and the static loop are green, and the build-call `rg` finds one line.

## Auto Run Result

Status: done
Blocking condition: none

Summary: Proof only, no production code. A tier 2 class (`OnTimeRecomputeTest`) kills the cube and shows each recompute through the gate rebuilds it (twice) and that the Kpi area then serves the engine file's six rows. A new install-tier case `--on-time` does two fresh step 1 installs (default as-of, then 2026-12-14) and checks status, the tier 2 checks in a fresh mode and a Chromium spec against the as-of date's engine file. `install-probes` runs it after `--screen`; its timeout goes from 45 to 50 minutes (`--on-time` measured 129 to 135 s locally).

Files changed: `src/OcuDocket/Test/BI/OnTimeRecomputeTest.cls` (new, tier 2); `ci/tier2/on-time.test.sh` (as-of file selection, fresh mode); `web/browser/on-time.spec.ts` (new Chromium spec); `ci/install-tier/on-time.sh` (new case); `ci/install-tier.sh` (flag, dispatch); `ci/tests/install-tier-cli.test.sh` (twelve cases); `.github/workflows/ci.yml` (step and timeout); `ci/tests/package-files.test.sh` (modes, timeout pin).

Review: 20 findings from four layers; 5 patches applied (all low), 15 rejected with reasons in the triage log, 0 deferred. Follow-up review recommended: false (no high patched, no two mediums).

Verification: static checks green; the build-call `rg` finds only 5.1's `Declared()` call in `on-time.test.sh`'s tier 2 mode; `install-tier-cli.test.sh` and `package-files.test.sh` pass; on `o53`, `OnTimeRecomputeTest` (3), `OnTimeTest`, `RecomputeTest` (9) and `on-time.test.sh` (`on_time_fails=0`) pass, also in reverse order before the review patches; `--on-time` passes on both stacks after the patches (129 s); `--screen` and the other `ci/tests/*.test.sh` passed before the review patches (the patches touch only the on-time files). Mutations for AC1 to AC4 and the two added ones are recorded under Verification.

Residual risks: the 50 minute timeout rests on local timings, not a hosted run.

Footprint extensions: the eight paths in Design Notes (none contended).
