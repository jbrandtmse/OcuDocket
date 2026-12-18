---
title: 'Story 1.15: The status call is complete, every test tier runs, and the signature test pins the seams'
type: 'feature'
created: '2026-12-02'
status: 'done'
baseline_revision: '3e8e6d785530e0100d5f4d00dca5cca440ed5f0a'
baseline_commit: '3e8e6d785530e0100d5f4d00dca5cca440ed5f0a'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized, multiple-goals]
deferred:
  - summary: >-
      Sixteen of the 31 seams have no per-seam mutant in ci/tests/signature.test.sh.
    evidence: |-
      signature.test.sh has mutants for 15 seam groups; declaration, error, ready, context, data-api, cube-build, subclasses, steps, state-version, state, press-records, service-account, demo-setting, after-install, dataset and scans share the generic selectors the other mutants exercise.
    location: >-
      ci/tests/signature.test.sh
    severity: medium
---

<intent-contract>

## Intent

**Problem:** The skeleton's seams have no signature test, so a renamed seam breaks later lanes silently. Only the README install checks the status call, and it checks key names, not the contract's types, nulls and patterns. The in-instance tests run only inside the install tier, which runs only on `main`. CI has no tier 2, tier 3 or `mcp/` job. The install job runs about 15 minutes, past the foreground cap. Some skeleton Confirm items have no result in the addendum. DW-57: no run fails a first demo install after the shared account exists, so that cleanup is pinned only by source text.

**Approach:** Add the following:
- a static signature check, `ci/signature.py`, that compares the seams' current signatures with a committed list, `ci/seams.txt`, and fails naming the seam;
- a standard-library contract validator, `ci/contract.py validate`, which a tier 2 HTTP test uses to read the status call, with every field moved off its default and compared with its seam;
- one tier runner, `ci/tier.sh 2|3`, which finds tests by folder convention on a `ci/stack.sh` stack;
- a path gate, so tier 2 runs on every change to instance code;
- a tier 3 job on merge, and an `mcp/` test runner in the static job;
- the install job split into jobs that each fit the cap;
- a second `--demo` stack that fails a first install after `EnsureShared` (DW-57);
- the addendum's skeleton Confirm results, and the job times for the Contest Planner.

## Boundaries & Constraints

**Always:**
- Each tier finds its tests by folder convention. A later epic adds a test and edits no CI job.
  - Tier 2 is every class named `OcuDocket.Test.*` and ending in `Test`, outside `OcuDocket.Test.Tier3.`, plus every `ci/tier2/*.test.sh`.
  - Tier 3 is every class named `OcuDocket.Test.Tier3.*` and ending in `Test`, plus every `ci/tier3/*.test.sh`.
  - The MCP tests are every `mcp/**/*.test.mjs` outside `node_modules`.
- The tiers and their triggers:
  - Tier 1 and the static checks, the signature check included, run on every push and pull request to `main`.
  - Tier 2 runs on every such change that touches instance code. An unknown base counts as touched.
  - Tier 3, the browser specs (inside the README install run) and every install-tier run go on merge: push to `main` and `workflow_dispatch`, never `pull_request`.
- Every test instance is a `ci/stack.sh` stack. The runner, or the script that started it, always takes it down. Nothing runs on slot A except loading and compiling a changed class.
- The tier 2 status test reads `GET /ocudocket/api/v1/status` over HTTP.
  - Its answer validates against `contract/status.json`'s 200 schema, `common.json` references resolved.
  - Each field equals its seam, read in an SC session on the same stack: `StateVersion.Current()`, `SavedCopy.CapturedAt()`/`ResetNumber()`/`RestoredAt()`, `State.StartsFreshAt(Config.Demo(), FreshAfter(), FreshCap())`, `State.ChangesStopped()`, `Clock.Now()` and `Area.Prefixes()` ∪ `Bridge.Features()`.
  - The test reads the call twice. First on a just-restored stack. Then again after every field has moved off its default: a change counted, the demo flag on with a press counted, changes stopped, `^OcuDocket.Clock("testOffset")` set to 400 days, and a test-only area made at run time.
- The validator uses the standard library only. A keyword it does not know is a FAIL, never skipped. `description`, `summary`, `title`, `examples` and `x-*` are annotations.
- The signature check:
  - It runs inside `ci/static-checks.sh` and needs no instance.
  - Each FAIL line names the seam and the file, with the expected and the found line.
  - A seam that the checker's own table lists, but whose files have no line in `ci/seams.txt`, is a FAIL.
  - A deliberate seam change edits `ci/seams.txt` in a contract story.
- Every test added or changed creates and removes what it asserts on. Test-only classes, plug-ins, areas, declarations and MCP tests are written at run time into a tree copy, a temp root or the stack, and none is committed.
- Every committed text is public:
  - US spelling;
  - no other contest entry;
  - no InterSystems source;
  - no generated password;
  - nothing about why the demo's security settings exist.

**Never:**
- No edit to `README.md`, `release/steps`, `install.sh`, `docker/after-start.*`, `module.xml` or `contract/*.json`.
- No change to a shipped class's behavior. The status call's fields are final (AD-14).
- No new dependency, npm package, GitHub Action or secret.
- No AI model or key in CI. The `package-files.test.sh` pins at L270-271 keep covering the whole workflow.
- No edit to `ARCHITECTURE-SPINE.md`. Spine items go to the lead (Design Notes).
- No change to `OcuDocket_User` (U-9: exactly `OcuDocket_Api:U,%Ens_Portal:U`).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Status, restored | tier 2 stack just after `ci/stack.sh restore` | validates; `restoredAt`, `capturedAt` strings equal to the seams; `startsFreshAt` null; `changesStopped` false; `stateVersion` = `<rn>-0` = `Current()`; `features` = the seam union | first differing field named, with both values |
| Status, moved | `State.Moved()`; `^OcuDocket.Config("demo")=1`, `freshAfter` 5, `freshCap` 30, `Counted(<instant>)`; `StopChanges()`; `testOffset` = 34560000 s; test-only area `OcuDocket.Test.Api.ZzStatusArea` (prefix `zz-status`, made with `Test/Core/ClassFixture`) | validates (the non-null `oneOf` branches); `stateVersion` `<rn>-1`; `startsFreshAt` = the seam's instant; `changesStopped` true; `serverTime` between the session's two `Clock.Now()` reads around the call (both offset, so 400 days ahead of the host clock); `features` holds `zz-status` and equals the union | the class is removed, `testOffset` killed and the stack restored, also on failure |
| Validator refuses | answer with an extra field, a missing field, a wrong type, a time without `Z`, null where not allowed | FAIL naming the JSON path and the keyword | rc 1 |
| Signature drift | a seam's declaration line changed, removed or reordered (status fields, envelope keys, `sign-in.json` keys, ranks) | `FAIL seam <name>: <file>: expected <line>, found <line or missing>` | static job red |
| Tier 3, none | shipped tree | `PASS tier 3: 0 tests`, no stack started | none |
| Tier 3, probe | tree copy with a test-only passing `OcuDocket.Test.Tier3.ZzProbeTest` | stack started; 1 class, 1 method passes; tier 2's list on the same copy does not hold it | stack down |
| Tier 2 gate | diff base..head touching only `docs/` or `web/` | job steps skipped with the line "no instance code changed" | an all-zero, empty or missing base → run |
| MCP runner | no test; one passing probe in `mcp/zz/`; one failing probe; a probe under `mcp/node_modules/` | `PASS mcp: 0 tests`; pass, 1 test; rc 1; the `node_modules` probe not run | rc 1 on failure |
| DW-57 first demo install fails | second demo stack (`OCUDOCKET_DEMO=1`) from a tree copy with the figures probe (`match`) and a test-only declaration that sets the password rule and then fails when `^OcuDocket.Test("failAfterRule")` is set; in an SC session: set the flag, kill `^OcuDocket.Config("installEnded")`, call `Installer.Install()` | the call returns an error; afterward no account `demo`, no `ocudocket_service`, `PasswordValidationRoutine` empty, no `${mgrdir}ocudocket/` folder (so no `sign-in.json`) | the flag killed; the stack always removed; `demo_fail_seconds=` printed |

</intent-contract>

## Code Map

- `src/OcuDocket/Api/Status.cls` -- `Get()` L27-38, the field order and every seam call. Behavior stays unchanged. `Test/Api/StatusTest.cls` holds the unit pins and stays.
- `contract/status.json` (StatusPayload, `additionalProperties: false`, 8 required fields) and `contract/common.json` (`Envelope` L153 with `additionalProperties: false`, `Error` L175, `Instant` L203 with `pattern`, `date`). `ci/contract.py` reuses `load_files` L24, `resolve_pointer` L37 and `bundle_contract` L254. It has no validator yet. Tests: `ci/tests/contract.test.sh` and `contract-content.test.sh`.
- `ci/install-tier.sh`:
  - the unit-test pass of the default run, L4004-4037 (`unit.cos`, selection L4014/4016, verdict L4029-4036), which moves into `ci/tier.sh`;
  - `check_envelope` L3760-3792, whose inline key-set check at L3774-3781 is replaced by `contract.py validate`;
  - `--demo` L2653-~3157 (start L2720, `accounts_check` L578, step 5 repeat run L2968-2988);
  - `accounts_lines` L559-570 (`RES acct`, `RES system <limit>|<routine>`), `remains` L987, `nothing_remains` L1016, `write_figures_probe` L1039, `write_press_probes` L639 (the probe-class pattern), `in_tree` L765;
  - every mode exits before the default run (L3688).
- `ci/stack.sh` -- `up [--bare] [--env] [--name] [--ref|--from]`, `session --name N <ns>` (stdin lines), `info`, `restore`, `down`. `up` prints `project=`, `dir=`, `port=` and `url=`. `up` takes 38-44 s and `restore` about 11 s.
- `src/OcuDocket/Ops/Installer.cls` -- `Install()` L112-156: `earlier` L115, `LiftRule` L121, `EnsureShared` L122, `CheckFigures(held)` L126, `RunDeclarations` L129, the error path L138-148 (`ServiceAccount.Remove`, `DemoSetting.Remove` L141, `LiftRule(.cleared)` L142-145, `RemoveCopies`). `Test/Ops/InstallerTest.cls` L99-109 is the source-text pin of this path.
- `src/OcuDocket/Ops/DemoSetting.cls` -- `Remove` L207 (deletes `demo` only when it holds exactly `OcuDocket_User`), `SetRule` L156, `Listed` L94. `Core/Declaration.cls` + `Ops/*Declaration.cls`: `Rank` 1-7, `Apply`. Use rank 2 or higher for a probe, because rank 1 (roles) also runs at compile time.
- `src/OcuDocket/Test/Core/ClassFixture.cls` -- `Create(name, text)` / `Remove(name)`, for the run-time area class.
- Seam anchors for `ci/seams.txt` (from the investigation):
  - `Core/Declaration.cls` L5-52;
  - the seven `Ops/*Declaration.cls` (`Rank`/`TypeName`/`Apply`) and `CustomObjectDeclaration.cls:20` `CarriesHead`;
  - `Flow/Command.cls` L4-26, `Flow/Outcome.cls` L3-13, `Flow/Press.cls:16`, `Flow/Gate.cls` L13/21;
  - `Api/Area.cls` L4-56, `Api/Envelope.cls:7` (key order in L10-14), `Api/ErrorWriter.cls:22` (the `{code, message}` body L34), `Api/CodedError.cls` L6/18, `Api/Router.cls:7`;
  - `Text/Catalog.cls` L8-15, `Renderer.cls` L8/16, `Formatter.cls` public methods L15-80;
  - `Rules/Bridge.cls` L20-54;
  - `Core/SavedCopy.cls:39`, `Clock.cls:8`, `Context.cls` L22/35/57, `Subclasses.cls` L9/32, `Config.cls` L36/122/129, `StateVersion.cls:7`;
  - `Store/State.cls` L9-68, `Store/Press.cls` L38-61;
  - `Product/DataApi.cls` L10-34, `Client.cls:20`, `Cubes.cls:19`, `Dataset.cls` L34 (`CheckLine`)/233/286/340;
  - `Ops/ServiceAccount.cls` L30/44, `DemoSetting.cls` L44-207, `Installer.cls` L49 (`FigureLine`)/161 (`WriteSignIn`; keys L171-174)/467/680;
  - `python/ocudocket/plugins.py` L20-99 (`GROUPS`, `FIGURE_NAME`, `PluginError`, `_step_of` reads `STEP`, `_check` requires `KIND`/`detect` with optional `plan`/`figures`, `scan`, `figures`), `ocudocket_io/expected.py` L72/104/112;
  - `web/src/app/shell/frame.ts` (`export class Frame` L37, `version` L58, `changesStopped` L63, `pause(): () => void` L143, `pressStarted(): void` L156), `shell/area.ts` L5-12 (`HOME_SLOT_ORDER`), `web/tools/gen-areas.mjs` L12-30 (folders under `web/src/app/` except `shell`; `area.ts` required, `routes.ts`/`guide.ts`), `shell/view.component.ts:10` (`ocu-view`);
  - `ci/stack.sh` usage L4-8 (`up --bare`), and the `check [root]` usage of `ci/layers.py`/`ci/steps.py` (the "both scans").
- Checker style to follow: `ci/clock.py` (header, `main(argv)`, `check [root]`, `RULES`, `PASS`/`FAIL <label>: …`, usage rc 2). Mutant test style: `ci/tests/layers.test.sh` (copy the tracked tree, `mutant <name> <label> <cmd>`). Wiring style: `ci/static-checks.sh` L205-207 and its header L28-29.
- `.github/workflows/ci.yml` (141 lines; jobs `static`, `release-tree`, `install`, `ipm-install`). `ci/tests/package-files.test.sh` L251-313 pins the jobs:
  - the exact job list at L251;
  - the install timeout of 45 at L263;
  - `needs` and `if` at L264-269;
  - no secret and no AI words at L270-271;
  - the static loop at L273-276;
  - the install step strings at L281-292;
  - setup-node at L296-305.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md`:
  - the rows end at E-124 (L242);
  - section 3 is at L244 (DW-57 line L254; L246/257 x64 and the runner's restore are pending; L250; L259 saved-copy age).
- `ci/tests/addendum.test.sh` pins the rows: the range at L90, order checks L102-128, `has()` L130-171, section 3 L182-200, mutants L238-309, the pass message L211.

## Tasks & Acceptance

**Execution:**
- `ci/contract.py` -- add `validate <contract-file> <operationId> <http-status> <answer.json> [root]`. It bundles with `bundle_contract`, picks the response's `application/json` schema and validates the answer. Supported keywords:
  - `$ref`, `type` (object, array, string, integer, number, boolean, null), `required`, `properties`, `additionalProperties` (bool), `items`, `oneOf` (exactly one), `allOf`, `enum`, `pattern`, and `format` `date` and `date-time`;
  - the annotations above.

  Anything else is a FAIL. It prints `PASS`, or `FAIL <json-path>: <keyword>: <detail>`, rc 1. `ci/tests/contract.test.sh` gets one mutant per matrix "Validator refuses" case, and one with an unknown keyword.
- `ci/signature.py` (new, standard library) -- `check [root]` and `print [root]`.
  - It holds the seam table (Design Notes) as `(seam, file, selector)`.
  - Selectors:
    - an ObjectScript class or member declaration line;
    - a `Parameter` line with its value;
    - an ordered key list from a method body or a contract schema;
    - a Python `def` line (with `ast`), a constant, and the attribute names `_check`/`_step_of` read;
    - a TypeScript declaration line;
    - a shell usage line.
  - It normalizes whitespace and compares the result with `ci/seams.txt` (`<seam>\t<file>\t<text>`, written by `print`).
- `ci/seams.txt` (new) -- the output of `print` on this tree, reviewed.
- `ci/static-checks.sh` -- section 7 runs `python3 -I ci/signature.py check`; update the header. `ci/tests/static-checks.test.sh` -- update the PASS count, and add one mutant (a renamed `Clock.Now`) that fails naming `seam clock`.
- `ci/tests/signature.test.sh` (new, the `layers.test.sh` pattern):
  - The repository passes.
  - One mutant per seam group goes red naming its seam:
    - a renamed `Bridge.Call`;
    - a changed `Press.Run` argument;
    - the `Rank` of two type bases swapped;
    - `CarriesHead` removed;
    - `InstallOrder` renamed;
    - `Area.Resolve` changed to an instance method;
    - two status fields swapped in `Status.Get`;
    - two required fields swapped in `status.json`;
    - two `sign-in.json` keys swapped;
    - `detect` dropped from `_check`;
    - `expected.compare`'s argument list changed;
    - `pressStarted` renamed;
    - `pause()`'s return type changed;
    - `routes.ts` renamed in `gen-areas.mjs`;
    - `--bare` removed from the `ci/stack.sh` usage;
    - the `CHECK` line parameter changed;
    - `seams.txt` missing a whole seam.
  - A changed doc comment or method body outside the pinned key lists stays green.
- `ci/tier.sh` (new) -- `ci/tier.sh 2|3 [--from DIR] [--list]`.
  - `--list` prints the tier's tests from source (class files and scripts) and their count, and starts nothing.
  - A run:
    - starts `ci/stack.sh up --name tier<N>` (from DIR, else the working tree);
    - runs the moved `unit.cos` with the tier's class selection (tier 2 excludes `OcuDocket.Test.Tier3.`);
    - fails unless the classes found in the instance equal the classes listed from source and the methods that ran equal the `Test` methods;
    - then runs each script with `OCD_TIER_STACK`, `OCD_TIER_URL` and `OCD_TIER_ROOT` exported;
    - prints `tier <N>: <classes> classes, <methods> methods, <scripts> scripts`;
    - always runs `down`.
  - With 0 tests it prints `PASS tier <N>: 0 tests` and starts no stack. Export `TMPDIR` handling as `ci/stack.sh` does.
- `ci/install-tier.sh`:
  - Remove the default run's unit-test pass, moved to `ci/tier.sh`.
  - `check_envelope` calls `contract.py validate` in place of the inline key-set block.
  - `--demo` adds part 2 (DW-57, matrix row) on a second stack `demofail$$`, from a `<tree>-demofail` copy built with `write_figures_probe match`, plus the test-only declaration written like `write_press_probes`. It reads the outcome with `accounts_lines`, adds the folder check and prints `demo_fail_seconds=`.
  - Update the header.
  - Update `ci/tests/tier-checks.test.sh` wherever it pins the unit pass or the envelope block.
- `ci/tier2/status.test.sh` (new) -- the two status rows of the matrix. It reads its stack from `OCD_TIER_*`, starts and ends with `ci/stack.sh restore`, and uses HTTP Basic with the stack's README account.
- `ci/instance-changed.sh` (new) -- `<base> <head>`.
  - Exit 0 and print the first matching path when the diff touches `src/`, `python/`, `contract/`, `data/`, `expected/`, `release/`, `docker/`, `module.xml`, `Dockerfile`, `docker-compose.yml`, `install.sh`, `reset.sh`, `ci/stack.sh`, `ci/tier.sh`, `ci/tier2/`, `ci/contract.py` or `ci/instance-changed.sh`.
  - Exit 0 for an unknown base.
  - Else exit 1 with "no instance code changed".
  - `ci/tests/instance-changed.test.sh` (new): a temp git repo, one case per rule.
- `ci/mcp-tests.sh` (new) -- finds `mcp/**/*.test.mjs` outside `node_modules`, and runs `npm ci --ignore-scripts` in `mcp/` first when `mcp/package-lock.json` exists. With 0 tests it prints `PASS mcp: 0 tests`, else runs `node --test <files>` and reports the count. `ci/tests/mcp-tests.test.sh` (new): the MCP row of the matrix, with probes written into a temp copy.
- `ci/tests/tier.test.sh` (new, no instance) -- `ci/tier.sh 3 --list` on the tree prints 0. On a copy with a probe `src/OcuDocket/Test/Tier3/ZzProbeTest.cls`, tier 3 lists 1 and tier 2 does not list it. A probe `ci/tier2/zz.test.sh` is listed for tier 2. Usage errors give rc 2.
- `.github/workflows/ci.yml`:
  - `static` adds the step `bash ci/mcp-tests.sh`.
  - New `tier2` job (every event). It checks out with `fetch-depth: 0`, then a decide step runs `ci/instance-changed.sh` with the base (`github.event.pull_request.base.sha`, else `github.event.before`) and writes an output. The later steps (setup-node 26.13.1, `npm ci` in `web/`, the image pull, `bash ci/tier.sh 2`) run only when it says run.
  - New `tier3` job (not on PRs). Its count step is `ci/tier.sh 3 --list`. The setup steps and `bash ci/tier.sh 3` run only when the count is above 0; otherwise it prints the zero count.
  - Split `install` into `install` (`--down`, `--stack`, `--no-bash`), `install-probes` (`--rules`, `--adapter`, `--changes`, `--screen`) and `install-refusals` (`--demo`, `--stops`). Each job keeps the current setup steps and uses `timeout-minutes: 20`.
  - `ipm-install` stays as it is.
  - `ci/tests/package-files.test.sh` -- the pins follow (job list, timeouts, `needs`/`if`, the step strings per job, setup-node per Node job, the decide step and `fetch-depth`, `tier.sh 2`/`3`, `mcp-tests.sh` in static), plus one mutant: no `tier3` job → red.
- `addendum.md` + `ci/tests/addendum.test.sh`:
  - E-125: what the failed first demo install left (DW-57, measured).
  - E-126: each CI job's measured local step time, labeled Apple silicon, with x64 still pending DW-1, and the tier 3 probe run.
  - A new section "6. The skeleton's Confirm items": one line per skeleton row of the spine's Confirm table, each with its E-ids, or `pending, DW-1` / `pending, DW-11` (owner-run).
  - Section 3 is reconciled: the DW-57 line goes, and the lines E-119/E-120 settled are updated.
  - Pins: the range to 126, the order checks, `has()` lines, every skeleton Confirm row present in section 6 with an E-id or a DW id (the test reads the row texts from the spine), and mutants.

**Acceptance Criteria:**
- Given an installed instance (a `ci/stack.sh` stack), when `ci/tier2/status.test.sh` reads the status call in the restored and the moved state, then each answer validates against `contract/status.json`, and each of the eight fields equals the value its seam gives on the same stack (matrix rows "Status, restored" and "Status, moved").
- Given the signature check in the static job, when a seam's name, signature, rank, key order or convention file changes, then CI fails, and the FAIL line names the seam for every seam in the Design Notes table.
- Given a push or pull request to `main`, when CI runs, then tier 1 and the static checks (the AD-1, clock and step scans, the generators' drift checks, the signature check) run. Tier 2 runs exactly when instance code changed. On merge, tier 3 (reporting its count), the browser specs and every install-tier run go, each job inside the cap. Every tier finds its tests by folder convention, proven for `mcp/` and tier 3 by test-only probes. No AI model or key is configured (`package-files.test.sh`).
- Given a first demo install that fails after the shared account exists (DW-57), when the cleanup runs, then `demo`, the password rule, `ocudocket_service` and the copies are gone. The run goes red when `DemoSetting.Remove()` or the cleanup's `LiftRule` is removed.
- Given the spine's Confirm table, when the story ends, then every skeleton row has its result in the addendum, or is named pending under its owner-run DW id (`addendum.test.sh`). Each CI job's measured run time is under `## For the Contest Planner` in this spec.

### Review Findings

Code review 2026-12-02 (full tier, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 45 raw rows, 15 entries kept after grouping (medium 5, low 10, high 0), 21 rejected.

- [x] [Review][Patch] The tier 2 gate skips a change to `.dockerignore` or `.gitattributes`, which decide what the stack's image holds (a commit that adds `src/OcuDocket/Test` to `.dockerignore` reads "no instance code changed") — medium, fix-risk low [ci/instance-changed.sh:32]
- [x] [Review][Patch] `addendum.test.sh` requires 15 skeleton rows in the spine's Confirm table, and Spine audit item 3 tells the lead to move the rows that have results out of it, so the static job goes red as soon as the lead applies it — medium, fix-risk low [ci/tests/addendum.test.sh:233]
- [x] [Review][Patch] The tier2 decide step's mapping of the gate's exit code to `run=true`/`run=false` is never executed: swapping the two branches leaves `package-files.test.sh` green — medium, fix-risk low [.github/workflows/ci.yml:54]
- [x] [Review][Patch] `instance-changed.test.sh` commits under the host's global git config (signing, hooks) and never checks that a commit landed, so its "not instance code" cases can pass on an empty diff — medium, fix-risk low [ci/tests/instance-changed.test.sh:23]
- [x] [Review][Patch] DW-57 part 2 accepts any error of the probe (the class name is in every installer failure message), so if the probe's `SetRule` failed, "the password rule is cleared" would hold without the cleanup's `LiftRule` and AC 4's pin would go vacuous — medium, fix-risk low [ci/install-tier.sh:3206]
- [x] [Review][Patch] DW-57 part 2's checks after the failing call are not anchored to a reading: the folder probe is never seen at 1, and an empty account listing after the call passes "no demo" and "no ocudocket_service" — low [ci/install-tier.sh:3211]
- [x] [Review][Patch] `package-files.test.sh`'s "image pulled before tier 2" check cannot fail (`nil.to_i` is 0 when the pull step is gone), tier3's pull step is not required, and the first branch of the `tier.sh 2` check can never match — low [ci/tests/package-files.test.sh:333]
- [x] [Review][Patch] The restored status row compares `restoredAt` and `capturedAt` with their seams through `or_null`, so a restore that left both null passes; the matrix row asks for strings — low [ci/tier2/status.test.sh:124]
- [x] [Review][Patch] The `area-folders` seam pins the file names but not the base folder (`src/app`), the `.ts` suffix or the export names the generated imports need (`area`, `routes`, `guide`) — low [ci/signature.py:264]
- [x] [Review][Patch] `validate` drops the unknown-keyword and unresolved-`$ref` findings of a `oneOf` branch (silently when another branch holds), against "a keyword it does not know is a FAIL, never skipped" — low [ci/contract.py:409]
- [x] [Review][Patch] `validate`'s `pattern` uses Python's `$`, which matches before a trailing newline, so an Instant `"...Z\n"` validates — low [ci/contract.py:382]
- [x] [Review][Patch] `validate` skips an unknown `format` on a value that is not a string, where the same format on a string is a FAIL — low [ci/contract.py:384]
- [x] [Review][Patch] Addendum section 6 gives the row "An installer step that stops inside the package manager's transaction leaves nothing installed" an unqualified result, though E-107 and section 3 record its limit (DW-27) — low [addendum.md:335]
- [x] [Review][Patch] `signature.test.sh` says each of the 31 seams has its own mutant, but its only `clock` mutant drops the seam's `seams.txt` lines; the `Clock.Now` rename is only in `static-checks.test.sh` — low [ci/tests/signature.test.sh:120]
- [x] [Review][Patch] `tier.test.sh`'s helper-class case checks neither exit code nor the "lists" line of either run, so two usage errors would pass it — low [ci/tests/tier.test.sh:79]

**Rejected** (one line each):
- low: the validator supports `const`, which the spec's list leaves out — it is enforced, never skipped (the rule's intent), and `contract/codes.json` uses it; the fix would be a spec edit.
- low: the job times sit under a bold label, not a `## For the Contest Planner` heading, and `--no-bash` was not timed — a spec edit; the times are local estimates by the lead's ruling (DW-1), and every job fits its cap by the local measurement.
- low: the spec's `deferred:` entry, the triage row and DW-62 (open) still say 16 seams lack a mutant, and the spine and epic context still say the install tier runs every Test class — spec frontmatter, ledger adjudication and the spine belong to the lead (noted in the review's Decisions).
- low: the `shell-hooks` and `area-folders` pins include initializers (`this.applied.asReadonly()`), so renaming a private signal is a false red — the spec's selector is the TypeScript declaration line; a false red is loud and safe, and stripping initializers is not a direct correction.
- low: `Reads("_check")` cannot tell a required attribute from an optional one — the spec defines this selector as the names read; a richer one adds complexity.
- low: the `npm ci` in `web/` of the tier2 and tier3 jobs is not used by `ci/tier.sh` — the spec's task lists the step.
- low: E-126 times the tier commands, not the setup steps of each job — the lead's ruling (DW-1); the measured parts are about 8 minutes at most against 20-minute caps.
- low: the Verification's Shared surfaces line names `tier-checks.test.sh` as pinning the default run without the unit pass, and it pins nothing of it — a spec edit.
- false: a `$ref` that walks into a scalar gives a traceback — a loud failure on a contract that `contract.py check` and `bundle` refuse.
- false: an invalid `pattern` gives a traceback — a loud failure; no contract file holds one.
- low: a status covered only by `default` or `NXX` reads as "no response" — `validate` is called for 200 only; the fix adds branches.
- low: `validate` ignores the bundle's duplicate findings when it returns a document — the `bundle` command and the release tree refuse such a contract.
- low: an integer sent as `7.0` fails `type: integer` — IRIS writes integers as integers; unlikely.
- low: an open and a closed selector sharing one `(seam, file)` would merge to presence-only — no such pair in the table (theoretical).
- low: a test class that inherits Test methods would skew the counts — theoretical for the shipped tests (rejected before); the count check names the mismatch.
- low: the scratch folders of `tier.sh`, `status.test.sh` and `mcp-tests.sh` stay — Rule 22 keeps temp folders; CI runners are discarded (ruled before).
- low: a failed cleanup restore in `status.test.sh` does not change its exit code — every tier 2 script starts with its own restore (AD-22); adds a guard.
- low: part 2's shared password is not covered by a leak scan — part 1's scan covers the same install's output and log; adds complexity.
- low: `mcp-tests.sh` splits a root path that holds spaces — no such path here or on the runner (the file-name case was ruled before).
- low: `mcp-tests.sh` passes with 0 tests when `mcp/` is missing — AD-25 fixes `mcp/`; adds a guard.
- false: `addendum.test.sh` gives a traceback when a heading is missing — a loud failure, which is correct behavior.

## Spec Change Log

## Review Triage Log

### 2026-12-02 — Review pass
- verdicts: 28 findings — high 0, medium 7, low 21, false 0, maybe-false 0 (duplicate sightings across layers share a row; the intent-alignment layer reported readings and no findings: it names no gap in the scripts and the job structure, and records that no workflow has run and that tier 3, the MCP runner and the browser spec have 0 tests to run today, which E-126 states)
- findings:
  - `[medium]` `[patch]` Blind: contract_path preferred the working directory over root (install-tier check_envelope, contract.test.sh) — resolved under root, then root/contract, then as given in ci/contract.py
  - `[medium]` `[patch]` Blind/VG/Edge: ci/instance-changed.sh missed ci/release-tree.sh, ci/release-check.sh and ci/bare-compose.yml, which build every stack — added the three paths and their test cases
  - `[low]` `[patch]` Blind: comment said the tier 3 job runs only off pull requests — reworded to never on a pull request
  - `[low]` `[reject]` Blind: section 6 rows with partial results (password rule, HTTP Basic proxy part) — each row cites the E-id that holds its result and names what is left to another story; a reader of the row sees both, and a wording change would not change a claim
  - `[low]` `[reject]` Blind: section 3 default sign-in line reworded without a source — the sentence is sourced by E-119 (the rule refused the password change of 8 accounts); not worth a change
  - `[low]` `[reject]` Blind: the runner-time inference leaves out job setup and the 45 to 20 minute cap — the 20 minute caps and the split are the spec's own (Design Notes, lead ruling); the figures are labeled an inference, DW-1 measures them
  - `[low]` `[reject]` Blind: DW-57 part 2 does not run a second Install after the failed one — not in the spec's matrix row or AC 4; a retry check is a new requirement
  - `[low]` `[reject]` Blind: tier.test.sh header claims a non-Test method is not counted, helper case does not end in Test — the listing test pins the suffix rule through ZzHelper in both tiers and the method count through the tier lists; the header over-claims by one clause, with no consumer harmed
  - `[low]` `[patch]` Blind: workflow mutants 'no tier3 job' and 'no install-refusals job' expected only 'jobs: ' — expectations now name the job list without the cut job
  - `[low]` `[reject]` Blind/Edge: scratch folders of tier.sh, status.test.sh and mcp-tests.sh are not removed — Rule 22 keeps temp folders in the scratchpad; CI runners are discarded
  - `[low]` `[reject]` Blind: tier3 count step runs ci/tier.sh 3 --list twice — two calls of a read-only listing, no harm
  - `[low]` `[patch]` Blind/Edge: validator enum and const used Python equality (true equals 1) — same_json added to ci/contract.py, with a test
  - `[low]` `[reject]` Blind/VG: signature.test.sh hard-codes 31 seams — a seam change is a deliberate edit in a contract story, as the spec says
  - `[medium]` `[patch]` VG: tier.test.sh read the shipped tree, so Epic 3's first tier 3 test would turn the static job red — the copy now leaves out Test/Tier3 and ci/tier3, and the class count excludes Tier3
  - `[medium]` `[patch]` VG: no test makes the tier.sh run verdict red — the verdict moved into unit_verdict, cut out by name in tier.test.sh with 9 canned cases; mutation recorded
  - `[low]` `[patch]` VG: no mutation line for the restored status row, for mcp-tests.sh and for the other DW-57 assertions — three mutations run and recorded in the spec
  - `[medium]` `[patch]` VG: DW-57 ocudocket_service assertion had no pre-state — accounts are read before the failing call and demo and ocudocket_service must exist; the ServiceAccount.Remove mutation went red
  - `[medium]` `[defer]` VG: 16 of 31 seams have no mutant in signature.test.sh (declaration, error, ready, context, data-api, cube-build, subclasses, steps, state-version, state, press-records, service-account, demo-setting, after-install, dataset, scans) — they share the generic selectors that the other 15 groups' mutants exercise; deferred
  - `[medium]` `[patch]` Edge: a file renamed out of src/ was read as a new path only, so tier 2 was skipped — git diff --no-renames in ci/instance-changed.sh, with a test
  - `[low]` `[patch]` Edge: a non-ASCII path printed quoted by git matched no pattern — core.quotePath=false, with a test
  - `[low]` `[reject]` Edge: unknown keywords in schema nodes the answer does not reach are not seen — the spec's rule is a FAIL on a keyword the validator meets; a whole-schema pre-walk is added work with no reachable harm today
  - `[low]` `[reject]` Edge: example, default and similar keys are not annotations — the spec fixes the annotation list; an unknown keyword is a FAIL by design
  - `[low]` `[patch]` Edge: date and date-time patterns matched before a trailing newline — fullmatch in ci/contract.py, with a test case
  - `[low]` `[reject]` Edge: invalid pattern regex or a $ref loop gives a traceback — no contract file has either; guards would add branches
  - `[low]` `[reject]` Edge: an abstract test class or inherited Test methods would skew tier.sh counts — theoretical for the shipped tests; the count check would name the mismatch
  - `[low]` `[reject]` Edge: mcp-tests.sh word-splits file names with spaces — the repository holds none
  - `[low]` `[reject]` Edge: signature selectors miss keys set by another syntax; non-object contract files crash the checker — theoretical; the pinned key lists and the contract bundle checks cover the shipped syntax
  - `[low]` `[reject]` Edge: --no-bash moved to install-refusals against the task text; the unit tests no longer run against the release tree — the move is allowed by Design Notes (a job over 8 minutes moves a step) and recorded in E-126; the tier 2 stack runs the working tree by the spec's design

## Design Notes

**Governing ADs:** AD-14 (status call, contract, `sign-in.json`), AD-22 (tiers and triggers), AD-23 (skeleton seams pinned by a signature test, `ci/stack.sh`), AD-25 (`mcp/` is Node), AD-26 (spine holds invariants only), AD-1 and AD-3 (the scans), AD-12, AD-16 and AD-17 (the installer's demo cleanup).

**Seam table (`ci/signature.py`; every seam named in AC 2 and in the epic context's list for 1.15):**
- `declaration`: the base class, `Step`, `Rank`, `TypeName`, `Apply`, `Ordered` and `Run`.
- `declaration-types`: the seven bases with their `Rank` and `TypeName`, plus `CarriesHead`.
- `command`: the class, `RESPONSECLASSNAME`, `Step`, `InstallOrder`, `Action`, `PressId`, `Run`, and the `Outcome` properties.
- `press`: `Press.Run`, `Gate.Send`, `Gate.Queue`.
- `area`: `Prefix`, `Step`, `Context`, `Reply`, `Prefixes`, `Resolve`, `UseSession`, and `Router.UseSession`.
- `envelope`: `Wrap` and its key order; the contract `Envelope` required order.
- `error`: `ErrorWriter.Write`, the body keys `code` and `message`, `CodedError.%OnNew`/`CodeOf`, and the contract `Error` required order.
- `status`: `Status.Get`, its field order and the `StatusPayload` required order.
- `catalog`: `Catalog`, `Renderer`, and the public methods of `Formatter`.
- `bridge`: `Call`, `Tool`, `Plugins`, `Features`.
- `plugin`: `scan`, `figures`, `GROUPS`, `FIGURE_NAME`, `PluginError`, the attributes read (`KIND`, `STEP`, `detect`, `plan`, `figures`), `expected.read`, `expected.compare`, `expected.same`.
- `ready`: `SavedCopy.IsReady`.
- `clock`: `Clock.Now`.
- `context`: `Load`, `Reload`, `Plain`.
- `data-api`: the `DataApi` methods and `Client.Send`.
- `cube-build`: `Cubes.Build`.
- `sign-in`: `WriteSignIn` and the key order `demo`, `name`, `password`.
- `area-folders`: the `gen-areas.mjs` file names and the `shell` skip, the `HOME_SLOT_ORDER` entries, `ocu-view`.
- `shell-hooks`: `Frame`, `pause()`, `pressStarted()`, `changesStopped`, `version`.
- `subclasses`, `steps` (`Config.Steps`, `IsOn`, `StepNames`), `state-version`, `state` (every public `Store.State` method), `press-records` (`Store.Press` `Begin`/`SetWho`/`End`), `service-account`, `demo-setting` (public methods), `after-install` (`AfterInstall`, `AfterInstallJob`), `dataset` (`Load`, `Fetch`, `Check`), `check-lines` (`CheckLine`, `FigureLine`), `stack` (the usage lines with `up --bare`), `scans` (the `check [root]` usage of `ci/layers.py` and `ci/steps.py`).

**Decided in-stage:**
- Signature baseline as data: `ci/seams.txt` is generated by `print` and checked by `check`. A seam change is then a one-line visible diff in a contract story. The checker's own seam table stops a seam from being dropped from the file silently.
- Tier conventions. Tier 3 classes live under `OcuDocket.Test.Tier3.`, so the current `OcuDocket.Test.*Test` selection minus that prefix is tier 2. HTTP-level tests are scripts under `ci/tier2/` and `ci/tier3/`. No empty `Tier3` folder is committed (`.gitkeep` under `src/` could reach the package). The convention lives in the `ci/tier.sh` header and the spine row below.
- The unit tests move from the install tier's default run to tier 2, with one selection in one place (Rule 2). The README install, status, reset and browser specs stay in the install tier.
- Tier 2 gate: `ci/instance-changed.sh` decides inside the job. A workflow `paths:` filter cannot act per job, and a paths-filter Action would be a new dependency. An unknown base runs tier 2 (safe default). `web/` and `docs/` are not instance code. The screen's checks are tier 1 and the browser specs.
- The MCP tests run as a step of the static job, which already has Node. `ci/mcp-tests.sh` runs `npm ci` when `mcp/` gets a lockfile, so Epic 29 edits no job.
- The install job is split into three jobs, because the lead asked that each job fit the 10-minute cap. Measured step sums (Apple silicon): about 6, 6 and 6 minutes. If a job measures over 8 minutes, the implement stage moves one step into a sibling job and records it. If the static job's loop is over 8 minutes, it is split into two globs (`ci/tests/[a-m]*.test.sh`, `[n-z]*`), so discovery is still by folder.
- The DW-57 run calls `Installer.Install()` in an SC session after `installEnded` is killed. That takes the no-earlier-install path with the shared account present, and no package-manager transaction can roll the security records back. A first README install inside that transaction would likely stay green without `Remove` (inference, E-107). The test-only declaration sets the rule before it fails, so removing the cleanup's `LiftRule` goes red. With the stock steps, the entry `LiftRule` already clears the rule, and no step after `Secure` can fail. The second stack keeps the first `--demo` stack's assertions untouched.
- The status test makes every field move, a run-time area included, so a constant in `Status.Get` cannot pass. The 400-day clock offset separates `Clock.Now()` from any other clock read.
- Job times come from local runs, because no workflow has run yet (`gh run list` is empty). x64 stays DW-1.

**Owner-run items (not closable here; already ledgered `decision-pending note=human=`):** DW-1, the x64 install time and the restore time on the CI runner, which need a workflow run on `main`. DW-11, the 36-hour saved copy. Section 6 names them pending. The lead's decision sheet already holds them.

**Rule 20 items for the lead (spine; the story does not edit it):**
- A Conventions row "Test tiers and seams":
  - the tier selections and the `ci/tier2/` and `ci/tier3/` folders;
  - `mcp/**/*.test.mjs`;
  - `ci/tier.sh`;
  - the tier 2 gate;
  - the unit tests are tier 2 (replacing the epic context's "the install tier runs every class ending in Test");
  - `ci/signature.py` + `ci/seams.txt`, edited only by a contract story.
- The Deferred row "CI runners": the job times are now in E-126 and the section below.
- AD-26 audit: the Confirm table's intro ("None of these was tested") is stale. The Conventions rows tagged `[ADDED/AMENDED … Story 1.x]` carry as-built specifics (E-ids, measured values). The implement stage lists each such line under `## Spine audit for the lead` with its proposed new home in the addendum. The lead applies the moves before the story closes.

**Rule 2 (extend, don't copy):**
- `validate` extends `ci/contract.py` (its loader and bundler).
- `ci/tier.sh` takes the `unit.cos` block out of `install-tier.sh` (moved, not copied), and uses `ci/stack.sh` for session and HTTP targets instead of copying install-tier helpers.
- `ci/signature.py` follows `ci/clock.py`.
- DW-57 part 2 reuses `write_figures_probe`, `accounts_lines` and the probe-class writing of `write_press_probes`.
- The run-time area uses `ClassFixture`.

**Integration ACs (Rule 1):**
- `ci/tier2/status.test.sh` reads `contract.py validate`, and a bad answer turns it red.
- `ci/static-checks.sh` reads `ci/signature.py`, and drift turns the static job red.
- The `tier2`/`tier3` jobs read `ci/tier.sh` and `ci/instance-changed.sh`.
- The static job reads `ci/mcp-tests.sh`.
- `check_envelope` reads `validate`.

**Consumed-by:**
- Story 2.1 and every contract story: edits `ci/seams.txt`, adds tier 2 tests.
- Epic 3: tier 3 classes and `ci/tier3/`.
- Epic 18: the status call, `sign-in.json`.
- Epic 29: `mcp/` tests.

**Consumes:**
- `ci/stack.sh` (1.3), `Status.Get` and the contract (1.2, 1.12, 1.17), `ClassFixture`.
- the `--demo` helpers (1.13), `write_figures_probe` (1.14), `Installer.Install` (1.13, 1.14).

**Ledger inbox:** DW-57 is addressed by the `--demo` part 2 task, the DW-57 matrix row and AC 4.

**For the Contest Planner:**

Measured on 2026-12-02 on an Apple silicon Mac with the image present (fuller in addendum E-126). No workflow has run, so these are the times of each job's commands, not of a runner. The x64 and runner times are pending the owner-run DW-1; an x64 runner is expected to be slower, and up to twice these times would still fit the 20 minute caps (an inference, not a measurement).

- `static` (cap 15 min): `ci/static-checks.sh` 2 s; the 26 files of `ci/tests/` about 6 min 10 s in all (`static-checks.test.sh` 184 s, `web.test.sh` 76 s, every other file 24 s or less); `ci/mcp-tests.sh` 0 s with no test. Under 8 minutes, so the loop stays one glob. Runner setup (`npm ci`, Chromium) is extra.
- `release-tree` (cap 10 min): 6 s with the packages cached; a runner builds the screen from the lockfile.
- `install` (cap 20 min): `--down` 306 s, `--stack` 151 s; 7 min 37 s.
- `install-probes` (cap 20 min): `--rules` 142 s, `--adapter` 96 s, `--changes` 85 s, `--screen` 100 s; 7 min 3 s.
- `install-refusals` (cap 20 min): `--demo` 173 s plus the DW-57 part 56 to 61 s, `--stops` 88 s; about 5 min 30 s, plus `--no-bash` (about 50 s; it did not run on this Mac, because port 52773 is taken here and the run prints SKIP). `--no-bash` was in `install`, whose measured part alone is 7 min 37 s, so with it the job would pass 8 minutes. It was moved to `install-refusals`, as the Design Notes direct, and `package-files.test.sh` pins the new split.
- `ipm-install` (unchanged, cap 45 min): the eight `--ipm` cases, 278 s.
- `tier2` (cap 20 min): `ci/tier.sh 2` 94 s (stack start 54 s, 34 classes, 245 methods, the status test's two rows). On a pull request that changes no instance code the job ends after the decide step.
- `tier3` (cap 20 min): no test, so the count step prints the zero count and no stack starts. A test-only probe class in a tree copy, run by `ci/tier.sh 3 --from <copy>`, took 52 s (1 class, 1 method).

## Spine audit for the lead

`ARCHITECTURE-SPINE.md` is not edited by this story. These are the lines the lead applies before the story closes (Rule 20, AD-26: the spine holds invariants, and as-built detail lives in the addendum).

1. Add a Conventions row "Test tiers and seams":
   - tier 2 is every class `OcuDocket.Test.*Test` outside `OcuDocket.Test.Tier3.`, plus every `ci/tier2/*.test.sh`; tier 3 is every class `OcuDocket.Test.Tier3.*Test`, plus every `ci/tier3/*.test.sh`; both run through `ci/tier.sh 2|3`, which starts and takes down its own stack, and tier 3 with no test prints `PASS tier 3: 0 tests`;
   - the MCP tests are every `mcp/**/*.test.mjs` outside `node_modules`, run by `ci/mcp-tests.sh` in the static job;
   - tier 2 runs on every pull request and push that changes instance code (`ci/instance-changed.sh`; an unknown base runs it); tier 3, the browser specs and the install tier run on merge only;
   - `ci/signature.py` with `ci/seams.txt` pins the seams, and only a contract story edits `ci/seams.txt`.
2. Amend the row "Test classes" (L542): "the install tier runs every class ending in `Test`" is replaced by "tier 2 runs every class ending in `Test` outside `OcuDocket.Test.Tier3.`". The epic context's sentence of the same kind is replaced the same way.
3. Amend the Confirm table's intro (L786): "None of these was tested" is stale. The skeleton's rows have their results in addendum section 6 (E-ids, or `pending, DW-1` and `pending, DW-11`); the rows that name another step are still untested. Move the rows that now have results out of the table.
4. Deferred row "CI runners" (L816): the skeleton's jobs now have run times, in addendum E-126. What is left is the x64 time and the runner's restore time, pending DW-1.
5. AD-26 audit of the Conventions rows tagged `[ADDED/AMENDED ... Story 1.x]`. These carry as-built specifics that belong in the addendum; the proposed home is the row named:
   - L541 "Commands and presses" (1,467 characters: the production item, install-time order, the gate, the after-install step): addendum E-115 to E-117, which already hold the facts; keep the spine's rule in two sentences;
   - L539 "Clock and context": the test-offset hook and the `ci/clock.py` rules go to a new addendum row, and the spine keeps "one clock read, in `Core.Clock`";
   - L551 "Dataset files" and L550 "Datasets": the fetch's mechanics (URL form, hashes, the cache folder) go to E-118;
   - L552 "Expected answers": the plug-in `figures` details and the `zz-figures` probe go to E-124;
   - L557 "Declarations": the order and the stop messages go to E-107 and E-124;
   - L561 "Screen build and serving" and L567 "Screen security headers": the header list and the build flags go to E-109 to E-113 (the row already cites one of them);
   - L565 "Sign-in and session" and L566 "Demo setting": the file's shape, the account list and the rule's behavior go to E-119 to E-123 (the demo row already cites E-ids);
   - L568 "App frame": the polling numbers go to a new addendum row.

## Verification

Export `TMPDIR` as the stage's session scratchpad. Temporary folders come from `mktemp -d "$TMPDIR/ocd.XXXXXX"` and are never removed (Rule 22). Restore a mutated file with `cp` or `git checkout --`, then check `git status --short`. To get a fresh tree:
```
idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-115-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"
```

**Commands** (each in its own foreground call with `timeout: 600000`; one test-runner call at a time; each stack-starting call takes down what it started, and `ci/stack.sh ls` lists none of its stacks after):
- (loop) `bash ci/static-checks.sh`. Then one call each: `bash ci/tests/signature.test.sh`, `ci/tests/contract.test.sh`, `ci/tests/static-checks.test.sh`, `ci/tests/tier.test.sh`, `ci/tests/instance-changed.test.sh`, `ci/tests/mcp-tests.test.sh`, `ci/tests/package-files.test.sh`, `ci/tests/addendum.test.sh`, `ci/tests/tier-checks.test.sh`, and `bash ci/mcp-tests.sh`. Expected: exit 0, and every mutant red.
- (loop) `bash ci/tier.sh 2`. Expected: the classes equal the source list, the methods ran equal the `Test` methods, and `status.test.sh` passes both rows. About 4 minutes (inference).
- (loop) `bash ci/tier.sh 3` gives `PASS tier 3: 0 tests` with no stack. Then `bash ci/tier.sh 3 --from <copy with a passing ZzProbeTest>` gives 1 class and 1 method.
- (loop) `bash ci/install-tier.sh --tree "$D" --demo` on a fresh tree. Expected: parts 1 and 2 pass, and `demo_seconds=`/`demo_fail_seconds=` are printed.
- (loop) Slot A only if a class under `src/` changes: `iris_server_info` (`server: "ocudocket-slot-a"`, 2026.1, port 1960), then `iris_doc_load` and `iris_doc_compile` (`namespace: "SC"`), then one `iris_execute_tests` per changed test class. Never `Install` on the slot.
- (once) One call each, each on a fresh tree, timed for the Planner: `--down`, `--stack`, `--no-bash`, `--rules`, `--adapter`, `--changes`, `--screen`, `--stops`, `--ipm`. Also `bash ci/release-tree.sh` and the static job's commands (`ci/static-checks.sh`, plus each `ci/tests/*.test.sh` in its own call). Expected: everything passes, and `--down` no longer prints a unit-test line.

**Mutations (Rule 19; the implement stage records the red result for each):**
- AC1: in a tree copy, `Set data.serverTime = ##class(OcuDocket.Core.Clock).Now()` is replaced by the host's `$ZDateTime($ZTimeStamp,3,1)` form, and `startsFreshAt` is fixed to empty. Then `ci/tier.sh 2 --from <copy>` must go red on "serverTime" and on "startsFreshAt" in the moved row.
  - mutation: `data.serverTime` set from the host's `$ZTimeStamp` and `startsFreshAt` fixed to empty, in a release-tree copy (the working tree untouched) → `ci/tier.sh 2 --from <copy>` went red in `ci/tier2/status.test.sh`, row "status (moved)": `startsFreshAt is None, its seam gives '2028-01-07T00:03:12Z'; serverTime ... is not between the session's reads ...; startsFreshAt is null although a press is counted ...; serverTime is -0.0 days ahead of this host's clock, not 400`. The "restored" row stayed green, as it can (no field is moved there), and `StatusTest` and `ContextTest` went red as well.
- AC1 validator: `required` is ignored in `validate`, which must turn `contract.test.sh` "a missing field" red.
  - mutation: `for name in schema.get("required", []):` replaced by `for name in []:` in `ci/contract.py` → `ci/tests/contract.test.sh` went red: `validate: a missing field: rc 0, wanted a FAIL line with '$.data.features: required': PASS`; restored from a copy, `git status --short` unchanged.
- AC2: a renamed `Clock.Now` must turn `static-checks.sh` red naming `seam clock`. The per-seam mutants are in `signature.test.sh`.
  - mutation: `ClassMethod Now()` renamed `Current()` in `src/OcuDocket/Core/Clock.cls` → `ci/static-checks.sh` went red: `FAIL ci/signature.py check fails: FAIL seam clock: src/OcuDocket/Core/Clock.cls: expected ClassMethod Now() As %String, found missing`; the same mutant is pinned in `static-checks.test.sh`, and 23 more (one or more for each seam group) in `signature.test.sh`, each red naming its seam. File restored byte for byte (`cmp`).
- AC3: the `tier3` job is removed from `ci.yml`, which must turn `package-files.test.sh` red. `instance-changed.sh` treats an all-zero base as unchanged, which must turn `instance-changed.test.sh` red. The tier-3 exclusion is dropped from the tier 2 selection, which must turn `tier.test.sh` red.
  - mutation: the `tier3` job cut from a copy of `ci.yml` → `package-files.test.sh`'s workflow check fails on it (`workflow mutant no tier3 job: '"tier2", "release-tree"'`, the job list without `tier3`, one of seven workflow mutants).
  - mutation: the all-zero base answered "no instance code changed" in `ci/instance-changed.sh` → `instance-changed.test.sh` went red: `the base '0000000000000000000000000000000000000000': rc 1: no instance code changed` and `the base '0'`; restored byte for byte (`cmp`).
  - mutation: the `OcuDocket.Test.Tier3.*Test` case removed from `class_in_tier` in `ci/tier.sh` → `tier.test.sh` went red: `tier 3 with a probe class: rc 0: tier 3 lists: 0 classes, 0 methods, 0 scripts` and `tier 2 with a tier 3 probe class: ... 1 lines name it`; restored byte for byte (`cmp`).
  - mutation: `-name node_modules -prune -o` removed from the `find` in `ci/mcp-tests.sh` → `mcp-tests.test.sh` went red on `a probe under node_modules` (`FAIL mcp: 1 of 1 tests failed`) and on `node_modules beside a probe`; restored from a copy (`cmp`).
  - mutation: `[ "${5:-x}" = 0 ]` (no failed method) removed from `unit_verdict` in `ci/tier.sh` → `tier.test.sh` went red: `unit verdict: a failed method is not red`; restored from a copy (`cmp`).
  - mutation: `restoredAt` of `Status.Get` fixed to a constant, in a release-tree copy → `ci/tier.sh 2 --from <copy>` went red in `ci/tier2/status.test.sh` on both rows: `FAIL status (restored): restoredAt is '2000-01-01T00:00:00Z', its seam gives ...` (the restored row is red on a field the restored state fills).
- AC4 (DW-57): in the demofail tree copy, the `DemoSetting.Remove()` line of `Installer.Install` is deleted, which must turn `--demo` part 2 red ("demo remains"). Then the cleanup's `LiftRule(.cleared)` block is deleted, which must turn it red ("the password rule is still set").
  - mutation: the `DemoSetting.Remove()` line deleted from `Installer.Install`, in a release-tree copy → `--demo` went red on part 2 only: `FAIL demo install that fails: demo remains` (one failed check, `demo_fail_seconds` 61).
  - mutation: the `Try { ... LiftRule(.cleared) ... } Catch {}` block deleted, in another release-tree copy → `--demo` went red on part 2 only: `FAIL demo install that fails: the password rule is still set: RES system 0|Check^OcuDocket.PasswordRule` (`demo_fail_seconds` 56). The unmutated tree passed (`demo_seconds` 173, `demo_fail_seconds` 61).
  - mutation: the `ServiceAccount.Remove()` line of `Installer.Install` deleted, in a release-tree copy → `--demo` went red on part 2 only: `FAIL demo install that fails: ocudocket_service remains`, after the new pre-state check passed (`demo install that fails: before the failing call the accounts demo and ocudocket_service exist`).
- AC5: one skeleton row is dropped from section 6, which must turn `addendum.test.sh` red naming the row.
  - mutation: the line of the row "A token issued before a restore, used after it" dropped from section 6 → `addendum.test.sh` runs this mutant and the check fails with `section 6 lacks the skeleton row 'A token issued before a restore, used after it'` (the test prints PASS for the mutant: the check was red on it). Five more section 6 mutants (another row, a row with no result, a row naming E-999, the x64 row without DW-1, the 36-hour row without DW-11) and the `E-125`/`E-126` mutants are in the same file.

**QA stage (2026-12-02), tier 1 only, no stack started:**
- (QA) `ci/tests/signature.test.sh` extended (closes DW-62): one mutant for each of the 16 seams that had none (declaration, error, ready, context, data-api, cube-build, subclasses, steps, state-version, state, press-records, service-account, demo-setting, after-install, dataset, scans), so all 31 seams have their own mutant. 43 PASS lines.
  - mutation (AC2, the 16 new mutants): the compare loop of `ci/signature.py` made to skip the `scans` seam (`if seam == "scans": continue` after `totals += len(expected)`) → `signature.test.sh` went red on `the ci/layers.py usage line changed: rc 0, wanted a FAIL line with 'seam scans: ...'`; restored from a copy (`cmp`, `git status --short` unchanged).
- (QA) `ci/tests/contract.test.sh` extended: `validate_node` on inline schemas for `enum`, `const`, `pattern`, `date-time`, `allOf`, `oneOf` with none and with two branches holding, an unresolved `$ref`, type lists and unknown types, `integer`/`number` against a boolean or a float, and `additionalProperties` as a schema (30 cases in one check).
  - mutation: `if held != 1:` replaced by `if held < 1:` in `ci/contract.py` (a `oneOf` with two holding branches passes) → `contract.test.sh` went red: `AssertionError: ({'oneOf': [{'type': 'string'}, {'enum': ['a']}]}, 'a', ['oneOf'], [])` and `FAIL validate: the inline keyword cases`; restored from a copy (`cmp`).
- (QA) `ci/tests/tier.test.sh` extended: a tier 3 probe class with two Test methods (a `Method` and a `ClassMethod`) and two others counts 2 methods.
  - mutation: the method-count expression of `ci/tier.sh` changed from `^(Class)?Method[[:space:]]+Test` to `^(Class)?Method[[:space:]]+` → `tier.test.sh` went red: `FAIL the method count: rc 0: class OcuDocket.Test.Tier3.ZzMethodsTest`; restored from a copy (`cmp`).
- (QA) `ci/tests/mcp-tests.test.sh` extended with a stub `npm` on the PATH: `npm ci --ignore-scripts` runs in `mcp/` before the tests when `mcp/package-lock.json` exists, a failing `npm ci` gives rc 1 and `FAIL mcp: npm ci failed`, no lock file means npm is not called, and a test file that does not load fails the run.
  - mutation: `--ignore-scripts` removed from the `npm ci` line of `ci/mcp-tests.sh` → `mcp-tests.test.sh` went red: `FAIL a package-lock.json: rc 0: PASS mcp: 1 tests: npm ci --no-audit --no-fund in mcp`; restored from a copy (`cmp`).

**Code review stage (2026-12-02), patches and their mutations (each restored from a copy, `cmp` and `git status --short` unchanged):**
- (CR, AC3) `ci/instance-changed.sh` counts `.dockerignore` and `.gitattributes` as instance code; `instance-changed.test.sh` isolates git (`GIT_CONFIG_GLOBAL=/dev/null`, `GIT_CONFIG_NOSYSTEM=1`, no signing, no hooks) and stops when a commit did not land.
  - mutation: `| .dockerignore | .gitattributes` cut from the case → `instance-changed.test.sh` went red: `a change of .dockerignore: rc 1: no instance code changed` (and `.gitattributes`).
  - mutation: the test's `commit()` made a no-op → `FAIL changed: the commit of src/OcuDocket/Core/X.cls did not land`.
- (CR, AC3) `package-files.test.sh` runs the tier2 decide step's shell with a stub gate (exit 0, 1, 2 → `run=true`, `run=false`, `run=true`) and requires the image pull before the tier in tier2 and tier3.
  - mutation: `run=true` and `run=false` swapped in a copy of the workflow (in-file case) → `decide step: exit 0 of ci/instance-changed.sh wrote 'run=false', not run=true`.
  - mutation: tier2's pull step cut from a copy (in-file `workflow_mutant`) → `tier2: the image is not pulled before the tier (pull nil`; tier3's pull step cut from `ci.yml` in place → the workflow check went red.
- (CR, AC5) `addendum.test.sh` requires 15 rows in section 6 instead of 15 skeleton rows in the spine, so the lead's Spine audit item 3 keeps it green.
  - mutation (in-file case): a spine copy with only the two pending skeleton rows passes, and with it a row dropped from section 6 → `section 6 holds 14 rows, fewer than the 15`.
- (CR, AC1 validator) `ci/contract.py`: a final `$` of a `pattern` matches only at the end, a `oneOf` branch's unknown keyword or unresolved `$ref` is reported, and an unknown `format` fails on any value.
  - mutation: `ecma_end(...)` removed from the pattern check → `contract.test.sh` red: `AssertionError: ({'type': 'string', 'pattern': '^[a-z]+$'}, 'abc\n', ['pattern'], [])`.
  - mutation: the `schema_problem` line of the `oneOf` loop deleted → red: `({'oneOf': [{'type': 'string', 'minLength': 20}, {'type': 'null'}]}, None, ['minLength'], [])`.
  - mutation: the unknown-format check put back under `isinstance(value, str)` → red: `({'type': 'integer', 'format': 'int64'}, 7, ['format'], [])`.
- (CR, AC2) `area-folders` also pins the base folder, the `.ts` suffix and the three import lines (`ci/seams.txt` 210 → 215 lines, by `print`); `signature.test.sh` adds two mutants.
  - mutation (in-file): `'src', 'app'` → `'src', 'areas'` in `gen-areas.mjs` → `FAIL seam area-folders: web/tools/gen-areas.mjs: expected const base = path.join(webDir, 'src', 'app');`; `Clock.Now` renamed → `FAIL seam clock: ... expected ClassMethod Now() As %String, found missing`.
- (CR, AC1) `status.test.sh` requires `capturedAt` and `restoredAt` to be times in both rows; `ci/tier.sh 2` passed after it (34 classes, 245 methods, both rows, 93 s).
- (CR, AC4) DW-57 part 2 requires the probe's own error text (it set the password rule, then failed), reads the `ocudocket/` folder before the call (must be 1) and after (must be 0), and requires `_SYSTEM` in the account listing after the call. `--demo` on a fresh release tree passed after it (32 PASS, 0 FAIL; part 2: the probe's own error, 9 accounts read after the call, the folder there before and gone after; `demo_fail_seconds` 56). The earlier AC4 mutation lines still stand (inference, not re-run: each deletes a cleanup line that runs after the probe failed, so the probe's own error is still returned and the same check goes red).
- (CR) Re-run after the patches, each in its own call: `ci/static-checks.sh` (31 seams, 215 lines), `signature` (45 PASS), `contract` (46), `instance-changed` (40), `addendum` (117), `package-files` (16), `tier` (25), `static-checks` (61), `tier-checks` (38), `ci/mcp-tests.sh` (`PASS mcp: 0 tests`); `ci/tier.sh 2` and `--demo` as above. No stack is left (`ci/stack.sh ls` empty).

**Shared surfaces:**
- the `ci.yml` jobs and steps (`package-files.test.sh`);
- the `static-checks.sh` check list and its PASS count;
- the default install run's checks, now without the unit pass (`tier-checks.test.sh`);
- `check_envelope`;
- the `--demo` assertions;
- `contract.py`'s subcommands;
- the addendum row pins and section 3;
- `ci/seams.txt` (every later seam change).

Standing criterion: every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The status call is checked over HTTP in a restored and a moved state against its contract and its seams (`ci/tier2/status.test.sh`, `ci/contract.py validate`). `ci/signature.py` pins 31 seams against `ci/seams.txt` in the static job. `ci/tier.sh 2|3` runs tiers by folder convention, `ci/instance-changed.sh` gates tier 2, `ci/mcp-tests.sh` runs the MCP tests, and `ci.yml` gains `tier2`, `tier3`, `install-probes` and `install-refusals` (triggers unchanged). `--demo` part 2 pins the DW-57 cleanup on a second stack. The addendum has E-125, E-126 and section 6; DW-1 and DW-11 are named pending.

**Files changed.** `ci/contract.py` (validate), `ci/signature.py` and `ci/seams.txt` (new), `ci/tier.sh`, `ci/tier2/status.test.sh`, `ci/instance-changed.sh`, `ci/mcp-tests.sh` (new), `ci/install-tier.sh` (unit pass moved out, `check_envelope` validates, `--demo` part 2), `ci/static-checks.sh` (section 7), `.github/workflows/ci.yml`, tests under `ci/tests/` (new: signature, tier, instance-changed, mcp-tests; changed: contract, static-checks, package-files, addendum), and the addendum.

**Review.** 28 finding rows: high 0, medium 7, low 21. Patched 6 mediums and 6 lows (contract file lookup, gate list and renames, tier.test.sh hermeticity, the run verdict as `unit_verdict` with 9 canned cases, the DW-57 pre-state, enum equality, date `fullmatch`, mutation lines, mutant expectations, a comment). Deferred 1 (16 seams without a per-seam mutant). Rejected 15 lows, each with its reason in the Review Triage Log.

**Follow-up review recommended: true.** More than one medium was patched. The unverified risk is that the patched gate list, `unit_verdict`, `same_json` and the DW-57 pre-state were checked by local tests and mutations only, not re-read by a second review.

**Verification.** `ci/static-checks.sh` rc 0 (signature check: 31 seams, 210 lines). Test files run and pass after the patches: `signature`, `contract`, `static-checks`, `tier`, `instance-changed`, `mcp-tests`, `package-files`, `addendum`, `tier-checks`; `ci/mcp-tests.sh` prints `PASS mcp: 0 tests`. `ci/tier.sh 2` passes (34 classes, 245 methods, 1 script, 93 s); `ci/tier.sh 3` prints `PASS tier 3: 0 tests`. `--demo` passes on a fresh tree (`demo_seconds` 172, `demo_fail_seconds` 56). The earlier handoff pass ran every install mode (`--no-bash` printed SKIP: port 52773 is taken on the Mac). No stack is left running. Slot A was not used; no class under `src/` changed.

**Residual risks.** No workflow has run on GitHub: the job gates, the 20 minute caps and the x64 times are unproven (DW-1). `--no-bash` is not measured here. DW-11 (36-hour saved copy) is an owner run.
