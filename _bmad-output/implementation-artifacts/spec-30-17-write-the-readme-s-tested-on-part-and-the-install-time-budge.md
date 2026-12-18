---
title: 'Story 30.17: Write the README''s "tested on" part and the install-time budget from the hosted rehearsal'
type: 'chore'
created: '2026-12-16'
status: 'done'
baseline_revision: '99872dd8c5c21851c0b952b5e7ac52f2254e8cba'
baseline_commit: '99872dd8c5c21851c0b952b5e7ac52f2254e8cba'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-30-context.md'
  - '{project-root}/_bmad-output/implementation-artifacts/spec-30-15-rehearse-the-readme-install-on-a-clean-hosted-runner.md'
warnings: ['oversized']
deferred:
  - summary: >-
      The part says the rehearsal ran this README's install "word for word", while the records show a weather source pinned to an unreachable address and a step list set through OCD_REHEARSAL_STEPS.
    evidence: |-
      docs/rehearsal/49778391326/docker-ubuntu-24.04.json has weather_source https://weather-source.invalid; ci/install-tier/rehearsal.sh writes OCD_REHEARSAL_STEPS into the tree's release/steps and adds the weather pin through tree_env. The sentence is the lead's veto-window text, placed as given. What would settle it: the lead reads the sentence against rehearsal.sh and either keeps it or adds the weather pin and step list to it.
    location: >-
      docs/readme/41-tested-on.md:3
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** Story 30.15's hosted rehearsal (run 49778391326, `rehearsal/epic30-1` at cdfca656, 2026-12-16) produced records that exist only as a downloaded artifact, which expires in 30 days. The README has no "tested on" part. The install's bounded waits have never been set against measured times (A-11, DW-772, DW-791). The capacity job failed alone on its runner (DW-656), and the test does not print why the hold failed.

**Approach:**
- Commit the four small records unchanged under `docs/rehearsal/49778391326/`.
- Write `docs/readme/41-tested-on.md` from them only, with `ci/tests/tested-on.test.sh` pinning every figure, and put the install-time budget table in `docs/architecture.md`, pinned by the same test.
- Make `demo/capacity-test.py` print the hold command's own lines when the hold fails (red first), then run `capacity.test.sh busy` once locally, alone and uncapped, and write DW-656's verdict.
- Record the DW-781 reading, the DW-812 items and the SCO tracker #84 statement.

## Boundaries & Constraints

**Always:**
- Every figure in the part and the table comes from the committed records, under the rounding of Design Notes (c). Times are written as `N min S s` or `S s`, so `ci/readme.py` watches no number. No `expected` marker.
- The part states the rehearsal's records only. It may name both runners as places where the rehearsal ran. It never says x64 and arm64 are "tested" in the release sense. Story 30.5 adds the release run's sentence (Design Notes (a)).
- Apple Silicon is never called a clean-machine test.
- Public text follows common.md: US spelling; never "only", "first", "undo" or "every KPI"; no comparison; no other entry named. Each new sentence is a veto-window item, listed in Design Notes with its record field.
- The capacity run is ONE run of `bash demo/tests/capacity.test.sh busy`, alone, with NO Docker CPU or memory limit, on its own throwaway stack (`demo188b` under this lane's compose prefix), after `docker compose ls -a | grep ocd-epic-30` prints nothing. Run it only after the hold's lines print (tier 1 green).
- One throwaway stack at a time. Tear each one down before returning.

**Never:**
- Edit `README.md`, `install.sh`, `reset.sh`, `docker-compose.yml`, `.env.example`, `release/steps`, `ci.yml`, `rehearsal.yml`, any `OCUDOCKET_FRESH_AFTER` setting or a planning artifact.
- Start a hosted run, push or commit.
- Add a capacity claim to the README.
- Type a figure from memory or from this spec's summary without reading the record. The spec's numbers are checks, not sources.
- Quote the newcomer timings of 2026-12-16 (AI agents) as human times.
- Let the capacity verdict move Story 30.5's go. If one run does not find the cause, stop at the evidence.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Part equals the records | committed records, `41-tested-on.md` | `tested-on.test.sh` PASS. Each runner's image and version, CPU, vCPUs, memory, download size and time, install, complete list and reset times, and the IPM times are found as the records give them | A changed second, a dropped runner, or a figure the records do not give: FAIL naming it |
| IPM screen (DW-812) | `ipm.json`, `docker-ubuntu-24.04.json` | Their `features` lists are equal, and both records say `result: pass`, `fails: 0` | Unequal: FAIL naming the difference |
| Apple Silicon | any sentence that names Apple Silicon or a Mac | The sentence says the machine is not clean and is not listed as tested | A sentence that calls it tested or clean: FAIL |
| A release-run sentence | the part names a run id | Every run id the part names has a `docs/rehearsal/<id>/` folder with records | An id with no folder: FAIL. This is the hook for 30.5 |
| Budget table | `docs/architecture.md` "Install time" | The bound rows equal install.sh's terms (300, 600, 240, 1,200, 600, 120) and sum to install.sh's default wait (3060). Each measured cell equals the value computed from the records | A changed bound or measured value: FAIL |
| Hold fails | the hold command ends, or prints `FAIL ...`, with no `HELD <n>` | After `FAIL busy the hold command did not print HELD`: one `RESULT hold-line <text>` per stdout line of the hold (masked, the last 20 at most, each cut at 200 characters), then `RESULT hold-end exit=<code\|running> seconds=<waited> lines=<n>` | No secret is printed, and every address is masked |
| Hold succeeds | `HELD <n>` | No `RESULT hold-line`; output as today | — |

</intent-contract>

## Code Map

- Records (read-only source; the lead downloaded them): `<tmp>/claude-501/s/521833193175/scratchpad/e30-rehearsal-49778391326/` holds four files. Copy them byte for byte; their sha256 values:
  - `rehearsal-docker-ubuntu-24.04/docker-ubuntu-24.04.json` `59635fd458799de707edc2d67b9b08d213c9be6c57c1569f777388ea8a3a5ce1`
  - `rehearsal-docker-ubuntu-24.04-arm/docker-ubuntu-24.04-arm.json` `9a0151a85511059b0621a629f91fa41ec38b659fcc2c13ca095856866a9f037d`
  - `rehearsal-ipm/ipm.json` `6112e232dfca848a599ddde7e853b5b035842625b1f44564df280ad09a8a62c6`
  - `rehearsal-capacity/capacity.txt` `ba3154c3ff9ecb78fe067f613cc732c2684c53a4146dac64985baec764526246`
  - Skip `release-tree/release-tree.tar`. A scan for `/home`, `/Users`, `/tmp`, password and secret found no hit.
- Record fields: `runner` (ImageOS, ImageVersion, uname_m, cpu_model, vcpus, memory_bytes), `images[]` (pull_seconds, download_bytes), `install_seconds`, `decision_list_seconds`, `reset_seconds`, `budget` (first_install_begins, installed_capture_requested, ready, step_lines, item_starts), `features`, `fails`, `result`. IPM adds `ipm_install_seconds` and `ipm_ready_seconds`. Both count from the same `t0`, the start of the IPM blocks (`ci/install-tier/rehearsal.sh:339,360`).
- `ci/install-tier/rehearsal.sh:18-31` -- the field definitions. `install_seconds` is with the images present. `decision_list_seconds` counts from the command start, and the list counts as complete only after the install returned.
- `ci/readme.py:1-40` -- the figure rule: a number with 3 or more significant digits equal to a loaded figure, or a number of 100 or more within 1 of a figure, FAILs. A draft of the part (Design Notes) passed `ci/readme.py check` with every step on, in a scratch copy: 195 figures, 0 FAIL.
- `python/tests/test_readme_whole_entry.py:65` `EDITED_PARTS` -- add `41-tested-on.md` (Rule 2). `check_public` then holds its whole text to the catalogs' BRITISH and BANNED lists (`:418-426`). `docs/architecture.md` is already in that loop.
- `ci/static-checks.sh:137-140` -- the "tested on" ban covers `10-install.md` and `20-reset.md` only. 41 is outside it; do not change the check.
- `docs/readme/40-ipm.md`, `45-mcp.md` -- 41 sorts between them (C locale, `ci/release-tree.sh:45-50`). `20-reset.md:12` has "usable again within 60 seconds", the reset wording.
- `install.sh:14-21,57` -- the budget terms and `secs_of OCUDOCKET_INSTALL_WAIT 3060`; `fmt_time` (`:76-`) has the `2 min 5 s` form.
- `docs/architecture.md:93-99` -- "Design choices worth knowing". The new `## Install time` section goes right after it, before `## The MCP server (optional)`.
- `demo/capacity-test.py`:
  - `Hold` `:919-950`: stdout lines go to `self.lines`, and stderr goes to DEVNULL.
  - `measure_busy` `:959-1069`: the `did not print HELD` branch is at `:1000-1004` and returns before `units_back`, so units-back prints "no control".
  - `Out.line` `:359` masks addresses.
  - Docstring `:63-82`: add the two RESULT lines and keep the output promise.
- `demo/tests/capacity.test.sh:118-131,244-249` -- `show` passes only `RESULT|PASS|FAIL|failed=` lines. That is why the hold's lines are `RESULT` lines. The busy part runs the tool with `DEMO_CAPACITY_HOLD="bash demo/units.sh hold --fill 90"`.
- `demo/units.sh:174-269` -- the hold's lines: `HELD <n>`, `FAIL units ...` and `RELEASED`, already masked.
- `ci/tests/demo-capacity-test.test.sh:76-84,544-560` -- the fake hold, `hold.py`, and the busy rows. Add a hold mode that prints a `FAIL units ...` line with an address and exits 1, and one that prints nothing and exits 0.
- SCO #84 path: `src/OcuDocket/Flow/Reconcile.cls:464-520` `Recover`, then `src/OcuDocket/Product/Issues.cls`. `EndLeft` (`:173-215`) ends the waiting analysis with closeissue. `Reraise` (`:220-262`) runs SetStatus Open, then `Analyze` (`:73-76`, POST `runissueanalysis/<uid>` with `{}`), then reads back one more analysis. `Settled` (`:322`) admits completed, failed or terminated. `src/OcuDocket/Test/Flow/ReraiseTest.cls:359` asserts `AnalysisStatus(issue,1) = "terminated"` after a re-raise.

## Tasks & Acceptance

**Execution:**
- `docs/rehearsal/49778391326/` (new) -- copy the four files flat: `docker-ubuntu-24.04.json`, `docker-ubuntu-24.04-arm.json`, `ipm.json`, `capacity.txt`. `shasum -a 256` must equal the Code Map values. DW-812 (records before the artifact expires).
- `ci/tests/tested-on.test.sh` (new, tier 1, hermetic, standard tools and `python3 -I`; write it red first, before the part):
  - Recompute every expected string of the part and the table from the records, under Design Notes (c) and (d). Assert each is in the text.
  - Assert every number in the part is one the records give, besides the date, the run id and the image versions.
  - Assert every time in the part is written as `N min S s` or `S s` with S below 60. A seconds figure of 60 or more FAILs (it keeps `ci/readme.py` from watching a time).
  - Assert the IPM `features` equal the x64 Docker `features`, and `result`/`fails` are pass/0 in the three install records (DW-812).
  - Every run id named has a records folder.
  - No README part says Apple Silicon or a Mac is tested or clean. No part claims a capacity figure (`visitors`, `license unit`, `capacity`, `at once` with a number).
  - Public rules over 41: no `only`, `first` as in `check_public`, `undo`, `every KPI`, `TBD`, or `[AFTER|CHECK|OWNER`.
  - The part sorts between `40-ipm.md` and `45-mcp.md`.
  - The table's bound cells equal install.sh's terms, and their sum equals its default wait.
  - Mutants on copies, each red: a changed second, a bare "158 s", a dropped arm64 bullet, an extra figure, "Apple Silicon ... tested", unequal features, a records byte changed (the sha pin), a run id with no folder, a changed budget measurement, a changed bound.
- `docs/readme/41-tested-on.md` (new) -- `## Tested on`, the draft in Design Notes, checked figure by figure against the records.
- `python/tests/test_readme_whole_entry.py` -- add `"41-tested-on.md"` to `EDITED_PARTS`.
- `docs/architecture.md` -- add the section `## Install time` with the table of Design Notes (d): one row per bound, a measured column for x86_64 and one for aarch64, the total, and one sentence each for install.sh's whole wait against 3,060 s and the install tier's 300 s, and for the time before the installer.
- `ci/tests/demo-capacity-test.test.sh` -- add the rows first and show them red:
  - A hold that prints `FAIL units 3 holds were asked for and not all took a unit in time` with an address in a second line, then exits 1. Expect `FAIL busy the hold command did not print HELD`, `RESULT hold-line FAIL units 3 holds ...`, the address masked, `RESULT hold-end exit=1`, `failed=` counted as before, and no secret.
  - A hold that prints nothing and exits 0. Expect `RESULT hold-end exit=0 ... lines=0`.
- `demo/capacity-test.py`:
  - On the no-HELD branch, print the hold's lines and the end line as in the matrix, through `Out.line`.
  - Record the wait's seconds and the exit code: once stdout has closed, wait up to 5 s for it (`proc.wait`), else `running`.
  - Do not read stderr.
  - Update the docstring.
- The local capacity run (once; Verification), then the DW-656 verdict under Design Notes → "DW-656 verdict". It gives the four results: local with other stacks 1 fail (2026-12-12, d90c7f47); local alone 14/14; hosted alone 1/1 fail (run 49778391326, a 2-vCPU runner: busy, screen-when-full and units-back); the new local result with its `RESULT hold-*` lines when the hold failed.
  - If screen-when-full or units-back fails while the hold held, record `Needs orchestrator report: <check, evidence>` (a defect a demo visitor could hit).
  - If the hold itself failed, word the verdict as a known limit of the measurement, with the hold's lines.
- The re-raise read (once; Verification) -- record its result under SCO tracker #84 in Design Notes.

**Acceptance Criteria:**
- AC1: Given the downloaded artifact, when the records are committed, then the four files under `docs/rehearsal/49778391326/` have the sha256 values of the Code Map, and nothing else is added there.
- AC2: Given the committed records, when `tested-on.test.sh` runs, then every figure, runner image and CPU kind in `41-tested-on.md` equals the records under the stated rounding, the IPM features equal the x64 Docker features, Apple Silicon is not called tested, and each mutant goes red.
- AC3: Given `docs/architecture.md`, when `tested-on.test.sh` runs, then the Install time table's bounds sum to install.sh's 3060, each measured cell equals the records, and install.sh's whole wait is set against 3,060 s and 300 s.
- AC4: Given a hold that ends with no `HELD`, when `capacity-test.py busy` runs in tier 1, then its lines and its end appear as `RESULT hold-*` lines, masked, and the rows were red before the change.
- AC5 (integration, Rule 1): Given `demo/tests/capacity.test.sh busy` run once locally, alone and uncapped, when it ends, then its log carries the tool's `RESULT hold-*` lines if the hold failed (the consumer `show` passes them). DW-656's verdict states the four results, and any visitor-facing hold-path defect is listed as `Needs orchestrator report`.
- AC6: Given the README checks, when they run, then `ci/readme.py check`, `wording-readme.test.sh`, `readme.test.sh` and `test_readme_whole_entry` pass with the new part, and no README part makes a capacity claim.

### Review Findings

Code review 2026-12-16 (bmad-code-review, full tier: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, all on the session's model). 43 raw rows; 19 entries after grouping (high 1, medium 3, low 15); 10 rejected (appendix). Patched 17 (16 and the Rule 19 line), deferred 2 (DW-822 by-design, DW-823 wontfix-accepted); story status done. Each entry: severity, fix-risk, footprint, spec-status.

- [x] [Review][Patch] HIGH, fix-risk low (one sentence and its pin), in-story, clear: a false sentence in public `docs/architecture.md`. "Of the 158 s and 163 s, 32 s and 33 s passed before the installer began: container creation and the instance's start" reads a subtraction as a stamp. The 32 s / 33 s is `install_seconds` less (`ready` minus `first install begins`). `ready` is after-start's ready line (`docker/after-start.sh:56`), and `./install.sh` returns only after the healthcheck (5 s interval) and its own 5 s poll see the marker, and after the Superset wait. The span before the installer also holds the image build (`docker-compose.yml` `build: .`). Sources: blind-hunter, edge-case-hunter, acceptance-auditor and the reviewer. [docs/architecture.md:114, ci/tests/tested-on.test.sh:361]
- [x] [Review][Patch] MED, fix-risk low, in-story, clear (Rule 19): `show_hold`'s own masking is never observed. `Out.line` masks every line, so the masking checks pass with `show_hold`'s mask removed, and a cut-then-mask order (which leaves part of an address, such as `203.0`, unmasked) keeps every row green. Source: verification-gap. [demo/capacity-test.py:977, ci/tests/demo-capacity-test.test.sh:603]
- [x] [Review][Patch] MED, fix-risk low, in-story, clear (Rule 19): `RESULT hold-end seconds=` is never checked. Every hold mode answers at once, so a hard-coded `seconds=0` or a wait start moved below `answered.wait` stays green, and seconds is the field that tells a 180 s timeout from an early FAIL. Source: verification-gap. [demo/capacity-test.py:1028,1032]
- [x] [Review][Patch] LOW, fix-risk low, in-story, clear: "The install tier's limit for the decision list is 300 s" is pinned to install.sh's package-load term (`terms[0]`), not to the tier's own limit (`ci/install-tier/rehearsal.sh:248`, `decision_list_seconds 300`). Sources: edge-case-hunter, verification-gap, acceptance-auditor, blind-hunter. [ci/tests/tested-on.test.sh:359]
- [x] [Review][Patch] LOW, fix-risk low, in-story, clear: unpinned text in the Install time section: the run id and date in its opening sentence, and the numbers of row 2's label ("2 x 60 s each", install.sh's terms). Sources: acceptance-auditor, blind-hunter. [docs/architecture.md:100,104]
- [x] [Review][Patch] LOW, fix-risk low, in-story, clear: the DW-821 "word for word" rule has no mutant of its own. "word for word again" goes red through "the part lacks", and deleting the rule leaves every mutant red. Sources: verification-gap, edge-case-hunter, blind-hunter. [ci/tests/tested-on.test.sh:161-162,436]
- [x] [Review][Patch] LOW, fix-risk low, in-story, clear: rules with no mutant of their own, though the header says every rule runs against mutants: weather_source, steps_from, the IPM ready fields, result/fails, first, undo, every KPI, TBD, the heading, and seconds of 60 or more after minutes. Sources: verification-gap, edge-case-hunter. [ci/tests/tested-on.test.sh:133-164,232-264]
- [x] [Review][Patch] LOW, fix-risk low, in-story, clear: stale test text: "two differences" and "two settings that differ" (the part names three), and the `holdfail.py` comment leaves out the `running` mode. Sources: verification-gap, acceptance-auditor, blind-hunter. [ci/tests/tested-on.test.sh:15,162; ci/tests/demo-capacity-test.test.sh:88]
- [x] [Review][Patch] LOW, fix-risk low, in-story, clear: weak hold-end assertions. `"lines=2" in p.stdout` also matches lines=20-29 (and "lines=1" matches 10-19), and nothing asserts that hold-end comes after the hold-lines and before `FAIL screen-when-full no control`. Sources: edge-case-hunter, blind-hunter. [ci/tests/demo-capacity-test.test.sh:597-609]
- [x] [Review][Patch] LOW, fix-risk low, in-story, clear: the AC5 consumer pin greps `show()`'s text and finds any `  show "$out"` line. It never runs `show`, and it does not tie the busy case to `run_tool`. Sources: verification-gap, edge-case-hunter, blind-hunter. [ci/tests/demo-capacity-test.test.sh:996-998]
- [x] [Review][Patch] LOW, fix-risk low, in-story, clear: the Apple rule misses "MacBook", "macOS" and "Apple M4". Source: edge-case-hunter. [ci/tests/tested-on.test.sh:273]
- [x] [Review][Patch] LOW, fix-risk low, in-story, clear (Rule 14): the tool's docstring promises output that is "never a secret", while a hold-line now carries the hold command's own text, masked for addresses only. Source: blind-hunter. [demo/capacity-test.py:63-87]
- [x] [Review][Patch] LOW, fix-risk low, in-story, clear: the docstring says `lines=<n>` "counts every stdout line", while a hold that is still running is counted only as far as it has printed. Source: edge-case-hunter. [demo/capacity-test.py:556]
- [x] [Review][Patch] LOW, fix-risk low, in-story, clear: the `fail` row's "no GATE in the output" check cannot fail, because the fake hold never sees the gate password. The new print path makes `Hold`'s `env.pop("DEMO_GATE_PASSWORD")` the only guard. Source: acceptance-auditor. [ci/tests/demo-capacity-test.test.sh:599]
- [x] [Review][Patch] LOW, fix-risk low, in-story, clear: the IPM bullet's "`IsReady()` printed 1 after 2 min 30 s", right after "returned after 1 min 44 s", reads as 2 min 30 s after the return. Both count from the start of the IPM blocks (`ci/install-tier/rehearsal.sh:339,360`). Source: blind-hunter. [docs/readme/41-tested-on.md:7]
- [x] [Review][Patch] LOW, fix-risk low, in-story, clear: "the guide's steps 5 to 8 and its finish" uses the route spec's internal numbers, and they clash with the tour's own numbered steps (its step 5 is "The four task checks"). The route is "Approve, the decision log, the four task checks and the finish" (`web/browser/guide-route-clean.spec.ts:48`). Source: blind-hunter. [docs/readme/41-tested-on.md:9]
- [x] [Review][Defer] MED, fix-risk low, in-story, spec-bound: the `## Tested on` heading and "it is not listed here as tested" read the rehearsal's runners, arm64 included, as tested before Story 30.5's release run, and the rehearsed tree (cdfca656) is not the release tree. [docs/readme/41-tested-on.md:1,11] — deferred: by-design (DW-822). Decided in-stage (a); the Always rule lets the part name both runners as places the rehearsal ran; Story 30.5's block carries the release-run hook (run id with records folder). Sources: acceptance-auditor, blind-hunter.
- [x] [Review][Defer] LOW, fix-risk med, in-story, not a two-way door: no committed file names the tree the rehearsal ran (`rehearsal/epic30-1` at cdfca656), and nothing goes red when the README's install blocks move away from it. Checked today: install.sh, reset.sh, `10-install.md` and `20-reset.md`, the commands of `40-ipm.md` and `expected/` are unchanged since cdfca656. [docs/readme/41-tested-on.md:3] — deferred: wontfix-accepted (DW-823), reopen_if: a ci-run install, reset, ipm or api-next-expiring block or `expected/` differs from cdfca656 while the part names only run 49778391326. Source: blind-hunter.
- [x] [Review][Patch] LOW (Rule 19), closed in-pass: AC6's recorded mutation reaches `tested-on.test.sh` only. No mutation showed that adding `41-tested-on.md` to `EDITED_PARTS` works. Source: acceptance-auditor. [spec ## Verification]

Rejected:
- `low`, blind-hunter and edge-case-hunter: on units.sh's main failure path the hold waits for its background holds, so `exit=` reads `running` and a late `HELD` or `RELEASED` is not logged. The spec's Tasks set this behavior (wait up to 5 s, else `running`). The FAIL line and `seconds=` still say why: an early FAIL, or the 180 s timeout.
- `low`, verification-gap: a silent hold that reaches the 180 s timeout has no row. The branch is the same `show_hold` call; a row needs the 180 s made configurable (a new parameter) or 3 more minutes of tier 1.
- `low`, edge-case-hunter: the "first" rule catches only "the/a/is/was first". It is `check_public`'s own rule (`test_readme_whole_entry.py:399`), which the spec names, and `check_public` holds 41 through `EDITED_PARTS`.
- `low`, blind-hunter: "The installer's whole wait is 3,060 s" leaves out Superset's 300 s. install.sh's header defines the 3,060 s as the installer's own waits; Superset's wait is install.sh's, not the installer's.
- `low`, blind-hunter: "in its copy of the release tree" is the README's one use of "release tree". It is plain to a developer reader, and a rewording adds a veto item for no named harm.
- `low`, blind-hunter: the part never says whether the rehearsal's step list is the one the release ships. Design Notes (b) keeps the step list out of the public text.
- `low`, blind-hunter: the capacity rule is broader than the ruling ("at once" with any digit). The spec names the rule this way; a later dated capacity sentence changes the test with it.
- `low`, acceptance-auditor: the DW-656 verdict mixes units ("14/14" is the PASS lines of one alone run, the ledger's own wording; "a 2-vCPU runner" comes from `runs-on: ubuntu-24.04` and the sibling jobs' records). The fix edits the spec under review. The verdict's four results are sourced and its cause is labeled an inference.
- `low`, acceptance-auditor: the frontmatter `deferred:` item, the Auto Run Result's "Residual risks" and the implementation record still describe "word for word" as open. The fix edits the spec; QA fixed DW-821 in the working tree, for the lead's adjudication.
- `low`, acceptance-auditor: `capacity.txt` in the linked folder shows FAIL lines and "tr: write error: Broken pipe". AC1 commits the record byte for byte; it is honest, and the README makes no capacity claim.

Public text changed by the review (veto-window items, each read against its evidence):
- `docs/architecture.md`, Install time, last paragraph: "The other 32 s and 33 s fall outside the installer's stamps: before it began (the image build, the container's creation and the instance's start) and after it was ready, until `./install.sh` returned. The records do not separate the two." This replaces "Of the 158 s and 163 s, 32 s and 33 s passed before the installer began: container creation and the instance's start, which the records do not separate." Evidence: `install_seconds` less (`ready` minus `first_install_begins`) is 32 and 33; `docker/after-start.sh:56` stamps ready before `docker/healthcheck.sh` (5 s interval) and install.sh's 5 s poll see it; `docker-compose.yml` `build: .` builds the image inside `./install.sh`.
- `docs/readme/41-tested-on.md`, IPM bullet: "Counted from the start of the two IPM steps above, they returned after 1 min 44 s, and `IsReady()` printed 1 after 2 min 30 s, with the decision list complete." Evidence: `ci/install-tier/rehearsal.sh:339,360`, both from one `t0`.
- `docs/readme/41-tested-on.md`, paragraph 3: "the guide's route through Approve, the decision log and the four task checks to its finish passed" replaces "the guide's steps 5 to 8 and its finish passed". Evidence: the two Docker records' row "guide-route-clean.spec.ts passes"; `web/browser/guide-route-clean.spec.ts:48`, "the whole route: Approve, the decision log, the four task checks and the finish".
- `demo/capacity-test.py` docstring (not public text): the hold-line is the hold command's own text, masked for addresses only, so "no secret" rests on the hold command; `lines=` counts the lines read by then.

## Spec Change Log

## Review Triage Log

### 2026-12-16 — Review pass
- verdicts: 22 findings — high 0, medium 3, low 18, false 0, maybe-false 1
- findings:
  - `[medium]` `[patch]` blind: the "part out of place" mutant reached only the missing-file branch, not the ordering rule (verification-gap found the same) — a mutant now renames 45-mcp.md to 35-mcp.md and wants "does not sort between"; the rename-to-46 case stays as "a part missing".
  - `[low]` `[patch]` blind and edge: the Apple Silicon rule passed any sentence holding "not" — the rule now allows only the one pinned sentence for a sentence naming a Mac and tested or clean; mutant "Apple Silicon tested after a not" red.
  - `[low]` `[patch]` blind: `Hold.exit_code` docstring and the tool's help text did not state the 2 s plus 5 s wait — both reworded.
  - `[low]` `[reject]` blind: hold lines masked for addresses only, no secret scrub — the hold is demo/units.sh, whose lines (HELD, FAIL units, RELEASED) carry counts and masked addresses and no credential; a scrub adds a pattern list for no reachable case. Edge hunter's same finding is rejected the same way.
  - `[low]` `[reject]` blind: new rows leave gaps in assertions (failed count, order) — the `fail` row asserts them, the others pin their own claim; no named harm.
  - `[low]` `[reject]` blind: the Install time section leaves the conclusion to the reader — the section states the bounds' sum, the tier limit and the measured times side by side; more prose is a veto-window item with no spec basis.
  - `[low]` `[reject]` blind: the 7 s reset measured during design against the rehearsal's 15 s and 19 s — they are different measurements, each dated and labeled; not a contradiction.
  - `[low]` `[reject]` blind: no check that the tree still matches the run (install.sh changed after the rehearsal) — outside this story's intent (the part states the rehearsal's records); Story 30.5's release run supplies the current sentence.
  - `[medium]` `[patch]` edge: table row labels were empty strings in the check, so rows could be swapped or reworded — rows 2 to 7 now carry a label each; mutant "a swapped row label" red.
  - `[low]` `[reject]` edge: "first row" and "the first of OcuDocket's items" in architecture.md — an ordinal, not a claim of being first; check_public's rule is about priority claims.
  - `[low]` `[reject]` edge: the number allow-list admits small figures that the expected sentences hold (1, 2, 5, 8) — the fix needs positional matching for little gain; large figures and every time are pinned.
  - `[low]` `[reject]` edge: a spelled-out capacity claim ("forty visitors at once") — the README has no capacity sentence and the rule's grep targets digits as the spec states.
  - `[low]` `[reject]` edge: blank hold lines use slots and print a trailing space — the hold prints no blank line (units.sh); theoretical.
  - `[low]` `[reject]` edge: exit status of a lingering hold is lost (reported as running) — by design in the matrix (`exit=<code|running>`).
  - `[maybe-false]` `[defer]` edge: the part says the rehearsal ran "this README's install word for word", while the records show a weather pin to an unreachable address and the step list set through OCD_REHEARSAL_STEPS — the sentence is the lead's veto-window text; what would settle it: `ci/install-tier/rehearsal.sh` (tree_env weather pin and step list) read against the sentence by the lead. Deferred and reported to the lead.
  - `[low]` `[reject]` edge: the 300 s tier limit is read from install.sh's term, not from the tier's own setting — the test pins install.sh's header term as the spec says; no divergence exists today.
  - `[medium]` `[patch]` verification-gap: no test reached `exit=running` or the join/timeout branches of `Hold.exit_code` — a hold mode "running" (prints a FAIL line, then sleeps) and a row asserting `exit=running`, `lines=1` and the line; mutation below.
  - `[low]` `[reject]` verification-gap: AC5 is verified by a run in which the hold held (no hold-lines), and the `show` filter is not tested — the filter is the existing `^RESULT` pass, unchanged, and the spec names the one local run as AC5's check; a second run is forbidden.
  - `[low]` `[reject]` verification-gap: checks on the pinned records (result, fails, task rows) cannot fail alone — they are held by the sha pin by design.
  - `[low]` `[reject]` verification-gap: `seconds=` is not asserted — its value is wall time; the row asserts the prefix and the other fields.
  - `[low]` `[reject]` verification-gap: the extra-figure check is weak against a repeated small value — duplicate of the edge allow-list finding.
  - `[low]` `[patch]` verification-gap: tested-on.test.sh was mode 644 — made executable.
- intent-alignment audit: descriptive, no findings; its divergence notes (the part is a source part that Story 30.2 assembles; the tier-1 stub hold exercises the print path while the real hold held in the one local run; the verdict lives in the spec) are by the spec's design.

## Design Notes

**ADs:**
- AD-21: figures come from one place. Here the place is the records, and `expected/` is not touched.
- AD-22: the install tier is timed on x64 Linux.
- AD-23: `release/steps` is not edited, and the README is assembled from parts.
- AD-12 and AD-17: reset by restore, and the IPM install has no reset.
- AD-24: the busy page and the license hold.
- AD-7: the reconcile's re-raise.
- No AC contradicts an AD.

**Rule 1/2:**
- Consumes: the records of 30.15's run; `ci/rehearsal.py`'s field definitions; `capacity.test.sh` `show`.
- Consumed-by: Story 30.2 (it checks that the assembled README carries the tested-on part); Story 30.5 (the release run's sentence, through the run-id folder pin).
- Siblings extended: `EDITED_PARTS`, `demo-capacity-test.test.sh`'s fake hold, and `Out.line`.
- `tested-on.test.sh` is new: no existing test reads rehearsal records. It follows `wording-readme.test.sh`'s mutant-on-copies pattern.

**Ledger inbox (Rule 17):**
- DW-656: the capacity tasks, AC4 and AC5.
- DW-781: the reading below.
- DW-812: (1) the features pin (AC2); (2) the records committed (AC1); (3) DW-656's verdict (AC5); (4) "the rehearsal repeats what a failure affected": the install and IPM records have `fails: 0`, so nothing repeats. Capacity's failure is repeated by the one local run the Planner's ruling (option 1, no hosted rerun) allows.

**Decided in-stage:**
- (a) **arm64:** the part states the rehearsal's records now, as a rehearsal before release. The release-run sentence is left to Story 30.5.
  - Why not a placeholder: `ci/release-check.sh` checks build files, not README text, so refusing one needs a new rule there. A placeholder would also make every candidate tree that 30.2, 30.3 and 30.4 read carry unfinished text.
  - The run-id pin makes 30.5 commit its release run's records before it can add the sentence.
  - Needs planning change (lead): Story 30.5's block gets "add to `41-tested-on.md` the release run's id and its two green install jobs, with the run's records under `docs/rehearsal/<id>/`".
- (b) **The step list is not in the public text.** A reader cannot see "steps", and `release/steps` is 30.5's to set. The linked records carry the list.
- (c) **Rounding:**
  - Seconds are rounded half up to whole seconds and written in install.sh's `fmt_time` form.
  - Download size is the sum of the two images' `download_bytes`, and the download time is the sum of their `pull_seconds` (the case pulls them one after the other: confirm in `rehearsal.sh`). Both are in decimal GB to one decimal.
  - Memory is `memory_bytes` in decimal GB to one decimal.
  - On these records: x64 1.9 GB in 1 min 1 s; arm64 2.1 GB in 1 min 18 s; memory 8.2, 8.3 and 8.3 GB.
- (d) **The budget table** uses whole seconds. The container's stamps are whole UTC seconds, and `item_starts` share that zone (30.15 note (s)). Its spans:
  - A: `first_install_begins` to the earliest `ConfigItem 'OcuDocket ...' started` after it.
  - BCD: from that start to `installed_capture_requested`. It covers the item starts, the weather stop, the two commands and the listed wait. The STEP lines carry no stamp, so these rows share one measured cell, labeled so.
  - E: `installed_capture_requested` to `ready`.
  - Total: from begin to ready.
  - Before the installer: `install_seconds` less the total (container creation and the instance's start; the record does not split them).
  - The four item starts are logged within 0.1 s of each other.

  | Wait | Bound | x86_64 | aarch64 |
  |---|---|---|---|
  | The package load, with the language server's Ready inside it (Ready answered after 1 s) | 300 s | 87 s | 86 s |
  | Five item starts, 2 x 60 s each | 600 s | 28 s for these four rows together | 29 s together |
  | The weather item's stop | 240 s | (above) | (above) |
  | Two install-time commands | 1,200 s | (above) | (above) |
  | The wait until every candidate is listed | 600 s | (above) | (above) |
  | The capture restart | 120 s | 11 s | 15 s |
  | All the installer's waits | 3,060 s | 126 s | 130 s |

  `./install.sh` took 158 s and 163 s in all, against its 3,060 s and the install tier's 300 s. Of that, 32 s and 33 s passed before the installer began.
- (e) The records are stored flat, with their artifact file names.
- (f) `41-tested-on.md` joins `EDITED_PARTS` (spelling and banned words). The other public rules are in `tested-on.test.sh`.
- (g) **No capacity sentence is added:** no README part has one today (grep of `docs/readme/`), and the owner-approved snapshot has none. The ruling's "cite only the demo host's measured figures with their date" binds any later one.

**New public text (veto window; the draft of `41-tested-on.md`, every figure to be re-read from the records):**

> ## Tested on
>
> Before release, a rehearsal ran this README's install word for word on clean GitHub-hosted runners, on December 16, 2026 (run 49778391326). Its records are in [`docs/rehearsal/49778391326/`](docs/rehearsal/49778391326/).
>
> - **Linux on x86_64.** The runner image ubuntu24, version 20261129.29.1, with an Intel Xeon 6975P-C, 2 vCPUs and 8.2 GB of memory. Downloading the two images, 1.9 GB, took 1 min 1 s. With the images present, `./install.sh` took 2 min 38 s, and the decision list was complete 2 min 39 s after the command started. `./reset.sh` gave a usable screen again in 15 s.
> - **Linux on aarch64 (arm64).** The runner image ubuntu24-arm64, version 20261213.212.1, with a Neoverse-N2, 2 vCPUs and 8.3 GB of memory. Downloading the two images, 2.1 GB, took 1 min 18 s. With the images present, `./install.sh` took 2 min 43 s, and the decision list was complete 2 min 46 s after the command started. `./reset.sh` gave a usable screen again in 19 s.
> - **IPM, on x86_64.** A clean instance of the required image, on the runner image ubuntu24, version 20261129.29.1, with an AMD EPYC 7763, 2 vCPUs and 8.3 GB of memory. The two IPM steps above returned after 1 min 44 s, and `IsReady()` printed 1 after 2 min 30 s, with the decision list complete.
>
> On each runner the four task checks matched this README's figures. On the two Docker runners the guide's steps 5 to 8 and its finish passed, and the README's next-expiring lot command gave the lot that task check 2 gives.
>
> During development OcuDocket was also installed on a Mac with Apple Silicon. That Mac is not a clean machine, and it is not listed here as tested.

Evidence for each sentence:
- Runner, image and CPU: the `runner` fields.
- Sizes and download time: `images`.
- `install_seconds` 158/163, `decision_list_seconds` 159.2/165.7, `reset_seconds` 15/19.
- IPM: `ipm_install_seconds` 104, `ipm_ready_seconds` 150 (both from the start of the IPM blocks), and `decision_list` 0.4 s after IsReady.
- The task rows: "every row matches", in all three records.
- The guide and lot rows: the two Docker records.
- Apple Silicon: the 30.15 local runs on an Apple M4, which 30.15 records as not a clean-machine test.

The architecture section's sentences and the table are veto items too.

**DW-781 reading:** `minus219_count` is 0 in all three records. `language_server_running` is 0 on x64 and arm64 after the install, and 1 on IPM. Each record has `STEP language-server answered after 1 s (try 1, budget 150 s)`. No -219 appeared on three clean hosted installs. The cause stays unknown and was not reproduced. Proposed disposition (for the lead): `wontfix-accepted reopen_if=a rehearsal record with minus219_count > 0, or a named -219 stop on any run`.

**Readings for entries not ours:**
- DW-791 (wontfix-accepted, reopen if Ready > 100 s): Ready answered after 1 s on all three runs, so it is not reopened.
- DW-772 (owner 30-3): the four item starts fell within 0.1 s of each other, with no lock contention seen. That is one sample on a first install, not the worst of N. Note it for 30.3.

**SCO tracker #84 (Planner note `epic-30-sco-tracker-84`):** #84 is about a runissueanalysis on an issue whose analysis already completed: the product marks that analysis failed.
- Our re-raise runs only after `EndLeft`. EndLeft ends the analysis that the product's close left waiting (closeissue), so that analysis ends as `terminated`, never `completed`.
- Then `Reraise` calls runissueanalysis, which adds a new analysis. ReraiseTest asserts that the issue has two analyses, that analysis 1 reads `terminated` (`ReraiseTest.cls:359`), and that the new one waits on its task.
- So on the path that runs, no earlier analysis is left `failed`. The decision log reads OcuDocket's own records, not the product's analysis status.
- Residual (inference): `Settled` also admits a `completed` latest analysis. An open record whose analysis completed with no press is not reached on the normal path, because the analysis waits on its workflow task until a press. If it were reached, #84 could mark that analysis failed on the product's own issue screens.
- This is read from the code. The one-method run in Verification confirms the `terminated` reading on a stack. A `failed` reading there becomes `Needs orchestrator report`.
- #83 (we send `{}`), #87 and #88 do not apply.

**Defects from the records:** the three install records have no FAIL row. `capacity.txt` has FAIL busy, screen-when-full and units-back: DW-656, owned here.

**Footprint extensions (nothing held):**
- New: `docs/rehearsal/49778391326/`, `docs/readme/41-tested-on.md`, `ci/tests/tested-on.test.sh`.
- Changed: `docs/architecture.md`, `demo/capacity-test.py`, `ci/tests/demo-capacity-test.test.sh`, `python/tests/test_readme_whole_entry.py`.

**Implementation record (implement pass, 2026-12-16):**
- Records committed flat under `docs/rehearsal/49778391326/`; the four sha256 values equal the Code Map's. `ci/tests/tested-on.test.sh` pins them, recomputes every figure of the part and the table from the records and holds 16 mutants (each red).
- New public text beyond the draft in this section, each a veto-window item: (1) architecture.md "Install time" opens with a paragraph that names the run, its date and records folder, says times are whole seconds from the records' stamps, that the first row runs from the install's start to the first of OcuDocket's items starting, and that one measured cell covers rows two to five because the step lines carry no stamp (evidence: `budget` fields, Design Notes (d)); (2) the sentence after the table: `./install.sh` took 158 s on x86_64 and 163 s on aarch64 with the images present (`install_seconds`); the installer's whole wait is 3,060 s (install.sh); the install tier's limit for the decision list is 300 s (install.sh header, rehearsal row "within 300 s") and the list was complete 159 s and 166 s after the command started (`decision_list_seconds`); 32 s and 33 s passed before the installer began (`install_seconds` less the total), "container creation and the instance's start, which the records do not separate"; "This is one run on each runner, not the longest of many." (DW-772 note). `41-tested-on.md` is the draft above word for word, every figure re-read from the records by the test.
- Decided in-stage: the part's draft says "The two IPM steps above"; kept as drafted. Test numbers rule: a number of the part must be one the records give, after stripping the date, run id, image versions, identifiers such as `ubuntu24` and `x86_64`, the CPU names, and the phrases "steps 5 to 8", "task check 2" and "printed 1".
- `demo/capacity-test.py`: `show_hold` prints, after `FAIL busy the hold command did not print HELD`, one `RESULT hold-line` per line of the hold's stdout (masked first, then cut at 200 characters, the last 20 at most) and `RESULT hold-end exit=<code|running> seconds=<waited> lines=<all stdout lines>`. `exit` is read once stdout has closed (`Hold.exit_code`: up to 2 s for the reader to finish, then `proc.wait(5)`), else `running`. stderr is not read. The `failed=` count and the `units-back no control` line are as before.
- Footprint extensions: none beyond the spec's lists.
- Needs planning change (lead), from (a): Story 30.5's block gets "add to `41-tested-on.md` the release run's id and its two green install jobs, with the run's records under `docs/rehearsal/<id>/`".

**DW-656 verdict (2026-12-16):** the hold-path failure is a known limit of the hosted measurement, not reproduced and not a visitor-facing defect found. The four results:
- Local, with other stacks up (2026-12-12, d90c7f47): 1 fail.
- Local, alone: 14/14.
- Hosted, alone (run 49778391326, a 2-vCPU runner): 1/1 fail. `capacity.txt` shows `FAIL busy the hold command did not print HELD`, then `no control` for screen-when-full and units-back. No hold line was printed then, so the cause of the hold's failure there is unknown (the hold command gave no line the log kept).
- New, local, alone and uncapped (this pass; one run, `bash demo/tests/capacity.test.sh busy`, rc 0, log `e30-17-capacity.log`): PASS. `RESULT baseline units=1 settled=yes`; `RESULT busy units=8 enforced=8 home=503/busy viewer=503/busy svg=503/busy script=200/- image=200/- broker=404/refused`; `RESULT busy-end units_before=1 units_after=1 released=yes`; `PASS busy 2`, `PASS screen-when-full 3`, `PASS units-back 1`, `failed=0`. The hold held, so there is no `RESULT hold-line` or `RESULT hold-end` line (zero such lines in the log), and the run shows no defect a demo visitor could hit on the hold path.
- Reading: with the hold held, all three checks pass uncapped on this machine. The hosted failure was the hold not printing `HELD` on a 2-vCPU runner within the tool's wait (inference: the hold's own unit takes need more time or CPU than that runner gave). The next run that fails will carry the hold's lines and its exit state as `RESULT hold-line` and `RESULT hold-end`. No Docker CPU or memory limit was set, so this run does not test the hold on a 2-vCPU box. Story 30.5's go does not depend on it.

**SCO tracker #84 reading (2026-12-16):** confirmed on a throwaway stack (`e3017`, torn down). `OcuDocket.Test.Flow.ReraiseTest` `TestTheProductsCloseOfAListedDecisionIsRaisedAgainByTheNextReconcile` passed (All PASSED, 11.5 s), including `the first analysis is terminated`, `the issue has two analyses`, and `the left analysis is ended: one analysis is uncompleted, the new one`. So on the path that runs, the earlier analysis is `terminated`, never `failed` and never `completed`: no `failed` reading, so no `Needs orchestrator report` for #84. The residual in the reading above (a `completed` latest analysis reached by `Settled`) stays an inference.

## Verification

Throwaway environment: `S=<tmp>/claude-501/s/521833193175/scratchpad; export TMPDIR=$S OCD_STACK_ROOT=$S`. Files start with `e30-17`. One command per foreground call, with `timeout: 600000`. If the harness moves a run to the background, wait for its notification. No Docker CPU or memory limit anywhere. Never slot C, and never another lane's or a newcomer's stack.

Shared surfaces: the README parts list (41 joins it: 30.2's check and `readme.test.sh`'s whole-README run); `EDITED_PARTS`; `capacity-test.py`'s busy output (two new RESULT kinds). Every test added or changed passes on a fresh environment, in either order.

**Commands:**
- (loop) `bash ci/tests/tested-on.test.sh > $S/e30-17-to.log 2>&1; echo rc=$?` -- red first: missing records and part. Expected: rc 0, every mutant red.
- (loop) `python3 ci/readme.py check > $S/e30-17-readme.log 2>&1; echo rc=$?` -- rc 0.
- (loop) `bash ci/tests/wording-readme.test.sh > $S/e30-17-wr.log 2>&1; echo rc=$?` -- rc 0.
- (loop) `bash ci/tests/readme.test.sh > $S/e30-17-rt.log 2>&1; echo rc=$?` -- rc 0 (it includes the whole README with every step on).
- (loop) `bash ci/tests/demo-capacity-test.test.sh > $S/e30-17-cap1.log 2>&1; echo rc=$?` -- red first on the new hold rows. Expected: rc 0.
- (once) `docker compose ls -a | grep ocd-epic-30` prints nothing; then `bash demo/tests/capacity.test.sh busy > $S/e30-17-capacity.log 2>&1; echo rc=$?`. Alone, uncapped. Record the PASS/FAIL and RESULT lines in the verdict.
- (once, after the capacity stack is gone) the re-raise read:
  - `bash ci/stack.sh up --name e3017 > $S/e30-17-up.log 2>&1`.
  - Then `bash ci/stack.sh session --name e3017 SC` with these lines: `Do ##class(%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")`, `Set ^UnitTestRoot="/tmp/ocd-unit"`, `Do ##class(%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","OcuDocket.Test.Flow.ReraiseTest","/nodelete","TestTheProductsCloseOfAListedDecisionIsRaisedAgainByTheNextReconcile")`.
  - Expected: the method passes, including "the first analysis is terminated".
  - Then `bash ci/stack.sh down --name e3017`.
- (once) `bash ci/tests/python-unit.test.sh > $S/e30-17-pyunit.log 2>&1`, then grep `FAIL:`/`ERROR:`. Expected: none.
- (once) `bash ci/static-checks.sh > $S/e30-17-static.log 2>&1; echo rc=$?` -- rc 0.
- (once, at the end) `docker compose ls -a | grep ocd-epic-30` -- nothing.

Mutations (Rule 19), one per AC:
- AC1: one byte of a copied record changed. `tested-on.test.sh` goes red at the sha pin.
- AC2: "2 min 38 s" changed to "2 min 37 s" in the part. Red.
- AC3: the capture restart's measured cell changed from 11 to 12. Red.
- AC4: the hold-line print removed. The new `demo-capacity-test.test.sh` rows go red.
- AC5: integration. The one local run is its check, and the `RESULT` filter of `show` is unchanged.
- AC6: an unmarked "158 s" put in the part. `tested-on.test.sh` goes red on the minutes-and-seconds rule.

Restore every mutated file from a copy (`cp`), and confirm with `git status --short`.

**Implement-pass results (loop lines and Rule 19):**
- red-first: `bash ci/tests/tested-on.test.sh` before the records and the part existed: rc 1 (records, part and Install time section missing; every mutant FAIL "found nothing"). After: rc 0, 17 PASS lines, `failed=0`.
- red-first: `bash ci/tests/demo-capacity-test.test.sh` with the three new hold rows before the print existed: FAIL on the `fail`, `none` and `long` rows (the `HELD` row passed), then rc 0 with the print and 131 PASS, no FAIL.
- `python3 ci/readme.py check` rc 0 (0 FAIL); `bash ci/tests/wording-readme.test.sh` rc 0; `bash ci/tests/readme.test.sh` rc 0; `test_readme_whole_entry` 16 tests OK.
- mutation: one byte of a copied record changed (`"vcpus": 2` to 3) -> tested-on.test.sh "a records byte changed" red at the sha pin (AC1).
- mutation: "2 min 38 s" changed to "2 min 37 s" in the part -> tested-on.test.sh "a changed second" red (AC2); also a dropped arm64 bullet, an extra figure (42), "That Mac is tested.", unequal IPM features, a run id with no folder, a capacity claim and an "only" each red.
- mutation: the capture restart's measured cell 11 s changed to 12 s -> tested-on.test.sh "a changed budget measurement" red; a bound 120 s to 130 s and install.sh's default 3060 to 3061 each red (AC3).
- mutation: the `RESULT hold-line` print removed from `show_hold` -> demo-capacity-test.test.sh rows "a hold that ends with FAIL and no HELD ..." and "a hold of 30 long lines ..." went red; the "prints nothing" row stays green, as it has no lines to print (AC4). File restored from a copy.
- mutation: "2 min 38 s" replaced by an unmarked "158 s" in the part -> tested-on.test.sh "a bare 158 s" red on the minutes-and-seconds rule (AC6).
- red-first and mutation (review patches): a hold that prints a FAIL line and keeps running (new mode `running`) has its own row. mutation: `Hold.exit_code` made to return "0" when the reader is alive -> demo-capacity-test.test.sh row "a hold that prints FAIL and is still running ..." red (AC4); file restored from a copy. Also: the `mutant a part out of place` (45-mcp.md renamed to 35-mcp.md), `a part missing`, `Apple Silicon tested after a not` and `a swapped row label` mutants in tested-on.test.sh are red; after the patches tested-on.test.sh rc 0 (failed=0), demo-capacity-test.test.sh rc 0 (132 PASS).
- AC5: the one local run passed (verdict above); the `show` filter of capacity.test.sh is unchanged.
- (once) lines, run by the spawning agent after the last patch: `capacity.test.sh busy` rc 0 (PASS, failed=0); the re-raise read All PASSED; `python-unit.test.sh` rc 0 (2067 tests, no FAIL/ERROR); `static-checks.sh` rc 0; `docker compose ls -a | grep ocd-epic-30` empty.

### QA pass (Story 30.17)

Tests (QA):
- `ci/tests/tested-on.test.sh` (extended): the part's two opening sentences, the pins of DW-821 (the records' `weather_source` is an `.invalid` address, the records' `steps_from` names `OCD_REHEARSAL_STEPS`, `ci/bare-compose.yml` and `ci/install-tier/lib.sh` write the pins), "word for word" refused, and four new mutants (23 PASS, failed=0).
- `ci/tests/demo-capacity-test.test.sh` (extended): one pin that `capacity.test.sh`'s `show` passes the RESULT lines of the tool's run (AC5's consumer).

- red-first (DW-821): the new expected sentences and pins against the old wording: `tested-on.test.sh` FAIL "the part says the install ran word for word" and "the part lacks: a rehearsal ran this README's install commands as written ..."; green after the part's rewrite.
- mutation: "install commands as written" put back to "install word for word" in the part -> tested-on.test.sh red on both rows (DW-821). File restored from a copy.
- mutation: one byte of `capacity.txt` (`failed=3` to `failed=2`) -> tested-on.test.sh red at the sha pin "the record capacity.txt differs from the artifact" (AC5's committed log). File restored from a copy.
- mutation: `RESULT` removed from `show`'s filter in `demo/tests/capacity.test.sh` -> the new demo-capacity-test.test.sh pin red (run as the extracted condition against the mutated file; the full test needs 10 minutes). File restored from a copy; `git status --short` as before.

### Code review pass (Story 30.17)

- red-first: `tested-on.test.sh` with the review's expected sentences, before the text changed: rc 1. It failed on the IPM bullet, the guide sentence, the Install time sentence about the 32 s and 33 s, and "says the time outside the installer's stamps all passed before it began". After the text changed: rc 0, 40 PASS (the tree and 39 mutants, each red).
- mutation (AC3, the review's HIGH): the old sentence "Of the 158 s and 163 s, 32 s and 33 s passed before the installer began: ..." put back in `docs/architecture.md` -> tested-on.test.sh mutant "the outside time said to pass before the installer" red ("all passed before it began"). Also red: "a changed tier limit" (`ci/install-tier/rehearsal.sh` 300 to 360), "a changed run date", "a row 2 label off install.sh", "word for word added", "a first", "an undo", "an every KPI", "a TBD", "a changed heading", "60 s after the minutes", "a MacBook tested", "a real weather source", "a step list from the tree", "IPM ready not reached" and "a record that failed".
- mutation (AC4): three changes to `demo/capacity-test.py` in one run, each aimed at its own row: `show_hold` cuts before it masks, `seconds=0` is hard-coded, and `Hold` keeps `DEMO_GATE_PASSWORD` in the hold's environment. demo-capacity-test.test.sh went rc 1. The `long` row was red (it printed `...203.0.1`), the `fail` row red (`seconds=0`), the `running` row red (`env gate=` with the gate value), and "no output of any case holds the gate password" red. The file was restored from a copy (cmp identical).
- mutation (AC5, the consumer pin, now run): `show` run from a copy of `capacity.test.sh` whose filter drops `RESULT` -> the pin red; the busy case changed to call the tool without `run_tool` -> the pin red. Both on scratch copies; the repository file was untouched.
- mutation (AC6): "colour" put into `41-tested-on.md` -> `test_readme_whole_entry` `test_e_the_public_text_rules_hold` red ("41-tested-on.md: British spelling: colour"). File restored from a copy (cmp identical); 16 tests OK.
- The first `static-checks.sh` after the patches was rc 1, from the review's own patches: a mutant named the real weather host (`ci/hermetic.py` rule (c)), and `demo-capacity-test.test.sh` was 1,024 lines, over the 1,000-line limit for scripts under `ci/`. The mutant now uses `https://weather.example.com`. The review's rows, fixture and pin were repacked into fewer, longer lines (999 lines) with the same assertions; the AC4 mutation run above used the unpacked form.
- Gates after the last patch: `tested-on.test.sh` rc 0 (40 PASS, failed=0); `demo-capacity-test.test.sh` rc 0 (133 PASS, 0 FAIL); `python3 ci/readme.py check` rc 0 (0 FAIL); `wording-readme.test.sh` rc 0 (86 PASS); `readme.test.sh` rc 0 (64 PASS); `python-unit.test.sh` rc 0 (2,067 tests, no FAIL or ERROR); `static-checks.sh` rc 0 (45 PASS). No stack was started; `docker compose ls -a | grep ocd-epic-30` is empty.

## Decisions (QA)

- DW-821 fixed in-story. Veto-window text, `docs/readme/41-tested-on.md`, paragraph 1 (the old "this README's install word for word" is gone). New sentences: "a rehearsal ran this README's install commands as written on clean GitHub-hosted runners" and "Three settings differed from a reader's run: `.env` named the Docker Compose project, the live weather feed was pointed at an address that does not exist, so no call reached the US National Weather Service, and the rehearsal set the list of steps that `release/steps` holds in its copy of the release tree."
  - Evidence: the three records' `steps_from` ("OCD_REHEARSAL_STEPS, written into the tree's release/steps") and `ci/install-tier/rehearsal.sh` (`rehearsal_steps`, which writes the list into the unpacked tree's own `release/steps`); the two Docker records' `weather_source` (`https://weather-source.invalid`, written by `tree_env` in `ci/install-tier/lib.sh` when `.env` has no weather line) and, for the IPM run, `ci/bare-compose.yml` (`OCUDOCKET_WEATHER_SOURCE: https://weather-source.invalid`); `tree_env` also appends `COMPOSE_PROJECT_NAME=readme-...` to the tree's `.env`. The README's install blocks (`install`, `reset`, `ipm-manager`, `ipm-package`, `api-next-expiring`) are the ones `rehearsal.sh` runs through `run_block` and `block`, as written. The step list itself stays out of the public text (Design Notes (b)); `docs/readme/12-second-dataset.md` already names `release/steps`.
- The other sentences of the part were read against the records and `rehearsal.sh`: every claim holds (images were not on the machine before the pull: `present_before` false in all three records; the guide route and the next-expiring lot belong to the two Docker runs only, as the part says; the IPM run's decision list is counted from `IsReady()` printing 1). No further wording change.
- Gap found and closed: nothing hermetic pinned `capacity.test.sh`'s `show` (AC5's consumer); one pin added to demo-capacity-test.test.sh.
- mutations_demonstrated=3 (QA), on top of the implement stage's six.

## Auto Run Result

Status: done
Blocking condition: none

Summary: the four rehearsal records are committed under `docs/rehearsal/49778391326/`; `docs/readme/41-tested-on.md` states the rehearsal's records; `docs/architecture.md` has the "Install time" table; `ci/tests/tested-on.test.sh` pins them with mutants; `demo/capacity-test.py` prints the hold's own lines when the hold fails; the DW-656 verdict and the #84 reading are written above.

Files changed:
- `docs/rehearsal/49778391326/` (new): the four records, byte for byte.
- `docs/readme/41-tested-on.md` (new): the "Tested on" part.
- `docs/architecture.md`: the "Install time" section.
- `ci/tests/tested-on.test.sh` (new): the figure, table, record and public-text pins with 19 mutants.
- `python/tests/test_readme_whole_entry.py`: `41-tested-on.md` in `EDITED_PARTS`.
- `demo/capacity-test.py`: `show_hold` and `Hold.exit_code`, docstring.
- `ci/tests/demo-capacity-test.test.sh`: five hold rows.

Review: 22 findings: patches applied 6 (3 medium, 3 low), deferred 1 (the "word for word" claim against the weather pin and step list, for the lead), 15 rejected with their reasons in the triage log. Follow-up review recommended: false (no high; three medium patched, each verified by a mutant).

Verification: tested-on.test.sh rc 0; ci/readme.py check, wording-readme.test.sh and readme.test.sh rc 0; demo-capacity-test.test.sh rc 0 (132 PASS); the one local `capacity.test.sh busy` rc 0 (PASS, failed=0); the re-raise read All PASSED; python-unit.test.sh and static-checks.sh rc 0 (final results recorded at finalize); no ocd-epic-30 stack remains.

Residual risks: the hosted hold failure is not reproduced (the verdict states it as a known limit); the "word for word" sentence is deferred for the lead; Story 30.5's block needs the planning change in Design Notes (a).
