---
title: "Story 30.20: Give the install's waits a measured basis before the release"
type: 'chore'
created: '2026-12-16'
status: 'done'
baseline_revision: '68f4da044017965a80aea3523b830a5e7083aad2'
baseline_commit: '68f4da044017965a80aea3523b830a5e7083aad2'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
warnings: ['oversized']
deferred: []
---

<intent-contract>

## Intent

**Problem:** `install.sh` waits 300 s for Superset while Superset's health check allows a 600 s start (Epic 8 retro A-4), and its 3060 s container wait counts 120 s per item start although the code's worst case for a start is about 141 s (fresh start, director locks contended) and more on a restart (DW-772). No changed wait has a measured basis written down. `ci/install-tier/log.sh` starts the full-plan stack without checking that the decision log stack is gone (DW-732). The README's no-bash path has not been run as written, with no `.env` (DW-386).

**Approach:** Raise the Superset wait to 600 s and the per-start bound to 2 x (ChangesWait 60 s + one production update in flight 80 s) = 280 s, so the container wait becomes 3860 s. Each changed wait gets its measured basis (0.3 CPU locally, plus the hosted rehearsal run 49778391326) written beside it. Every pinned copy of the sum stays true. Show each check red first. Then add the removal check to `log.sh`, and make one recorded no-bash run from a clean release tree with no `.env`.

## Boundaries & Constraints

**Always:**
- Red first: each changed or added assertion is shown failing on the old value before the fix.
- These stay true together and pinned by their tests: install.sh's header formula, `max_wait`'s default, the header's Superset sentence and override line, the ChangesWait doc in `AfterInstall.cls`, and `docs/architecture.md` "Install time" (the 7-row table and its prose).
- A measured basis (Story 3.5's rule) sits next to each changed wait, in install.sh's header comment and in this spec: the time measured locally with the container capped at 0.3 CPU, and the hosted figure from run 49778391326's records. Anything not measured is labeled "(inference)".
- One throwaway stack of this worktree at a time (`docker compose ls -a | grep ocd-epic-30` is empty before each start and when the stage returns). Every runtime target is named. Stacks come down with `ci/stack.sh down --name <literal>` or `--dir <literal path>`. Never use `rm` on a computed path (Rule 22).
- The scripts under `ci/` stay at 1000 lines or fewer (static check). `install-sh.test.sh` is at 952 lines now.

**Never:**
- No change to `docker-compose.yml`, `.env.example`, `README.md` or any `docs/readme/` part: no stated README wait changes (the Install and Superset parts state neither 300 s nor 3060 s).
- No change to ChangesWait, CommandWait, ListedWait or WeatherStopWait, and no behavior change in the `AfterInstall.cls` or `Production.cls` methods.
- No hosted run, no push, no change to the demo host, no change to `ci/install-tier/no-bash.sh`'s design (its `.env` pin stays).
- No 8th row in the Install time table (the test pins 7), and no Superset row there: that table covers the instance's waits only.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Superset wait (A-4) | `bi_wait=$(secs_of OCUDOCKET_INSTALL_BI_WAIT 600)`; superset `start_period: 600s` | install-sh.test.sh PASS: the Superset wait default covers its health check's start period | Default 300 (old): FAIL naming both values |
| Wait ceiling (DW-772) | `max_wait` default 3860; AfterInstall ChangesWait 60, UpdateWait 80, 5 StartItem calls | PASS: 3860 >= 300 + 2 x (60 + 80) x 5 + 240 + 2 x 600 + 600 + 120 | 3060 (old): FAIL "raise OCUDOCKET_INSTALL_WAIT's default" |
| Budget table | Row 2 `Five item starts, 2 x (60 s + 80 s) each`, `1,400 s`; total `3,860 s`; prose "The installer's whole wait is 3,860 s" | tested-on.test.sh PASS. The header regex reads the new formula shape | Old label, bound or sum: FAIL |
| log.sh, the log stack is gone (DW-732) | `ci/stack.sh ls` shows 0 projects of the log stack after `log_cleanup` | `PASS the decision log stack is removed`, then the full-plan stack starts | none |
| log.sh, the log stack is still up | a failed down leaves the project | `FAIL the decision log stack is still there (N projects)`, and the full-plan block is skipped (no second stack) | The trap still runs cleanup |
| No-bash run (DW-386) | A clean copy of the release tree with no `.env`: `docker compose up -d` | Only `iris` exists, healthy. The status call answers 200 as `sam`. `.env` is still absent | A failure is fixed here if small, else recorded "Needs orchestrator report" |

</intent-contract>

## Code Map

- `install.sh:12,14-21` -- header: "3060 s" and the formula `300 + 2 x 60 x 5 + 240 + 2 x 600 + 600 + 120.`. `:36` "waits up to 300 s for Superset". `:51` override line "(3060)" and "(300)". `:71-72` `max_wait=$(secs_of OCUDOCKET_INSTALL_WAIT 3060)`, `bi_wait=$(secs_of OCUDOCKET_INSTALL_BI_WAIT 300)`. `:427-457` the Superset loop. It starts after the instance is healthy and dies at `bi_wait`. It never dies on "unhealthy".
- `docker-compose.yml:36-41` -- superset healthcheck `interval: 5s`, `retries: 3`, `start_period: 600s` (read only). The `iris` healthcheck has the same 600s.
- `src/OcuDocket/Ops/AfterInstall.cls:14-20` -- the ChangesWait doc states the 141 s and 71 s worst cases and "within the 120 seconds that install.sh counts for each start" (true only uncontended). `:227-257` StartItem: fresh path = one start, polls to ChangesWait, then the update in flight. Restart path = `Production.RestartItem(item, ChangesWait, stopUpdate)`.
- `src/OcuDocket/Product/Production.cls:120-162` -- StopItem / RestartItem: a stop's production update (default timeout 10 s, or `update`), a poll of up to `wait` tries of 1 s, an enable update, a second poll. That is two production updates and two polls per restart.
- `irislib/Ens/Director.cls` -- `UpdateProduction` takes `$$$EnsRuntime` with a 30 s timeout, `ProductionNeedsUpdate` takes `$$$EnsRuntime("ConfigItem")` with 30 s, and the active production's lock is taken with 10 s. With the 10 s stop of a busy job, one update in flight comes to 80 s. Cite by name only.
- `ci/tests/install-sh.test.sh:47-52` -- header of the wait-ceiling rule. `:692-720` -- `installer_param` reads `Parameter <Name> = <n>;` from AfterInstall.cls. `needed=$((300 + 2 * changes_wait * item_starts + ...))`. The real files are at `$root`.
- `ci/tests/tested-on.test.sh:14-17,287-395` -- rule 5. The header regex is `([0-9]+) \+ 2 x ([0-9]+) x ([0-9]+) \+ ([0-9]+) \+ 2 x ([0-9]+) \+ ([0-9]+) \+ ([0-9]+)\.`. Row 2's label is `"%s item starts, 2 x %d s each"` and the prose is "The installer's whole wait is %s s". `:478-486` -- the mutants "a changed install.sh default" (`OCUDOCKET_INSTALL_WAIT 3060`) and "a row 2 label off install.sh" (`| Five item starts, 2 x 60 s each |`).
- `docs/architecture.md:100-114` -- "Install time": row 2 is `| Five item starts, 2 x 60 s each | 600 s | ...`. Row 7 is `| All the installer's waits | 3,060 s | ...`. Line 114 says "The installer's whole wait is 3,060 s."
- `ci/install-tier/log.sh:47-55` -- `log_cleanup` discards the down status. `:140-147` -- `log_cleanup; staged=0; sname="full$$"`, then `up` at once. The sibling `ci/install-tier/settings.sh:92-94` runs `left=$(bash "$stack" ls | awk -v n="-$name" 'index($1, n)' | wc -l | tr -d ' ')` and prints `PASS the stack is removed` or a FAIL. Reuse that shape.
- `ci/tests/install-tier-cli.test.sh:244-277` -- static checks of settings.sh's order (grep -n line numbers). This is the pattern for the log.sh check.
- `ci/install-tier/no-bash.sh` -- the tier case. It writes `.env` (`tree_env --no-port`), which is the gap DW-386 names. Read only.
- `ci/install-tier/rehearsal.sh:258-269` -- how the budget instants are read: `/durable/ocudocket/log` STEP stamps and `Ens_Util.Log` "ConfigItem ... started in job" rows. Reuse it for the 0.3 CPU measurement.
- `ci/stack.sh` -- `up --bi`, `down --dir DIR` (project = the folder's basename, removes volume and built image), `ls`.
- `docs/rehearsal/49778391326/docker-ubuntu-24.04{,-arm}.json` -- hosted figures. The first OcuDocket item start to the capture request took 28 s (x86_64) and 29 s (aarch64). The four fresh starts fell within 31 ms (10:50:48.677-.708) and 52 ms of each other. `install_seconds` was 158 and 163. Superset's image was pulled, and install.sh pinned `COMPOSE_PROFILES=bi` (no profile line in the rehearsal's `.env`), so these totals include the Superset wait (inference, until confirmed from rehearsal.sh's `.env` lines).

## Tasks & Acceptance

**Execution:**
- `ci/tests/install-sh.test.sh` -- RED FIRST. (a) Add a case. It reads `bi_wait`'s default from `$root/install.sh` and the superset service's healthcheck `start_period` (seconds) from `$root/docker-compose.yml`, with awk scoped to the `superset:` block. It passes only when the default is at least the start period and both numbers were read. (b) Extend the ceiling: read `UpdateWait` with `installer_param`, so `needed = 300 + 2 x (ChangesWait + UpdateWait) x item_starts + WeatherStopWait + CommandWait x commands + ListedWait + 120`, with the PASS and FAIL texts showing the new term. A missing UpdateWait is "a number could not be read". (c) Update the header lines 47-52 to match. Run it and show (a) and (b) FAIL on the tree before the next tasks.
- `src/OcuDocket/Ops/AfterInstall.cls` -- Add `Parameter UpdateWait = 80;` with a doc comment. It is not a wait the installer sets. It is the longest the one production update a start waits on can take: the director's 30 s lock for the check for a needed update, 30 s runtime lock and 10 s active-production lock, and 10 s for the stop of a busy job. A restart waits on two such updates, so install.sh counts 2 x (ChangesWait + UpdateWait) per start, and ci/tests/install-sh.test.sh reads it. Change the ChangesWait doc's last sentence: about 141 s contended and 71 s uncontended, both within install.sh's 280 s per start. Methods do not change. Compile on slot C.
- `install.sh` -- Change `bi_wait`'s default to 600. Line 36 becomes "waits up to 600 s ... (the start period of Superset's health check in docker-compose.yml)" plus its measured basis: Superset's start-to-healthy seconds at 0.3 CPU locally (with the date), and the hosted bound (inference) from run 49778391326. Change `max_wait`'s default to 3860. In the header, write "3860 s" (line 12 and line 14). The per-start clause becomes "2 x (60 + 80) s each (AfterInstall ChangesWait for each of the two polls, and UpdateWait for each of the two production updates of a restart; a fresh start's worst case, about 141 s, is inside it)" plus the measured basis: on run 49778391326, 28 s and 29 s from the first item start to the capture request, and the local 0.3 CPU span. The formula becomes `300 + 2 x (60 + 80) x 5 + 240 + 2 x 600 + 600 + 120.`. Line 51 becomes "(3860)" and "(600)".
- `ci/tests/tested-on.test.sh` -- Rule 5 reads the new formula shape. Terms: package load, `2 x (b + u) x c`, weather stop, `2 x e`, listed, capture. Row 2's label becomes `"%s item starts, 2 x (%d s + %d s) each"`. Update the header comment and the two mutants to the new text: `OCUDOCKET_INSTALL_WAIT 3860` -> `3861`, and the row 2 label. Every mutant stays red.
- `docs/architecture.md` -- "Install time": row 2 becomes `| Five item starts, 2 x (60 s + 80 s) each | 1,400 s | ... |`, row 7 becomes `| All the installer's waits | 3,860 s | ... |`, and line 114 says "The installer's whole wait is 3,860 s." The measured cells and the other prose do not change.
- `ci/tests/install-tier-cli.test.sh` -- RED FIRST. Add the DW-732 check, in the settings.sh check's style. In log.sh, after the `log_cleanup` call that precedes `sname="full$$"`: (1) a count of the log stack's projects with `bash "$stack" ls`; (2) a PASS line "the decision log stack is removed" and a FAIL line naming the projects left; (3) the full-plan `up` only on the zero branch (its line comes after the PASS line, inside the branch). Shown FAIL on the current log.sh. Update the file's header bullet.
- `ci/install-tier/log.sh` -- Add the check. Keep the log stack's name before `sname` is reassigned. After `log_cleanup`, count the projects left. Print PASS or FAIL. Run the full-plan block only when 0 are left. Otherwise skip it, the FAIL counting in `fails`. Update the header comment's Step 3 sentence.
- Measurement (no file; results into this spec and the install.sh comment) -- with the stage's one stack, after the --bi case is down: assemble a release tree, then copy it to `<scratchpad>/e30-cpu/ocd-epic-30-cpu`. Its `.env` holds a free web port and BI port (24000-24999), `COMPOSE_PROFILES=bi`, the weather pin `https://weather-source.invalid`, and `COMPOSE_FILE=docker-compose.yml:<absolute path of a scratchpad override setting cpus: 0.3 on iris and superset>`. Run `./install.sh` with its output in a scratchpad log. Record: (i) Superset's seconds from container start (`docker inspect .State.StartedAt`) to its first healthy poll; (ii) the instance's spans read as rehearsal.sh reads them (install begins, first OcuDocket item start, capture requested, ready), and the OcuDocket item starts' stamps; (iii) install.sh's total. Then `ci/stack.sh down --dir <that literal path>`. If install.sh or Compose will not take that `COMPOSE_FILE` line, leave it out. Instead, `docker compose create` in the folder, cap both containers with `docker update --cpus 0.3 <literal container names>`, then run `./install.sh`, and record the method used. A Superset start beyond 600 s at 0.3 CPU is recorded as "Needs orchestrator report" (docker-compose.yml's start period is out of scope). It does not block.
- DW-386 run (no file unless a small fix) -- after the measurement stack is down: copy the release tree to `<scratchpad>/e30-nobash/ocd-epic-30-nobash` with no `.env`. In it, run `docker compose up -d`, as the README's Install part ("With no bash") states it. Then wait up to 600 s for `running healthy`, check that `docker compose ps --all` lists `iris` only, call the status endpoint as `sam`/`ocudocket` on the port, and check that `.env` is still absent. Then `ci/stack.sh down --dir <that literal path>`. If host port 52773 is taken (it is held now by a container that is not ours, `iris-community-edition`), export `OCUDOCKET_WEB_PORT=<free port>` in that one command's shell, never in a file, and record the deviation. Record the outcome under `## Verification`. A small failure is fixed in this story. Otherwise record "Needs orchestrator report: <what failed>".

**Acceptance Criteria:**
- Given install.sh and docker-compose.yml, when `bash ci/tests/install-sh.test.sh` runs, then the Superset wait case passes with default 600 >= start period 600, and it failed with the old 300.
- Given AfterInstall's parameters and install.sh, when `bash ci/tests/install-sh.test.sh` runs, then the wait ceiling passes with 3860 >= 300 + 2 x (60 + 80) x 5 + 240 + 1200 + 600 + 120, and it failed with 3060.
- Given install.sh's new header and default, when `bash ci/tests/tested-on.test.sh` runs, then the Install time table (row 2 `1,400 s`, total `3,860 s`) and its prose agree with install.sh, and every mutant is red.
- Given log.sh, when `bash ci/tests/install-tier-cli.test.sh` runs, then the DW-732 check passes, and it failed on the old log.sh.
- Given each changed wait, when the spec and install.sh's header are read, then each states its 0.3 CPU local measurement and its hosted figure from run 49778391326, unmeasured parts labeled (inference).
- Given the --bi install tier case on one throwaway stack, when it runs with the new defaults, then it passes and prints `bi_up_seconds=`.
- Given a clean release tree with no `.env`, when the README's no-bash command runs once, then the result (pass, or failure with its fix or "Needs orchestrator report") is recorded under `## Verification` (DW-386).


**Lead ruling at spec validation (2026-12-17), binding over every '0.3 CPU' line in this spec:** the owner's standing rule is "Don't cap the tests on docker" (no Docker CPU or memory limit, re-stated in the Contest Planner's ruling epic-30-capacity-dw656). So the local measurement runs UNCAPPED, alone, on one throwaway stack; every '0.3 CPU' / 'capped at 0.3 CPU' in Code Map, Tasks, ACs and Verification reads 'uncapped, alone'. The written basis is the uncapped local measurement plus the hosted rehearsal figures (2 vCPU runners) plus the code's bounds; Story 3.5's 0.3 CPU figure is not taken.

### Review Findings

Code review, spawn 1 (2026-12-17 UTC; full tier, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 31 raw findings, 13 entries after grouping (high 0, med 4, low 9), 10 rejected.

- [x] [Review][Patch] (med) The UpdateWait doc and install.sh's header said every production update a start waits on takes at most 80 s; `Ens.Director.UpdateProduction` gives its timeout to the active-production lock and to the stop, so the weather item's stop update (timeout WeatherStopWait) takes up to 30 + 240 + 240 s, and a restart's updates make no check for a needed update (about 50 s each). Design Notes decision (2)'s "70 s of locks + its 240 s" is wrong for the same reason. Patched text only, numbers unchanged: the UpdateWait doc and the header now say so and where the sum holds it [src/OcuDocket/Ops/AfterInstall.cls:22-29, install.sh:24-27]
- [x] [Review][Patch] (med) The DW-732 pinning check compared line numbers only: a log.sh that closes the PASS branch and opens `if true; then` (the defect back) or forces `left=0` stayed green. Replaced by a run of log.sh's block with a stub ci/stack.sh (no project and no folder left: PASS and one `up`; a project or the folder left: FAIL and no `up`). The order check is removed [ci/tests/install-tier-cli.test.sh:283-320]
- [x] [Review][Patch] (med) install.sh said the measured container was "alone on the machine"; eight other IRIS containers (the dev slots and others) were up. Now "other IRIS containers running on the machine" [install.sh:28-29, install.sh:54-55]
- [x] [Review][Patch] (low) log.sh's removal check dropped the `[ ! -e "$sdir" ]` half of settings.sh's shape (Rule 2). Added, with log.sh's header sentence [ci/install-tier/log.sh:148]
- [x] [Review][Patch] (low) The per-start basis did not say both runs were first installs (every start fresh, no restart measured) or that the first-start-to-capture span holds the starts, the commands and the listed wait together. Said now [install.sh:33-35]
- [x] [Review][Patch] (low) The Superset basis cited "Superset's image was pulled in 12 s": x86_64 only (aarch64 19 s) and before install.sh's wait. Removed [install.sh:56-57]
- [x] [Review][Patch] (low) Copies of the wait numbers in install.sh's header were tied by no test, and the formula's terms only through the ceiling's `>=` (a formula of `(70 + 70)` passed). install-sh.test.sh now requires the formula with AfterInstall's terms, "2 x (ChangesWait + UpdateWait) s each" and "about ChangesWait + 1 + UpdateWait s"; the prose's "polls 60 s ... 60 s", "the 280 s a start is counted at" and "the 600 s" now name the wait instead [install.sh:17-18,28,54; ci/tests/install-sh.test.sh:751-753]
- [x] [Review][Patch] (low) The local measurement's date 2026-12-17 is a UTC date (the run was 04:22 UTC, December 16 in Pacific time) and said no zone. Now "2026-12-17 UTC", and the AC5 check reads that form [install.sh:28,54; ci/tests/install-sh.test.sh:762]
- [x] [Review][Patch] (low) "fails when this default falls below that sum" no longer followed the sum after the basis paragraph was inserted. Moved back under the formula [install.sh:23]
- [x] [Review][Patch] (low) Verification's "mutation (AC5, AC6, AC7): none" was stale once QA added the AC5 assert. Corrected (Rule 19 tracking edit) [## Verification]
- [x] [Review][Patch] (low) The DW-732 red-first line came from an earlier form of the check (its "full name 145" does not match the final pattern). The new check's red-first and mutations are recorded below [## Verification]
- [x] [Review][Defer] (med) install.sh's 3860 s equals the code's timed waits with no margin: the weather restart is about 680 s against the 520 s counted, and AfterInstall.Run's own production update (up to 80 s, there before this story) has no term; only the other four restarts' unused 60 s each cover both, and the ceiling test's model follows neither, so a raised WeatherStopWait or production UpdateTimeout would leave the default short with the test green [install.sh:14-22] — deferred: DW-835 escalated owner=burndown (fix changes AC2/AC3's numbers, the formula's shape and the 7-row table; fix-risk high)
- [x] [Review][Defer] (low) epic-30-context.md lines 24 and 34 still say 3060 s [_bmad-output/implementation-artifacts/epic-30-context.md:24,34] — deferred: DW-836 wontfix-accepted (lead-owned generated context; reopen_if in the ledger)

Rejected:
- (low) Results (iii) says the hosted 158 s and 163 s "included image pulls": false, rehearsal.sh pulls each image before it times the install, and docs/architecture.md says "with the images present". Not patched (it edits the spec under review); recorded here as the correction.
- (low) docs/architecture.md row 2 does not explain or label the 80 s: spec-bound (the Tasks keep the other prose unchanged); the Bound column is a bound by definition.
- (false) The Auto Run Result's "70 PASS, 969 lines" is stale: it records the implement pass, true then; the QA block records 72 PASS and 998 lines.
- (false) QA's install-sh.test.sh cases are uncommitted: the review stage may not commit; the lead's commit lands QA's and the review's changes.
- (low) stack.sh down removes the folder even when compose down fails, so the trap's second down finds nothing: stack.sh's behavior before this story, needs a failed compose down, and a guard adds branches.
- (low) 3860 s, twice with stack.sh's retry, outlasts the hosted jobs' limits on a hung install: true of 3060 s already (install job 40 min); the job fails either way, with less output; a ci.yml change needs a hosted run.
- (low) The AC5 check counts the basis phrases anywhere, not per wait: needs both basis paragraphs merged into one; the fix adds lines to a file at 999 of 1000.
- (low) The substring project match could hit another lane's log stack with a matching PID prefix: needs a concurrent lane's log stack; the outcome is a loud FAIL, never a silent pass; settings.sh's sibling has the same shape.
- (low) AC6 (the --bi run) has no test that fails when the defaults revert: spec-bound, a recorded smoke run; the defaults are pinned by AC1's and AC2's tests.
- (low) AC7 (DW-386) has no repeatable test of the README's path with no .env: spec-bound (no-bash.sh's design stays); for the lead's DW-386 adjudication.

## Spec Change Log

- 2026-12-17, lead (spec validation): the local measurement runs uncapped (owner rule: never cap the tests on Docker); see the lead ruling above.

## Review Triage Log

### 2026-12-16 -- Review pass
- verdicts: 22 findings -- high 0, medium 0, low 16, false 6, maybe-false 0 (4 patch rows: three of them one root cause, the awk reset, and one spec line; the rest are rejected as spec-decided, duplicate or pre-existing)
- findings:
  - `[low]` `[reject]` Blind: a failed `stack.sh ls` counts as zero projects left (log.sh) -- the same pipe is settings.sh's check, which the spec names as the shape to reuse; a down docker also fails the following `up`; a guard adds branches for an unlikely case.
  - `[low]` `[reject]` Blind: `index($1, "-log$$")` substring match could hit another PID -- same as settings.sh's shape (spec Design Notes, Rule 2); a concurrent lane stack is excluded by the one-stack rule; not worth added complexity.
  - `[low]` `[reject]` Blind: the DW-732 test checks line order, not behavior -- the spec's Tasks name this style (grep -n order, like the settings.sh check); the mutation line shows it red.
  - `[low]` `[reject]` Blind: 280 s is about 10 s under the worst case with the +1 s terms -- spec decision (2) records that the polls' query time is absorbed by the enable update's unused 10 s stop.
  - `[low]` `[reject]` Blind: UpdateWait is a documentation parameter nothing reads -- spec decision (3), by design (it keeps every term in one class the test reads).
  - `[low]` `[patch]` Blind: the Superset start-period awk resets its block only on `[a-z]+:` service names -- patched: ci/tests/install-sh.test.sh now resets on `[A-Za-z0-9_.-]+:`; install-sh.test.sh rerun green.
  - `[false]` `[reject]` Blind: start_period is not the time to healthy -- the spec (decision 4, Epic 8 retro A-4) sets the wait to at least the start period; the header says what the 600 s is and that the measured 26 s is the observation.
  - `[low]` `[reject]` Blind: the 2026-12-17 date of the local measurement -- the run was after 8 PM Pacific, which is December 17 in UTC, the date the spec uses throughout; no consequence.
  - `[false]` `[reject]` Blind: table reader may take 1,400 s as measured -- the table's Bound column is by definition the bound; its measured columns are separate (spec: measured cells unchanged).
  - `[false]` `[reject]` Edge: failed `ls` hides the status (duplicate of the Blind row above) -- same disposition.
  - `[low]` `[reject]` Edge: substring PID match (duplicate) -- same disposition.
  - `[low]` `[patch]` Edge: awk service-block reset (duplicate) -- patched with the same edit.
  - `[low]` `[reject]` Edge: start_period in a unit other than Ns reaches only the "could not be read" FAIL -- that FAIL is the intended loud outcome.
  - `[low]` `[reject]` Edge: UpdateWait is not tied to the director's timeouts (duplicate) -- spec decision (3).
  - `[low]` `[reject]` Edge: a --bi install waits max_wait plus bi_wait while the prose says "whole wait" 3,860 s -- pre-existing wording (3,060 s plus 300 s before this story), outside this story's change.
  - `[false]` `[reject]` Edge: tested-on.test.sh header comment not updated -- its rule 5 header text speaks of "install.sh's terms" without the formula shape and stays true.
  - `[low]` `[reject]` Verification-gap: DW-732 is pinned by source text only (no run of log.sh with a stub) -- the spec's Tasks name the grep -n order style (as settings.sh's check); the mutation line shows red.
  - `[low]` `[patch]` Verification-gap: AC5, AC6 and AC7 have no `mutation:` line -- patched: the spec's Verification states that they are recorded runs and a text check, not asserts that can be mutated (a line added).
  - `[low]` `[reject]` Verification-gap: UpdateWait is not tied to the director's timeouts and has no 80 -> 81 mutation (duplicate) -- spec decision (3); 80 -> 81 is covered by the ceiling formula read.
  - `[low]` `[patch]` Verification-gap: the awk block reset (duplicate) -- patched with the same edit.
  - `[false]` `[reject]` Intent-alignment: the diff exercises source text, not wait behavior -- descriptive; the spec's ACs name these test surfaces, and the live surfaces are exercised by the --bi case, the measurement and the DW-386 run.
  - `[false]` `[reject]` Intent-alignment: the no-bash run is not in the diff -- by the spec: its result is recorded under Verification.

## Design Notes

**Governing ADs:** AD-17 (install.sh holds no install logic; it waits for ready, then for Superset), AD-22 (tiers: tier 1 hermetic tests, install tier on stacks), AD-23 (one throwaway stack per lane via `ci/stack.sh`), AD-12 (the capture restart the sum counts). Rule 21: slot C (`ocudocket-slot-c`, namespace `SC`) is used only for the AfterInstall.cls compile check.

**Integration ACs:** No service, module or shared component is introduced. Consumes: install.sh's defaults are consumed by `ci/stack.sh up` and every install tier case, and covered by the --bi case run. Consumed-by: Story 30.5's release run uses these defaults.

**Rule 2 (extend):** the log.sh removal check repeats settings.sh:92-94's shape (one shared helper is not worth a lib.sh change two days before freeze). The install-tier-cli check extends the existing settings.sh checks. The ceiling extends the existing formula. UpdateWait follows the sibling parameters (ChangesWait, WeatherStopWait), so the test reads every term from one class.

**Decided in-stage:**
- (1) Prompt line 5 says "Plan ONLY 30.4". The rest of the prompt, the dispatch key and the ledger inbox are all 30.20, so this is read as a typo for 30.20.
- (2) DW-772: raise, not keep. 120 s holds for a fresh start only with no contention (71 s). Contended, a fresh start reaches about 141 s. A restart, the path the sum is written for, polls 2 x 60 s and waits on two production updates (up to 80 s each), so it can reach about 280 s. 120 s therefore does not bound either path. Per start = 2 x (ChangesWait + UpdateWait) = 280 s, sum 3860 s (64 min 20 s), from the code (inference for the lock waits; measured spans recorded beside it). The weather restart's stop update (70 s of locks + its 240 s) is within the counted 80 + 240. The polls' query time (about 1 s per try at most) is absorbed by the enable update's unused 10 s stop. The deadline is reached only when an install is already failing. The hosted job time limits are unchanged.
- (3) UpdateWait is a documentation parameter, and no method reads it. That keeps every term of the sum in one class that the test reads. Its doc says so.
- (4) Superset wait = 600 s = the healthcheck's start period (Epic 8 retro item 4: "at least the healthcheck's start period"). The test asserts "at least".
- (5) DW-386: the run uses a clean copy of the assembled release tree (what a reader clones), named `ocd-epic-30-nobash` so the lane's `grep ocd-epic-30` sees it. With no `.env`, the live weather feed asks api.weather.gov with the generic User-Agent "OcuDocket (weather feed)", the same as any reader's run. This one short run accepts that (the stack comes down right after its checks). If port 52773 is taken, the port is exported in the shell only (see Tasks).
- (6) DW-386's second half ("README-tree and IPM lanes never read the recorded weather source"): already pinned by Story 30.17's rule 5 in `ci/tests/tested-on.test.sh`, through the mutants "the IPM weather pin gone", "tree_env without the weather pin" and "a weather source outside .invalid". It is cited as evidence for the lead's adjudication, with no new work.

**Footprint extensions (for the lead):** `install.sh` is on common.md's shared-file list. This story's binding context (items 1-2) and its AC name its edit, no other epic has an open branch, and `held-files.txt` is empty, so it is edited here and reported. Also edited: `src/OcuDocket/Ops/AfterInstall.cls`, `ci/tests/install-sh.test.sh`, `ci/tests/tested-on.test.sh`, `ci/tests/install-tier-cli.test.sh`, `ci/install-tier/log.sh`, `docs/architecture.md`.

**Public text (veto-window items):** no README sentence changes. These committed texts change: architecture.md row 2's label `Five item starts, 2 x (60 s + 80 s) each`, bound `1,400 s`, total `3,860 s`, and "The installer's whole wait is 3,860 s" (evidence: install.sh's formula and AfterInstall's parameters). install.sh's header comment gets the measured-basis sentences (the implement stage writes them from its measured values and cites the record).

**Ledger inbox:** DW-772: Tasks (AfterInstall, install.sh, both tests, architecture.md). DW-732: Tasks (install-tier-cli, log.sh). DW-386: the DW-386 run task. Its second half is covered by decision (6).

## Verification

**Commands:**
- `bash ci/tests/install-sh.test.sh` (loop) -- expected: every line PASS, including the Superset wait and the ceiling at 3860. Red first: both FAIL before the install.sh change.
- `bash ci/tests/tested-on.test.sh` (loop) -- expected: PASS on the tree and every mutant red.
- `bash ci/tests/install-tier-cli.test.sh` (loop) -- expected: all PASS, including the DW-732 check. Red first on the old log.sh.
- Compile `OcuDocket.Ops.AfterInstall` on slot C: `iris_doc_load`/`iris_doc_compile`, `server: "ocudocket-slot-c"`, `namespace: "SC"`, after `iris_server_info` reports 2026.1 (once) -- expected: it compiles with no error. No ObjectScript test class is run: no method changes, and the parameter is read only by the shell test.
- `TMPDIR=<scratchpad> OCD_STACK_ROOT=<scratchpad>/e30-stacks bash ci/release-tree.sh <scratchpad>/e30-tree > <scratchpad>/e30-release-tree.log 2>&1; echo rc=$?` (once) -- expected: rc=0.
- `TMPDIR=<scratchpad> OCD_STACK_ROOT=<scratchpad>/e30-stacks bash ci/install-tier.sh --tree <scratchpad>/e30-tree --bi > <scratchpad>/e30-bi.log 2>&1; echo rc=$?` (once; the install tier case covering both changed waits, on one throwaway stack) -- expected: rc=0, `bi_up_seconds=` printed, and no `ocd-epic-30` project left.
- The 0.3 CPU measurement run and the DW-386 run (once each, in that order, one stack at a time, as in Tasks) -- expected: the values and the outcome recorded below. `docker compose ls -a | grep ocd-epic-30` is empty after each.
- `bash ci/tests/python-unit.test.sh > <scratchpad>/e30-unit.log 2>&1; grep -E 'FAIL:|ERROR:' <scratchpad>/e30-unit.log` (once) -- expected: no match.
- `bash ci/static-checks.sh` (once) -- expected: exit 0.
- `bash ci/tests/static-checks.test.sh > <scratchpad>/e30-static-test.log 2>&1; echo rc=$?` (once, last; 15 to 30 minutes, so the harness may move it to the background: wait for its completion and do not start a second copy) -- expected: rc=0.

Shared surfaces: install.sh's `OCUDOCKET_INSTALL_WAIT` and `OCUDOCKET_INSTALL_BI_WAIT` defaults (read by install-sh.test.sh and tested-on.test.sh); the Install time table and its prose in docs/architecture.md (tested-on.test.sh); AfterInstall's parameters (install-sh.test.sh); log.sh's text (install-tier-cli.test.sh). Every test added or changed passes on a fresh environment, in either order.

Mutations (one per AC, to be confirmed by the implement stage):
- `bi_wait` default 600 -> 300 -> install-sh.test.sh Superset wait case red.
- `max_wait` default 3860 -> 3859 -> install-sh.test.sh "wait ceiling" red, and tested-on.test.sh "default wait" red.
- architecture.md row 2 bound `1,400 s` -> `1,300 s` -> tested-on.test.sh "the bound is" red.
- log.sh removal check deleted -> install-tier-cli.test.sh DW-732 check red.

red-first: install-sh.test.sh on the tree before the install.sh change -> `FAIL wait ceiling: install.sh waits 3060 s by default, but the installer's own waits need 3860 s (300 + 2 x (60 + 80) x 5 + WeatherStopWait 240 + 600 x 2 + 600 + 120)` and `FAIL Superset wait: install.sh waits 300 s for Superset by default, below its health check's start period of 600 s` (before UpdateWait existed the ceiling line read `a number could not be read (UpdateWait '')`).
red-first: tested-on.test.sh with the new formula regex, label and mutants, before the install.sh change -> `FAIL the tree does not pass: install.sh does not give the sum of its waits in its header` and `FAIL mutant a changed install.sh default: the change found nothing in install.sh`.
red-first: install-tier-cli.test.sh with the DW-732 check, on the old log.sh -> `FAIL log.sh does not check that the decision log stack is gone before the full-plan stack starts (cleanup 143, name , count , test , pass , full name 145, up 147, fail )`.
mutation: `bi_wait` default 600 -> 300 in install.sh -> install-sh.test.sh `FAIL Superset wait: install.sh waits 300 s ...`
mutation: `max_wait` default 3860 -> 3859 in install.sh -> install-sh.test.sh `FAIL wait ceiling: install.sh waits 3859 s ...` and tested-on.test.sh `FAIL the tree does not pass: install.sh's default wait 3859 is not the sum of its terms 3860` (its mutant `a changed install.sh default` now needs `OCUDOCKET_INSTALL_WAIT 3860` -> `3861`)
mutation: docs/architecture.md row 2 bound `1,400 s` -> `1,300 s` -> tested-on.test.sh `FAIL ... row 2 of the Install time table: the bound is 1,300 s, install.sh's term is 1,400 s`
mutation: log.sh's `if [ "$left" = 0 ]` branch and PASS line replaced by `if true` -> install-tier-cli.test.sh `FAIL log.sh does not check that the decision log stack is gone ... (test , pass , ...)`
mutation (AC6, AC7): none -- AC6 is the recorded --bi install tier run (its `bi_up_seconds=` line) and AC7 is the recorded DW-386 run; they are runs, not asserts that a code mutation can turn red. AC5's mutations are in the QA block below (its assert was added by QA).
Every mutant was reverted with `cp` from a scratchpad backup (tree byte-identical, `cmp` clean).

Results (2026-12-17; the lead's ruling applies: the local run is UNCAPPED, alone, on one throwaway stack; Docker on an Apple Silicon Mac, images present, default step list, weather pinned to `https://weather-source.invalid`):
- Release tree: `ci/release-tree.sh` builds from a git tree-ish (HEAD by default), so the uncommitted edits were put in a tree object with a scratchpad `GIT_INDEX_FILE` (`git read-tree HEAD; git add -u; git write-tree`) and passed as `--ref`: rc=0. The first --bi run used a HEAD tree (old defaults) and was discarded; the second used the edited tree.
- `ci/install-tier.sh --tree <e30-tree2> --bi`: rc=0, `bi_up_seconds=103`, `bi_seconds=159`, `install-tier: all checks passed`, no `ocd-epic-30` project left. (The first, discarded run on the old defaults printed `bi_up_seconds=129`.) The only install.sh change after this run is its header comment's measured-basis lines.
- Measurement stack (folder `ocd-epic-30-cpu`, `.env`: web port 24511, BI port 24512, `COMPOSE_PROFILES=bi`, the weather pin; no `COMPOSE_FILE` and no CPU cap): `./install.sh` rc=0, 54 s in all.
  (i) Superset: container StartedAt 04:22:39.64 UTC, `health_status: healthy` event at 04:23:05.88 UTC = 26 s to its first healthy report. install.sh's own Superset wait was zero polls (it was healthy by the time the instance was ready).
  (ii) Instance spans from `/durable/ocudocket/log` stamps and Ens_Util.Log item rows: first install begins 04:22:42; first OcuDocket item start 04:23:18.924 (37 s after the begin, the package load inside it); capture requested 04:23:21 (2 s after the first item start); ready 04:23:28 (7 s after the capture request); 46 s from the first install to ready. Item starts: Changes, Kpi Reader x2, Workflow, Analysis at 04:23:18.924-.929, Reconciler at 04:23:19.956 (the stamps in the log are whole seconds, so the 2 s has +-1 s). No weather item start (the default steps).
  (iii) install.sh total 54 s (the hosted run's 158 s and 163 s included image pulls and its own step list, `OCD_REHEARSAL_STEPS`).
  Basis written in install.sh's header beside the 600 s and the 280 s per start: this local run plus run 49778391326's 28 s and 29 s (first OcuDocket item start to the capture request) and 158 s and 163 s (install_seconds); the Superset hosted part is labeled (inference) because the records hold no Superset span: they hold only the 12 s image pull and the install total, and the rehearsal's .env has no profile line, so install.sh pinned bi. The 280 s and 600 s bounds are the code's and the health check's worst cases (inference), not seen in either run.
- DW-386 run (folder `ocd-epic-30-nobash`, a copy of the edited release tree with no `.env`; host port 52773 is held by `iris-community-edition`, so `OCUDOCKET_WEB_PORT=24521` was exported in that one command's shell only, never in a file): `docker compose up -d` rc=0; `running healthy` after 55 s; `docker compose ps --all` listed one service, `iris`; `GET /ocudocket/api/v1/status` as `sam`/`ocudocket` answered HTTP 200 (asOf 2026-12-11); `.env` was still absent. The instance log showed the install: first install begins 04:24:32, ready 04:25:20. PASS, no fix needed. The README sentence says port 52773; the one deviation is only the host port. Down with `ci/stack.sh down --dir <literal>`.
- Other gates run in this stage: install-sh.test.sh rc=0 (70 PASS, 969 lines), tested-on.test.sh rc=0 with every mutant red, install-tier-cli.test.sh rc=0 (160 PASS), log-scope, superset-files, rehearsal-workflow and tier tests rc=0. AfterInstall compiled on slot C (`ocudocket-slot-c`, namespace SC, IRIS 2026.1): success. The parent runs python-unit, static-checks and static-checks.test.sh.
- `docker compose ls -a | grep ocd-epic-30` is empty.

### QA (spawn 1, 2026-12-16)

(QA) Test file changed: `ci/tests/install-sh.test.sh` (998 lines, under the 1000 limit): two new cases after the Superset wait case. (1) The header's words: install.sh's "not healthy N s", "The N s are", the Superset sentence "waits up to N s for Superset", both override lines and "inside the N s)", plus the ChangesWait doc's "within the N seconds", equal the two defaults and 2 x (ChangesWait + UpdateWait) = 280. (2) AC5: the header gives, beside each of the two waits, the local run and "rehearsal run 49778391326", and labels the unmeasured part "(inference". Before this, only the formula and `max_wait`'s default were read by a test; the other copies of the numbers (header sentences, override lines, the 280 s, the doc) were pinned by nothing. install-sh.test.sh: 72 PASS.

mutation: install.sh `waits up to 600 s for Superset` -> 300 -> install-sh.test.sh `FAIL install.sh's header or the ChangesWait doc states a wait that is not the code's (... Superset: sentence '300' ...)`
mutation: install.sh `inside the 280 s)` -> 120 -> same FAIL (per start: header '120')
mutation: install.sh override line `healthy container (3860)` -> 3060 -> same FAIL (override '3060')
mutation: install.sh `The 3860 s are` -> 3060 -> same FAIL (sum '3060')
mutation: AfterInstall.cls ChangesWait doc `within the 280 seconds` -> 120 -> same FAIL (doc '120')
mutation (AC5): install.sh `the hosted rehearsal run 49778391326` -> `rehearsal 49778391326` -> `FAIL install.sh's header lacks a measured basis beside a changed wait (hosted run named 1 of 2 ...)`
mutation (AC5): install.sh `(inference: the rehearsal` -> `(the rehearsal` -> same FAIL ((inference) 1 of 2)
mutation (AC1): docker-compose.yml superset `start_period: 600s` -> 700s -> install-sh.test.sh `FAIL Superset wait: install.sh waits 600 s ... below its health check's start period of 700 s`
mutation (AC2): AfterInstall.cls `Parameter UpdateWait = 80;` -> 81 -> install-sh.test.sh `FAIL wait ceiling: ... need 3870 s (300 + 2 x (60 + 81) x 5 ...)`
mutation (AC3): install.sh header formula `x 5 + 240` -> `x 4 + 240` -> tested-on.test.sh `FAIL install.sh's default wait 3860 is not the sum of its terms 3580` and the row 2 label FAIL
mutation (AC3): architecture.md row 7 `3,860 s` -> `3,060 s` -> tested-on.test.sh `FAIL row 7 ... the bound is 3,060 s, install.sh's term is 3,860 s`
mutation (AC3): architecture.md prose `whole wait is 3,860 s` -> 3,060 -> tested-on.test.sh `FAIL the Install time section lacks: The installer's whole wait is 3,860 s`
mutation (AC3): architecture.md row 2 label `2 x (60 s + 80 s)` -> `2 x 60 s` -> tested-on.test.sh `FAIL row 2 ... lacks 'Five item starts, 2 x (60 s + 80 s) each'`
Each mutant was applied by a scratchpad script that copies the file to a backup, mutates one occurrence, runs one test, and restores with `cp`; `git status --short` and `git diff --stat` were identical before and after.
Not mutated (recorded runs, no code to mutate): AC6 (the --bi tier run) and AC7 (the DW-386 run). No stack was started in QA; the stage did not re-run the install tier, the measurement or DW-386.

### Code review (spawn 1, 2026-12-17 UTC)

red-first (AC4, the DW-732 check that replaces the order check): install-tier-cli.test.sh with the new check on the baseline log.sh (68f4da04) -> `FAIL log.sh's removal check of the decision log stack did not hold (block 143-169; none left: FAIL full plan stack: ci/stack.sh up exited 1:  up [up --name full... --env OCUDOCKET_STEPS=1 2a 3]; a project left: ... up [up --name full...] ...)`
mutation (AC4): log.sh `    fi` and `    if true; then` added after `pass "the decision log stack is removed"` -> install-tier-cli.test.sh `FAIL log.sh's removal check ... (block 144-150; none left: PASS the decision log stack is removed up []; a project left:  up []; ...)`
mutation (AC4): log.sh `left=0` added after the count -> install-tier-cli.test.sh `FAIL ... a project left: PASS the decision log stack is removed|FAIL full plan stack ... up [up --name full...]`
mutation (AC4): log.sh `&& [ ! -e "$sdir" ]` removed -> install-tier-cli.test.sh `FAIL ... the folder left: PASS the decision log stack is removed|... up [up --name full...]`
mutation (AC3 and the header's words): install.sh formula `(60 + 80) x 5` -> `(70 + 70) x 5` -> install-sh.test.sh `FAIL install.sh's header or the ChangesWait doc states a wait that is not the code's (...; AfterInstall's terms not in the header: '300 + 2 x (60 + 80) x 5 + 240 + 2 x 600 + 600 + 120.' )`
mutation (the header's words): install.sh `2 x (60 + 80) s each` -> `2 x (70 + 70) s each` -> install-sh.test.sh same FAIL (`'2 x (60 + 80) s each'`)
mutation (AC5): install.sh's first `Locally (2026-12-17 UTC,` -> `Locally (2026-12-17,` -> install-sh.test.sh `FAIL install.sh's header lacks a measured basis beside a changed wait (hosted run named 2 of 2, local run 1 of 2, (inference) 3 of 2)`
Each mutant was a scratchpad copy put in place with `cp` and restored with `cp` (`cmp` clean, `git status --short` unchanged). AfterInstall.cls (doc comment only) compiled on slot C (`ocudocket-slot-c`, SC, IRIS 2026.1): success. No stack was started.

## Auto Run Result

Status: done
Blocking condition: none

- Summary: install.sh's defaults are now 3860 s (container) and 600 s (Superset), with the sum `300 + 2 x (60 + 80) x 5 + 240 + 2 x 600 + 600 + 120` and a written measured basis beside each (the local uncapped run and run 49778391326; unmeasured parts labeled inference). AfterInstall gains `Parameter UpdateWait = 80` (documentation only). The Install time table and prose in docs/architecture.md agree. log.sh checks that the decision log stack is gone before it starts the full-plan stack (DW-732). The no-bash run from a clean release tree with no .env passed (DW-386).
- Files changed: `install.sh` (defaults, header sum, measured basis); `src/OcuDocket/Ops/AfterInstall.cls` (UpdateWait, ChangesWait doc); `docs/architecture.md` (row 2, row 7, prose); `ci/tests/install-sh.test.sh` (Superset wait case, ceiling with UpdateWait); `ci/tests/tested-on.test.sh` (formula regex, row 2 label, mutants); `ci/install-tier/log.sh` (removal check); `ci/tests/install-tier-cli.test.sh` (DW-732 check).
- Review: 22 findings from four layers; 4 patch rows (the Superset start-period awk now resets on any service name; the spec's mutation note for AC5-AC7), 0 deferred, 18 rejected with reasons in the Review Triage Log. Follow-up review recommended: false (no high, no two mediums patched).
- Verification: install-sh.test.sh, tested-on.test.sh (every mutant red), install-tier-cli.test.sh all rc=0 after the last patch; AfterInstall compiled on slot C; --bi install tier case rc=0 with `bi_up_seconds=103`; measurement and DW-386 runs recorded above; python-unit (2084 tests, no FAIL/ERROR), `bash ci/static-checks.sh` rc=0 and `bash ci/tests/static-checks.test.sh` rc=0 ran once at the end.
- Residual risks: the 280 s per start and the Superset 600 s are code and health-check bounds, not seen in any run (inference, said in install.sh); DW-732 is pinned by source-text order like its settings.sh sibling.
- Footprint extensions: install.sh (shared file, named by the story), AfterInstall.cls, ci/tests/install-sh.test.sh, ci/tests/tested-on.test.sh, ci/tests/install-tier-cli.test.sh, ci/install-tier/log.sh, docs/architecture.md.
- Public text for the veto window: docs/architecture.md row 2 `Five item starts, 2 x (60 s + 80 s) each | 1,400 s`, row 7 `3,860 s`, and "The installer's whole wait is 3,860 s."
