---
title: 'Story 7.7: Epic 7 gap-fill: install-tier lanes, a second-attempt install, and the tier 3 cap'
type: 'chore'
created: '2026-12-05'
status: 'done'
baseline_revision: '0401e18aa7d0df113b8dfbad30bac7c201053b69'
baseline_commit: '0401e18aa7d0df113b8dfbad30bac7c201053b69'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/spec-3-5-epic-2-deferred-cleanup-part-3-small-engine-fixes-the-ci-tim.md'
warnings: [oversized]
deferred:
  - summary: 'By Story 3.5 rule, hosted run 47484685325 puts static at 31 (cap 30) and install-probes at 41 (cap 38); tier2 7.4 min would give 27 (cap 20, no stated basis)'
    evidence: 'cycle-log-epic-3.md L197 job_minutes=static:11.5,install-probes:20.0,tier2:7.4; ceil(max((m+8.25)*35/24.5,(m+8.25)+10.5)); no job reached its cap (caps_ok=all). Out of this story: DW-193 and the AC name tier3 only, and ci.yml is shared'
    location: '.github/workflows/ci.yml static, install-probes, tier2 timeout-minutes'
    severity: low
---

<intent-contract>

## Intent

**Problem:** Three CI checks can pass without meaning it. Two lanes running the README-install cases of `ci/install-tier.sh` at once tear down each other's containers, because each compose project is named after the tree folder (`tree`, `tree-custom`, `tree-stops`, `tree-nobash`) and `install.sh` picks the same first free port from 52773 for both (DW-165). `ci/stack.sh up` prints nothing when an install passes only on its second attempt, so `ci/tier3/listed-install.test.sh` and the tier stacks of `ci/tier.sh` pass over a first-attempt failure (DW-192). The tier 3 job's 29-minute cap rests on the Mac's 9.3 minutes, not on the hosted job's 12.6 minutes that Story 3.5's rule uses (DW-193).

**Approach:** The install tier writes each README-install tree's own compose project name (from the folder's absolute path) and, except for `--no-bash`, a free port from 25000-25999 into that tree's `.env` before its first compose call. `ci/stack.sh up` prints a fifth line `attempt=<n>` and, on a second attempt, a plain stderr line with the first attempt's tail; `ci/tier.sh` and `listed-install.test.sh` fail unless `attempt=1`. The tier 3 cap becomes 32 by Story 3.5's rule from the hosted 12.6 minutes, with `package-files.test.sh` computing the rule's value and comparing it to the workflow's.

## Boundaries & Constraints

**Always:**
- **Project names (DW-165).** One helper in `ci/install-tier/lib.sh`, `tree_env <dir> [--no-port]`, names the project `readme-<folder slug>-<cksum of the folder's absolute path>` (lowercase `[a-z0-9-]`). Two folders give two names; the same folder gives the same name on every run. It never starts with `ocd-`, so `ci/stack.sh`'s cap and `ls` (which count `^ocd-`) leave README installs alone (AD-23: the README's install is the one exception to `ci/stack.sh`).
- **`.env` lines.** The helper adds `COMPOSE_PROJECT_NAME=<name>` when the file has no such line, and `OCUDOCKET_WEB_PORT=<port>` when no port is pinned and `--no-port` is not given. It keeps every other line and adds a newline first if the last line has none. Port: from a random start in 25000-25999 (test override `OCD_TIER_PORT_START`, an offset, as `OCD_STACK_PORT_START` in `ci/stack.sh`), the first one `port_taken` does not hold. No free port: exit 2 with a plain line. It prints one line, `tree <folder>: compose project <name>, port <port>` (`port default` with `--no-port`), so a run's log names what it started. `install.sh` and `reset.sh` already read the project and the port from `.env` and unset the shell's values (`install.sh:34-35`, `reset.sh:16-17`).
- **Where it is called.** `default.sh` on `$tree` before the README `install` block, and on `$custom` right after the `printf ... > "$custom/.env"` that rewrites it. `stops.sh` on `$custom` right after its copy. `no-bash.sh` on `$copy` with `--no-port`, because that case tests the default port. Each case's header comment says so.
- **attempt= (DW-192).** `up` prints `project=`, `dir=`, `port=`, `url=`, then `attempt=<n>` on stdout. `n` is the number of `./install.sh` runs this `up` made: 1 or 2, and 0 when it installed nothing (a healthy stack's second `up`, and every `--bare` `up`). On a pass at attempt 2 it also writes to stderr `The install failed on its first attempt and passed on its second, on a new volume and port $port. First attempt:` and the first attempt's tail. `info` and `reload` keep their four lines.
- **Consumers.** `ci/tier.sh` reads `attempt=` after `up`. Unless it is `1`, it records `FAIL tier <N>: the stack's install did not pass on its first attempt (attempt=<n>)` with the first attempt's lines, goes on, and the tier exits 1. `listed-install.test.sh` does the same from `up.log` after an `up` exit of 0.
- **The cap (DW-193).** Story 3.5's rule: slow = largest hosted job minutes + 8.25; cap = ceil(max(slow × 35/24.5, slow + 10.5)). For tier3: 12.6 → slow 20.85 → max(29.79, 31.35) → **32**. The tier3 comment names run 47484685325 (`ci-check/epic3-run-1`, 9b0a38b), the 12.6 minutes and the sum.
- Hermetic tier 1 tests use a fake `docker` on `PATH` and fake trees only. No tier 1 test reaches a real container.
- Run `ci/` scripts with `TMPDIR` set to the session scratchpad. Throwaway trees go in folders made by `mktemp -d "$TMPDIR/ocd-e7-77.XXXXXX"`, never removed (Rule 22).

**Never:**
- Edit `install.sh`, `reset.sh`, `docker-compose.yml`, `README.md`, `docs/readme/**`, or any contended path (common.md).
- Change any other job's timeout, step or trigger in `.github/workflows/ci.yml`. Only `tier3`'s `timeout-minutes` and its comment change. The other jobs' rule values from run 47484685325 are in `deferred:`.
- Start a hosted CI run, push, or run a `ci-check/` branch.
- Tear down, stop or touch any compose project, stack or container this session did not start: other worktrees (Epics 5, 8, 9, 18) run `ci/` scripts on this machine now. Never name a verification tree folder `tree` (common.md, DW-165).
- Add a file under `ci/install-tier/` (`install-tier-cli.test.sh` pins its eleven case files and `lib.sh`), or a machine-wide lock (AD-23).
- Count README-install projects under `ci/stack.sh`'s cap.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Same folder name, two lanes (DW-165) | `tree_env A/e7same` and `tree_env B/e7same` | Two different `COMPOSE_PROJECT_NAME` values. Neither starts with `ocd-`. Two different ports in 25000-25999. | -- |
| Re-run on one tree | `tree_env D` twice | One project line and one port line, the same values both times | -- |
| Existing lines kept | `.env` holds `OCUDOCKET_USER=SuperUser` and `OCUDOCKET_PASSWORD=x`, with no final newline | Both lines kept. The project and port lines follow on lines of their own. | -- |
| Port held | A listener on the start port (`OCD_TIER_PORT_START`) | The next free port is pinned | No free port: exit 2, plain line |
| `--no-port` | `tree_env D --no-port` | The project line only, no port line | -- |
| Two lanes, real (once) | Two concurrent `--stops` runs, trees `$D1/e7same` and `$D2/e7same` | Both pass. Their logs name two different `readme-e7same-stops-*` projects. Afterward neither is listed. | -- |
| First up (DW-192) | Fake install passes at once | Five stdout lines, `attempt=1`, nothing on stderr | -- |
| Second attempt | Fake install fails once | `attempt=2` on stdout. Stderr holds the plain line and the first attempt's `install says no #1`. | -- |
| No install | A healthy stack's second `up`; `up --bare` | `attempt=0` | -- |
| Not healthy, reinstalled | A stack exists but is not healthy | `attempt=1` (or 2 if its install fails once) | -- |
| Integration: `ci/tier.sh` | Fake `stack.sh up` prints `attempt=2` | `FAIL tier 2: the stack's install did not pass on its first attempt (attempt=2)`, exit 1. With `attempt=1` the run passes as today. | No `attempt=` line also fails |
| Integration: `listed-install.test.sh` | Fake `stack.sh` (`up` exit 0 with `attempt=2`), fake `docker` | Its output holds the FAIL line naming attempt 2, `listed_fails` ≥ 1, exit ≠ 0. With `attempt=1` that FAIL line is absent. | -- |
| Cap (DW-193) | The workflow | `package-files.test.sh` computes 32 from 12.6 by the rule and finds `tier3` at 32. A workflow with 29 is red. | -- |

</intent-contract>

## Code Map

- `ci/install-tier/lib.sh` -- L10-29 `down_tree` and `cleanup` (`stack.sh down --dir` runs compose in the folder, so it follows `.env`). L54-61 `env_value` and `port_taken`, to reuse. Add `tree_env` beside them.
- `ci/install-tier/default.sh` -- L35-41 header (the second stack is "the tree's folder name plus -custom"). L47 the README install. L528-533 `$custom` copy, then `.env` overwritten. L541-542 `grep -v` keeps the other lines. L279-286 api-status already swaps in a non-default pinned port.
- `ci/install-tier/stops.sh` L23-26 and `ci/install-tier/no-bash.sh` L1-16 -- sibling copies with `.env` removed; no-bash tests the default port (L5-12, L30).
- `ci/install-tier.sh` L11 -- comment "The tree's folder name is the compose project name, so the caller gives each tree a unique folder name": replace it.
- `ci/stack.sh` -- L13-18 header (`It prints project=, dir=, port= and url=`), L19-27 (`--bare` "the same four lines"). L216-221 `print_info` (shared by info and reload; keep). L418 the bare print. L421-426 the healthy second up. L458-483 the install loop (`attempt`, `first_log`).
- `ci/tier.sh` -- L139-145 `up` and the `url=` read; add the `attempt=` check after L145; header L16-22.
- `ci/tier3/listed-install.test.sh` -- L118-129 `up > up.log`, rc check; header L11-12.
- `ci/tests/stack-sh.test.sh` -- L189 `value_of`, L191-197 "four key=value lines" (becomes five), L215-225 second up and info, L337-356 retry and twice, L537 bare "four" lines; the header lists what it pins.
- `ci/tests/tier.test.sh` -- L143-156 fake `stack.sh` (its `up` must print `attempt=1`); add the attempt=2 rows and the listed-install rows.
- `ci/tests/install-tier-cli.test.sh` -- hermetic, no Docker; add `tree_env` rows by sourcing `lib.sh` in a subshell with stub values (`tree`, `down=0`, `nobash=0`, `copy=`, `custom=`, `stack` a stub, `scratch` a temp folder of the test).
- `.github/workflows/ci.yml` L90-96 -- `tier3` comment and `timeout-minutes: 29`.
- `ci/tests/package-files.test.sh` L278-280 pins `"tier3" => 29`; L438-439 the mutant `timeout-minutes: 29` → 20.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` L244 (E-126) -- append run 47484685325's minutes and tier3's 32. Its "Caps now in force" sentence lists `tier3` as unchanged; fix that. `ci/tests/addendum.test.sh` L213 `has(126, ...)` pins E-126 strings.
- Measured hosted minutes: `_bmad-output/implementation-artifacts/cycle-log-epic-3.md` L197 (run 47484685325: tier2 7.4, release-tree 0.6, static 11.5, tier3 12.6, ipm-install 12.7, install-refusals 13.5, install-probes 20.0, install 13.6).

## Tasks & Acceptance

**Execution:**
- `ci/install-tier/lib.sh` -- add `tree_env <dir> [--no-port]` per Boundaries -- DW-165, one mechanism for every README-install tree.
- `ci/install-tier/default.sh` -- call `tree_env "$tree"` before the `install` block, and `tree_env "$custom"` after L533's `.env` write. Update the header's naming sentence -- DW-165.
- `ci/install-tier/stops.sh`, `ci/install-tier/no-bash.sh` -- `tree_env "$custom"`, and `tree_env "$copy" --no-port`. Update their headers (no-bash: "a fresh copy whose .env holds only its compose project name") -- DW-165.
- `ci/install-tier.sh` -- replace the L11 comment: the install tier names each README-install tree's compose project from its folder's absolute path -- DW-165.
- `ci/stack.sh` -- print `attempt=<n>` after `print_info` on every `up` exit 0 (0, 1 or 2). On a pass at 2, write the plain stderr line and the first attempt's tail. Update the header -- DW-192.
- `ci/tier.sh` -- after the `url=` check, fail unless `attempt=1` (per Boundaries). Update the header -- DW-192.
- `ci/tier3/listed-install.test.sh` -- after an `up` exit of 0, read `attempt=` from `up.log` and fail unless it is 1, printing the first attempt's lines. Update check 1 in the header -- DW-192.
- `ci/tests/stack-sh.test.sh` -- five lines with `attempt=1` on the first up; `attempt=0` on the healthy second up and on bare up; `attempt=2` plus the stderr line and `install says no #1` on the retry row; `attempt=1` on the not-healthy row. Update the header -- DW-192.
- `ci/tests/tier.test.sh` -- the fake `up` prints `attempt=1`. Add a row where the fake prints `attempt=2`: FAIL line, exit 1. Add a row where it prints no attempt line: FAIL. Add the two `listed-install.test.sh` rows of the matrix (fake `stack.sh` under a fake `OCD_TIER_ROOT`, a fake `docker` first on `PATH`) -- DW-192.
- `ci/tests/install-tier-cli.test.sh` -- the six `tree_env` rows of the matrix (a Python listener holds the start port, as `stack-sh.test.sh` does). Header updated -- DW-165.
- `.github/workflows/ci.yml` -- `tier3` `timeout-minutes: 32`, with the comment rewritten: hosted run 47484685325 took 12.6 min; plus 8.25 the slow case is 20.85; the greater of 35/24.5 times it and 10.5 min more, rounded up, is 32. No other line changes -- DW-193.
- `ci/tests/package-files.test.sh` -- the tier3 check computes `ceil(max((12.6 + 8.25) * 35 / 24.5, 12.6 + 8.25 + 10.5))` in Ruby and compares it with the workflow's value (tier2 keeps its pin 20). The tier3 mutant's `old` becomes `timeout-minutes: 32`. Add a mutant that sets 29 -> red -- DW-193.
- `addendum.md` E-126 + `ci/tests/addendum.test.sh` -- append Epic 3's final run 47484685325 (2026-12-05, success, `ci-check/epic3-run-1` at 9b0a38b) with the eight job minutes, and "`tier3`'s cap is 32 minutes (Story 7.7), by the same rule from its 12.6". Take `tier3` out of the "unchanged" list. Pin both strings in `has(126, ...)` -- DW-193.

**Acceptance Criteria:**
- Given two worktrees running the README-install cases of `ci/install-tier.sh` at the same time, when both build their trees in folders of the same name, then neither run's containers are torn down by the other. Each tree's compose project carries its folder's absolute-path checksum. The default and stops trees' port is picked from 25000-25999 (`--no-bash` tests the default port: Design Notes 3). So neither depends only on the folder name and a pinned port (DW-165).
- Given `ci/stack.sh up`, when an install fails on its first attempt and passes on its second, then the command says so (`attempt=2` and the plain stderr line), and `ci/tier.sh` (tier 2 and tier 3 stacks) and `ci/tier3/listed-install.test.sh` fail on it (DW-192).
- Given the tier 3 job's time limit in `.github/workflows/ci.yml`, when this story sets it, then it is 32. That is Story 3.5's rule applied to the hosted run's 12.6 minutes, and `package-files.test.sh`, which computes the rule's value and compares, passes (DW-193).

### Review Findings

Code review 2026-12-05 (full-opus: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 32 rows, 10 patch entries, 12 rejected entries). Rule 3: exempt (CI tooling). AD-7, AD-22, AD-23: no violation (AD-22 under the rejected rows). All 10 patches applied by the reviewer: `tier.test.sh` (listed-install counts compared at attempt=1 and 2; the stack.sh/tier.sh/listed-install line-start row; `TMPDIR="$tmp"` on its four runs), `install-tier-cli.test.sh` (call-order row; random-start row; same-project-through-a-symlink row; the two-starts pass text), `stack-sh.test.sh` (header and comment), `ci.yml` (tier3 comment only), E-126 (the "largest minutes were then" sentence and run 47484685325's rule values for `static` and `install-probes`).

- [x] [Review][Patch] (medium; fix-risk low) The listed-install attempt=2 row cannot show that the attempt FAIL is counted: with the fakes, every other check fails too, so `rc -ne 0` and "no `listed_fails=0`" hold even when the check only prints (verification-gap demonstrated `fail` -> `echo` staying green; acceptance-auditor: the matrix's `listed_fails` >= 1 is not asserted) [ci/tests/tier.test.sh:247]
- [x] [Review][Patch] (medium; fix-risk low) The tree_env call sites are pinned by presence only: `tree_env "$custom"` moved above default.sh's `printf ... > "$custom/.env"` stays green, and the custom stack falls back to its folder-name project and port 52773 (DW-165 again) (verification-gap) [ci/tests/install-tier-cli.test.sh:215]
- [x] [Review][Patch] (medium; fix-risk low) The two-lanes port row passes by construction (forced starts 0 and 500), and the random start that makes matrix row 1's "two different ports" likely is never exercised: `$RANDOM` -> `0` stays green (blind-hunter + verification-gap) [ci/tests/install-tier-cli.test.sh:173]
- [x] [Review][Patch] (low; fix-risk low) "The same folder gives the same name on every run" is unpinned: the second-call row keeps the existing line, so a name with `$RANDOM` in its checksum stays green; nor is the `pwd -P` spelling choice (Design Notes 7) pinned (verification-gap) [ci/tests/install-tier-cli.test.sh:181]
- [x] [Review][Patch] (low; fix-risk low) The consumers find the first attempt's lines by the start of stack.sh's stderr line, but only the fakes' own copies of it are tested against them; a wording change in stack.sh silently drops the tail (verification-gap) [ci/tests/tier.test.sh:199]
- [x] [Review][Patch] (low; fix-risk low) The new tier.test.sh rows (and the existing tier.sh run) leave `ocd-listed.*` and `ocd-tiersh.*` folders in the caller's TMPDIR, outside the test's own trap (blind-hunter + verification-gap) [ci/tests/tier.test.sh:177]
- [x] [Review][Patch] (low; fix-risk low) E-126 still says "the largest minutes are `static` 10.7, `install-probes` 17.8 ..." while the appended run 47484685325 has 11.5 and 20.0, which give 31 and 41 by the same rule against caps 30 and 38 (DW-250) (blind-hunter + edge-case-hunter) [addendum.md:244]
- [x] [Review][Patch] (low; fix-risk low) The tier3 comment attributes the rule's 8.25 min to "run 2's slow Chromium step", a step the tier3 job does not have (it fetches npm packages and the image); the value 32 is AC 3's (blind-hunter) [.github/workflows/ci.yml:95]
- [x] [Review][Patch] (low; fix-risk low) The stack-sh.test.sh header does not name the reload row ("info keeps four") (blind-hunter + acceptance-auditor) [ci/tests/stack-sh.test.sh:7]
- [x] [Review][Patch] (low; fix-risk low) The reload row's comment `DW-192 (QA): ...` names the stage that added it, against Rule 14 (comments state the contract) (reviewer) [ci/tests/stack-sh.test.sh:455]

Rejected:
- low, by-design (AC 1, Design Notes 2): the README install never takes install.sh's own port pick on a real container now, and default.sh's "the port is pinned in .env" row cannot fail (blind-hunter + acceptance-auditor, AD-22). Not an AD-22 violation: the README block still runs word for word on a real container; the pick branch is pinned in tier 1 by `install-sh.test.sh` ("default port free", "default port taken"); the status call that follows on tree_env's port fails if install.sh changed the port.
- low, by-design (AC 3): the tier3 cap's input 12.6 predates Story 7.2's tier 3 tests and records no reopen trigger (blind-hunter); DW-250's `reopen_if` (any hosted job above 90% of its timeout, or cancelled at it) covers tier3.
- low: `package-files.test.sh`'s "rule value" line is arithmetic on literals (blind-hunter + verification-gap); the AC 3 pin is the workflow comparison beside it, falsified by the 29 mutant; reading 12.6 from E-126 adds a cross-file coupling for no failure it would catch.
- low: a reused tree keeps an old pinned port (a pre-change 52773, or a 25xxx another lane now holds) and its old folder-named project (blind-hunter, edge-case-hunter x2); CI and the leads build fresh trees, the failure is loud at bind and tears nothing down, and the fix needs an ownership check.
- low, by-design (Design Notes 2): two lanes can probe one free port before either binds it (edge-case-hunter).
- low: an empty `COMPOSE_PROJECT_NAME=` line or a failed `.env` append leaves the folder-name project (edge-case-hunter + acceptance-auditor); every case file creates the `.env` it passes, and the guard is new complexity for a write failure in the session's own scratch folder.
- low: a negative or zero-led `OCD_TIER_PORT_START` (edge-case-hunter); a test-only offset with the same contract as `OCD_STACK_PORT_START`, set by no caller to such a value.
- low, by-design (Design Notes 3): two lanes' `--no-bash` runs race for 52773 and one FAILs instead of SKIPs (edge-case-hunter).
- low, by-design (Design Notes 4): the install-tier cases that call `up` do not check `attempt=` (edge-case-hunter).
- low: the commit subject says each README-install tree gets its port, while `--no-bash` keeps the default (edge-case-hunter, claim); no-bash.sh's header and Design Notes 3 state the exception.
- low: the listener row's ports sit in tree_env's range, so another lane could take base+1 in the second between probe and pick (verification-gap); the spec prescribes the listener, the row probes before it binds and skips when no pair is free.
- false: QA's reload row is uncommitted (verification-gap); review and QA edits are committed by the lead, and this stage may not commit.

## Spec Change Log

## Review Triage Log

### 2026-12-05 — Review pass
- verdicts: 20 findings — high 0, medium 1, low 19, false 0, maybe-false 0
- findings:
  - `[medium]` `patch` The tree_env calls in default.sh, stops.sh and no-bash.sh are pinned by no test (verification-gap; also intent-alignment divergence) — added a `install-tier-cli.test.sh` row that reads the three case files for each call and its `--no-port` argument; mutation recorded.
  - `[low]` `patch` The listener row waits a fixed `sleep 1` and skips silently when the listener is not up (blind hunter; verification-gap) — now polls for the listener up to 10 s and fails, not skips, when a held pair was found and the listener did not come up.
  - `[low]` `reject` Other install-tier cases that call `stack.sh up` ignore attempt= (blind hunter; edge case hunter) — Design Notes decision 4: the AC names `ci/tier.sh` and `listed-install.test.sh`; five more install cases are out of the AC.
  - `[low]` `reject` attempt=0 on a reused tier stack reads as "did not pass on its first attempt" (blind hunter) — the spec says fail unless attempt=1; a reused stack was not installed by this run, so the failure is correct and its message names the value.
  - `[low]` `reject` Empty FAIL tail line when no first-attempt text exists (blind hunter) — cosmetic.
  - `[low]` `reject` tree_env probes a port without holding it, so two lanes can pick one (blind hunter; edge case hunter) — Design Notes decision 2 states this window; a clash fails at bind and tears nothing down.
  - `[low]` `reject` No `attempt=none` row for listed-install and no `attempt=0` row (blind hunter) — the `${attempt:-none}` path is the same expression as in tier.sh, which has the row; cosmetic gap.
  - `[low]` `reject` package-files test restates 12.6 and 8.25 as literals (blind hunter) — spec AC 3 requires the test to compute the rule from the run's figure; the figure is a measured input recorded in E-126.
  - `[low]` `reject` E-126 does not say static and install-probes now exceed the rule (blind hunter) — they are in the spec's `deferred:` list for the lead; ci.yml is shared and no job reached its cap.
  - `[low]` `reject` Auto Run Result status disagrees with frontmatter (blind hunter) — written at finalize.
  - `[low]` `reject` Long comment lines (blind hunter) — the files already hold lines of this length.
  - `[low]` `reject` default.sh:83-84 "port is pinned in .env" can no longer fail on install.sh's pick (verification-gap; edge case hunter) — Design Notes decision 2: install.sh's own pick path is pinned by `ci/tests/install-sh.test.sh`; the README block still runs word for word.
  - `[low]` `reject` The `--no-bash` case change has no live run on this Mac (verification-gap) — port 52773 is taken here and the case SKIPs (E-126); its `.env` holds only a project line, which install.sh and compose already read, and the call site is now pinned by the new row.
  - `[low]` `reject` Circular "existing lines" row, no pwd -P canonicalization row, no mutation lines for the stderr line and the attempt=0 paths (verification-gap) — one mutation per AC is recorded (Rule 19); the retry row asserts the stderr text itself.
  - `[low]` `reject` listed-install leaves its `$TMPDIR/ocd-listed.*` folder (verification-gap) — existing behavior of that script, not changed here.
  - `[low]` `reject` A stale pinned port or an existing COMPOSE_PROJECT_NAME line is kept (edge case hunter, two rows) and an empty `COMPOSE_PROJECT_NAME=` line stays empty — the spec says each is added only "when the file has no such line"; the install tier always starts from a copy with `.env` removed or rewritten by the case.
  - `[low]` `reject` AC 1 "each tree's project carries its folder's checksum" holds only when .env has no project line (edge case hunter, claim) — same as above; the case files create the `.env`.
  - `[low]` `reject` intent-alignment: AC 1 is pinned at the helper and by one recorded real two-lane run, not by a committed two-process test (intent-alignment) — the spec's Verification runs that once; a committed two-lane test would start real containers and is excluded by the hermetic tier 1 rule.
  - `[low]` `reject` intent-alignment: attempt=2 is tested through fakes, with no real second-attempt run (intent-alignment) — descriptive; real runs record attempt=1 and a forced failure is not deterministic.
  - `[low]` `reject` intent-alignment: AC 3 reads 12.6 from a literal (intent-alignment) — see the package-files row above.

## Design Notes

**Governing ADs:** AD-22 (the install tier: the README's install on a bare container; tiers 2 and 3 on stacks); AD-23 (each lane's own instance; the project named after the lane; `ci/stack.sh` the only starter, with the README's install as the one exception; no machine-wide lock; fixed test ports below the ephemeral range: 25000-25999 is); AD-7 (spine L195: a stopped install is started again on a new volume by `ci/stack.sh`, so the retry stays and is only reported).

**Ledger:** DW-165 (the `tree_env` tasks, matrix rows 1-6, AC 1), DW-192 (the `stack.sh`, `tier.sh` and `listed-install` tasks, matrix rows 7-12, AC 2), DW-193 (the ci.yml, package-files and E-126 tasks, the last matrix row, AC 3). None declined.

**Decided in-stage:**
1. **Project name from the path checksum, not the lane alone.** Two sessions of one worktree can run two trees with the same folder name, so the lane does not make a name unique. A checksum of the absolute path does, and the same folder keeps its name across runs, so `--down` and a stale folder's `down_tree` remove only their own project. Prefix `readme-`, not `ocd-`: AD-23 keeps README installs out of `ci/stack.sh`'s cap. Measured at plan time: `docker compose config` in a folder named `tree`, whose `.env` holds `COMPOSE_PROJECT_NAME=readme-tree-123`, with the shell's value unset, prints `name: readme-tree-123`.
2. **The port is pre-pinned in `.env` for the default and stops trees.** `install.sh` always tries 52773 first, so two lanes in the build window pick the same port. A random start in 25000-25999 makes a clash unlikely; it is not impossible, and a clash fails at bind without tearing anything down. The README block still runs word for word (`install.sh` prints "already pinned", a path the README documents). Its own pick path stays pinned by `ci/tests/install-sh.test.sh` (default free, default taken). 25000-25999 is apart from `ci/stack.sh`'s 24000-24999.
3. **`--no-bash` keeps the default port.** That port is what the case tests. On it, two lanes can still race at bind, and one run fails; nothing is torn down. On this Mac 52773 is taken, so the case SKIPs here (E-126). Its change is verified by the helper's tier 1 rows.
4. **"The tier stacks" are `ci/tier.sh`'s tier 2 and tier 3 stacks.** That is the epic context's reading. The install-tier cases that call `up` (`--stack`, `--adapter`, `--changes`, `--marker`, `--demo`) get the stderr line and `attempt=`, but no new check. Adding one there means re-running five install cases for a requirement the AC does not name (product default 4).
5. **`attempt=0` when nothing was installed.** One key, always printed on an `up` exit of 0, so a reader never has to guess what a missing line means. `info` and `reload` print nothing new.
6. **Only tier3's cap moves.** Run 47484685325 also puts `static` (11.5) and `install-probes` (20.0) over their rule values, and gives `tier2` 7.4 with no stated basis. These are in `deferred:` for the lead. `ci.yml` is shared, and no job reached its cap.

7. **Implement-stage choices (small, reversible).** `tree_env` resolves the folder with `pwd -P`, so two spellings of one folder (a symlinked temp root) give one project; the printed line names the folder's base name (`tree e7same-stops: ...`), the project carries the checksum. A `.env` that already holds a `COMPOSE_PROJECT_NAME` or an `OCUDOCKET_WEB_PORT` line keeps it and the printed line reports that value. `ci/tier.sh` merges stderr into `up_out`, so the FAIL line is followed by the lines from the stderr line `The install failed on its first attempt...` up to the `project=` line (the first attempt's tail), and it reads the last `attempt=` line. A missing line prints `(attempt=none)`. `ci/stack.sh` prints the stderr line before the stdout lines, with the second attempt's new port. Besides the matrix rows, `install-tier-cli.test.sh` also pins a pinned project and port kept, `exit 2` with no free port (the test stubs `port_taken`), and a folder name of capitals and punctuation; `tier.test.sh` adds the missing-`attempt=` row. E-126's "unchanged" list now reads "`release-tree`, `tier2` and `ipm-install` unchanged here; `tier3` is at the end of this row", so `tier3`'s 32 and Epic 3's final run (47484685325) are stated once, at the end of the row.

**Integration ACs and linkage:**
- Consumes: Story 1.3 (`ci/stack.sh`), Story 1.15 / 3.6 (`ci/tier.sh`, `listed-install.test.sh`), Story 3.5 (the cap rule), Story 2.6 (`ci/install-tier/` split, `lib.sh`).
- Consumed-by: `ci/tier.sh` and `listed-install.test.sh` read `attempt=` (matrix integration rows); `default.sh`, `stops.sh`, `no-bash.sh` call `tree_env`; every later story's tier 2/3 run and every lane's install-tier run.

**Extend, don't copy (Rule 2):** `tree_env`'s port search follows `ci/stack.sh`'s `pick_port` (random start, `port_taken`). It is a short copy, not a call: `pick_port` is internal to `stack.sh`, works on another range, and excludes `$stack_root/*/.env`. Exposing it would add a `stack.sh` command. `tree_env` reuses `lib.sh`'s own `port_taken` and `env_value`. The listed-install fake reuses `tier.test.sh`'s fake `stack.sh` pattern.

**Footprint extensions (outside `src/OcuDocket/Api/Humidity*`, `python/ocudocket_io/weather*`, `data/**sample*`; none contended):** `ci/install-tier.sh`, `ci/install-tier/lib.sh`, `ci/install-tier/default.sh`, `ci/install-tier/stops.sh`, `ci/install-tier/no-bash.sh`, `ci/stack.sh`, `ci/tier.sh`, `ci/tier3/listed-install.test.sh`, `ci/tests/stack-sh.test.sh`, `ci/tests/tier.test.sh`, `ci/tests/install-tier-cli.test.sh`, `ci/tests/package-files.test.sh`, `ci/tests/addendum.test.sh`, `.github/workflows/ci.yml` (tier3 cap only), `addendum.md` (E-126).

**Rule 3:** exempt. This is CI tooling, not a user-facing surface.

## Verification

Export `TMPDIR` = the session scratchpad. Make folders only with `mktemp -d "$TMPDIR/ocd-e7-77.XXXXXX"` and never remove them (Rule 22). No test runs on slot A, and no IRIS MCP call is needed: no ObjectScript changes. Stateful runs go one per call, and each run takes down only what it started.

**Commands:**
- (loop) `bash ci/tests/stack-sh.test.sh` -- expected: exit 0, no FAIL. The five-line, `attempt=0/1/2` and stderr rows pass.
- (loop) `bash ci/tests/tier.test.sh` -- expected: exit 0. The attempt=2, missing-attempt and listed-install rows pass.
- (loop) `bash ci/tests/install-tier-cli.test.sh` -- expected: exit 0. The six `tree_env` rows pass.
- (loop) `bash ci/tests/package-files.test.sh` -- expected: exit 0. The tier3 rule check and both tier3 mutants pass.
- (loop) `bash ci/tests/addendum.test.sh` -- expected: exit 0.
- (loop) `bash ci/static-checks.sh` -- expected: exit 0.
- (once) `D=$(mktemp -d "$TMPDIR/ocd-e7-77.XXXXXX")/e7same; bash ci/release-tree.sh "$D"; D2=$(mktemp -d "$TMPDIR/ocd-e7-77.XXXXXX")/e7same; cp -R "$D" "$D2"` -- expected: two trees in folders of the same name.
- (once) `{ bash ci/install-tier.sh --tree "$D" --stops > "$TMPDIR/stops1.log" 2>&1 & p1=$!; bash ci/install-tier.sh --tree "$D2" --stops > "$TMPDIR/stops2.log" 2>&1 & p2=$!; wait $p1; echo rc1=$?; wait $p2; echo rc2=$?; }` -- expected: rc1=0, rc2=0, no FAIL in either log. The two logs' `compose project` lines name two different `readme-e7same-stops-*` projects. Then `docker compose ls --all | grep readme-e7same` prints nothing. (Over 180 s the harness backgrounds it: wait for the notification, per common.md, and never start a second copy.)
- (once) `D3=$(mktemp -d "$TMPDIR/ocd-e7-77.XXXXXX")/e7down; bash ci/release-tree.sh "$D3"; bash ci/install-tier.sh --tree "$D3" --down > "$TMPDIR/down.log" 2>&1; echo rc=$?` -- expected: rc=0, no FAIL. `$D3/.env` holds a `COMPOSE_PROJECT_NAME=readme-e7down-*` line and a port in 25000-25999. No `readme-e7down*` project is left.
- (once) `bash ci/tier.sh 2 --from "$D" > "$TMPDIR/tier2.log" 2>&1; echo rc=$?` -- expected: PASS; no attempt FAIL.
- (once) `bash ci/tier.sh 3 --from "$D" > "$TMPDIR/tier3.log" 2>&1; echo rc=$?` -- expected: PASS, and `listed-install.test.sh` has no FAIL (attempt=1 on both stacks). Its time is recorded in the spec (inference: about 9 min on the Mac).
- (once) Every other `ci/tests/*.test.sh`, one file per call -- expected: each exits 0.
- (once) `git diff --stat -- install.sh reset.sh docker-compose.yml README.md docs contract src python web mcp demo expected data` -- expected: empty. `git diff -- .github/workflows/ci.yml` touches only the tier3 comment and `timeout-minutes`.

**Shared surfaces:** the count and names of `ci/stack.sh up`'s output lines (`stack-sh.test.sh` "four key=value lines" → five; the bare "same four lines"; `tier.test.sh`'s fake `up`); the README-install trees' `.env` (default, stops, no-bash cases); the compose project names those cases make (now `readme-*`, not the folder name); `package-files.test.sh`'s tier3 pin and mutant; E-126's strings in `addendum.test.sh`.

Standing criterion: every test added or changed passes on a fresh environment, in either order.

**Mutations (Rule 19; apply, see red, restore with `git checkout -- <file>`, `git status --short` unchanged; record as `mutation: ... -> red: ...`):**
- AC 1: `tree_env` writes no `COMPOSE_PROJECT_NAME` line -> red: the `install-tier-cli.test.sh` row "two trees in folders of the same name get two compose project names".
- AC 1, port: `tree_env` always pins 25000 -> red: the "held port is skipped" row.
- AC 2: `stack.sh` prints `attempt=1` on the retry path -> red: the `stack-sh.test.sh` retry row.
- AC 2: the `tier.sh` attempt check removed -> red: the `tier.test.sh` attempt=2 row.
- AC 2: the `listed-install.test.sh` attempt check removed -> red: the `tier.test.sh` listed-install attempt=2 row.
- AC 3: `ci.yml` tier3 back at 29 -> red: `package-files.test.sh` (tier3 timeout).

**Recorded by the implement stage (2026-12-05, Mac, Docker; TMPDIR = the session scratchpad):**
- Loop commands: `stack-sh.test.sh`, `tier.test.sh`, `install-tier-cli.test.sh`, `package-files.test.sh`, `addendum.test.sh` exit 0; `static-checks.sh` exit 0. Every other `ci/tests/*.test.sh` (26 files, 31 in all) exits 0 with no FAIL (`static-checks.test.sh` 306 s, `web.test.sh` 123 s, `clock.test.sh` 28 s, the rest under 30 s).
- Two lanes, real: trees `$D/e7same` and `$D2/e7same` (a copy), `--stops` run at the same time: rc1=0, rc2=0, no FAIL, `stops_seconds=94` each. Their logs name `readme-e7same-stops-1457390344` (port 25787) and `readme-e7same-stops-2873561725` (port 25625). `docker compose ls --all | grep readme-e7same` printed nothing afterward.
- `--down` on `$D3/e7down`: rc=0, no FAIL, `install_seconds=48`, `reset_seconds=12`; the logs name `readme-e7down-2146904691` (port 25228) and the custom stack `readme-e7down-custom-3207625496` (port 25400); `$D3/.env` holds `COMPOSE_PROJECT_NAME=readme-e7down-2146904691` and `OCUDOCKET_WEB_PORT=25228` and nothing else; no `readme-e7down*` project is left.
- `ci/tier.sh 2 --from "$D"`: PASS, 50 classes, 425 methods, 5 scripts, `tier_seconds=278`, no attempt FAIL.
- `ci/tier.sh 3 --from "$D"`: PASS, 3 classes, 26 methods, 1 script, `tier_seconds=587` (9.8 min; the listed-install script's `listed_install_seconds=143`, `listed_fails=0`, no attempt FAIL). The hosted job's 12.6 minutes stand against the cap 32 (inference: the Mac's 9.8 min plus the hosted overhead).
- `--no-bash` was not run: port 52773 is taken on this Mac (E-126); its change is pinned by the `tree_env --no-port` row.
- `git diff --stat` over `install.sh reset.sh docker-compose.yml README.md docs contract src python web mcp demo expected data` is empty; the `ci.yml` diff is the tier3 comment and `timeout-minutes` only. No project of this session is left (`docker compose ls --all` shows no `ocd-epic-7*` or `readme-e7*`).
- Footprint extensions (none contended): `ci/stack.sh`, `ci/tier.sh`, `ci/tier3/listed-install.test.sh`, `ci/install-tier.sh`, `ci/install-tier/{lib,default,stops,no-bash}.sh`, `ci/tests/{stack-sh,tier,install-tier-cli,package-files,addendum}.test.sh`, `.github/workflows/ci.yml` (tier3 only), `addendum.md` (E-126).
- mutation: `tree_env` writes no `COMPOSE_PROJECT_NAME` line -> red: `install-tier-cli.test.sh` rows "two trees in folders of the same name get two compose project names", the second-call row, the existing-lines row, the `--no-port` row and the My_Dir.7 row (5 FAIL).
- mutation: `tree_env` always pins 25000 -> red: `install-tier-cli.test.sh` rows "the two trees get two different ports", "a port with a listener is skipped" and the no-free-port row (3 FAIL).
- mutation: `tree_env "$custom"` removed from `stops.sh` -> red: `install-tier-cli.test.sh` row "case files: default.sh, stops.sh and no-bash.sh call tree_env on their trees" (1 FAIL); restored from a copy, `git status --short` unchanged.
- mutation: `stack.sh` prints `attempt=1` on the retry path -> red: `stack-sh.test.sh` row "retry: a pass on the second attempt prints attempt=2 ..." (1 FAIL).
- mutation: the `tier.sh` attempt check removed (`if false`) -> red: `tier.test.sh` rows "a stack whose install passed on its second attempt (attempt=2) fails the tier ...", "attempt=2: the run goes on ..." and "a stack whose up prints no attempt= line fails the tier" (3 FAIL).
- mutation: the `listed-install.test.sh` attempt check removed (`if false`) -> red: `tier.test.sh` row "listed-install: an up that passed on its second attempt (attempt=2) fails ..." (1 FAIL).
- mutation: `ci.yml` tier3 back at 29 -> red: `package-files.test.sh` "workflow: ... tier3 timeout: 29 (the rule from the hosted 12.6 minutes gives 32)" plus the two tier3 mutants, whose own edit then fails because 32 is no longer in the file (the mutants run on a copy of the mutated file); restored from a copy, `git status --short` unchanged.
- mutation (E-126): `tier3`'s cap sentence changed to 29, and the tier3 minutes of Epic 3's final run changed -> red: `addendum.test.sh` mutants "the tier3 cap changed" and "Epic 3's final run's tier3 minutes changed".
- Each mutation was restored from a backup copy under the scratchpad and compared byte for byte (one restore by `git checkout -- ci/install-tier/lib.sh` dropped the then-uncommitted `tree_env`; it was written again from the same source, and the loop tests pass).

**QA stage (2026-12-05; TMPDIR = the session scratchpad; hermetic tier 1 only, no container started):**
- Each AC has a pinning test: AC 1 `install-tier-cli.test.sh` (`tree_env` rows and the case-file call-site row), AC 2 `stack-sh.test.sh` (attempt rows) with `tier.test.sh` (tier.sh and listed-install rows), AC 3 `package-files.test.sh` (rule computed in Ruby, two tier3 mutants). One gap filled: no test said `reload` keeps its four lines and prints no `attempt=` (the spec: "`info` and `reload` keep their four lines").
- (QA) `ci/tests/stack-sh.test.sh`: new row "reload: prints the same four key=value lines and no attempt=".
- Loop commands re-run: `install-tier-cli`, `tier`, `package-files`, `addendum`, `stack-sh` tests exit 0 with no FAIL; `static-checks.sh` exit 0.
- mutation: `tree_env` writes no `COMPOSE_PROJECT_NAME` line -> red: `install-tier-cli.test.sh` (5 FAIL, the two-trees, second-call, existing-lines, `--no-port` and My_Dir.7 rows)
- mutation: `tree_env` always pins 25000 -> red: `install-tier-cli.test.sh` ("ports '25000' and '25000'", the held-port row)
- mutation: `stack.sh` prints `attempt=1` on the retry path -> red: `stack-sh.test.sh` "retry" row
- mutation: the `tier.sh` attempt check made `if false` -> red: `tier.test.sh` (attempt=2, run-goes-on and no-attempt rows, 3 FAIL)
- mutation: the `listed-install.test.sh` attempt check made `if false` -> red: `tier.test.sh` "listed-install with attempt=2" row
- mutation: `ci.yml` tier3 at 29 -> red: `package-files.test.sh` workflow row (plus both tier3 mutants, whose edit fails)
- mutation: `stack.sh` reload prints `attempt=1` -> red: `stack-sh.test.sh` new reload row
- Every mutation restored from a copy or `git checkout`, `git status --short` shows only the QA test edit and this spec. mutations_demonstrated=7.

**Code review stage (2026-12-05; TMPDIR = the session scratchpad; hermetic tier 1 only, no container started):**
- Loop commands after the review patches: `install-tier-cli.test.sh` (74 PASS), `tier.test.sh` (33 PASS; no `ocd-listed.*` or `ocd-tiersh.*` folder left in TMPDIR), `stack-sh.test.sh` (91 PASS), `package-files.test.sh`, `addendum.test.sh` exit 0 with no FAIL; `static-checks.sh` exit 0.
- mutation: `listed-install.test.sh`'s attempt check prints its FAIL line with `echo` instead of `fail` (not counted) -> red: `tier.test.sh` "listed-install: an up that passed on its second attempt (attempt=2) fails ... and counts one more failure" (listed_fails 9 against 9)
- mutation: `default.sh`'s `tree_env "$custom"` moved above the `printf ... > "$custom/.env"` -> red: `install-tier-cli.test.sh` "case files: each tree_env call comes after its tree's .env is written or removed, and before the tree's first README block"
- mutation: `tree_env`'s start `${OCD_TIER_PORT_START:-$RANDOM}` -> `${OCD_TIER_PORT_START:-0}` -> red: `install-tier-cli.test.sh` "with no OCD_TIER_PORT_START the start is random" (25000 three times)
- mutation: `tree_env`'s `pwd -P` -> `pwd` -> red: `install-tier-cli.test.sh` "the same folder, its .env emptied and reached through a symlink, gets the same project"; and the checksum of `"$abs$RANDOM"` -> red: the same row
- mutation: `stack.sh`'s "failed on its first attempt" -> "failed at its first attempt" -> red: `tier.test.sh` "ci/tier.sh and listed-install.test.sh look for the start of the line that ci/stack.sh writes on a second-attempt pass"
- Each mutation restored from a backup copy and compared byte for byte; `git status --short` and `git diff --stat` equal to before the mutations. mutations_demonstrated=6.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `tree_env` gives each README-install tree its own compose project (readme-<folder>-<cksum of the absolute path>) and, except `--no-bash`, a port from 25000-25999 in its `.env`. `ci/stack.sh up` prints `attempt=<n>` and a stderr note on a second-attempt pass; `ci/tier.sh` and `listed-install.test.sh` fail unless it is 1. Tier 3's cap is 32, with `package-files.test.sh` computing the rule's value. E-126 records run 47484685325 and the new cap.

**Files changed.** `ci/install-tier/lib.sh` (tree_env), `ci/install-tier/default.sh`, `stops.sh`, `no-bash.sh` (calls and headers), `ci/install-tier.sh` (comment), `ci/stack.sh` (attempt=), `ci/tier.sh`, `ci/tier3/listed-install.test.sh` (attempt check), `ci/tests/stack-sh.test.sh`, `tier.test.sh`, `install-tier-cli.test.sh`, `package-files.test.sh`, `addendum.test.sh`, `.github/workflows/ci.yml` (tier3 cap and comment), `addendum.md` (E-126), this spec.

**Review.** 20 findings: patches applied 2 (1 medium: case-file call sites pinned by a new row; 1 low: listener row waits for readiness), deferred 0, rejected 18 with reasons in the Review Triage Log. Follow-up review recommended: false (patched medium count 1, no high).

**Verification.** All (loop) lines exit 0 after the patches (`install-tier-cli.test.sh`, `static-checks.sh` re-run; the others passed on the unpatched files and were not touched). The (once) lines passed in the implement pass: two concurrent `--stops` runs on `e7same` trees, `--down`, `ci/tier.sh 2` and `3` (tier 3 in 587 s), all other `ci/tests/*.test.sh`.

**Residual risks.** `--no-bash` was not run live (port 52773 is taken on this Mac). A port clash between two lanes on the default and stops trees is unlikely but possible and fails at bind. `static`, `install-probes` and `tier2` caps against the Story 3.5 rule are in `deferred:`.
