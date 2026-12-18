---
title: 'Story 30.15: Rehearse the README install on a clean hosted runner'
type: 'chore'
created: '2026-12-15'
status: 'done'
baseline_revision: '0abc059763f27cb2bb8779aa40343d547f00e415'
baseline_commit: '0abc059763f27cb2bb8779aa40343d547f00e415'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
warnings: ['oversized']
deferred:
  - summary: >-
      ci/install-tier/rehearsal.sh has no tier 1 test host that runs the case against stubs (the arm64 skip, the FAIL count and exit, the install-output mask).
    evidence: |-
      Only the dispatch and the order of tree_env before the install are pinned by tier 1. The two real runs (AC2, AC3) cover the paths a clean machine takes; the skip path and the mask have only the implement stage's stub smoke, which is not committed.
    location: >-
      ci/install-tier/rehearsal.sh
    severity: medium
  - summary: >-
      The six bare-stack helpers moved from ipm.sh to lib.sh are exercised by the rehearsal's ipm run, not by the --ipm cases of ipm.sh.
    evidence: |-
      The CLI test checks the roster and bash -n passes; the nine --ipm cases run only on the Docker tier and were not run in this story.
    location: >-
      ci/install-tier/lib.sh:397
    severity: low
  - summary: >-
      D-30.15-1: demo/expected-count.py open_decisions counts short-today as 0 because its expected file holds short-today.part001.deadline, so the complete-list rule says 4 where the product lists 5 on the eight-step list.
    evidence: |-
      Read on the live e3015 tree and the IPM stack: GET /v1/decisions lists 5 (short-today__PART001, stop-buying__all, order-short-parts__all, move-suppliers__all, shipping-rule__all); python3 -I demo/expected-count.py supplied 2026-12-11 with the status features prints 4; short-today.json has only short-today.part001.* figures. The demo's outside check uses the same function (inference: it alerts when the demo lists short-today).
    location: >-
      demo/expected-count.py:56
    severity: high
---

<intent-contract>

## Intent

**Problem:** Nobody has yet run the README's install word for word on a clean machine and timed it. The install tier runs the README's commands, but each case does it on its own stack, mostly at step 0, and records no image download, no time to a complete decision list and no IPM time. The README also has no "tested on" part, and the install's bounded waits have never been added up against measured times (Epic 33 retro A-11).

**Approach:** The story has two passes, and the hosted run falls between them.
- **Pass 1:** a new workflow, `.github/workflows/rehearsal.yml`, runs on a push to `rehearsal/**`. On each clean runner it runs the release tree's README install word for word, through a new install-tier case, `ci/install-tier.sh --rehearsal docker|ipm`. Each runner writes one JSON record and a job summary. The case is run once locally on `e3015` to show it works.
- **Pass 2** `[Rehearsal]`: the lead opens it with the run's artifact. From the records it writes the README's "tested on" part and the install-time budget table.

## Boundaries & Constraints

**Always:**
- The tree is the one `ci/release-tree.sh` assembles. The README blocks run through `run_block` (`lib.sh:56`). The rehearsal adds only `tree_env --no-port` (the compose project line and the weather pin, `hermetic.py` rule a). On a clean runner, `./install.sh` then picks 52773 itself.
- A README command that names port 52773 runs with the printed port only when the printed port differs, as the README tells the reader.
- The step list is written into the unpacked tree's `release/steps`, never the repository's, when `OCD_REHEARSAL_STEPS` is set. The record carries the list and where it came from.
- Every action is pinned by the commit sha that `ci.yml` uses. Only actions that `ci.yml` already uses appear. Permissions are `contents: read`, and checkout sets `persist-credentials: false`.
- No secret, `.env` value or password reaches a log, the summary or a record. Install output is masked as `default.sh:64-66` does.
- A failed check prints FAIL and the case goes on to the next check. The record is always written, and the job fails at the end. Every check is red first (Rule 19).
- Local runs: one stack or README tree at a time, under the scratchpad, torn down by the stage. Never use slot C or a newcomer stack.

**Never:**
- Change `install.sh`, `reset.sh`, `docker-compose.yml`, `.env.example`, `README.md` or `release/steps` in the repository.
- Change `ci.yml`. Story 30.5 owns its time-basis comments.
- Push, or start a hosted run. Pushing `rehearsal/epic30-1` is the lead's.
- Put `install.sh`, `docker compose up|run|start|create` or `docker run|start|create` on a run line of the workflow (`hermetic.py` rule d, `:16-18`).
- Add a product behavior. Fix DW-781 (it is printed only).
- Call Apple Silicon a clean-machine test. Type a pass 2 figure from memory.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Docker, x64 | `--rehearsal docker` on a clean `ubuntu-24.04` | Record fields: `runner` (ImageOS, ImageVersion, `RUNNER_ARCH`, `uname -m`, CPU model, vCPUs, memory); `steps` and `steps_from`; for each image (the tree's `Dockerfile` FROM and `superset/Dockerfile` FROM) `pull_seconds`, `download_bytes` and `disk_bytes`; `install_seconds`; `decision_list_seconds` with got and want; `reset_seconds`; Jordan's rows; the DW-781 fields; the budget instants. Each line is PASS or FAIL | FAIL rows; the job goes red |
| Docker, arm64 | the same on `ubuntu-24.04-arm` | The same fields. `uname -m` is `aarch64`, the image platform is `linux/arm64` | When no arm64 manifest can be pulled: `skipped: no linux/arm64 build of <image>`, exit 0. Any other failure is FAIL |
| Decision list | the instance becomes ready | Complete means GET `/v1/decisions` `data.count.value` equals `open_decisions(root, dataset, asOf, features)`, polled from command start | Not complete within 900 s: FAIL with got and want |
| Targets | measured times | `decision_list_seconds` ≤ 300 and `reset_seconds` ≤ 60 PASS. Over a target is FAIL with the number | — |
| Jordan | after the install | PASS for each of these: the `Open:` address and the account `sam` printed; a token sign-in; the four task checks, every row `matches` and `compared` true; README block `api-next-expiring` gives the lot that task check 2 gives, with "Lot of 10 units" and "2028" in its sentence; `guide-route-clean.spec.ts` passes on the tree (guide steps 5 to 8 and the finish) | A row marked `changed` or `differs` is FAIL (a fresh install) |
| DW-781 | after the install, before any reset | `minus219_count` (rows of `%SQL_Diag.Result` with sqlcode -219), `language_server_running` and the `STEP language-server answered ...` line | An unreadable value is recorded as `unreadable`, not FAIL |
| IPM | `--rehearsal ipm` on a bare stack of the required image | `ipm_install_seconds` (README blocks `ipm-manager` and `ipm-package` start until the session returns) and `ipm_ready_seconds` (until `IsReady()` prints 1). PASS rows: the screen index is served, sign-in works, the decision list is complete, the four task checks all match, the `features`. The DW-781 fields. `guide: not run: the route spec starts and ends with reset.sh, and the IPM install has no reset` | Not ready within 600 s: FAIL |
| Capacity (DW-656) | job `capacity`, alone on its runner | `bash demo/tests/capacity.test.sh busy`. Its PASS and FAIL lines go into the summary and `capacity.txt` | It fails alone: the record says so. Pass 2 reports it as a defect, not a flake |

</intent-contract>

## Code Map

- `ci/install-tier.sh:5,19,44-163,181-225` -- the flags, the usage text and the case selection. Add `--rehearsal` with the case words `docker` (the default) and `ipm`, following the pattern of the `--stops` and `--ipm` words (`:135-160`).
- `ci/install-tier/lib.sh` -- shared helpers to reuse:
  - `block`/`run_block` `:43-61`, `tree_env` `:82-113` (`--no-port`), `http` `:135`, `json` `:143`, `token` `:156`, `wait_status` `:163`
  - `iris_script`/`session_lines` `:174-180`, `in_tree` `:409`, `screen_index_check` (about `:456-553`), `final_check` `:630`
  - `cleanup`/`down_tree` `:11-36`
- `ci/install-tier/default.sh` -- the sibling the docker mode follows:
  - the timed install and the output masking `:57-72`
  - the language-server line `:94-101`
  - the `Open:` address `:149-153`
  - the Playwright call and its environment `:154-164`
  - the timed reset to a usable screen: status 200, then the index (`:456-487`; 300 s `:102`, 60 s `:467`)
  - the summary lines `:696-709`
- `ci/install-tier/ipm.sh:97-152` -- `bare_cp`, `ipm_up`, `ipm_down`, `run_os_block`, `outcome_line`, `ipm_blocks`. Move them verbatim into `lib.sh` so the ipm mode can call them. `ipm.sh` keeps calling them.
- `ci/stack.sh` -- `up --bare --name --from`, `session --dir` (`:541-545`), `down`. `load_errors_lines` `:421-451` is the sibling for the -219 read.
- `demo/expected-count.py:57-69` (`open_decisions`) and `demo/outside-check.py:571-601` (`check_decisions`) -- the "complete decision list" rule, cited. Load `expected-count.py` by path, as the outside check does.
- `demo/outside-check.py` docstring `task-checks` (`:41-47`) -- the three task-check calls and their row marks. The rehearsal is stricter: `changed` is FAIL.
- `web/browser/guide-route-clean.spec.ts:36-48` -- the whole guide route: Approve, the log, the four task checks from "Open it", the finish. It needs `OCD_SCREEN_STACK`, `OCD_SCREEN_RESET_DIR`, URL, user, password, and steps 1 and 2a.
- `web/browser/stack.ts:14,21-35` -- `session` calls `ci/stack.sh session --name`. Add `OCD_SCREEN_STACK_DIR` and call `--dir <dir>` when it is set. This lets the spec read the README tree.
- `docs/readme/10-install.md:7-12`, `20-reset.md:5-12`, `40-ipm.md:9-20,38`, `52-lots.md:5-19` -- the commands, the readiness sentence and the task 2 command, run word for word.
- `ci/hermetic.py:16-18,152-160` -- rule d over `.github/*.yml`.
- `ci/tier1-files.sh` -- finds a new `ci/tests/*.test.sh` for the `static` job. No `ci.yml` edit is needed.
- `ci/tests/install-tier-cli.test.sh:5,12,49,59,92-127` -- pins the flags, the usage text and the case-file roster ("twenty case files").
- `ci/tests/package-files.test.sh:438,693-790` -- the house pattern for workflow checks: Ruby YAML, mutants on copies.
- `.github/workflows/ci.yml` -- copy, do not edit:
  - the pinned shas `:29,32,160,270`
  - the `release-tree` job `:226-248`
  - setup-node, npm and Chromium `:265-279`
  - the unpacked-tree step `:284-289`
- DW-792:
  - the cut, `docker/after-start.cos:6` (`$Extract(why,1,1000)`)
  - `src/OcuDocket/Ops/LanguageServer.cls:48` (NotStartedMessage), `:128-135` (the comment that cites the 1000), `:154` (the state cap of 350)
  - `src/OcuDocket/Ops/Installer.cls:37` (RemainsMessage)
  - `src/OcuDocket/Test/Ops/LanguageServerTest.cls:444-445` (T3 bound)
  - `ci/install-tier/stops.sh:83` ("cut at 1000")
  - `ci/tests/container-scripts.test.sh` (after-start's tier 1 pins)
- Budget inputs:
  - `install.sh:14-21,69-72`: the sum 300 + 2x60x5 + 240 + 2x600 + 600 + 120 = 3060
  - `AfterInstall.cls:9,12,20,25,227-252` (StartItem; it logs no per-start seconds)
  - `LanguageServer.cls:29-38` (Budget 150, worst about 210 s)
  - `docker/after-start.sh:63-86` stamps `first install begins`, `installed, capture requested` and `ready`. The STEP lines carry no stamp: they are copied after the session ends.
  - The production logs `ConfigItem '<name>' started in job N` (`Ens.Job`), which `Ens_Util.Log` `TimeLogged` holds.

## Tasks & Acceptance

**Execution (pass 1):**
- `ci/install-tier/lib.sh`, `ci/install-tier/ipm.sh` -- move the six bare-stack helpers verbatim (Rule 2). `lib.sh` must stay under 1000 lines.
- `ci/install-tier.sh` -- add `--rehearsal [docker|ipm]` to the flag loop, the usage text and the case selection, and the file header line.
- `ci/rehearsal.py` (new, standard library) -- what the case calls, never printing a password:
  - `wait-list`: run from command start, it reads the port from `<tree>/.env` once pinned, signs in, and polls the list rule every 2 s up to 900 s. It writes its seconds, got and want.
  - `jordan`: the task checks, and the task 2 lot against the README command's JSON.
  - `ready-line <line>`: exits 0 only for an `outcome_line` answer whose IsReady part is 1. The ipm mode polls with it.
  - `put` to the JSON record.
  - `summary`: markdown to `GITHUB_STEP_SUMMARY`.

  The account comes from `.env` or the README defaults.
- `ci/install-tier/rehearsal.sh` (new) -- the case, in matrix order:
  - Steps.
  - Pulls: time each `docker pull`. `disk_bytes` comes from `docker image inspect .Size`. `download_bytes` is the sum of the layer sizes of the platform manifest from `docker buildx imagetools inspect --raw`. The arm64 skip rule applies here.
  - `tree_env --no-port`.
  - `wait-list &`, then the timed README `install` block.
  - The address and account rows.
  - DW-781 and the budget instants, through `ci/stack.sh session --dir`.
  - The Jordan rows. `guide-route-clean.spec.ts` runs with `OCD_SCREEN_STACK=<tree name>`, `OCD_SCREEN_STACK_DIR=<tree>` and `OCD_SCREEN_RESET_DIR=<tree>`.
  - The timed README `reset`.
  - The record and the summary.
  - `ipm` runs `ipm_up`, the timed `ipm_blocks`, IsReady polling, the IPM rows, DW-781 and `ipm_down`.
  - The record path is `OCD_REHEARSAL_RECORD`; the default is `$scratch/rehearsal.json`.
  - It sources `lib.sh` on its first line.
- `web/browser/stack.ts` -- add the `OCD_SCREEN_STACK_DIR` branch in `session`.
- `.github/workflows/rehearsal.yml` (new):
  - `on: push: branches: ["rehearsal/**"]` only.
  - Workflow `env: OCD_REHEARSAL_STEPS: "0 1 2a health-view second-dataset 3 soft-goods back-test"`.
  - Jobs:
    - `release-tree`: the `ci.yml` steps.
    - `install`: matrix `runner: [ubuntu-24.04, ubuntu-24.04-arm]`, `fail-fast: false`. Steps: setup-node, npm and Chromium; unpack the tree; `bash ci/install-tier.sh --tree "$TREE" --rehearsal docker --down` with `OCD_REHEARSAL_RECORD=$RUNNER_TEMP/rehearsal/docker-${{ matrix.runner }}.json`; upload `rehearsal-docker-<runner>` with `if: always()`.
    - `ipm`: ubuntu-24.04, `--rehearsal ipm --down`; upload with `if: always()`.
    - `capacity`: ubuntu-24.04, checkout and the `tier2` job's setup. It runs `bash demo/tests/capacity.test.sh busy 2>&1 | tee "$RUNNER_TEMP/rehearsal/capacity.txt"`, and uploads with `if: always()`.
  - Every job has `timeout-minutes`: release-tree 10, install 90, ipm 60, capacity 45. Each has a comment saying the basis is inference until the run.
- `ci/tests/rehearsal-workflow.test.sh` (new, tier 1) -- pins, each with a mutant on a copy that goes red:
  - The trigger is push to `rehearsal/**` only: no `pull_request`, `schedule` or `workflow_dispatch`.
  - `contents: read`.
  - Every `uses:` is `@<40 hex>` and appears in `ci.yml` with the same sha.
  - The matrix holds both runners, with `fail-fast: false`.
  - `ipm` and `capacity` run on ubuntu-24.04.
  - Every job has `timeout-minutes`.
  - No `secrets.`, `printenv`, `set -x` or `.env` read on a run line.
  - `persist-credentials: false` on every checkout.
  - The two `--rehearsal` run lines and the capacity line are present.
  - Every upload has `if: always()`.
  - `ci/hermetic.py check` passes on the tree.
- `ci/tests/rehearsal.test.sh` (new, tier 1, hermetic) -- runs `ci/rehearsal.py` against a stub HTTP server:
  - Complete list, short list, and a list that turns complete late (its seconds).
  - Task checks: all `matches`; one `changed`; `compared: false`.
  - The task 2 lot: same, and different.
  - `put`/`summary`.
  - `ready-line`: a `|1` line passes; `|0` and an empty line fail.
  - A sentinel password never appears in stdout, stderr, the record or the summary.
- `ci/tests/install-tier-cli.test.sh` -- add rows:
  - `--rehearsal` with no word, `docker`, `ipm`, and with `--down` runs `rehearsal.sh` with its word.
  - A rehearsal word with no flag is refused.
  - `rehearsal.sh` is in the roster (twenty-one case files).
- DW-792 -- the decision: the RESULT line keeps the whole stop, so the cut rises from 1000 to 2000. The edits:
  - `docker/after-start.cos:6`: 1000 to 2000.
  - `ci/tests/container-scripts.test.sh`: a new pin, red first. It builds the worst-case RESULT text from the source templates: the 39-character prefix; NotStartedMessage filled with a 54-character cause and a 350-character state; a space; RemainsMessage naming the five Ocu custom objects. It asserts the text is at most the cut parsed from `after-start.cos`. It is 1003, so it is red at 1000.
  - `LanguageServerTest.cls:444-445`: the bound and the message go to 2000.
  - `LanguageServer.cls:128-131`: the comment goes to 2000, with room for a cause of about 1049 characters.
  - `stops.sh:83`: the text goes to 2000.

**Execution (pass 2, `[Rehearsal]`; opened by the lead with the run id and artifact):**
- `[Rehearsal]` `docs/rehearsal/<run-id>/` -- the records as downloaded (`gh run download <run-id>`, read-only), committed unchanged. The run id goes in this spec.
- `[Rehearsal]` `docs/readme/41-tested-on.md` (new) -- `## Tested on`:
  - It sorts after `40-ipm.md`, the last install part.
  - It states exactly what ran clean: the hosted runner images (ImageOS and version) and CPU kinds (x86_64, aarch64); the times from command start to a complete decision list; the image size and its download time; `./reset.sh` to a usable screen; the IPM install time; the step list.
  - Times are written as minutes and seconds, and sizes in GB to one decimal, so `ci/readme.py` watches no number. No `expected` marker is used.
  - Apple Silicon: one plain sentence that the build ran on it and that it was not tested on a clean machine. No "only", and no comparison.
  - Each new sentence is recorded under Design Notes with its record field (veto window).
- `[Rehearsal]` `ci/tests/tested-on.test.sh` (new) -- pins:
  - Every figure and runner name in `41-tested-on.md` equals the committed records, under the stated rounding.
  - The IPM record's `features` equal the x64 Docker record's.
  - No part calls Apple Silicon clean-tested.
  - Mutants: a changed second, a dropped runner.
- `[Rehearsal]` `docs/architecture.md` -- a new section, "Install time", with the budget table. Decision (Design Notes): it goes in `architecture.md`, not the README part.
  - Each bounded wait has a row with its bound and its measured value from the records: the package load with Ready inside it (Ready's seconds from its STEP line; the package load from `first install begins` to the first item start); the five item starts (the gaps between consecutive `ConfigItem ... started` records, labelled as upper bounds); the weather stop; the two commands and the listed wait, as one measured span; the capture restart (`capture requested` to `ready`).
  - The table sums the bounds to 3060 and compares the measured `install_seconds` with 3060 and with the tier's 300.
- `[Rehearsal]` defects -- each FAIL row of a record becomes `Defect: <row> -> <owning story>` under Design Notes. The lead routes it, and the affected job is run again. DW-656 is called a flake only if `capacity.txt` passed.

**Acceptance Criteria:**
- AC1: Given the workflow file, when `ci/tests/rehearsal-workflow.test.sh` runs, then every pin in its task holds, and each mutant goes red.
- AC2: Given a release tree `e3015` with the candidate steps, when `--rehearsal docker --down` runs locally, then the record holds every field in the Docker row of the matrix. Every row is PASS, or is a FAIL whose cause is a product defect named in the Verification Record. The tree is gone afterward.
- AC3: Given the same tree, when `--rehearsal ipm --down` runs locally, then the IPM row's fields and rows are recorded, and the bare stack is gone afterward.
- AC4: Given `ci/rehearsal.py`, when `rehearsal.test.sh` runs, then the list, task, lot and record rules hold, and no sentinel password is printed.
- AC5: Given `ci/install-tier.sh`, when the CLI test runs, then `--rehearsal` dispatches as its task says.
- AC6 (DW-792): Given the worst-case stop, when the RESULT line is written, then it keeps the whole RemainsMessage. The container-scripts pin is green at 2000 and was red at 1000. `LanguageServerTest` passes on a stack.
- AC7 (integration, Rule 1): Given a push to `rehearsal/epic30-1` (the lead), when the jobs end, then the lead reads one summary and one artifact per runner and for `ipm` and `capacity`, and pass 2's `tested-on.test.sh` reads the committed records.
- AC8 `[Rehearsal]`: Given the committed records, when pass 2 ends, then `41-tested-on.md` and the budget table state only recorded values, and the README checks are green.

### Review Findings

Code review, pass 1 (2026-12-16; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, all on the session's model; 54 raw findings, 24 entries after grouping and rejection: high 0, medium 12, low 12).

- [x] [Review][Patch] (med, fix-risk low) The list counted as complete before the install command returned: on the review's run on `e3015r` it was complete 99.2 s after the command start, before the capture restart, and the install returned at 118 s, so the figure was shorter than anything a reader sees [`ci/rehearsal.py` wait-list, `ci/install-tier/rehearsal.sh`] — `wait-list --after FILE` counts a complete list only once the case's `install.returned` file exists.
- [x] [Review][Patch] (med, fix-risk low) The IPM record's `decision_list_seconds` runs from IsReady's 1 but its line said "after the command started", and `ipm_ready_seconds` was written with nothing saying whether IsReady reached 1 [`ci/rehearsal.py`, `rehearsal.sh:358`] — `--from` names the start in the line and in `decision_list_from`; `ipm_ready_reached` is recorded.
- [x] [Review][Patch] (med, fix-risk low) The compose-logs mask of a failed install could be removed with every test green: the stub's only secret line also held the word "password", which the first grep drops; QA's recorded mutation for it did not go red [`ci/tests/rehearsal-case.test.sh` stub] — the stub prints `key=<secret>`; the mutation was run again and goes red.
- [x] [Review][Patch] (med, fix-risk low) The case's verdict never counted a FAIL row of `ci/rehearsal.py` in any test (`rows_of` removable) [`rehearsal-case.test.sh`] — cases with four task checks marked `changed` (fails 4) and a list with no expected files (fails 1).
- [x] [Review][Patch] (med, fix-risk low) The 300 s and 60 s target rows were never asserted at the call site [`rehearsal-case.test.sh`] — both `PASS target:` rows are asserted. Residual: no hermetic case goes over a target; the comparison of the list target is `within` (pinned in `rehearsal.test.sh`).
- [x] [Review][Patch] (med, fix-risk low) `present_before` was 1 in every test (the stub's plain `docker image inspect` always succeeded) [`rehearsal-case.test.sh` stub] — an image is present only after its pull, per case; a fresh image is asserted not present.
- [x] [Review][Patch] (med, fix-risk low) The README block's 52773 replacement was never exercised [`rehearsal-case.test.sh` fixture] — the fixture block names 52773 and runs only with the pinned port.
- [x] [Review][Patch] (med, fix-risk low) The route spec's `OCD_SCREEN_KINDS`, `OCD_SCREEN_STACK` and `OCD_SCREEN_RESET_DIR`, and the `skipped` guard, could be dropped with every test green [`rehearsal-case.test.sh` stub] — the stub records all four values and one case prints `skipped`.
- [x] [Review][Patch] (med, fix-risk low) The capacity step's `shell: bash` (pipefail, so the job takes the test's exit code and not tee's) was not pinned [`ci/tests/rehearsal-workflow.test.sh`] — a pin and a mutant.
- [x] [Review][Patch] (med, fix-risk low) `rehearsal.test.sh`'s jordan refused sign-in read the `.env` an earlier wait-list row wrote, and its first jordan row relied on an earlier scenario reset [`rehearsal.test.sh`] — each now sets up its own state.
- [x] [Review][Patch] (med, fix-risk low) One `rehearsal-case.test.sh` run did not set `GITHUB_STEP_SUMMARY`, so in the CI `static` job it would append a fake rehearsal block to the real job summary — it writes to its own file.
- [x] [Review][Patch] (low) On arm64 Linux `/proc/cpuinfo` has no `model name` and lscpu indents `Model name:`, so the arm record's `cpu_model` would be `unknown` [`ci/rehearsal.py` runner] — `lscpu_model` strips the indent; a test row.
- [x] [Review][Patch] (low) `wait-list` compared a count from an earlier poll with a later poll's expected number when the list failed to answer [`ci/rehearsal.py`] — only the same poll's count is compared; a test row.
- [x] [Review][Patch] (low) A reset that never became usable was two FAIL rows (usable, then the 60 s target) [`rehearsal.sh`] — the target row is written only for a usable screen.
- [x] [Review][Patch] (low) The default record (`$scratch/rehearsal.json`) was removed with the scratch folder at exit [`rehearsal.sh:34`] — decided in-stage: the default is `${TMPDIR:-/tmp}/ocd-rehearsal.json` (the workflow always sets `OCD_REHEARSAL_RECORD`).
- [x] [Review][Patch] (low) The record did not say that `tree_env` pinned the weather source, so pass 2 could state the install as the reader's unchanged path [`rehearsal.sh`] — `weather_source` is recorded and shown in the summary.
- [x] [Review][Patch] (low) `demo/outside-check.py`'s docstring still stated the old counting rule after DW-809 — corrected (footprint extension: `demo/outside-check.py`).
- [x] [Review][Patch] (low) With `OCD_SCREEN_KINDS=all` the guide spec counted every kind of the dataset's decision order whatever the instance lists, so a step list without step 3 would fail the guide row on a correct list; its comment said "every step" [`web/browser/guide-route-clean.spec.ts`] — it counts the decision-order kinds the status call lists; comment corrected. The per-part count of DW-809 and this per-kind count agree while each date has one short-today part (every expected folder today): `wontfix-theoretical` beyond that, real only for a date with two short parts.
- [x] [Review][Patch] (low) The DW-792 pin's PASS text hard-coded "350" instead of the cap it parsed [`ci/tests/container-scripts.test.sh`] — it prints the parsed cap.
- [x] [Review][Patch] (low) The `runner` row only checked that keys exist [`rehearsal.test.sh`] — `uname_m` must equal `uname -m` and vCPUs a positive integer.
- [x] [Review][Patch] (low) The port-pinned-late row's 0.9 s lower bound left only the Python start-up time as slack (inference: flaky on a slow runner) [`rehearsal.test.sh`] — the lower bound is 0.
- [x] [Review][Patch] (low) `rehearsal-workflow.test.sh`'s header called the step list "the release's release/steps", which holds `0` [`ci/tests/rehearsal-workflow.test.sh`] — corrected.
- [x] [Review][Defer] (med, fix-risk low, in-epic) The split moved pass 2 to Story 30.17, but 30.17's block in `epics.md` does not carry: pass 2's check that the IPM record's `features` equal the x64 Docker record's (decision (f), the only cover of the guide on the IPM path, epic AC "the IPM install gives the same screen, guide, ..."); committing the records under `docs/rehearsal/<run-id>/` before the artifacts expire (`retention-days: 30`); DW-656's capacity verdict; and "the rehearsal repeats what it affected" — DW-812, routed to 30-17.
- [x] [Review][Defer] (low) Planning artifacts, the lead's: E-131's amendment says "the worst RESULT line measured since was 1003 characters", but 1003 is built from the templates (note (o)); the measured text was 872 (note (p)). `ci/tests/addendum.test.sh` has no pin for the 2000 amendment and its header still says "the Docker cut at 1000 characters". E-253 still states the old counting rule (`<kind>.deadline` only) after DW-809 — reported to the lead (Needs planning change), not a stage edit.
- Resolved by this review's runs: AC2 had no run of the final code (DW-809's count and the seven-step list) — run twice on `e3015r` with `--down` (below); every row PASS.
- Rejected:
  - (low) The install output's leaked secret is masked but not counted: ci.yml's install job (`default.sh`) fails on a leaked secret on every hosted run.
  - (low) IPM failures cascade into later FAIL rows: the first row names the cause, and a fix adds gating branches.
  - (low) A slow install leaves no time figure past 900 s: that is the matrix's bound (spec-bound).
  - (low) The spec's frontmatter `deferred:`, "For the lead", "Residual risks", task line 154 and the empty change log are out of date after QA: the fix edits the spec under review (reported to the lead).
  - (low) A job cancelled at `timeout-minutes` writes no verdict: the normal run takes about a tenth of the limit, and a fix adds signal traps.
  - (low) A `--tree` that is the checkout through a symlink would get its `release/steps` written: misuse, and a fix adds guards.
  - (false) The arm runner is unavailable to a private repository: the epic records `ubuntu-24.04-arm` for private repositories at standard minutes.
  - (low) `{cause}` is still uncapped past about 1051 characters, and the LostMessage path is not built: decision (j), spec-bound (DW-792's residual, for the lead's adjudication).
  - (low) A record says `result: pass` when lib.sh's DW-596 branch fails after `finish`: the exit is still 1, and a fix adds a branch.
  - (low) Rows of `rehearsal-case.test.sh` have no mutation of their own: Rule 19 asks for one per AC.
  - (low) A kind file holding both `<k>.deadline` and part deadlines would count twice: theoretical, since no kind file does.
  - (false) The `.gone` check relies on run order: it reads the folder that the first IPM case's own `ipm_down` made.
  - (low) AC7 has no mutation: it is an integration AC with no code of its own, and the lead's hosted run is its check.

## Spec Change Log

## Review Triage Log

### 2026-12-16 — Review pass
- verdicts: 39 findings — high 0, medium 11, low 27, false 1, maybe-false 0
- findings:
  - `[medium]` `[patch]` (blind) A skip on arm64 exits 0 after earlier FAIL rows and writes no verdict — `skip_exit` now writes fails and result and exits 1 when a check failed.
  - `[medium]` `[patch]` (blind) The failure-path outputs (compose logs tail, reset tail, guide tail) were masked less than the install output — all three now pass through the `.env` mask file.
  - `[low]` `[patch]` (blind) A failed IPM install waited out both 600 s polls and read its reason from a missing file — `ready_limit` is 0 after a failed install and the reason reads both output files.
  - `[medium]` `[patch]` (blind) A failed Docker install or a never-complete list counted twice and printed an empty target row — the target row is written only for a complete list after a good install; the wait's own FAIL row stands.
  - `[low]` `[reject]` (blind) `load_expected()` is re-read every 2 s and an unexpected error hides as want=None — a bad expected reader is a defect of that reader, the poll ends with 'want nothing' in its FAIL line; a fix adds a branch for no demonstrated harm.
  - `[medium]` `[defer]` (blind) `rehearsal.sh` has no hermetic test host — deferred (see `deferred:`); AC2 and AC3 are the spec's real runs, which were run.
  - `[low]` `[reject]` (blind) The `OCD_SCREEN_KINDS=all` count and the guide verdict are untied from the wait's rule, and `skipped` may appear in a normal report — the real run on e3015 passed both tests with 5 kinds, and Playwright prints 'skipped' only when a test was skipped, which is the case the row rejects.
  - `[low]` `[patch]` (blind) The job summary lacks the verdict and one multi-line row breaks the table — `Result:` line added and a row's text is one line.
  - `[low]` `[reject]` (blind) Documents still say the cut is 1000 (addendum E-131, `addendum.test.sh`) — planning artifacts are the lead's, recorded under Design Notes (v).
  - `[false]` `[reject]` (blind) The IPM rehearsal's timed image may differ from the bare stack's image — `ci/bare-compose.yml:6` and `Dockerfile:2` name the same tag, read on this tree.
  - `[medium]` `[patch]` (edge) Skip path exits 0 with FAIL rows and no result key — same root cause as the first blind finding.
  - `[low]` `[reject]` (edge) An arm64 image answered by a single manifest would not skip — both images are indexes (read 2026-12-15) and the rule is the spec's.
  - `[low]` `[patch]` (edge) `OCD_REHEARSAL_STEPS` could overwrite the checkout's own `release/steps` — the case now fails the row and writes nothing when the tree is the checkout or has no release folder.
  - `[low]` `[reject]` (edge) A hung install logs nothing until it returns — the job's `timeout-minutes` ends it; streaming the mask live adds a pipe for a case no run has shown.
  - `[low]` `[patch]` (edge) A newline in a row's text breaks the summary table — fixed with the summary finding.
  - `[medium]` `[patch]` (edge) One list defect counts as two FAIL rows — same root cause as the double count above.
  - `[medium]` `[patch]` (edge) Reset and pull tails reach the record unmasked — the reset and guide tails are masked now; the pull tail holds no `.env` value (the pull runs before `.env` exists) and stays as it is.
  - `[low]` `[reject]` (edge) A failed pull records an image row with null pull seconds — the pull's own FAIL row is in the same record.
  - `[low]` `[reject]` (edge) `layer-bytes` adds the config blob to the layer sizes — a pull downloads the config blob too; the figure names download bytes.
  - `[low]` `[reject]` (edge) The comment says about 1050 where the spec says 1049 — arithmetic in note (o): 54 + (2000 - 1003) = 1051.
  - `[low]` `[patch]` (edge) No guard against a tree that is the checkout — same fix as the release/steps finding.
  - `[medium]` `[patch]` (gap) The 300 s target passed a list that never completed (`within` read only the number) — `within` fails when `decision_list_complete` is false; rows added to `rehearsal.test.sh`.
  - `[medium]` `[defer]` (gap) `rehearsal.sh` has no executed test host — same root cause as the blind finding, deferred once.
  - `[medium]` `[patch]` (gap) The workflow test did not pin `needs`, the artifact names or the hand-off — three pins and three mutants added.
  - `[medium]` `[patch]` (gap) AC2's mutation and the green `LanguageServerTest` had not been run — both run on e3015 by this stage and recorded below (10 of 10).
  - `[low]` `[defer]` (gap) The move of six helpers from `ipm.sh` to `lib.sh` is checked by `bash -n` and the rehearsal's ipm run only — the `--ipm` cases of `ipm.sh` were not run.
  - `[low]` `[patch]` (gap) `jordan` had no row for a check with an unmarked row — a row added.
  - `[low]` `[reject]` (gap) `jordan` and `wait-list` rows for a 401 after sign-in, an empty `rows` and a missing feature — the branches are guards on the reader's own input; no demonstrated harm.
  - `[low]` `[reject]` (gap) Contradictory rows on the target — same root cause as the double count.
  - `[low]` `[reject]` (gap) The timeout equality has no mutant for a wrong value — the equality is the pin; the no-timeout mutant shows the check reads it.
  - `[low]` `[reject]` (gap) Real-time windows in `rehearsal.test.sh` — wide bounds (0 to 5 s, 1.2 to 6 s, 0.9 to 8 s) around 1 to 2 s sleeps.
  - `[low]` `[reject]` (gap) `runner`, `summary` and `put` assertions are weak — they pin keys and headings, which is what the case reads.
  - `[low]` `[reject]` (intent) The case body (`rehearsal.sh`) is barely exercised by tier 1 — same root cause as the deferred finding.
  - `[low]` `[reject]` (intent) Red-first is uneven across the case's rows — the rows of `rehearsal.sh` are shown by the two real runs, which are the spec's AC2 and AC3.
  - `[low]` `[reject]` (intent) The masking is pinned on the reader only — the case's mask is the same sed as `default.sh`; the failure-path tails now use it.
  - `[low]` `[reject]` (intent) The port is read from `.env`, not from the printed line — the case checks that the printed `Open:` address equals it.
  - `[low]` `[reject]` (intent) The guide spec and `stack.ts` are edited, not only run — the spec's own Code Map lists the `stack.ts` change, and the kinds change is the in-stage decision (x).
  - `[low]` `[reject]` (intent) DW-792 is pinned on the cut alone — the stop's text is a template in a deployed class path the pin builds from source.
  - `[low]` `[reject]` (intent) The helper move changes an existing case file — the spec's Execution list orders it.

## Design Notes

**Pass 1 public text:** none for a reader. The workflow's step names and the summary headings are CI text, plain, and include no attack detail. Pass 2's sentences are veto items, recorded with their record fields when they are written.

**Decided in-stage:**
- (a) **The step list:** `OCD_REHEARSAL_STEPS` holds all eight steps, every one merged on the feature head. It is written only into the unpacked tree's `release/steps`. `Config.cls:181-186` reads that copied file on both paths, so the tree is a release tree with that list (AD-23: no story edits the repository file). Today `release/steps` holds `0`. A step-0 install has no decision list and no task checks, so the AC could not be met on it.
- (b) **Image present:** each image is pulled first and timed, and `install_seconds` starts with the image present (30.3's "with the image present"). The download is timed apart from the install.
- (c) **Complete:** see the matrix. By AD-12/AD-7 the installer waits until every candidate is listed, so the list should be complete at ready. The poll measures it rather than assuming it.
- (d) **A usable screen after the reset:** `default.sh`'s definition, status 200 and then the index served, the reading of 20-reset.md:12.
- (e) **`tree_env --no-port`:** `.env` gets the project line and the weather pin only (hermetic rule a). The README allows a `.env`, and the port stays install.sh's choice.
- (f) **Jordan on the IPM path:** the guide route cannot run there, because the spec starts and ends with `reset.sh` and the IPM install has no reset. The guide is covered by `features` being equal (pass 2's test).
- (g) **The budget:** item starts have no logged seconds. Their instants come from `ConfigItem ... started` records between the `first install begins` and `capture requested` stamps, and a gap is labelled as an upper bound. The container's `TimeLogged` zone is checked against the UTC stamps on e3015 (inference until then). No product change.
- (h) **The budget table goes in `docs/architecture.md`:** it is about the install's internal waits. Its numbers (3060, 300, 141, 210) would come under `ci/readme.py`'s figure rule in the README.
- (i) **The tested-on part is `41-tested-on.md`:** it sorts after every install part. The static ban on "tested on" covers only 10 and 20 (`static-checks.sh:137-138`).
- (j) **DW-792:** cutting the stop is not acceptable, because it drops "(docker compose down -v, then ./install.sh)". At 2000 the stop stays whole for every measured cause. A 340 state cap would leave `{cause}` and LostMessage uncapped.

**Needs Planner decision (not blocking):**
- The rehearsal's step list, (a). If Story 30.5 switches on a different list, the lead edits the one `env` line and runs it again.
- Hosted minutes for one run, inference: release-tree about 8, install about 35 to 50 on each of two runners, ipm about 25, capacity about 20. So about 125 to 155 minutes, below the release run's 205.

**Needs planning change (lead):** addendum E-131 records the cut at 1000. A row for 2000 (DW-792) is the lead's.

**Pass 1 implementation notes (implement stage):**
- (k) `ci/rehearsal.py` has these commands: `wait-list`, `jordan`, `ready-line`, `put` (a `--str` forces a string), `summary`, and the helpers the case needs so that no JSON is made in shell: `row`, `get`, `within`, `image`, `budget`, `runner`, `manifest-digest` (exit 3 when the index has no build for the platform) and `layer-bytes`.
- (l) `wait-list` counts a list as complete only when want is at least 1. An instance that lists no kind yet has an empty list, and 0 equal to 0 would stop the clock early. It signs in once and reads the token again only after a 401, and reads the status call on every poll, so the features it judges against are the live ones. The step-0 tree, which has no decision list, can never be complete (decision (a)).
- (m) Every PASS and FAIL line of the case, those of the `lib.sh` helpers `ipm_up` and `ipm_down` included, is also a row of the record: `rehearsal.sh` redefines `pass` and `fail` after sourcing `lib.sh`. `jordan` records its own rows and exits with its number of FAIL rows, which the case adds to `fails`. A FAIL does not stop the case, and the record and the summary are written at the end (`finish`).
- (n) The record starts empty on every run. A task check is read with a 60 s timeout (the poll's calls have 10 s).
- (o) DW-792 worst case: built from the templates, it is 1003 with a 4-digit second count (the figure in this spec) and 1002 with a 3-digit one. The 4-digit count is an upper bound, since the budget's worst case is about 211 s. With the cut at 2000 the room for a cause is 2000 - 1003 + 54 = 1051, so the `LanguageServer.cls` comment says "about 1050", not 1049. The five custom objects are found by parsing the classes that extend `OcuDocket.Ops.CustomObjectDeclaration` and whose `ObjectName` starts with `Ocu` (`WeatherSampleSeed` names `OcuHumidityReading` as well and is not one of them, so it is counted once).
- (p) DW-792, `LanguageServerTest`: its bound cannot be red before the change, because the real text of that test is 872 characters, under 1000 and under 2000. The red first is the container-scripts pin (1003 against 1000). The test's bound was shown to bite by one mutation run on a stack: the bound at 500 failed `TestReadyStopsNamedWhenTheServerCannotAnswer` with the text at 872. That run also compiled `LanguageServer.cls` with its new comment.
- (q) The pin in `install-tier-cli.test.sh` for `tree_env "$tree" --no-port` allows leading spaces, because `rehearsal.sh` makes the call inside its docker branch. `ipm` and `docker` are case words only after `--rehearsal`, one word at most; `ipm` as a bare word is refused like the `--ipm` words are.
- (r) The workflow's uploads all carry `if: always()`, the `release-tree` one included. The `ipm` job needs no Node and no Chromium: it builds nothing. `capacity` writes its PASS and FAIL lines to the job summary and uploads `capacity.txt` in the `rehearsal-capacity` artifact. Hosted minutes: as the inference above.
- (s) The budget's `TimeLogged` values are recorded as the production log holds them (`item_starts`, with the instant as a string), beside the UTC stamps of the container's log. Whether the two share a zone is not yet read: inference until the run on `e3015`.
- (t) The install tier's `Open:` and account rows read the install's own output (`Open:` line equals `http://localhost:<pinned port>/ocudocket/`, and `  User:  <account>`). The README's `api-next-expiring` block runs through `block` with `52773` replaced by the pinned port when it is another port, and its JSON goes to a scratch file.
- (u) `docker buildx imagetools inspect --raw` is read for the index of each image and then for the platform's manifest by digest. A single manifest with no index is summed as it is. An image whose index has no build for the platform is FAIL on x64 and `skipped: no linux/arm64 build of <image>` (exit 0, record and summary written) on arm64. The record's image rows also say `present_before`, so a local run with the image on the machine is not read as a download.
- (v) Planning artifacts: `ci/tests/addendum.test.sh` pins E-131's text "1000 characters instead of 500". It is a planning-artifact pin and is not edited here: the row for 2000 is the lead's.
- (w) Footprint extensions: none beyond the list above. `ci/stack.sh` is not changed. `web/browser/stack.ts` exports `stackDir` and `session` calls `--dir` when it is set.
- Smoke checks (stubs, under the scratchpad, not the spec's runs): the whole docker path and the ipm path ran against stub `docker`, stub `ci/stack.sh`, an HTTP stub and a fake release tree, and an arm64 stub ended `skipped`. Nothing of them is a verification of the real install.

**Pass 1 findings of the local runs (stage lead):**
- (x) **Decided in-stage: the guide route on the eight-step list.** `guide-route-clean.spec.ts` counted the step-2a kinds (2) and failed on the README tree, which lists 5 kinds. With `OCD_SCREEN_KINDS=all` it counts the `decision-order.<n>` figures of `expected/<dataset>/<date>/step-2a-engine.json` (5), and both of its tests pass on the tree (about 1.1 minutes). Without the variable it behaves as before. The case sets the variable. The spec change is a footprint extension (`web/browser/guide-route-clean.spec.ts`).
- (y) **Defect: D-30.15-1, the "complete decision list" rule (`demo/expected-count.py`, Story 18.9).** `open_decisions` counts a feature only when its expected file holds `<feature>.deadline`. `expected/supplied/2026-12-11/short-today.json` holds `short-today.part001.deadline` (Story 23), so on the eight-step list the rule says 4 and the product lists 5 (`short-today__PART001`, `stop-buying__all`, `order-short-parts__all`, `move-suppliers__all`, `shipping-rule__all`). The rehearsal's wait therefore ends FAIL at its limit (900 s on Docker, 600 s on IPM) with got 5, want 4, and `decision_list_seconds` is the limit, not a time to a complete list. The same rule feeds the demo's outside check (`check_decisions`); if the demo lists `short-today`, that check alerts (inference, not read). Owner to route: the reader of Story 18.9 (a per-part count, with a new row in `ci/tests/demo-outside-figures.test.sh`, which pins 2 for stop-buying and shipping-rule). This is a pre-existing defect and is not fixed here (the reader is the demo's, AD-21). Until it is fixed, a hosted run gives no usable time to a complete list on either mode.
- (z) **Local run results (Apple M4, linux/arm64 images, images already on the machine, so the pull seconds are not downloads):** Docker mode on e3015, steps `0 1 2a health-view second-dataset 3 soft-goods back-test`: install 107 s, the four task checks all `matches`, the README's `api-next-expiring` lot equal to task check 2's, reset 12 s, `minus219_count=0`, `language_server_running=0` after the install and `STEP language-server answered after 1 s`, 51 `ConfigItem ... started` records read. IPM mode: `ipm_install_seconds` 49 and 52, `ipm_ready_seconds` 98 and 126, language server running 1. Both modes FAIL only on D-30.15-1. The `TimeLogged` zone against the UTC stamps is not yet compared (inference).

**Ledger:**
- DW-781: the DW-781 matrix row (printed, no fix).
- DW-656: the capacity row and pass 2's defect task.
- DW-792: decision (j) and AC6.
- Not ours, fed by the measurements: DW-772 (owner 30-3) and DW-791 (`wontfix-accepted`, reopens if a Ready line is over 100 s).

**ADs:**
- AD-22: the install tier on a bare container, timed on x64 Linux.
- AD-23: `ci/stack.sh` and the README install as the one exception; no story edits `release/steps`.
- AD-12: reset by restore; the installer waits until the list is complete.
- AD-17: `install.sh` holds no logic; IsReady on the IPM path; both paths end with the same check.
- AD-7: the list.
- No AC contradicts an AD.

**Rule 2:**
- The case extends the install tier: `lib.sh` helpers, and `default.sh`'s timing and reset reading.
- The bare-stack helpers move from `ipm.sh` to `lib.sh`.
- The list rule loads `demo/expected-count.py`.
- The guide uses the existing spec through a `stack.ts` option.
- The workflow test follows `package-files.test.sh`.
- The task-check reading follows `outside-check.py` but is stricter (`changed` fails). It is a thin new reader, because the outside check is built around the gate cookie. The reason is recorded here.

**Integration (Rule 1):**
- Consumes: `ci/release-tree.sh`, `ci/stack.sh`, `ci/install-tier/lib.sh`, `demo/expected-count.py`, `guide-route-clean.spec.ts`, `demo/tests/capacity.test.sh`.
- Consumed-by: the lead's hosted run (AC7); pass 2's `tested-on.test.sh`; Story 30.2 (the tested-on line); Story 30.5 (a rerun on the release list).

**Images (read 2026-12-15 from the registries):**
- `supplychainorchestrator-community:2026.1-1.7.3` is a manifest list for linux/amd64 and linux/arm64/v8.
- `apache/superset:6.1.0@sha256:16b5...` is an index for linux/amd64 and linux/arm64.

**Split:** none beyond the two passes the prompt fixes. Pass 1 is the workflow and its run; pass 2 is the README part.

**Footprint extensions (none held):**
- New: `.github/workflows/rehearsal.yml`, `ci/install-tier/rehearsal.sh`, `ci/rehearsal.py`, `ci/tests/rehearsal-workflow.test.sh`, `ci/tests/rehearsal.test.sh`.
- Changed: `ci/install-tier.sh`, `ci/install-tier/lib.sh`, `ci/install-tier/ipm.sh`, `ci/install-tier/stops.sh`, `ci/tests/install-tier-cli.test.sh`, `ci/tests/container-scripts.test.sh`, `web/browser/stack.ts`, `docker/after-start.cos`, `src/OcuDocket/Ops/LanguageServer.cls`, `src/OcuDocket/Test/Ops/LanguageServerTest.cls`.
- Pass 2: `docs/rehearsal/`, `docs/readme/41-tested-on.md`, `ci/tests/tested-on.test.sh`, `docs/architecture.md`.

## Decisions

QA, pass 1 (2026-12-16):
- Story 30.15 is pass 1 only. The README "tested on" part and the budget table moved to Story 30.17: the `[Rehearsal]` tasks and AC8 above stay unchecked here.
- DW-809: `demo/expected-count.py` `open_decisions` counts a kind's `<k>.deadline` as 1 and each `<k>.partNNN.deadline` as 1. The product lists one decision for each part of short-today (`short-today__PART001`), so supplied 2026-12-11 with the five kinds now gives 5, as the local rehearsal's records show (`decision_list_got` 5 in `$S/e30-15-docker.json` and `$S/e30-15-ipm2.json`, whose status lists short-today, stop-buying, order-short-parts, move-suppliers and shipping-rule). Those records ran the eight-step list; second-dataset is read only by the generator, so the count for the six steps is the same (inference: no stack was started for it). The other two expected folders (supplied 2026-12-14, second 2026-12-11) each hold one short-today part and give 1.
- Step list: the rehearsal's `OCD_REHEARSAL_STEPS` is `0 1 2a health-view 3 soft-goods back-test`: the demo's `OCUDOCKET_STEPS=1,2a,health-view,3,soft-goods,back-test` in the file's space-separated form with the baseline `0` first (as `release/steps` is today), and without second-dataset. `rehearsal-workflow.test.sh` pins the exact string (it pinned only the first word before).
- DW-810: a new tier 1 host, `ci/tests/rehearsal-case.test.sh`, runs the copied `ci/install-tier.sh` and `rehearsal.sh` against stub `docker`, `uname`, `ci/stack.sh`, `playwright` and an HTTP server (Rule 2: it follows `install-tier-cli.test.sh`'s copy-into-a-temporary-ci pattern and `rehearsal.test.sh`'s stub server). The deferred item is closed.
- DW-811: closed by the same test: the ipm rehearsal runs `ipm_up`, `ipm_blocks` (`run_os_block`), `outcome_line` and `ipm_down` from `lib.sh` against the stub stack, `bare_cp` is run against the stub docker, and the six are pinned as defined once in `lib.sh`, absent from `ipm.sh`, and called by it. The nine `--ipm` cases themselves still run only on the Docker tier (the IPM rehearsal run is the real exercise of the moved helpers).
- Mutations demonstrated: `mutations_demonstrated=10` in this QA pass (listed under `### Verification record (QA)`).

## Verification

Throwaway environment: `S=<tmp>/claude-501/s/808540221120/scratchpad; export TMPDIR=$S OCD_STACK_ROOT=$S`. Files there start with `e30-15`. One command per foreground call, with `timeout: 600000`.

Before any stack: `docker compose ls -a | grep -E 'ocd-epic-30|readme-e3015'` prints nothing. Use one stack or tree at a time, and never slot C or `ocudocket-newcomer-*`.

Shared surfaces:
- the flags and usage text of `ci/install-tier.sh` (CLI test)
- the `ci/install-tier/` roster
- the helper set of `lib.sh` (used by `ipm.sh`)
- `stack.ts` `session` (every stack spec)
- the RESULT cut (`stops.sh`, T3)
- the tier 1 file list (`static` job)

Every test added or changed passes on a fresh environment, in either order.

**Commands:**
- (loop) `bash ci/tests/rehearsal-workflow.test.sh > $S/e30-15-wf.log 2>&1; echo rc=$?`. Red first: the file is missing. Expected: rc 0, every mutant red.
- (loop) `bash ci/tests/rehearsal.test.sh > $S/e30-15-py.log 2>&1; echo rc=$?`. Red first. Expected: rc 0.
- (loop) `bash ci/tests/install-tier-cli.test.sh > $S/e30-15-cli.log 2>&1; echo rc=$?`. Red first on the `--rehearsal` rows. Expected: rc 0.
- (loop) `bash ci/tests/container-scripts.test.sh > $S/e30-15-cs.log 2>&1; echo rc=$?`. Red first: 1003 > 1000. Expected: rc 0.
- (loop) `bash -n ci/install-tier/rehearsal.sh ci/install-tier/lib.sh ci/install-tier/ipm.sh ci/install-tier/stops.sh && python3 ci/hermetic.py check`. Expected: pass.
- (once) `bash ci/release-tree.sh $S/e30-15-tree/e3015 > $S/e30-15-rt.log 2>&1; echo rc=$?`. Expected: rc 0.
- (once) `OCD_REHEARSAL_STEPS='0 1 2a health-view second-dataset 3 soft-goods back-test' OCD_REHEARSAL_RECORD=$S/e30-15-docker.json bash ci/install-tier.sh --tree $S/e30-15-tree/e3015 --rehearsal docker > $S/e30-15-docker.log 2>&1; echo rc=$?`. Leave out `--down`: the mutation below needs the tree. If the harness moves it to the background, wait for its notification.
  - Expected: the record is complete per AC2.
  - Mutation (AC2, stack.ts): remove the `--dir` branch, then run `guide-route-clean.spec.ts` alone against the tree. Expected: red at the session. Revert with `git checkout -- web/browser/stack.ts`.
  - Then `bash ci/stack.sh down --dir $S/e30-15-tree/e3015`.
- (once) the same with `--rehearsal ipm --down` and `OCD_REHEARSAL_RECORD=$S/e30-15-ipm.json`, logged to `$S/e30-15-ipm.log`. Expected: AC3.
- (once) DW-792:
  - `bash ci/stack.sh up --name e3015 > $S/e30-15-up.log 2>&1`.
  - Then, in `bash ci/stack.sh session --name e3015 SC`: `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Set ^UnitTestRoot="/tmp/ocd-unit"`, `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","OcuDocket.Test.Ops.LanguageServerTest","/nodelete")`. Expected: 10 of 10 pass.
  - Then `bash ci/stack.sh down --name e3015`.
- (once) `bash ci/static-checks.sh > $S/e30-15-static.log 2>&1; echo rc=$?`. Expected: rc 0.
- (once) `bash ci/tests/python-unit.test.sh > $S/e30-15-pyunit.log 2>&1`, then grep `FAIL:`/`ERROR:`. Expected: none.
- (once) `cd web && npm run lint > $S/e30-15-lint.log 2>&1; echo rc=$?`. Expected: rc 0.
- (once, at the end) `docker compose ls -a | grep -E 'ocd-epic-30|readme-e3015'`. Expected: nothing.
- Pass 2 (`[Rehearsal]`, loop): `bash ci/tests/tested-on.test.sh`, `python3 ci/readme.py check`, `bash ci/tests/wording-readme.test.sh`, `bash ci/tests/readme.test.sh`. Once: `bash ci/static-checks.sh`.

Mutations (Rule 19), one per AC:
- AC1: the workflow test's mutants: an unpinned `@v4`; the arm runner removed; `pull_request` added; a `secrets.` reference; an upload with no `if: always()`. Each goes red.
- AC2: the `stack.ts` `--dir` branch removed. The guide spec goes red on e3015.
- AC3: the `ready-line` predicate made to accept `0`. `rehearsal.test.sh`'s not-ready fixture row goes red.
- AC4: a `changed` row accepted; then the password echoed. `rehearsal.test.sh` goes red on each.
- AC5: the `--rehearsal` dispatch removed. The CLI test goes red.
- AC6: the cut set back to 1000. The container-scripts pin goes red at 1003.
- AC7: an integration row with no code of its own. The hosted run is the lead's smoke.
- AC8: `tested-on.test.sh`'s mutants.

### Verification record (pass 1, implement stage)

Run from the worktree with `TMPDIR` and `OCD_STACK_ROOT` in the scratchpad. Not run here, by the stage's instruction: every `(once)` line, the `[Rehearsal]` tasks and AC8. The release-tree, the full docker and ipm rehearsals, the DW-792 stack run and the stack.ts mutation (which needs the tree) remain the lead's.

- red-first: `ci/tests/container-scripts.test.sh` with the new DW-792 pin and the cut at 1000: `FAIL after-start: the worst-case RESULT text is longer than the cut of the reason (length, cut, objects: 1003 1000 5)`. After `docker/after-start.cos` went to 2000: rc 0, 50 PASS, the pin says 1003 within the cut of 2000.
- red-first: `ci/tests/install-tier-cli.test.sh` with the `--rehearsal` rows, the usage text and the roster before `ci/install-tier.sh` and `rehearsal.sh` changed: rc 1, the rows `--rehearsal runs rehearsal.sh with the word docker` and the others FAIL, the roster and `rehearsal.sh: its first line` FAIL. After: rc 0, 159 PASS.
- red-first: `ci/tests/rehearsal.test.sh` with no `ci/rehearsal.py`: rc 1, 23 FAIL (`can't open file`). After: rc 0, 30 PASS.
- red-first: `ci/tests/rehearsal-workflow.test.sh` with no workflow: rc 1, `FAIL the workflow .github/workflows/rehearsal.yml is missing`. After: rc 0, 28 PASS (2 pins and 24 mutants and the rule (d) pair, each mutant named in the log).
- red-first: `LanguageServerTest`'s bound is not red before its change (note (p)): its red first is the container-scripts pin above.
- mutation (AC1): the 24 mutants inside `rehearsal-workflow.test.sh` each go red with their own text: an unpinned `@v4`, a pinned sha that `ci.yml` does not use, the arm runner removed, fail-fast on, `pull_request`, `schedule` and `workflow_dispatch` added, another branch pattern, write permission, a `secrets.` reference, `printenv`, `set -x` and a `.env` read on a run line, an upload with no `if: always()`, a checkout that keeps credentials, a job with no timeout, `capacity` and `ipm` on the arm runner, the run lines without `--down`, with the ipm line removed and with no `tee`, no record path, no step list, a timeout comment that claims a measurement; and a `docker compose up` line is found by rule (d).
- mutation (AC2): not run here. The `--dir` branch removal in `web/browser/stack.ts` needs the README tree on `e3015`: the lead's `(once)` run.
- mutation (AC3): the `ready-line` pattern made to accept 0 (`[01]`): `rehearsal.test.sh` rc 1 with `FAIL ready-line: 'RES outcome |0' passes` and `FAIL ready-line: 'RES outcome passed|0' passes`. Restored from a copy (`cmp` equal).
- mutation (AC4): a `changed` row accepted: rc 1, `FAIL jordan, a changed row`. Then the password echoed in a row: rc 1, `FAIL the sentinel password reached an output, a record or the summary`. Restored from a copy (`cmp` equal).
- mutation (AC5): the `--rehearsal` dispatch removed from `ci/install-tier.sh`: `install-tier-cli.test.sh` rc 1 with 9 FAIL (the dispatch rows print `CASE default`). Restored from a copy.
- mutation (AC6): `docker/after-start.cos` set back to 1000: `container-scripts.test.sh` rc 1 with the 1003 FAIL. Restored from a copy; rc 0 again.
- mutation (AC6, test bound): `LanguageServerTest`'s bound at 500, on stack `e3015` (`ci/stack.sh up --name e3015`, then the spec's session lines for `LanguageServerTest` through `ci/stack.sh session --name e3015 SC`): the class FAILED at `TestReadyStopsNamedWhenTheServerCannotAnswer` with `the Docker RESULT text with RemainsMessage is at most the 2000 characters the line keeps: 872 (failed)`, every other assertion of the log passing. The file was restored from a copy before the run (`cmp` equal) and the stack was removed with `ci/stack.sh down --name e3015`; `docker compose ls -a | grep -E 'ocd-epic-30|readme-e3015'` prints nothing.
- loops: `bash -n` of `rehearsal.sh`, `lib.sh`, `ipm.sh` and `stops.sh`, and `python3 ci/hermetic.py check` (four PASS) pass. `ci/tests/hermetic.test.sh`, `linux-static.test.sh` and `instance-changed.test.sh` pass.
- footprint: `git status --short` lists only the files of the spec's footprint, besides this spec and `cycle-log-epic-30.md`, which the lead keeps.

### Verification record (pass 1, lead's `(once)` runs and review patches)

- (once) `ci/release-tree.sh`: rc 0, `release-check: ok`.
- (once) `--rehearsal docker` on the tree (no `--down`): rc 1 with 3 FAIL rows on the first run: the list (D-30.15-1, got 5 want 4), its 300 s target, and the guide route (the 2-kind count, decision (x)). After the guide change (x) the guide spec passed alone on the same tree (`OCD_SCREEN_KINDS=all`, 2 passed). The case was not run in Docker mode again after the review patches (the 900 s wait would repeat D-30.15-1); the patched lines were read and checked with `bash -n`.
- mutation (AC2): the `--dir` branch of `web/browser/stack.ts` replaced by `--name` only, `guide-route-clean.spec.ts` run alone against the tree: 2 failed with `Command failed: bash .../ci/stack.sh session --name e3015 SC`. Restored from a copy (`cmp` equal). Then the tree's stack was removed with `ci/stack.sh down --dir`.
- (once) `--rehearsal ipm --down`: run twice (before and after the review patches): rc 1 on D-30.15-1 only; the install, `IsReady()`, the index, the sign-in and the four task checks PASS; the stack removed.
- (once) DW-792: `LanguageServerTest` on e3015: 10 of 10 passed ("All PASSED"); stack removed.
- (once) `ci/static-checks.sh` rc 0 (before and after the patches); `ci/tests/python-unit.test.sh` rc 0 with no `FAIL:` or `ERROR:` (before and after); `cd web && npm run lint` rc 0; `docker compose ls -a | grep -E 'ocd-epic-30|readme-e3015'` prints nothing.
- red-first (review patches): `rehearsal.test.sh` rows for `within`, an unmarked row and a multi-line summary row, and `rehearsal-workflow.test.sh` pins for `needs` and the artifact names, were written after the code. Their mutations: `within` ignoring `decision_list_complete` goes red (`FAIL within: exit codes 0 0 1 1 1`); the unmarked-row branch removed goes red (`FAIL jordan, an unmarked row`); the summary's newline fix removed goes red (`FAIL summary: a multi-line row or the verdict is wrong`); the three workflow mutants (`ipm` without `needs`, an artifact downloaded and one uploaded under another name) each go red with their text. Files restored from copies (`cmp` equal).
- Loops after the patches: `rehearsal.test.sh` 33 PASS, `rehearsal-workflow.test.sh` 31 PASS, `install-tier-cli.test.sh` rc 0, `container-scripts.test.sh` rc 0, `bash -n` and `hermetic.py check` pass.

### Verification record (QA, pass 1)

Tests added or changed by QA:
- (QA) `ci/tests/rehearsal-case.test.sh` (new, tier 1, hermetic, about 30 s): 23 PASS.
- (QA) `ci/tests/demo-outside-figures.test.sh` (changed): the DW-809 rows, 108 PASS.
- (QA) `ci/tests/rehearsal-workflow.test.sh` (changed): the step list pinned exactly, two mutants added, 33 PASS.
- (QA) `demo/expected-count.py` and `.github/workflows/rehearsal.yml` (changed: the counting rule and the step list).

Red first:
- DW-809: six of the new rows FAIL on the old counter (`short-today` alone printed 0, the five kinds printed 4); green after the change.
- Step list: `FAIL rehearsal.yml: OCD_REHEARSAL_STEPS is "0 1 2a health-view second-dataset 3 soft-goods back-test", not the demo's list` before the workflow change.
- The rehearsal-case rows were written against the unchanged `rehearsal.sh` and `lib.sh` (no product change was needed for DW-810 or DW-811).

- mutation (DW-809): the per-part line of `open_decisions` removed -> `demo-outside-figures.test.sh` rc 1 with 7 FAIL (the five-kinds, short-today, other-date and two-parts rows).
- mutation (step list, AC1): second-dataset back in the list, and a step dropped -> `rehearsal-workflow.test.sh` red with `not the demo's list` (the two new mutants).
- mutation (DW-810, skip): `skip_exit` always exits 1 -> `rehearsal-case.test.sh` red at `arm64 skip`.
- mutation (DW-810, skip after a FAIL): `skip_exit` always exits 0 -> red at `arm64 skip after a FAIL` (rc 0, result fail).
- mutation (DW-810, mask on the good path): the install output printed without the mask filter -> red at `docker mask` and at the failed-guide leak check.
- mutation (DW-810, mask on the failure path): the compose logs tail printed without the mask -> red at `docker, failed install mask`.
- mutation (DW-810, FAIL count and exit): `finish` exits 0 after failures -> red at 4 rows (the failed guide, the failed install, the amd64 FAIL and the failed pull).
- mutation (DW-810, IPM wait): the `ready_limit=0` after a failed install removed -> the case waits its 600 s and the test did not finish (killed at 100 s, red by time; not a green run).
- mutation (DW-811, definition): `bare_cp()` renamed in `lib.sh` -> red at the definition pin and at the `bare_cp` run.
- Not counted: `outcome_line()` renamed in `lib.sh` made the ipm rehearsal poll for its 600 s, and the run was killed by hand before it finished; no verdict was read from it.
- Every mutated file was restored from a copy; `git status --short` listed only the QA files afterward.

Final runs (logs `$S/e30-15q-f-*.log`): `rehearsal-workflow.test.sh` rc 0 (33 PASS), `rehearsal.test.sh` rc 0 (33), `install-tier-cli.test.sh` rc 0 (159), `container-scripts.test.sh` rc 0 (50), `demo-outside-figures.test.sh` rc 0 (108), `addendum.test.sh` rc 0 (139), `rehearsal-case.test.sh` rc 0 (23), `demo-route-files.test.sh` rc 0, `ci/static-checks.sh` rc 0, `python3 ci/hermetic.py check` and `hermetic.test.sh` rc 0.

### Verification record (code review, pass 1)

Run from the worktree with `TMPDIR` and `OCD_STACK_ROOT` in the scratchpad (logs `$S/e30-cr3015-*`, runs `$S/e30-15cr-*`). One tree or stack at a time, named `e3015r`; never slot C or a newcomer stack. Local runs on an Apple M4 Max with the linux/arm64 images already on the machine: not a clean-machine test, and the pull seconds are not downloads.

- (once) `ci/release-tree.sh` into `e30-15cr-tree/e3015r`, and later a fresh `e30-15cr-tree2/e3015r`: rc 0, `release-check: ok`.
- (once, AC2, before the review's patches) `OCD_REHEARSAL_STEPS='0 1 2a health-view 3 soft-goods back-test' ... --rehearsal docker --down`: rc 0, every row PASS. The list was complete 99.2 s after the command started (got 5, want 5: DW-809's count on the workflow's list), the install took 118 s, the reset 12 s. The guide route passed with `OCD_SCREEN_KINDS=all`. `minus219_count` 0, `language_server_running` 0, `STEP language-server answered after 1 s (try 1, budget 150 s)`. The list was complete before the install command returned: review finding 1.
- (once, AC2, final code) the same on the fresh tree: rc 0, every row PASS. Install 101 s; the list complete 102.7 s after the command started, counted once the install had returned, within 300 s; reset 12 s; `weather_source` is the pin. The guide route passes with the feature filter. None of the three secrets of the tree's `.env` is in the log or the record (`grep -c -F -f`: 0 and 0). The tree's compose project is removed.
- (once, AC3, final code) `--rehearsal ipm --down` on the same tree: rc 0, every row PASS. `ipm_install_seconds` 46, `ipm_ready_seconds` 71 (`ipm_ready_reached` true); the list complete 0.2 s after IsReady() printed 1 (got 5, want 5); the four task checks match; `minus219_count` 0, `language_server_running` 1; the guide's not-run line; the bare stack removed. Its `features` equal the Docker record's.
- `TimeLogged` (note (s)): on this run the production log's item starts match the container log's UTC stamps (`ready` at 10:09:22Z, the restart's item starts at 10:09:22.84 to 10:09:22.906), so they share a zone (UTC). `item_starts` also holds the image's own records from 2026-10-01; pass 2 keeps only those between `first install begins` and `capture requested`.
- `docker compose ls -a | grep -E 'ocd-epic-30|readme-e3015'` prints nothing at the end.

Mutations (Rule 19). Each mutated file was restored from a copy (`cmp` equal):
- mutation (review finding 1, `--after`): the `--after` condition removed from `wait-list` → `rehearsal.test.sh` red at both `wait-list --after` rows.
- mutation (review finding 13): the compare made on the earlier poll's `got` → red at `wait-list, stale count`.
- mutation (review finding 12): lscpu's `Model name` matched without the indent → red at `runner: lscpu's indented Model name is not read`.
- mutation (one combined run on `rehearsal.sh`, five separate checks): the mask removed from the compose-logs tail, the two `target:` rows dropped, `present_before` inverted, the route spec's `OCD_SCREEN_KINDS`, `OCD_SCREEN_STACK` and `OCD_SCREEN_RESET_DIR` dropped, and `--after` dropped from the case → `rehearsal-case.test.sh` red at `docker, failed install mask`, `docker, targets and pin`, `docker, present_before`, `docker: the summary or the route spec's environment` and `docker, the list before the install returned` (0.0 s against an install of 2 s).
- correction (QA's "mutation (DW-810, mask on the failure path)"): before this review the stub's only secret log line also held "password", so that mutation stayed green (the verification-gap layer reran it: 23 PASS). It goes red now, with the stub's `key=<secret>` line (the combined run above).
- mutation (review finding 7): the 52773 replacement removed → red at `docker, the README block that names 52773`.
- mutation (review findings 4 and 8): the four `rows_of` calls and the `skipped` guard removed → red at `docker, changed rows`, `docker, no expected files` and `docker, skipped route spec`.
- mutation (review finding 2): `--from` removed from the IPM wait → red at `ipm record`.
- mutation (AC3): `ipm_down` skipped → red at `ipm, all well` (no `PASS rehearsal: the stack is removed`).
- mutation (review finding 9): the capacity step's `shell: bash` removed → the workflow test's mutant `the capacity step without shell: bash` goes red.
- note: QA's "IPM wait" mutation was stopped by hand before a verdict, so it is not a demonstrated red. The row asserts `took < 60`, and the mutant waits 600 s.

Final runs (logs `$S/e30-cr3015-f-*.log`, after the last patch): `rehearsal-workflow.test.sh` rc 0 (34 PASS), `rehearsal.test.sh` rc 0 (37), `rehearsal-case.test.sh` rc 0 (30), `install-tier-cli.test.sh` rc 0 (159), `container-scripts.test.sh` rc 0 (50), `demo-outside-figures.test.sh` rc 0 (108), `addendum.test.sh` rc 0 (139), `bash -n` and `python3 ci/hermetic.py check` pass, `cd web && npm run lint` rc 0. F-14: `ci/tests/python-unit.test.sh` rc 0 (2064 tests, no `FAIL:` or `ERROR:`), `ci/static-checks.sh` rc 0.

## Auto Run Result

Status: done
Blocking condition: none

**Summary:** Pass 1 of Story 30.15. A push-only workflow `.github/workflows/rehearsal.yml` (jobs `release-tree`, `install` on `ubuntu-24.04` and `ubuntu-24.04-arm`, `ipm`, `capacity`), the install-tier case `ci/install-tier.sh --rehearsal docker|ipm` (`ci/install-tier/rehearsal.sh`, reader `ci/rehearsal.py`), its tier 1 tests, the six bare-stack helpers moved to `lib.sh`, a `stack.ts` option for a README tree, and DW-792 (the RESULT line's cut from 1000 to 2000 characters, with its pin). The `[Rehearsal]` tasks and AC8 are untouched.

**Files changed:** `.github/workflows/rehearsal.yml` (new); `ci/install-tier/rehearsal.sh` (new case); `ci/rehearsal.py` (new reader and record); `ci/tests/rehearsal-workflow.test.sh`, `ci/tests/rehearsal.test.sh` (new); `ci/install-tier.sh` (flag and dispatch); `ci/install-tier/lib.sh`, `ci/install-tier/ipm.sh` (helpers moved); `ci/install-tier/stops.sh`, `docker/after-start.cos`, `src/OcuDocket/Ops/LanguageServer.cls`, `src/OcuDocket/Test/Ops/LanguageServerTest.cls`, `ci/tests/container-scripts.test.sh` (DW-792); `ci/tests/install-tier-cli.test.sh`; `web/browser/stack.ts`, `web/browser/guide-route-clean.spec.ts` (footprint extensions).

**Review:** 4 layers, 39 findings. Patches applied: skip path verdict, failure-path masks, IPM waits after a failed install, the double count and empty target row, the `release/steps` guard, the summary's verdict and table, `within` on an incomplete list, the workflow's `needs` and artifact pins, an unmarked-row test; AC2's mutation and the DW-792 stack run were done. Deferred: two items (no tier 1 host for `rehearsal.sh`; the helper move not run through `ipm.sh`'s own cases) and the pre-existing defect D-30.15-1. Rejected findings carry their reason in the triage log.

**Follow-up review recommended:** false.

**For the lead (read before pushing `rehearsal/epic30-1`):** D-30.15-1 (Design Notes (y)) makes the list wait end FAIL on both modes, so a hosted run gives no time to a complete list until `demo/expected-count.py` counts `short-today`. Needs planning change: addendum E-131 (cut at 1000) and `ci/tests/addendum.test.sh` need a row for 2000. Footprint extensions: `web/browser/guide-route-clean.spec.ts`. The local run was on an Apple M4: not a clean-machine test.

**Residual risks:** the Docker path after the review patches was read, not rerun end to end; the arm64 skip path has only the stub smoke of the implement stage; the `TimeLogged` zone is unread.
