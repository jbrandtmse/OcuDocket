---
title: 'Story 2.8: CI runs green on GitHub-hosted runners'
type: 'bugfix'
created: '2026-12-03'
status: 'done'
baseline_revision: '96066592bffec19de718dd9e280d11cd0ea43413'
baseline_commit: '96066592bffec19de718dd9e280d11cd0ea43413'
review_loop_iteration: 0
followup_review_recommended: false
context: []
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** CI run 1 (run 47052248928, feature 75a7cbb plus `ci-check/**` in the push trigger) had two red jobs. `static`: `ci/tests/package-files.test.sh` requires the push trigger to be exactly `[main]`. `install`: in the custom-stack sequence, the re-run of `./install.sh` after the product-account failure printed that earlier failure ("The account SuperUser already exists ...") 3 s after it started, so "capture failure" never reached its obstacle. The cause is in `install.sh`: its first poll after `docker compose up -d` can read the previous container's `failed` file before the new container's before-start removes it, and the only guard is a whole-second wall-clock comparison (file time against a computed process-1 start, the start second counting), which a gap of a second or two defeats. The owner also asked whether `tier3` (9 s) really ran its tests: it did; the tier holds no test yet, and the 9 s run printed `PASS tier 3: 0 tests`.

**Approach:** Keep `ci-check/**` in the push trigger and pin it. Replace the wall-clock freshness test of `failed` with an exact run identity: before-start, right after it removes `ready` and `failed`, records the identity of the container's current run, and install.sh counts a `failed` file only when that record matches the current run. Pin it hermetically, on a real stack, and end to end in the install tier's custom-stack sequence.

## Boundaries & Constraints

**Always:** `pull_request` stays `[main]` and `workflow_dispatch` stays. The identity is exact (no clock arithmetic): the kernel's boot id plus process 1's start time in clock ticks (`/proc/1/stat` field 22), read inside the container by both writer and reader. When the current identity cannot be read in the container, a `failed` file counts (as today: a real failure is never hidden). A `failed` file written in the current run is printed, with exit 1, as today. before-start still writes nothing to standard error and always exits 0. install.sh still runs on bash 3.2. Throwaway stacks only (`ci/stack.sh`, or a release tree's own compose project the session starts and takes down); `TMPDIR` is the session scratchpad.

**Never:** no wait, sleep or retry added to hide the race; no deletion of `failed` by the test or by install.sh; no change to the install-tier case order to dodge the failure; no edit to `demo/**`; no push, branch or CI trigger by any stage (the lead pushes `ci-check/epic2-run-<n>`); no new dependency.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Push to a ci-check branch | `ci.yml` push branches | exactly `["main", "ci-check/**"]`; package-files test passes | test FAILs on `[main]` alone or any third branch |
| Re-run after a failed install, new container | `failed` from the earlier run present, before-start not yet run in this run (identity record absent or of another run) | not printed; install.sh waits on | -- |
| Same, with any clock skew | as above, `failed` mtime at or after the new start | not printed (time is not consulted) | -- |
| Failure of this run | before-start ran in this run, then `failed` written | printed, exit 1 | -- |
| Identity unreadable | `/proc` or boot id unreadable in the container | `failed` counts, printed, exit 1 | as today |
| Custom-stack sequence | product-account failure, then `.env` fixed and obstacle planted | the re-run never prints the earlier message; capture fails on its obstacle; recovery as before | FAIL names the earlier message |
| tier3 with no test | `ci/tier.sh 3 --list` count 0 | the job prints `PASS tier 3: 0 tests` and its log shows the count; when the source lists tier 3 tests and the run ran fewer or none, the job fails (already pinned by `ci/tier.sh` `unit_verdict` and `tier.test.sh:139`; no tier3 code change) | ruled 2026-12-03 |

</intent-contract>

## Code Map

- `.github/workflows/ci.yml:4-5` -- push trigger `[main]`; becomes `[main, "ci-check/**"]`.
- `ci/tests/package-files.test.sh:253` -- the push assertion; `:340-351` tier3 count and zero-count step (Story 1.15); `:365` the workflow check; `:416-426` workflow mutants to extend.
- `install.sh:100-131` -- `marker_command` and `read_failure`: the wall-clock comparison to replace; header lines 17-18 state the contract ("counts only when the container wrote it in its current run").
- `docker/before-start.sh:17-19` -- `rm -f ready failed` at every start; the identity record goes right after it. `OCUDOCKET_DURABLE` is its existing test override.
- `docker/after-start.sh` -- the other writer of `failed`; unchanged (it runs after before-start in the same run).
- `ci/tests/install-sh.test.sh:19-21, 70-110, 258-294` -- fake docker answering the marker command with `failed-times`; the R-11 stale/fresh/start-second/unreadable cases to rewrite for identity.
- `ci/tests/container-scripts.test.sh` -- hermetic before-start cases (runs on the host, no `/proc` on macOS).
- `ci/install-tier/marker.sh` -- real-stack DW-75 case: evaluates install.sh's `marker_command` from its text (`/^marker_command='/,/^cat "$f"'/`); plants stale and fresh files in one container run.
- `ci/install-tier/default.sh:36-40, 525-570` -- custom-stack sequence (header and body); `capout` checks.
- `ci/tier.sh:110-116, 76-78` -- zero-test path and `unit_verdict` (a run with tests listed and none ran is already red; `ci/tests/tier.test.sh:139`).
- Spine `ARCHITECTURE-SPINE.md:537` (Sibling folder row) and `:543` (Test tiers row); epics `epics.md:1980` (Story 1.15: tier 3 "reports their number, which is zero until Epic 3"), `:2280-2286` (this story).

## Tasks & Acceptance

**Execution:**
- `.github/workflows/ci.yml` -- push branches `[main, "ci-check/**"]` -- run 1's trigger, kept permanently (U-41).
- `ci/tests/package-files.test.sh` -- require exactly `["main", "ci-check/**"]`; add a workflow mutant with push `[main]` only that must fail -- pins the trigger.
- `docker/before-start.sh` -- after `rm -f ready failed`, write the run identity (boot id and process 1's start ticks) to a new sibling file through `put`; unreadable parts are written empty; a test override for the `/proc` root like `OCUDOCKET_DURABLE` -- the exact "before-start ran in this run" record.
- `install.sh` -- `marker_command` compares the recorded identity with the current one inside the container; `read_failure` counts the text only on a match or when the current identity cannot be read; header comment restated; time comparison removed -- the fix (extends the existing command, no second reader).
- `ci/tests/install-sh.test.sh` -- fake docker answers the new command; cases: earlier-run identity with a future file time (not printed, waits to healthy), matching identity (printed, exit 1), identity record absent (not printed), unreadable current identity (printed, exit 1) -- hermetic pin.
- `ci/tests/container-scripts.test.sh` -- before-start removes `failed` before it writes the identity, writes it on every start (each flag case), and writes nothing to standard error -- writer pin.
- `ci/install-tier/marker.sh` -- on its stack: the evaluated command reports an identity equal to the container's; a `failed` with a future time and an earlier-run identity record is not printed and install.sh waits on; a `failed` written now with the current record is printed, exit 1 -- real-container pin.
- `ci/install-tier/default.sh` -- after the product-account failure, assert the re-run's output never holds `already exists and is not an OcuDocket account`; header updated -- end-to-end pin.

- [x] [CI] install job cancelled by its 20-minute `timeout-minutes` (run 47193208895 on `ci-check/epic2-run-2`, job start 20:12:05Z, cancelled 20:32:20Z) while the second step "Stacks, reload and restore, through ci/stack.sh" was still passing rows; the README install step passed in full, the capture-failure fix included. Raise the install job's timeout (or split the job) with a stated basis from run 2's step times, keep `ci/tests/package-files.test.sh`'s timeout checks consistent, and keep every other job unchanged.

**Acceptance Criteria:**
- Given `ci.yml`, when `package-files.test.sh` runs, then the push trigger is exactly `main` and `ci-check/**`, `pull_request` is `[main]`, `workflow_dispatch` exists, and the `[main]`-only mutant fails (turns `static` green).
- Given a `failed` file left by an earlier container run, when `./install.sh` polls a new container before its before-start has run, then install.sh does not print it, whatever the file's time (turns `install` green; keeps `install-probes` green).
- Given the install tier's default case on a throwaway tree, when the custom-stack sequence runs, then "capture failure" reaches its obstacle and every row passes.
- Given the `tier3` job: it runs whatever tier 3 tests exist and its log shows how many ran; when the source lists tier 3 tests and the run ran fewer or none, the job fails; with no tier 3 test (until Epic 3) it prints `PASS tier 3: 0 tests` (lead ruling 2026-12-03, epics.md AC amended). No code change: confirm the existing pins.
- [x] [Lead] add the run-identity file `docker/before-start.sh` writes to the spine's Sibling folder Conventions row (Rule 20; the implement stage may edit that one row, keeping `lint_spine.py` ok).
- Given this story's commit, the lead pushes the epic head to `ci-check/epic2-run-<n>` and reads it with `CI status`; this is not a stage task.

### Review Findings

Code review 2026-12-03 (first review; full tier, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; diff `9bf6407..HEAD` without the implementation-artifacts files). 33 raw findings, 7 entries kept (0 high, 2 medium, 5 low), all patched in this pass; 0 decision-needed, 0 deferred, 16 rejected.

- [x] [Review][Patch] (medium) The spine's Sibling folder row stated the counting rule wrongly: "or when either cannot be read" made a missing `started` count, which the code (`r=-`, then `-) failure=""`) and the matrix ("identity record absent: not printed") do not do; a later story following the row would bring back the stale message. The row now says: counted on a match, an unreadable current identity or a record with an empty part; a missing `started` or one of another run is an earlier run's and is not printed. fix-risk low (document row; `lint_spine.py` ok). [ARCHITECTURE-SPINE.md:537]
- [x] [Review][Patch] (medium) Two copies of the identity parse with no stated reason and no tier 1 test that runs the reader (Rule 2 + Rule 19). `docker/before-start.sh:76-79` and `install.sh:113-116` read the boot id and field 22 separately. No tier 1 test ran install.sh's container-side command: the fakes answer its first line themselves. So a drift such as the reader's `-f20` made `-f22` passed every pull-request test and would hide every real failure until the install-probes job. Reason the copy stays: the reader is a `docker compose exec` string, and calling a script inside the image would tie install.sh to the image's version. Patched: `container-scripts.test.sh` runs install.sh's own command (taken from its text, its `/durable` and `/proc` paths pointed at the case's folders) over before-start's record and the same fake `/proc`. It checks equal identities, `-` for a missing record, a CRLF record, and `-` for an unreadable current identity. fix-risk low (test only). [ci/tests/container-scripts.test.sh]
- [x] [Review][Patch] (low) The "printed, exit 1" cases of `install-sh.test.sh` ran under the 1080 s default ceiling with `OCUDOCKET_INSTALL_POLL=0`. A regression that hides a failure busy-looped about 18 minutes per case, past the static job's 15-minute timeout, with no named FAIL. The six cases (`failed`, `fresh`, `unreadable`, `emptypart`, `emptyboot`, `checksfailed`) now pass `OCUDOCKET_INSTALL_WAIT=5`. [ci/tests/install-sh.test.sh:258-403]
- [x] [Review][Patch] (low) The new custom-stack row's FAIL line carried no excerpt of the earlier message it found (matrix: "FAIL names the earlier message"). It now appends that line. [ci/install-tier/default.sh:550]
- [x] [Review][Patch] (low) The fake process 1 command name `iris (main)` held only one ") ", so a parse that cuts at the first ") " stayed green. It is now `iris) (main`. [ci/tests/container-scripts.test.sh:78]
- [x] [Review][Patch] (low, Rule 19) AC 3's custom-stack row had never been seen red: the race window is too narrow on this host. Closed in this pass with a deterministic window on release-tree copies (a `sleep 10` before before-start's removal). It goes red under the old any-identity `read_failure` and stays green under the fix. See `## Verification`.
- [x] [Review][Patch] (low) The spine row had lost its closing ` |`, and its amendment was folded into the original bracket. Both are fixed: `[ADDED 2026-11-30, Story 1.1] [AMENDED 2026-12-03, Story 2.8: started]`. [ARCHITECTURE-SPINE.md:537]

**Rejected:**
- `false` Hermetic "future file time" case missing: the command prints no time, so a hermetic case has none to carry. A time an hour ahead is pinned on a real container by `--marker` (Design Notes).
- `low` A record with an empty part prints a stale message even when its readable part differs. Spec-bound (by-design): Design Notes decide that an empty part counts and name the price. The trigger needs `/proc` unreadable at an earlier start; the fix adds branches.
- `low` `marker.sh`'s identity check uses the same strip-to-the-last ") " rule as production. The container's real process 1 name holds no ") ", so both parses agree there; an independent oracle needs another source.
- `false` AD-22 says tiers 3, browser and install run "on merge", but `ci-check/**` pushes also run them. They still run on merge; extra runs on ci-check branches (U-41) contradict nothing.
- `low` Ledger DW-78 (btime clock step, wontfix-accepted) describes arithmetic this story removed; DW-75 is resolved-by 2.0 and its history stays true. DW-78 belongs to 2.0, so its disposition is the lead's, flagged in the review's closing.
- `low` The Lead AC checkbox is still unticked: a lead bookkeeping step.
- `low` A failed `put started` keeps an earlier record, hiding this run's failure, and the write is not logged. It needs `started.tmp` or `started` blocked while `failed` stays writable in the same folder (disk-full blocks both); the fix needs a new signal. wontfix-theoretical: real if a `started.tmp` or `started` directory appears in the sibling folder.
- `low` A `log` that cannot be opened skips before-start's block, `started` included. It needs `log` unopenable while the folder stays writable; the fix is a restructure. wontfix-theoretical: real if a root-owned `log` appears in the sibling folder.
- `low` `rm -f failed` failing while `started` is rewritten shows a stale message. It needs a `failed` the instance user cannot remove in a folder it can write; the fix adds a guard.
- `low` An image built before this story (no `started`) under the new install.sh hides every failure. `up -d` reuses an existing image only when a newer tree is unpacked into the same folder, and then the new release is not installed at all; that problem predates this story. The fix (`--build`) changes install behavior.
- `low` `OCUDOCKET_PROC` set in `.env` reaches the container. It is an undocumented test override like `OCUDOCKET_DURABLE`; a missing root writes `:`, which counts.
- `false` No real container shows that a new run gets a new identity. The deterministic run X (Verification) shows it on a recreate: the earlier run's record against the new container's identity was not printed.
- `low` The commit body says a message prints "only" on a match. Fixed history; install.sh's header and this spec state both exceptions.
- `false` The Lead AC has no `mutation:` line: a document row has no code; `lint_spine.py` is its check (ok after this review's correction).
- `false` The lead's push AC has no test: a lead process step.
- `low` `ci/stack.sh` reload still removes `failed` before recreating. It is redundant now but harmless (reload rebuilds the image); removing it changes a lane-wide tool and its pin (`stack-sh.test.sh:434`) for no user gain. That the spine's writer list omits it predates this story (Story 1.3).

Code review 2026-12-03, rework re-review (iteration 1; full tier, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; diff `9606659..HEAD` without the implementation-artifacts files). Checklist: the `[CI]` install-timeout item is fixed. `install` has 35 minutes with a basis that matches run 47193208895's step times; `install-probes` and `install-refusals` keep 20 and no other job changed; `package-files.test.sh` pins 35 (19 PASS; the mutation 35 made 20 re-observed red on an archived copy of HEAD). 14 raw findings, 5 entries kept (0 high, 1 medium, 4 low): 4 patched, 1 routed, 0 decision-needed.

- [x] [Review][Defer] (medium) A slow Chromium package mirror would also cancel `static`, `install-probes` and `install-refusals`. In run 47193208895, `playwright install --with-deps chromium` took 8.25 min in `install` and 0.6 to 0.9 min in the other three jobs, whose totals were `static` 10.2 of 15 min, `install-probes` 14.4 of 20 and `install-refusals` 14.0 of 20; the same 7.4 extra minutes puts each over its cap. The `[CI]` item keeps every other job unchanged, so this review does not raise them. fix-risk low (three integers and their pins). [.github/workflows/ci.yml:17,189,232] — deferred: DW-121 `routed owner=burndown`; the lead may raise the caps before the next ci-check run (timeouts are decide).
- [x] [Review][Patch] (low) The basis comment said the job "runs the two longest modes"; run 2 does not show it (`--demo` 6.6 min against `--stack`'s inferred 7; on the Mac `--demo` is the longer). The clause is gone, and so is the test header's "for its two longest modes". [.github/workflows/ci.yml:148]
- [x] [Review][Patch] (low) "About 24.5 min with the slow mirror, 18 without it, so 20 was not enough" read as if 20 failed in both cases, and narrated the old value (Rule 14). The comment now gives the two totals and the margin only. [.github/workflows/ci.yml:150-151]
- [x] [Review][Patch] (low) "About 2 min on a normal one" sat in a sentence headed "Measured", and the same run measured that step at 0.7 and 0.9 min in `install-probes` and `install-refusals`. The comment now cites those; the normal-case total is about 17 min (was 18). [.github/workflows/ci.yml:149]
- [x] [Review][Patch] (low) The test header's edited lines ran to 141 and 166 columns against the block's 132; rewrapped. [ci/tests/package-files.test.sh:18-30]

**Rejected (rework re-review):**
- `low` Architecture addendum E-126 still says "`install`, 20 minutes" and that twice the Mac times would fit the install jobs' 20 minute cap; run 2 disproves the inference. Outside the rework range and not high (a dated local measurement, true when written; its pin `addendum.test.sh:204` still holds). Recording run 2's hosted times is the lead's call, flagged in the review's closing.
- `false` The Chromium step needs its own timeout because the job cap "hides the mirror cause" at `--stack`: run 2's step times named the cause (this basis was read from them). A step cap adds a second cut-off, and a mirror slower than run 2's has not been seen.

## Spec Change Log

- 2026-12-03, rework iteration 1 (trigger=ci): GitHub run 2 cancelled the install job at its 20-minute timeout; one [CI] item added.

- 2026-12-03, plan intent gap (round 1 of 3): AC 3 ("a job that ran none fails") contradicted the spine's tier 3 convention and Story 1.15. Lead ruling (decide, Rule 5 tier 1, the plan's recommended amendment): the tier3 job shows the count and fails only when listed tests did not run; with no tier 3 test it prints `PASS tier 3: 0 tests`. epics.md AC amended; status set ready-for-dev by the lead.

## Review Triage Log

### 2026-12-03 -- Review pass
- verdicts: 25 findings -- high 0, medium 2, low 4, false 0, maybe-false 0, rejected-as-descriptive/accepted 19 (see rows)
- findings:
  - `[low]` `[reject]` Blind 1 / Edge 1 / Blind 7: a failed `put started` leaves the old record and hides the real failure -- needs a full or unwritable sibling folder, where `failed` itself cannot be written either; the install then times out with the ceiling message; a fix needs a new signal in the protocol (more than a direct correction).
  - `[low]` `[patch]` Blind 2: Design Notes claim "two runs in a row" is wrong -- one earlier run that could not read `/proc` suffices; the note now states that.
  - `[low]` `[reject]` Blind 3: the `default.sh` row greps a literal message -- the product-account row before it already asserts that exact message, so a reworded message fails there first; the row's local falsifiability is carried by AC 2's deterministic pins (below).
  - `[low]` `[reject]` Blind 4: `marker.sh` `started_at` and `cid` are used (the unchanged-start check at the stale case); a restart-changes-`started` row is covered by `failure-chain.test.sh` and the container-scripts later-start case.
  - `[low]` `[patch]` Blind 5: workflow trigger has no stated reason -- a one-line comment added to `ci.yml`.
  - `[low]` `[reject]` Blind 6: CRLF, multi-line or empty `started` content against the real `marker_command` -- `tr -d " \r"`, `head -n 1` and `r=-` are covered by the `--marker` absent-record row; no reachable writer produces those shapes.
  - `[low]` `[reject]` Edge 2: compare only the readable part of a record with an empty part -- degraded case needs `/proc` unreadable at a start; the spec says a real failure is never hidden; counting is the safe choice and is pinned.
  - `[low]` `[reject]` Edge 3 / Edge 4: `failure-chain.test.sh` fake reads before the first `up`, and always starts a new run on `up` -- a protocol fake, not the stale rule's pin (that is `install-sh.test.sh` and `--marker`); no realistic failure.
  - `[medium]` `[patch]` Edge 5: spine row said equality only -- it now says "or when either cannot be read, so a real failure is never hidden".
  - `[medium]` `[reject]` Edge 6 / Gap 2 / Intent 1: the `default.sh` row stayed green under the any-identity mutant locally -- spec Investigation measured the race window as too narrow on this host; the same mutant is caught deterministically by `install-sh.test.sh` `stale failed file` and `--marker`'s stale row; AC 3 is the runner's run, which the lead reads; recorded in Verification.
  - `[medium]` `[patch]` Gap 1: the `:*` arm of `read_failure` and before-start's sanitising had no pin -- added install-sh `emptyboot` case and container-scripts `odd process files` case; both mutations observed red and reverted.
  - `[medium]` `[patch]` Gap 4: container-scripts `a later start` case reused leftovers -- now `fresh ident-later` with its own seeded record.
  - `[low]` `[reject]` Gap 3: AC 4 (tier3) has no mutation line -- no code or test changed; the existing pins (`tier.test.sh:139`, package-files tier3 check) came with Story 1.15.
  - `[low]` `[reject]` Gap 5: `failure-chain.test.sh` has no mutation line -- it pins the protocol end to end, not an AC.
  - `[low]` `[reject]` Gap 6: Lead AC (spine row) has no mutation line -- a document edit; `lint_spine.py` is its check.
  - `[low]` `[reject]` Intent 2-7 (descriptive): readings A, C1, D1/D3, E2, F1; divergences (race not reproduced in a test, `/proc` unreadable not run on a real container, tier3 has no diff surface, same-container re-run keeps its identity) are as the spec states them; no prescribed work.

### 2026-12-03 -- Review pass (rework 1, [CI] install timeout)
- verdicts: 12 findings -- high 0, medium 0, low 12, false 0, maybe-false 0 (none patched)
- findings:
  - `[low]` `[reject]` Blind 1 / Edge 1 / Edge 2 / Gap other / Intent (single run, 4 min inferred): the 35-minute cap rests on one run and an inferred `--stack` remainder -- the comment and spec label it inference; only a hosted run can confirm it, and the lead runs CI; a number the code cannot check is not a defect.
  - `[low]` `[reject]` Blind 2: no stated reason for raising over splitting -- the item allows either; a split would add a second Chromium install and image pull to a job set the test pins by name; a comment on a road not taken would only add narration.
  - `[low]` `[reject]` Blind 3: the new mutant's `count == 1` anchor on `timeout-minutes: 35` -- the assert fails loudly (not silently green) if the line moves; a later second 35 would fail the mutant visibly, which is the intended signal.
  - `[low]` `[reject]` Blind 4: long Verification bullet -- the fix edits the spec; rejected by rule.
  - `[low]` `[reject]` Edge 3: a retune needs the number edited in `ci.yml` and the test -- that is what an exact pin is for.
  - `[low]` `[reject]` Edge 4: the mutation claim rests on the author's word -- the layer ran the test (19 PASS) and the in-test mutant is red-green on a clean tree; the on-file mutation is recorded with its shasum check.
  - `[low]` `[reject]` Intent 1: "about 2 min on a normal mirror" is an assumption -- labeled "about" in a comment that states the slow-case figures as the basis; the cap does not depend on it.
  - `[low]` `[reject]` Intent 2: the job-level cap includes the 54 s image pull -- stated in the setup figure (9.4 min includes it); no behavior wrong.
  - `[low]` `[reject]` Intent 3-5 (descriptive): readings A to D; the diff implements A; the test pins the number, not sufficiency -- sufficiency is the hosted run's check.

## Design Notes

**Governing ADs:** AD-12 and AD-17 (before-start/after-start own the sibling folder; install.sh holds no install logic, only waits and reads outcomes), AD-22 (tiers; install tier), AD-23 (`ci/stack.sh` for stacks; project per worktree). Conventions rows "Sibling folder" (spine:537) and "Test tiers and seams" (spine:543).

**Investigation (measured 2026-12-03, Docker Desktop arm64, Compose v5.7.1, release tree of `9c13968`):**
- Run 1 log: install #2 ended 3.1 s after install #1's PASS line, with install #1's text; no `capture FAILED` line was written; the later restart installed as `pat` (the custom account signed in). So the container was recreated with `pat`, and install.sh read the earlier run's `failed`.
- Local race probe: stale `failed` written, `.env` changed, `docker compose up -d` (1.8 s, recreate), then an exec of the marker command at once: the first exec read the earlier file (time 951, computed start 953) before before-start removed it; later reads saw the new run's file. Computed start floors (953 against Docker's 953.42).
- Order A (install-tier order, 1 s poll; and again with the file time moved 3 s ahead) and order B (capture failure first on a fresh stack; product account alone on a fresh stack) all behaved as designed locally: the race window is narrower on this host. The runner-side skew is not measured (inference); the fix removes the dependency on it.

**Decided in-stage:** fix the installer, not the test: the README's own recovery path (fix `.env`, run `./install.sh` again) is what failed, and install.sh's header promises the current-run rule. A run-identity file rather than finer clocks, because only identity is exact. The custom-stack sequence stays one ordered scenario on its own stack (created and removed by the case); its order is the subject under test.

**Decided in-stage (implementation):**
- The identity file is `started` in the sibling folder: one line `<boot id>:<ticks>`, the boot id from `/proc/sys/kernel/random/boot_id` (hex and hyphens only) and ticks from field 22 of `/proc/1/stat` (digits only); an unreadable part is written empty. `OCUDOCKET_PROC` (default `/proc`) is before-start's test override for the `/proc` root.
- Protocol: the container-side `marker_command` prints `<recorded> <current>` as its first line (`-` for an absent record or an unreadable current identity), then the text; `install.sh` decides. The fake docker of `install-sh.test.sh` answers that line from a `failed-ids` file; `failure-chain.test.sh`'s fake answers it from a fake `/proc` whose ticks change at every `up` and `restart`.
- A record with an empty part (before-start could not read `/proc`) counts like an unreadable current identity: the message is printed. A real failure is never hidden. The price: a stale `failed` file shows when the earlier run's record has an empty part, that is, when `/proc` could not be read at that earlier start (never seen on Linux, where both files always exist).
- The clock is no longer read anywhere in the decision, so the hermetic "future file time" case has no time to carry; the real-stack case in `marker.sh` plants a file time an hour ahead with an earlier run's record and proves the time is not consulted.

**For the lead (Rule 20):** the new sibling file joins the spine's "Sibling folder" row (extends AD-12); name it there (suggested `started`).

**Integration ACs:** no service or module is introduced. Consumes: Stories 1.1, 1.3, 1.15, 2.6. Consumed-by: none. Extends `install.sh`'s `marker_command` (not copied). Footprint extensions: `.github/workflows/ci.yml`, `ci/**`, `install.sh`, `docker/before-start.sh`. Ledger inbox: none.

## Verification

Run with `TMPDIR=<session scratchpad>`; stacks are the tier's own, removed by it.

**Commands:**
- (loop) `bash ci/tests/package-files.test.sh` -- all PASS (19). [CI] rework (install timeout): the install job's `timeout-minutes` is 35, the other install jobs stay 20; basis from run 2's `install` job log: setup steps 20:12:06 to 20:21:32 (9.4 min, 8.3 of them the Chromium system packages at 46 kB/s on a slow mirror), "Install, status call and reset" 8.1 min, "Stacks, reload and restore" 2.7 min seen when cancelled at 20:32:18 with about 4 min of rows left (inference), so about 24.5 min with the slow mirror and 18 without; 35 leaves about 40 percent over the slow case. mutation: the install job's `timeout-minutes: 35` made `20` (applied to `ci.yml`) -> `workflow: ... install timeout: 20` FAILs (plus the in-test mutant `the install job back at 20 minutes`, which fails its edit on the already mutated file); reverted from a copy, `ci.yml` byte-identical (same shasum). The in-test mutant `the install job back at 20 minutes` is red-green on a clean tree (PASS); mutation (earlier, still true): push `[main]` only → the workflow check FAILs (applied to `ci.yml`: `workflow: triggers, ...` FAIL; also pinned by two in-test workflow mutants, `[main]` only and a third branch).
- (loop) `bash ci/tests/install-sh.test.sh` -- all PASS; mutation: `read_failure` counts on any identity (the `"$current") ;;` and `*) failure="" ;;` arms replaced by `*) ;;`) → `stale failed file` FAILs; the `-) failure="" ;;` arm made `-) ;;` → `failed file with no identity record` FAILs; `'' | -) return 0` made `'') return 0` (an unreadable current identity hides the message) → `failed file whose current identity cannot be read` FAILs (run with `OCUDOCKET_INSTALL_WAIT=3`, the case waits on). Review pass: the `:*` arm of `read_failure` deleted → `failed file whose record has an empty boot id` FAILs (run with `OCUDOCKET_INSTALL_WAIT=3`). Code review (the six printed-failure cases now set `OCUDOCKET_INSTALL_WAIT=5` themselves): mutation: `"$current") ;;` made `"$current") failure="" ;;` (a current-run failure hidden) → `installer failed`, `fresh failed file` and `dataset checks, failed` FAIL, the whole file in 29 s.
- (loop) `bash ci/tests/container-scripts.test.sh` -- all PASS; mutation: identity written before `rm -f ready failed` → `before-start, order` FAILs (trace shows `started` already new when `failed` is removed); `put started` removed → every identity case FAILs. Review pass: the `case $ticks` digit guard removed → `before-start, odd process files` FAILs (started `0a1b--:12x`). Code review: mutation: install.sh's container-side `cut -d" " -f20` made `-f22` → `install.sh's container-side read, over before-start's record` FAILs (current `...:500`); mutation: before-start's ticks parse cut at the first ") " (`awk -F'[)] ' '{print $2}'`) → every `before-start, flag ...` case, `a later start`, `order` and the container-side read FAIL (under the earlier fake name `iris (main)` that mutant read the right ticks).
- (loop) `bash ci/tests/failure-chain.test.sh` -- all PASS (its fake marker protocol follows the new command).
- (loop) `bash ci/release-tree.sh $TMPDIR/rt28-<n>` then `bash ci/install-tier.sh --tree $TMPDIR/rt28-<n> --marker` -- all PASS (install-probes job); mutation: the tree's `install.sh` `read_failure` counts on any identity → `stale marker: install.sh exited 1` FAILs, the earlier text printed. The release tree comes from `--ref` of a `git stash create` object, since `ci/release-tree.sh` archives HEAD and the work is not committed.
- (loop) `bash ci/install-tier.sh --tree $TMPDIR/rt28-<n> --down` -- all PASS, `capture failure` rows included (install job; about 5 to 8 min, inference). Mutation (the tree's `install.sh` counts a `failed` file on any identity): the new row `capture failure: the re-run after the product-account failure does not print that earlier failure` stays green on this host with the natural timing (the race window is narrower here, see Investigation). Code review, with a deterministic window (release-tree copies of HEAD whose `docker/before-start.sh` sleeps 10 s before `rm -f ready failed`): mutation: that tree's `read_failure` last arm `*) failure="" ;;` made `*) ;;` → the new row FAILs, run 1's text printed (`The account SuperUser already exists ...`), and the other `capture failure` rows FAIL. The same window with the unmutated install.sh: the new row and every `capture failure` row PASS (95 PASS; its 3 FAILs are the window's own: `install: 307 s is over 300 s`, and the two `restore failure` rows, where reset.sh sees the earlier `ready` during the sleep). The rule is also pinned by the hermetic `stale failed file` case and `--marker`'s `stale marker` row (`--marker` on the HEAD tree in this review: 8 PASS).
- (once) `bash ci/install-tier.sh --tree $TMPDIR/rt28-<n> --stack` -- all PASS.
- (once) `bash ci/static-checks.sh`; then the tier 1 files in two calls: `for t in ci/tests/[a-m]*.test.sh; do bash "$t" || echo "RED $t"; done` and the same for `[n-z]*` -- no RED.

**QA pass (2026-12-03):** no test file was added; the implement stage's tests pin every AC. Mutations re-observed in this pass, each reverted with `git checkout` and the tree confirmed clean:
- mutation: `ci.yml` push `[main]` only → `package-files.test.sh` FAILs (`workflow: triggers, ...`, plus both push workflow mutants).
- mutation: `install.sh` `read_failure` last arm `*) failure="" ;;` made `*) ;;` (any identity counts) → `install-sh.test.sh` `stale failed file` FAILs.
- mutation: `docker/before-start.sh` `put started` removed → `container-scripts.test.sh` `before-start, flag none/capture/restore/reload` FAIL.
- mutation (AC 4, tier3): `ci/tier.sh` zero-test line prints `FAIL` → `tier.test.sh` `tier 3 with no test` FAILs; `unit_verdict` without its `methods ran > 0` term → `tier.test.sh` `unit verdict: a run in which no method ran is red` FAILs.
- AC 3 (custom-stack row): red observed in code review under a deterministic window (see the `--down` line above); its rule is also pinned by `install-sh.test.sh` `stale failed file` and `--marker`'s stale row; the runner's run is the check of the runner's timing. The Lead AC (spine row) is a document edit checked by `lint_spine.py`.

**Shared surfaces:** the sibling folder's file list (new identity file); the `marker_command` text that `marker.sh` and `container-scripts.test.sh` (code review) evaluate; the fake docker's marker protocol in `install-sh.test.sh`; `ci.yml`'s trigger map. Every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `ci.yml` push trigger is `[main, "ci-check/**"]`, pinned by `package-files.test.sh` (with two failing mutants). `docker/before-start.sh` writes `started` (`<boot id>:<process 1 start ticks>`) after it removes `ready` and `failed`; `install.sh`'s one container command returns `<recorded> <current>` and `read_failure` counts the `failed` text only on a match, an unreadable current identity or a record with an empty part. No clock is read. The spine's Sibling folder row names `started` (lint ok).

**Files changed.** `.github/workflows/ci.yml` (trigger, comment); `docker/before-start.sh` (identity record, `OCUDOCKET_PROC` override); `install.sh` (identity comparison, header); `ci/tests/package-files.test.sh`, `ci/tests/install-sh.test.sh`, `ci/tests/container-scripts.test.sh`, `ci/tests/failure-chain.test.sh` (hermetic pins and the fake `/proc`); `ci/install-tier/marker.sh` (real-stack pins); `ci/install-tier/default.sh` (custom-stack row); the spine's Sibling folder row; this spec.

**Review.** 25 findings from four layers: 5 patched (2 medium: unpinned `:*` arm and sanitising, non-self-contained case; spine row wording; Design Notes claim; workflow comment), 0 deferred, rest rejected with reasons in the Triage Log.

**Follow-up review recommended: true.** Two medium patches were applied. The unverified risk: the patches after the real-stack runs touched only tests, a comment, the spine and spec; `install.sh` and `docker/before-start.sh` are byte-identical to the versions the `--marker`, `--down` and `--stack` runs used, but those tiers were not re-run after the patches.

**Verification.** Tier 1 files `package-files`, `install-sh`, `container-scripts` pass; `ci/static-checks.sh` rc 0; the `[a-m]*` and `[n-z]*` loops: no RED; `lint_spine.py` ok. Before review: `--marker`, `--down` (98 PASS, 0 FAIL, `capture failure` rows included) and `--stack` all PASS on release tree `rt28-2` (a snapshot of the working tree), stacks torn down. Mutations are recorded under Verification.

**Residual risks.** The end-to-end `capture failure` row does not go red locally under the broken installer (race window too narrow on this host); AC 2's hermetic and `--marker` pins carry the defect, and the lead's `ci-check/epic2-run-<n>` run is the runner-side evidence. The Rule 20 memlog entry for the spine's `started` addition was not written (the spec allowed only the row edit): the lead should append it (`AD-12` extension: `started` identity file) in the bookkeeping commit. No push, no CI trigger.

### Rework 1 (trigger=ci, [CI] install timeout)

Status: done
Blocking condition: none

**Change.** The `install` job's `timeout-minutes` is 35 (was 20) in `.github/workflows/ci.yml`, with the basis in a comment: run 2's log shows setup 9.4 min (8.3 of it Chromium system packages on a slow mirror), `--down` 8.1 min, `--stack` 2.7 min seen when cancelled with about 4 more inferred, so about 24.5 min slow-case and 18 min otherwise. `ci/tests/package-files.test.sh` requires 35 for `install` and 20 for `install-probes` and `install-refusals`, with a new mutant `the install job back at 20 minutes`. No other job changed.

**Review.** 12 findings from four layers, all low, all rejected with reasons in the Triage Log; 0 patched, 0 deferred.

**Follow-up review recommended: false.** No high patched; the work has converged.

**Verification.** `bash ci/tests/package-files.test.sh` 19 PASS; `bash ci/static-checks.sh` rc 0 (implement stage). Mutation: `install` timeout 35 made 20 -> `install timeout: 20` FAILs, reverted byte-identical.

**Residual risks.** The 35 minutes is unconfirmed until a hosted run finishes under it; the `--stack` remainder is an inference.
