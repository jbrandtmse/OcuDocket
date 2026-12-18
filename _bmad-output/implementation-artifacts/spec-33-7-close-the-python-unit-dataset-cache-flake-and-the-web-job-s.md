---
title: "Close the python-unit dataset-cache flake and the web job's 500"
type: 'bugfix'
created: '2026-12-13'
status: 'done'
baseline_revision: '2791ed31177798b35c006adba05ba5bad1193845'
baseline_commit: '2791ed31177798b35c006adba05ba5bad1193845'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized, multiple-goals]
deferred:
  - summary: >-
      The status returned by CandidateKpiFixture.Unplant (and RecomputeTest.Unplant) is dropped by callers that use Do, so a failed web-job recycle during an unplant is seen only as later 500s.
    evidence: |-
      Unplant now returns the first error of BridgeTest.RemoveFile. ApproveFlowTest (Stage/Unstage), ApproveTest, ConfirmFlowTest, DecisionFlowTest, ListsRowsTest, MinimumDaysFlowTest and RecomputeTest.TearDown call it with Do. ApproveFlowTest and ApproveTest are held by Epic 32. web-jobs.test.sh would still see the failure as non-200 answers after the unstage.
    location: >-
      src/OcuDocket/Test/Tier3/Flow/ApproveFlowTest.cls:129
    severity: medium
  - summary: >-
      BridgeTest.RecycleWebJobs returns OK when any one registry entry closes its connections, so a failure on the active gateway entry is hidden when a stale old-host entry answers OK.
    evidence: |-
      Unverified. On fresh and reloaded stacks every entry closed after the transport fix, so no case where one entry fails and another succeeds was measured. The spec text says the first error is returned; the code returns it only when no entry closed and web jobs exist (registry entries of an old host name left by a reload were measured answering differently before the fix). Settle it by listing the entries' answers on a stack reloaded twice.
    location: >-
      src/OcuDocket/Test/Rules/BridgeTest.cls:RecycleWebJobs
    severity: medium (unverified)
---

<intent-contract>

## Intent

**Problem:** Two flakes stop the release run from being green on its first attempt. DW-578: the python-unit readers fail while another lane fills the shared host dataset cache, because every `dataset_cache.load_folder()` rewrites the shared `load/` folder and its cleanup removes another process's in-flight `.part` file. DW-503: a web job that called Python before a test stage answers `GET /v1/decisions` with 500, because the stage plants plug-in files into the instance's Python package and `Rules.Bridge` then refuses every Python call in a process that loaded other files (AD-1: only new processes run changed packages). The test code restarts the change item but never the web jobs.

**Approach:** Both fixes are on the test side, at the cause. The readers build their `load/` folder privately, so they never write, rename or remove anything in the shared cache. Every package write or removal a test makes goes through `BridgeTest.WriteFile` and a new `BridgeTest.RemoveFile`, and both close the web gateway's connections. The web jobs that loaded the old package then end, and the next request starts a new job. A forced test reproduces each flake red on the baseline and green after the fix.

## Boundaries & Constraints

**Always:**
- Keep `python/ocudocket_io/dataset_fetch.py`, `Rules/Bridge.cls` and `Api/Router.cls` unchanged. The cause of both flakes is in test code. The Bridge's refusal is AD-1's rule, and a user meets it only by copying packages without the restart AD-1 requires.
- `load_folder()` keeps its contract. It verifies every file's sha256 through `dataset_fetch.fetch`, makes no network request, and fails with the AssertionError that names `python3 -I ci/dataset.py fetch` whenever the shared cache lacks a verified file, even after an earlier call in the same process succeeded.
- A web-job recycle that fails is an error status from `WriteFile`/`RemoveFile`. It is never ignored.
- Record red-first. Run each forced test against the unchanged code before the fix and record its red (the forced reproduction the epic requires).
- Use one throwaway stack at a time (`ci/stack.sh`, a name that starts `e33`, never `tier2`), torn down by the session that started it. The scratchpad files are named `e33-*`.
- Python tests read no clock (AD-3, `ci/clock.py`). ObjectScript reads none outside `Core.Clock`.

**Never:**
- Edit a held file. That covers `ApproveFlowTest.cls`, `ShippingRulePlanTest.cls`, `OrderShortPartsPlanTest.cls`, `ci/dataset.py` and `ci/tests/dataset.test.sh` (see `held-files.txt`). Calling `ApproveFlowTest.Stage`/`Unstage` from a script is a read-only use.
- Retry, rerun or sleep to hide either flake. Never raise a limit without a measured basis.
- Restart the instance, reload a module in a running process, or touch `c50-slot-*`, the lead's `ocd-epic-33-tier2`, or another lane's stack.
- Change `ci/tier.sh`, `install.sh` or the product's error mapping (DW-10's logging is not this story's, see Design Notes).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| DW-578 forced: another process's in-flight file | Temp `OCD_DATASET_CACHE` holding a copy of the host cache's `upstream/`, plus a planted `load/supplier.csv.99999.part` | `load_folder()` returns a folder outside the cache base that holds every manifest file with its hash. The planted `.part` is still there, byte for byte | Baseline: the `.part` is removed (red) |
| DW-578 contract kept | Temp cache with one `upstream/` file missing, after a successful call in the same process | AssertionError naming `python3 -I ci/dataset.py fetch` | none |
| DW-578 under a concurrent fill | A copy of the cache. A loop of `ci/dataset.py fetch` into it runs while the reader tests run against it | Every reader test passes | Baseline: reader errors "has no verified" (recorded as data) |
| DW-503 forced: jobs loaded before the stage | Signed in as sam: 6 sequential plus 18 parallel `GET /v1/decisions`, all 200. Then `ApproveFlowTest.Stage(1)` | 9 sequential plus 18 parallel GETs: all 200 | Baseline: 500s (red, counts recorded) |
| DW-503 forced: jobs loaded during the stage | The same script after `ApproveFlowTest.Unstage()` | 9 sequential plus 18 parallel GETs: all 200 | Baseline: 500s |
| Gateway idle | No web job exists when a test writes a package file | `WriteFile` returns OK. Nothing is closed | none |

</intent-contract>

## Code Map

- `python/tests/dataset_cache.py` L12-30: `cache_folder()` (env `OCD_DATASET_CACHE`, else XDG/HOME, plus the manifest commit). `load_folder()` today calls `dataset_fetch.fetch(SUPPLIED, cache_folder(), opener=_offline, pause=0)`, which is the shared-cache writer. Its 39 call sites are in 26 test modules (`grep -rln 'load_folder()' python/tests`). They read the returned folder through `csv_files.read`. `test_agreement.py:22,277` calls it twice in one expression. `test_dataset_fetch.py:469` reads the shared `upstream/dataset/BOM.csv` directly (unchanged).
- `python/ocudocket_io/dataset_fetch.py` (product code, read only): `_write` L107-113 (`<path>.<pid>.part`, then `os.replace`). `fetch` L173-227: a stored `upstream/` file whose hash matches is reused without a request. Otherwise `opener(url)` runs and the hash is checked. `load/` is written L212-216, and the cleanup L217-226 removes every unnamed regular file directly in `load/`. This is the cause: another process's in-flight `.part` is removed, or our own remove of a file that is already gone raises, so a `problem` comes back. `url_of(source, path)` L34 maps an entry to its URL. An opener that maps that URL back to `<shared>/upstream/<path>` reads the verified shared bytes.
- `ci/tests/python-unit.test.sh` L23-26: runs `python3 -I ci/dataset.py fetch` (a shared-cache writer) first, then `unittest discover -s tests -t .` in one process. `ci/tests/dataset.test.sh:28` (held) is the other automated shared-cache fetch. Hosted CI runs tier 1 files one after another (`ci.yml` L39-47), so the race needs two lanes on one host.
- `ci/dataset.py` (HELD by Epic 21): `cache_folder(commit)` L43, `fetch()` L223-251 (`module.fetch(folder, target, opener=Counting(module))`).
- `src/OcuDocket/Rules/Bridge.cls` (read only): `Invoke` L123+ digests every regular file of `ocudocket`, `ocudocket_io` and `ocudocket_tools` (bytes, not times) at a process's first call. Afterwards it refuses with `RestartMessage` L15 when the digest differs. After an unplant the digest returns to the original, so a job that loaded *before* the plant recovers. A job that loaded *during* the plant refuses "for good". `Stale(sc)` L107.
- `src/OcuDocket/Api/Router.cls` L40-52 (read only): a status error maps to `internal` (500) and nothing is logged (DW-10).
- `src/OcuDocket/Test/Rules/BridgeTest.cls` (tier 2, not held): `WriteFile(relative, data)` L72-78 is the one writer every package plant uses (`ChangeFile` L82, `UnchangeFile` L92 and `RewriteFile` L99 go through it). `ProbePath`/`WriteProbe`/`RemoveProbe` L40-60 write `zz_bridge_probe.txt` directly, inside this class's own tier 2 tests only.
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls` (not held): `Plant` L756, `PlantJob` L766, `PlantDecision` L772 (all through `BridgeTest.WriteFile`). `Unplant` L778-785 deletes with `%File.Delete`. Every tier 3 flow class (`Parameter Fixture`) and `ApproveFlowTest.Stage` L325/`Unstage` L690 plant and unplant through it.
- `src/OcuDocket/Test/Flow/RecomputeTest.cls` (not held): `PackagePath` L296, `Plant` L302-310 (`WriteFile`), `Unplant` L313-318 (`%File.Delete`).
- Held plant paths, left as they are: `ShippingRulePlanTest` L135-136 (writes through `WriteFile`, so they recycle once it does) and L172/L451 (direct deletes). `OrderShortPartsPlanTest` L136 (`WriteFile`) and L170-171 (direct delete). Both are tier 2 and make no web call while planted (inference: no curl or HTTP in those classes). Their deletes restore the original digest.
- `irislib/%SYSTEM/CSP.cls` `GetGatewayRegistry()` L278. `irislib/%CSP/Mgr/GatewayRegistry.cls` `GetGatewayMgrs("a")` L26 (needs `%Admin_Manage:Use`). `irislib/%CSP/Mgr/GatewayMgr.cls` `CloseConnections("*")` L612. Measured in 33.3 on stack `ocd-epic-33-e33p`: before the close 6 of 12 GETs answered 500, after it 24 of 24 answered 200.
- `ci/tier3/approve.test.sh` L64-118: the pattern for the new script. That covers the env checks (`OCD_TIER_STACK`, `OCD_TIER_URL`, `OCD_TIER_ROOT`), the `session()` helper, the `staged` flag with a `trap cleanup EXIT` that calls `Unstage`, `curl -s -u sam:ocudocket`, and the `<name>_fails=` count with a non-zero exit.
- `.github/workflows/ci.yml` L140-191: the tier3 job comment, one "Story X added ... doubled and rounded up" line per term, and `timeout-minutes: 131`. `ci/tests/package-files.test.sh` L455-503: the `tier3_*` terms and the summed pin. Both files are free since Epic 18 merged.

## Tasks & Acceptance

**Execution:**
- `python/tests/test_dataset_cache.py` (new, written FIRST and run red on the unchanged helper) -- tier 1 tests of the I/O matrix's three DW-578 rows on a temp `OCD_DATASET_CACHE` (a `tempfile` copy of `cache_folder()/upstream`, the env restored in `tearDown`). (a) A planted `load/supplier.csv.99999.part` is untouched, and the returned folder is outside the cache base with every manifest file at its hash (`dataset_cache.manifest`/`hashlib`). (b) After a successful call, a cache missing one `upstream/` file raises the AssertionError naming the fill command. Header: what it pins and that it needs the host cache -- the forced reproduction of DW-578.
- `python/tests/dataset_cache.py` -- `load_folder()` builds `load/` through `dataset_fetch.fetch` into a target private to the process, under one `tempfile.mkdtemp` root that is removed at exit. Its opener reads `<cache_folder()>/upstream/<path>` for a URL, matching it through `dataset_fetch.url_of` and the manifest entries, and raises `OSError` for anything else, so hashes are still checked. Each call re-verifies the shared cache (the contract above). Reusing one private build per process is allowed only if a grep shows that no test writes under the returned folder; otherwise build per call. Update the module docstring -- removes the shared-cache writes that are DW-578's cause.
- `ci/tier3/web-jobs.test.sh` (new; run it on the baseline classes first and record the red) -- the I/O matrix's DW-503 rows over HTTP as sam (the approve.test.sh pattern). Before the stage: 6 sequential GETs, then 18 parallel `GET /v1/decisions`, all 200 (otherwise FAIL "precondition"). Then `ApproveFlowTest.Stage(1)` in a session, with a trap that runs `Unstage`, and 9 sequential plus 18 parallel GETs, all 200. Then `Unstage` (clear the flag) and 9 plus 18 GETs, all 200. It prints `web_jobs_stage_seconds=`, `web_jobs_after_stage=<ok>/<n>`, `web_jobs_after_unstage=<ok>/<n>`, `web_jobs_seconds=` and `web_jobs_fails=<n>`, and exits non-zero when n > 0. The header states what it pins.
- `src/OcuDocket/Test/Rules/BridgeTest.cls` -- add `ClassMethod RecycleWebJobs() As %Status`. For each manager of `$System.CSP.GetGatewayRegistry().GetGatewayMgrs()` it calls `CloseConnections("*")` and returns the first error (OK when there are none). `WriteFile` calls it after a successful save and returns its status. Add `ClassMethod RemoveFile(relative As %String) As %Status`, which deletes the package file when it exists (the same path rule as `WriteFile`) and then calls `RecycleWebJobs`. Doc comments state the contract (AD-1: changed packages run only in new processes) -- DW-503's fix in the one writer.
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls` -- `Unplant` removes both files through `BridgeTest.RemoveFile`. The `Plant` doc comment says web jobs are recycled -- covers every tier 3 stage and unstage.
- `src/OcuDocket/Test/Flow/RecomputeTest.cls` -- `Unplant` removes its three files through `BridgeTest.RemoveFile` -- the same rule for the other non-held plant path.
- `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh` -- add the tier3 term for `web-jobs.test.sh`. Use the measured local `web_jobs_seconds` from a fresh uncapped stack, doubled and rounded up to whole minutes. That is one comment line in the tier3 job, `timeout-minutes` raised by the term, and `tier3_webjobs` in the summed pin with its basis comment -- the CI time-limit rule's per-test term.

**Execution, needs held-file grant (only if the lead has recorded the grant under Design Notes before implement; otherwise change nothing here and write "lock: grant not given" in the Auto Run Result):**
- `ci/dataset.py` -- in `fetch()`, around `module.fetch(...)` when `to` is not given, take `fcntl.flock(LOCK_EX)` on `<base>/<commit>.lock`, the file beside the commit folder (never inside `load/`). Document it in the docstring. Pin it in `python/tests/test_dataset_cache.py`: load `ci/dataset.py` by path, wrap its module's `fetch` so that it attempts `LOCK_EX|LOCK_NB` on a second open of the lock file, and expect `BlockingIOError`. Mutation: drop the flock call → red.

**Acceptance Criteria:**
- Given the unchanged helper and classes, when `test_dataset_cache.py` and `web-jobs.test.sh` run, then each goes red for the cause recorded in Design Notes, and the red is recorded in Verification (forced reproduction, both DWs).
- Given the fix, when `bash ci/tests/python-unit.test.sh` runs while a loop of `ci/dataset.py fetch` fills the same cache, then every reader test passes and nothing under `<cache>/load/` is written by a reader (DW-578).
- Given a web job that answered `GET /v1/decisions` before a stage, when `ApproveFlowTest.Stage(1)` and then `Unstage()` run, then every later GET answers 200 (`web_jobs_fails=0`) (DW-503).
- Given the changed `BridgeTest`, `RecomputeTest` and `CandidateKpiFixture`, when `BridgeTest`, `RecomputeTest`, `ListsRowsTest` (tier 2) and `ConfirmFlowTest` (tier 3) run alone on fresh stacks, then they pass, and `approve.test.sh` and `confirm.test.sh` still pass.
- Given the tier3 job, when `ci/tests/package-files.test.sh` runs, then the summed timeout pin includes the web-jobs term with its measured basis.

### Review Findings

Code review 2026-12-13 (layers: blind hunter, edge-case hunter, verification gap, acceptance auditor; full-opus). 34 rows, 13 entries after grouping: 0 high, 4 medium, 9 low. 10 patched, 2 filed in the ledger (DW-722, DW-723), DW-712 closed there; rejected rows below.

- [x] [Review][Patch] DW-711: the callers that are not held dropped `Unplant`'s status, so a failed removal or recycle showed only as later 500s (medium; acceptance auditor, blind hunter, verification gap). Hooks now return it, test methods assert it, the `Unstage` helpers return it and `confirm.test.sh`'s trap checks it like `minimum-days.test.sh` [src/OcuDocket/Test/Tier3/Flow/ConfirmFlowTest.cls, DecisionFlowTest.cls, MinimumDaysFlowTest.cls, src/OcuDocket/Test/Flow/ListsRowsTest.cls, ConfirmTest.cls, RecomputeTest.cls, ci/tier3/confirm.test.sh]. The held callers (`ApproveFlowTest`, `ApproveTest`, Epic 32) are routed: DW-711 `routed owner=burndown`.
- [x] [Review][Patch] `web-jobs.test.sh` could not see a failed unstage: `RES unstaged ok` was printed whatever `Unstage` did, and a removal that failed left the files planted while the after-unstage burst still read 27/27 (medium; verification gap, edge-case hunter, blind hunter). The session now reads that both plug-in files are gone, else the step fails and the trap unstages again [ci/tier3/web-jobs.test.sh:132].
- [x] [Review][Patch] Nothing pinned the rule that a recycle that reached no gateway while web jobs exist is an error, nor the "Gateway idle" row (medium; verification gap, blind hunter). The rule is `BridgeTest.RecycleOutcome`, pinned by `TestARecycleThatClosedNothingWhileWebJobsExistIsAnError` [src/OcuDocket/Test/Rules/BridgeTest.cls:RecycleOutcome].
- [x] [Review][Patch] `WebJobCount` counted only idle web jobs (`Routine = '%SYS.cspServer2'`), so busy jobs did not count (low; edge-case hunter, blind hunter). It counts `JobType = $$$CSPSRV` [src/OcuDocket/Test/Rules/BridgeTest.cls:WebJobCount].
- [x] [Review][Patch] The written basis of the web-jobs term cited a 135 s run that is not recorded, mixed reloaded and fresh stacks and gave the stage no measured time (low; acceptance auditor, verification gap, blind hunter). Both comments now give the nine recorded runs and the review's stage time; the term stays 5 [.github/workflows/ci.yml:178, ci/tests/package-files.test.sh:495].
- [x] [Review][Patch] The `RecycleWebJobs` doc comment claimed "a request in flight is never cut", which nothing measured (low; acceptance auditor, blind hunter). Removed [src/OcuDocket/Test/Rules/BridgeTest.cls:RecycleWebJobs].
- [x] [Review][Patch] The same comment said 9 requests at the same moment were enough for #7913; Design Notes (f) recorded ok after 5 to 7 s for 9 and #7913 after 18 (low; blind hunter). Corrected to 18.
- [x] [Review][Patch] `TestRemoveFileOfAFileThatIsNotThereIsOK` asserted "and still nothing is there", which `RemoveFile` cannot make false (low; verification gap). Removed.
- [x] [Review][Patch] The implement and QA records give two results (2 and 4 failures) for one described mutation of `load_folder` (low; verification gap, blind hunter). The review applied the exact edit and wrote its line under Verification.
- [x] [Review][Patch] Rule 2: `RemoveFile` and `FileProbePath` repeated the package path rule of `WriteFile`, `ReadFile` and `RecomputeTest.PackagePath` (low; review). One `BridgeTest.PackagePath`; `RecomputeTest.PackagePath` delegates to it.
- [x] [Review][Defer] Two `ci/dataset.py fetch` runs into one host cache can still remove each other's in-flight `load/` part file, DW-578's mechanism between two fetches (medium; acceptance auditor, blind hunter) [ci/dataset.py:fetch] — deferred: out of the footprint while Epic 21 holds `ci/dataset.py`; DW-722 `routed owner=burndown`. AC 2 as worded was run in this review and passed (Verification).
- [x] [Review][Defer] DW-712: `RecycleWebJobs` is OK when any one registry entry closes (low; acceptance auditor, blind hunter) [src/OcuDocket/Test/Rules/BridgeTest.cls:RecycleWebJobs] — deferred: measured on a stack reloaded twice: every entry names 127.0.0.1:52773, the one gateway, and each closed, so an OK from any entry closes it; DW-712 `wontfix-theoretical` (real only with a second web gateway).
- [x] [Review][Defer] Consumers of `Plant` and `Stage` not re-run since `WriteFile` recycles web jobs: the install tier's `--log` case (`decision-log.spec.ts`) and `ci/install-tier/decisions.sh` (low; acceptance auditor, blind hunter) — deferred: DW-723 `wontfix-accepted` with `reopen_if`.

Rejected:
- `false` `RecycleWebJobs` pays two 5 s attempts for each unreachable inactive entry (acceptance auditor): the inactive entries answered in 4 to 91 ms, since each falls back to 127.0.0.1:52773 (measured above).
- `false` a caller without `%Admin_Manage` gets `<INVALID OREF>` (edge-case hunter): it is a loud error, and every caller is a privileged test or stack session.
- `false` AC 4's other arms have no `mutation:` line (verification gap): one demonstrated mutation per AC; AC 4's is the `RemoveFile` mutation.
- `false` `TestWriteFileSavesAndRemoveFileDeletesAPackageFile` depends on the stack's gateway state (verification gap): asserting that a real recycle succeeds on a stack is its intent; the outcome rule is now pinned apart.
- `false` the new 131 mutant of `package-files.test.sh` duplicates the Story 14.1 one (acceptance auditor): same edit, but each names its own term; no harm named.
- `false` the `Version = "0.0.0"` workaround (acceptance auditor, informational): test code only, on an in-memory manager object that is never saved, its status still checked; `%CSP.Mgr.GatewayMgrImpl.SendUpdateCmd` chooses the transport by that build number.
- `low` the older transport counts a non-200 answer as closed (edge-case hunter): the gateway answered 200 on every stack; a guard after the close has no sound signal, and `web-jobs.test.sh` shows such a case as 500s.
- `low` `web-jobs.test.sh`'s trap sends its restore sessions to /dev/null (edge-case hunter): failure paths only, the same as the sibling scripts; a guard for a case not shown.
- `low` `test_dataset_cache` copies the whole shared `upstream/`, which may hold another lane's part file during a cold fill (verification gap): cold fills only, and the fix rewrites the copy.
- `false` the sha256 check of the test's own `upstream/` copy cannot fail (verification gap): it checks the test's input, the host cache, which a corrupt file would fail.
- `false` DW-711's caller list leaves out `ConfirmTest` (verification gap, blind hunter): moot, `ConfirmTest` is patched; the fix would edit the spec under review.

## Spec Change Log

## Review Triage Log

### 2026-12-13 - Review pass
- verdicts: 23 findings (rows; findings several layers made share one row) - high 0, medium 3, low 13, false 6, maybe-false 1
- findings:
  - `[medium]` `[patch]` web-jobs.test.sh: the steps are set before the read is confirmed, so an empty read exits 1 with the steps still changed (blind hunter, edge-case hunter, verification-gap) - read and set in one session, confirm the `RES steps=` line before `steps_changed`, restore in the trap; patched.
  - `[low]` `[patch]` web-jobs.test.sh: the precondition burst's `web_jobs_answer` lines are cut by `tail -n 1` (blind hunter, edge-case hunter, verification-gap) - the burst output is printed like the other two; patched.
  - `[low]` `[reject]` web-jobs.test.sh: `$1`/`$2` unset if `burst` dies (edge-case hunter) - `burst` always prints its last line, and an unbound variable fails the script loudly, not silently.
  - `[medium]` `[defer]` the `%Status` of `Unplant` is dropped by every `Do` caller (blind hunter, verification-gap, edge-case hunter, intent auditor) - real for a recycle that fails during an unplant; the callers include held `ApproveFlowTest` and `ApproveTest` (Epic 32); the web-jobs after-unstage burst still shows it as non-200; deferred.
  - `[low]` `[reject]` `RemoveFile` recycles when the file is not there, so Unplant recycles on every call (blind hunter) - a recycle on a healthy gateway took about a millisecond (measured); web_jobs_seconds covers the plant and unplant calls of the real flow; no cost shown.
  - `[maybe-false]` `[defer]` `RecycleWebJobs` is OK when any one entry closes (blind hunter, edge-case hunter) - not shown to occur after the transport fix; what would settle it is in the deferred item.
  - `[low]` `[reject]` `WebJobCount` SQL failure counts as web jobs existing, a throw skips the remaining entries (edge-case hunter) - the failure direction is an error, not a hidden one, and nothing shows a throw.
  - `[low]` `[reject]` dead inactive entries may wait 10 s each (edge-case hunter) - not measured on any stack after the fix; all entries answered in a millisecond.
  - `[low]` `[patch]` `package-files.test.sh` mutant values and labels still read 131 minus a term after the total became 136 (blind hunter, edge-case hunter) - each mutant raised by 5 so it again equals 136 minus its labeled term; the test passes (76 PASS).
  - `[low]` `[reject]` `UnchangeFile` leaves its stash when the recycle fails (edge-case hunter, verification-gap) - a recycle failure there is an error the test sees; the stash is a process-private global.
  - `[low]` `[reject]` private `upstream/` leaks on SIGTERM; a stale `upstream/` reused (edge-case hunter) - the private folder is removed before every call, and a leaked temp folder in the OS temp area is harmless.
  - `[low]` `[reject]` a missing host cache gives a raw error in `test_dataset_cache` setUp; the "not changed" listing compares only names and sizes (edge-case hunter) - the header says the test needs the host cache, and the hash check in the first test covers a same-size rewrite.
  - `[low]` `[reject]` the docstring says no test writes under the returned folder and no test checks it (blind hunter) - a grep of the 26 reader modules found only reads; a test that asserts it would be a test of other tests.
  - `[medium]` `[patch]` BridgeTest has no test of RemoveFile or the idle row (verification-gap, intent auditor) - `TestWriteFileSavesAndRemoveFileDeletesAPackageFile` and `TestRemoveFileOfAFileThatIsNotThereIsOK` added; mutation recorded and red.
  - `[low]` `[patch]` no mutation lines for the cache-contract tests and for `CandidateKpiFixture.Unplant` (verification-gap) - lines written after applying each mutation (red 2 of 4; `web_jobs_after_unstage=0/27`); `RecomputeTest.Unplant` recorded as not observed by a test.
  - `[low]` `[reject]` the DW-578 concurrent-fill run cannot fail on the defect (verification-gap, intent auditor) - the spec records it as data; the planted-file test is the pin.
  - `[low]` `[reject]` held classes' direct deletes (`ShippingRulePlanTest`, `OrderShortPartsPlanTest`) bypass `RemoveFile` (intent auditor) - the spec names them as left alone and tier 2 with no web call while planted.
  - `[false]` `[reject]` the baseline did not show the unstage red (intent auditor) - recorded in the evidence: the unstage row of the baseline did not reproduce, the after-stage row did.
  - `[false]` `[reject]` the `Version = "0.0.0"` assignment is not in the intent (intent auditor) - the intent asks that web jobs end; the property is how the registry manager reaches the gateway, and its mutation is recorded red.
  - `[false]` `[reject]` the new tests exercise the fix only through held-class Stage/Unstage (intent auditor) - web-jobs.test.sh calls Stage/Unstage read-only, as the spec says.
  - `[false]` `[reject]` the remaining descriptive readings of the intent auditor and the fixes already recorded above - no finding.
  - `[false]` `[reject]` `test_dataset_cache` copies the real cache rather than the shared one (intent auditor) - the spec names a temp copy.
  - `[false]` `[reject]` the `rmtree` on every call could be a one-time build (blind hunter) - the spec allows either; each call re-verifies the cache, which the contract needs.

## Design Notes

**Causes (reused from 33.3's plan, re-measured only by the forced tests):**
- DW-578: 33.3 found the cause by reading the code, not by a run. The forced test plants the in-flight file the cleanup removes, so it confirms the mechanism deterministically. The concurrent-fill run is data.
- DW-503: 33.3 reproduced it on `ocd-epic-33-e33p`. Probes A4 and A5 gave bursts of 6 of 18 and 15 of 18 answers of 500 after `Stage`. With 6 GETs before `PlantDecision`, 9 of 9 later GETs answered 500. After `CloseConnections("*")`, 24 of 24 answered 200.
- A web job that loaded Python *before* the plant refuses only while the files are planted. One that loaded *during* the plant refuses after the unplant, for good. So both the plant and the unplant recycle.

**Why test-side, and no product change.** AD-1 says: "After the Python packages change on an instance, the instance is restarted. Nothing reloads a module in a running process." The Bridge's refusal enforces that rule. Recycling web jobs starts new processes and reloads nothing, so it is consistent with AD-1. No user path changes package files on a running instance without the restart, so the product's behavior is not the fault, and no Planner decision is needed.

**For the lead (not planned here).** The epic context's "and logs the stale-package refusal (DW-10)" is product code (`Router.OnPreDispatch`) and does not cause either flake. DW-10 is `wontfix-accepted` with `reopen_if=a 500 internal answer in CI ... whose cause the instance's logs cannot show`, and DW-503's 500 meets that probe. Whether to reopen DW-10 and route it is the lead's and the Planner's call (product code).

**Held-file grant (optional hardening, DW-578):**
- Needs held-file grant: `ci/dataset.py`: `fetch()`: wrap the host-cache `module.fetch(folder, target, opener=opener)` call (only when `--to` is not given) in an exclusive `fcntl.flock` on `<cache base>/<commit>.lock`, opened `a+`, held until `fetch` returns. Add one docstring sentence: "Two fetches into one host cache run one after the other (a lock file beside the commit folder)."
- Without the grant the story stands. After the fix, readers never write the shared cache, which removes the observed failure (reader tests, 2026-12-10 and 2026-12-11). What remains is two lanes' `ci/dataset.py fetch` overlapping, from `python-unit.test.sh:23` and the held `dataset.test.sh:28` (about 0.5 s each on a warm cache, inference). One fetch can then remove the other's in-flight `.part`, and that python-unit run fails at "the dataset fetch failed". That has not been observed. Lanes whose branches still carry the old helper keep writing the shared `load/` until they merge this fix.
- A lock in `python-unit.test.sh` alone was rejected. It would not cover `dataset.test.sh`, and once `ci/dataset.py` takes the lock it would deadlock, because the parent and the child would lock two descriptions of one file.

**Governing ADs:**
- AD-1: the package changes only with new processes, and nothing reloads a module.
- AD-3: no clock read in python or ObjectScript. The script uses the shell's `$SECONDS`, as approve.test.sh does.
- AD-16: the script signs in as sam with HTTP Basic, the existing tier 3 pattern.
- AD-22: tier 1 for the cache and tier 3 for the web jobs.
- AD-23: stacks only through `ci/stack.sh`.
- Checked against U-214: approve.test.sh's script pattern and `BridgeTest.WriteFile` violate no AD.

**Reuse (Rule 2):**
- `BridgeTest.WriteFile` is extended. `RemoveFile` replaces the two copies of exists-then-delete in `CandidateKpiFixture.Unplant` and `RecomputeTest.Unplant`.
- `load_folder` keeps `dataset_fetch.fetch` as its one verifier. It is not a copy of it.
- `web-jobs.test.sh` carries its own `session()` and trap, as every `ci/tier3` script does. No shared tier 3 shell library exists, and creating one is out of scope.

**Integration ACs:**
- Consumer `ci/tier3/web-jobs.test.sh` (through `ApproveFlowTest.Stage`/`Unstage`, then `CandidateKpiFixture`, then `BridgeTest.WriteFile`/`RemoveFile`) reads the recycle and observes 200 from every web job.
- Consumer `ci/tests/python-unit.test.sh` (through the 26 reader modules) reads the private `load_folder()` and passes during a concurrent fill.
- Consumes: `dataset_fetch.fetch`/`url_of`, `%CSP.Mgr.GatewayRegistry`/`GatewayMgr`, `ApproveFlowTest.Stage`/`Unstage` (read only), `CandidateKpiFixture`.
- Consumed-by: Story 33.4 (re-bases the tier3 limit and reads `web_jobs_seconds`), Story 30.5 (the green release run), and `web/browser/decision-log.spec.ts` (`--log`, Stage after a reset). Its stage-before-sign-in workaround (17.4 note 8) stays as it is.

**Decided in-stage:**
- (a) The cached `epic-33-context.md` was reused, as the stage prompt says.
- (b) The forced web-jobs check is a new tier 3 script, not part of approve.test.sh. The unstage half needs GETs after `Unstage`, which approve.test.sh's trap runs only at exit, and a separate script stays self-contained.
- (c) The script uses `Stage(1)`, the smallest real test stage, rather than a bare `PlantDecision`, so it observes the ledger's own trigger.
- (d) `BridgeTest`'s own probe helpers stay as they are. They are tier 2, make no web call while planted, and their removal restores the digest.
- (e) The time-limit term is added now, because a new script without a term breaks the CI time-limit rule. 33.4 re-bases the limit later.
- (f) `RecycleWebJobs` still closes the gateway's connections, but sends the command over the older of the registry manager's two transports. Measured on a fresh `ci/stack.sh up` stack (one registry entry, host name of the container, 127.0.0.1:52773, which is the container's own web server): `CloseConnections("*")` answered ok in about 1 ms while the gateway held few web jobs (after 3 requests, and in a row twice), and answered #7913 after 10 s (two attempts of 5 s: host name, then 127.0.0.1) after 18 requests at the same moment; 9 at the same moment gave ok after 5 to 7 s, 4 gave ok in 1 ms. The failing calls never reached the gateway (no line in its log, no TCP connection from the calling process to port 52773 while it waited, `ss`), while a plain `curl` ping of the same gateway (the `sys_ping` request with a pending command) and a `%Net.HttpRequest` to the same URL answered in under 1 ms in the same state and the gateway logged "Successful 'Close Connection(s)' operation". A session process waited in `CSPGWClientRequest` of `%SYS.cspServer3` (state HANG), the raw client the manager uses from gateway build 1352; the manager's older branch (taken when its in-memory `Version` property is below build 1352) sends the same command with `%Net.HttpRequest`. Setting `manager.Version = "0.0.0"` on the manager object (not saved: a new object from the registry shows `661.2601.1859` again) made `CloseConnections` answer ok in about 1 ms in the failing state, on the fresh stack and on a reloaded stack. Why the raw client waits is inside a deployed routine and not read (inference: it is the client, not the gateway, the web server or the web jobs; the gateway was never reached). Also measured: clearing the leaked pending requests, ending the `cspServer3` process of connection 0, and waiting 100 s with the connections open did not help (only a close of the connections did). Not used: `$SYSTEM.Process.Terminate` on idle web jobs (the previous attempt: the second `Stage` after an `Unstage` failed with a coded error internal), a retry, a sleep. A recycle where no manager closed and web jobs exist (`%SYS.ProcessQuery`, routine `%SYS.cspServer2`) is still an error, with the first manager's error or, when the registry is empty, a message of its own. `RecycleWebJobs`'s doc comment states this.

**Ledger:** DW-578 is addressed by the python tasks and AC 2. DW-503 is addressed by the BridgeTest, fixture and script tasks and AC 3.

**Footprint:**
- In the footprint: `python/tests/**`, `src/OcuDocket/Test/**`, `ci/tier3/**`, `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh`.
- No footprint extension. No held file is edited unless the grant above is given.

## Verification

Shared surfaces:
- The path `dataset_cache.load_folder()` returns: 39 call sites, and no test asserts it.
- `BridgeTest.WriteFile`'s behavior, used by `CandidateKpiFixture`, `RecomputeTest`, `ShippingRulePlanTest` and `OrderShortPartsPlanTest`. It now also closes web connections.
- `CandidateKpiFixture.Unplant`, used by every tier 3 flow class, `ApproveFlowTest.Unstage`, `ci/install-tier/log.sh` and `decision-log.spec.ts`.
- The tier 3 script set and the job's time-limit pin (`ci/tests/package-files.test.sh`, the `ci.yml` comment).

Every test added or changed passes on a fresh environment, in either order.

Throwaway environment (never a slot), one stack at a time:
- Set up with `S=<tmp>/claude-501/s/251290080426/scratchpad; export TMPDIR=$S OCD_STACK_ROOT=$S`. `docker compose ls -a | grep ocd-epic-33` must show nothing of yours (the lead's `ocd-epic-33-tier2` is left alone and not counted).
- Start a stack with `bash ci/stack.sh up --name e33w > $S/e33-w-up.log 2>&1` and read `url=`. Tear it down with `bash ci/stack.sh down --name e33w`.
- Run the tier 2 classes on a second stack, `e33x`, after `e33w` is down (split by tier).
- Load a mutation into the stack only (`bash ci/stack.sh reload --name <s>` from the mutated tree). Restore the file by copy or `git checkout -- <file>`, and check that `git status --short` is unchanged.

**Commands:**
- `cd python && PYTHONDONTWRITEBYTECODE=1 python3 -I -B -m unittest discover -s tests -t . -p test_dataset_cache.py` (loop): pass, with red recorded on the unchanged helper first.
- `bash ci/tests/python-unit.test.sh > $S/e33-7-pyunit.log 2>&1; echo rc=$?`, then `grep -E 'FAIL:|ERROR:' $S/e33-7-pyunit.log` (loop): rc=0, nothing.
- Concurrent fill (once on the baseline before editing `dataset_cache.py`, once after):
  - Copy the host cache: `mkdir -p $S/e33-7-cache && cp -R ~/.cache/ocudocket/dataset/90f15b90705043aab2cd79092db925acc3604a62 $S/e33-7-cache/` (the supplied manifest's commit).
  - In one call: `(for i in $(seq 300); do OCD_DATASET_CACHE=$S/e33-7-cache python3 -I ci/dataset.py fetch >/dev/null 2>&1; done) & (cd python && OCD_DATASET_CACHE=$S/e33-7-cache PYTHONDONTWRITEBYTECODE=1 python3 -I -B -m unittest discover -s tests -t . > $S/e33-7-race-<k>.log 2>&1; echo rc=$?); wait`.
  - Record the error count on the baseline. After the fix the run passes.
- `bash -n ci/tier3/web-jobs.test.sh && bash ci/static-checks.sh && python3 -I ci/clock.py check` (loop): pass.
- `OCD_TIER_STACK=e33w OCD_TIER_URL=<url> OCD_TIER_ROOT=$PWD bash ci/tier3/web-jobs.test.sh > $S/e33-w-webjobs-<k>.log 2>&1; echo rc=$?` (loop, on a fresh stack): `web_jobs_fails=0`. Run it first with the baseline classes and record the red counts.
- mutation: the body of `RecycleWebJobs` returns `$$$OK` without closing → `web-jobs.test.sh` red on `web_jobs_after_stage` (AC 3).
- mutation: `load_folder` targets `cache_folder()` again → `test_dataset_cache` red on the planted `.part` (AC 2).
- `OcuDocket.Test.Tier3.Flow.ConfirmFlowTest` alone on `e33w` through `DebugRunTestCase("OcuDocket/Test", "<class>", "/nodelete")` in `bash ci/stack.sh session --name e33w SC` (once): all passed. Then `approve.test.sh` and `confirm.test.sh`, one per call (once): `*_fails=0`.
- On `e33x` (tier 2), one class per call (once): `OcuDocket.Test.Rules.BridgeTest`, `OcuDocket.Test.Flow.RecomputeTest`, `OcuDocket.Test.Flow.ListsRowsTest`, all passed.
- `bash ci/tests/package-files.test.sh` and `bash ci/tests/tier.test.sh` (loop): pass.
- `docker compose ls -a | grep ocd-epic-33` (once, at the end): none of this stage's stacks.

Implementation evidence (implement stage, 2026-12-13):
- Red first, `python/tests/test_dataset_cache.py` on the unchanged helper: 4 run, 2 failures (the planted `.part` is removed and the shared cache is written); green after the fix: 4 run, OK.
- Red first, `ci/tier3/web-jobs.test.sh` on the baseline classes (`up --ref HEAD`, stack e33w): 24 of 24 before the stage, `web_jobs_after_stage=0/27` (all 500), `web_jobs_after_unstage=27/27`, `web_jobs_fails=1`. The unstage row did not reproduce: jobs that loaded before the plant recover once the files are gone.
- Green on a reloaded stack: `web_jobs_after_stage=27/27`, `web_jobs_after_unstage=27/27`, `web_jobs_fails=0` (`web_jobs_seconds` 111, 136, 141).
- Concurrent fill (300 `ci/dataset.py fetch` beside the full unittest run, private cache copy): baseline tree 1744 tests OK (the flake did not trigger in that run, data only); fixed tree 1748 tests OK. `bash ci/tests/python-unit.test.sh`: 1748 tests, rc=0. `ci/static-checks.sh`, `ci/clock.py check`, `ci/tests/package-files.test.sh` (76 PASS, new mutant at 131) and `ci/tests/tier.test.sh` (75 PASS): pass.
- On a reloaded stack: `ConfirmFlowTest` all passed, `approve.test.sh` approve_fails=0, `confirm.test.sh` confirm_fails=0, `BridgeTest` (121 asserts), `RecomputeTest` (192) and `ListsRowsTest` (35) all passed.
- CLOSED (was OPEN RISK, measured): the first `CloseConnections` call of the registry's manager answered #7913 on a stack fresh from `ci/stack.sh up` once the gateway held many web jobs. Cause and fix are under Design Notes `Decided in-stage` (f). On fresh stack `e33w` (`up`, no reload, no `--ref`) with the fixed `BridgeTest`: `web-jobs.test.sh` run twice in a row gave `web_jobs_after_stage=27/27`, `web_jobs_after_unstage=27/27`, `web_jobs_fails=0` (`web_jobs_seconds` 112, then 57). `ConfirmFlowTest` 3 tests, 0 failed; `approve.test.sh` approve_fails=0; `confirm.test.sh` confirm_fails=0; `ApproveFlowTest.Stage(1)`, `Unstage`, `Stage(1)`, `Unstage`, `Stage(1)`, `Unstage` in one session: every Stage returned OK (the second and third too).
- On a second fresh stack `e33x`: `BridgeTest` 12 tests, `RecomputeTest` 14 and `ListsRowsTest` 6, 0 failed each. After `ci/stack.sh reload --name e33x` on it: `web-jobs.test.sh` `web_jobs_after_stage=27/27`, `web_jobs_after_unstage=27/27`, `web_jobs_fails=0` (`web_jobs_seconds` 132). `package-files.test.sh`, `tier.test.sh`, `static-checks.sh` and `clock.py check` pass (python untouched).
- mutation: the first statement of `BridgeTest.RecycleWebJobs` is `Quit sc` (no close) -> `web-jobs.test.sh` red on `web_jobs_after_stage=0/27` (AC 3); reverted by copy.
- mutation: the line `Set manager.Version = "0.0.0"` is removed from `BridgeTest.RecycleWebJobs` (the newer transport again) -> on a stack that had run the script before, `web-jobs.test.sh` red, `web_jobs_after_unstage=0/27`, `web_jobs_fails=1` (AC 3); restored by `cp` from a scratchpad backup, `git status --short` unchanged.
- mutation: `dataset_cache.load_folder` targets `cache_folder()` again (no private folder, no re-read) -> `test_dataset_cache` red, 4 run, 2 failures (AC 2); reverted by copy.
- mutation: `ci.yml` tier3 timeout back at 131 (without the 33.7 term) -> `package-files.test.sh` red on `tier3 timeout: 131`.
- mutation: `BridgeTest.RemoveFile` skips the delete (the condition `'##class(%File).Delete(path)` replaced by `0`) -> `BridgeTest` red on `TestWriteFileSavesAndRemoveFileDeletesAPackageFile`, assertion "and the file is gone" (matrix row "Gateway idle: WriteFile returns OK", RemoveFile path); restored by `cp`, `git status --short` unchanged.
- mutation: `dataset_cache.load_folder` no longer removes the private `upstream/` before `dataset_fetch.fetch` (the `shutil.rmtree` line removed, so a later call does not re-verify the shared cache) -> `test_dataset_cache` red, 4 run, 2 failures: `test_a_cache_missing_a_verified_file_fails_with_the_fill_command_even_after_a_call_succeeded` and `test_a_cache_file_that_does_not_match_its_hash_fails_with_the_fill_command`; the other two stay green; restored by `cp`.
- mutation: `CandidateKpiFixture.Unplant` back to the original delete (`%File.Delete` of the `RecomputeTest.PackagePath`, no `RemoveFile`, no recycle) -> `web-jobs.test.sh` red on `web_jobs_after_unstage=0/27` (all 27 answered 500), `web_jobs_fails=1`; `web_jobs_after_stage=27/27` stays green (the plant still recycles); restored by `cp`, reloaded, green again (`web_jobs_after_unstage=27/27`, `web_jobs_fails=0`).
- Not observed by any test: `RecomputeTest.Unplant` (tier 2, no web call while planted) has no test that observes its recycle. It is the same `BridgeTest.RemoveFile` that `web-jobs.test.sh` pins through `CandidateKpiFixture.Unplant`.
- Review patches (2026-12-13): (1) `BridgeTest` gained `TestWriteFileSavesAndRemoveFileDeletesAPackageFile` and `TestRemoveFileOfAFileThatIsNotThereIsOK` (a probe file `ocudocket_tools/zz_bridge_file_probe.txt` of their own, deleted directly by both hooks so a failed assertion leaves nothing): the class alone on fresh stack `e33w` ran 14 tests, all passed (12 before); with the `RemoveFile` mutation one test fails, and after the restore and a reload 14 of 14 pass again. (2) The two cache-contract tests go red under the `load_folder` re-verify mutation, no smaller mutation was needed. (3) On fresh stack `e33w` (`up`, no `--ref`) `web-jobs.test.sh` on the current tree: `web_jobs_after_stage=27/27`, `web_jobs_after_unstage=27/27`, `web_jobs_fails=0` (`web_jobs_seconds` 102); with the `Unplant` mutation `web_jobs_after_unstage=0/27`, `web_jobs_fails=1` (red, so the unplant half is pinned); restored, `web_jobs_after_unstage=27/27`, `web_jobs_fails=0` (`web_jobs_seconds` 127). Stack `e33w` torn down.
- Docker at the end: only the lead's `ocd-epic-33-tier2`.

QA stage (2026-12-13), no test added; every AC already has a pinning test whose red the implement stage observed:
- (QA) AC 1 and 2 (DW-578): `python/tests/test_dataset_cache.py` (4 tests) green on the fixed helper in a private-cache run; re-observed here.
- (QA) mutation: `dataset_cache.load_folder` targets `cache_folder()` again -> `test_dataset_cache` red, 4 run, 4 failures (all four tests), AC 2; restored by copy, `git status --short` empty.
- (QA) AC 3 (DW-503): `ci/tier3/web-jobs.test.sh` pins it (bash -n ok); its mutations (`RecycleWebJobs` no close -> `web_jobs_after_stage=0/27`; `Unplant` back to a plain delete -> `web_jobs_after_unstage=0/27`) were observed by the implement stage on a stack and not re-run (stage instruction: no long series).
- (QA) AC 4: `BridgeTest` (`TestWriteFileSavesAndRemoveFileDeletesAPackageFile`, `TestRemoveFileOfAFileThatIsNotThereIsOK`) pins WriteFile and RemoveFile; the `RemoveFile` mutation (delete skipped) was observed red by the implement stage.
- (QA) AC 5: `ci/tests/package-files.test.sh` green; mutation: `ci.yml` tier3 `timeout-minutes: 136` -> 131 -> `package-files.test.sh` red on "tier3 timeout: 131 (... + 5 for Story 33.7 = 136)"; restored by copy, `git status --short` empty.
- (QA) Gaps left as they are: `RecomputeTest.Unplant`'s recycle and the status of `Unplant`/`RemoveFile` on a failed delete are observed by no test (the first rides on the same `RemoveFile` that `web-jobs.test.sh` pins; the second is already deferred).

Code review (2026-12-13), one stack at a time (`TMPDIR` and `OCD_STACK_ROOT` under the scratchpad):
- DW-712 measured on stack e33c (`up`, then `reload` twice, 18 GETs before each listing): `GetGatewayMgrs("b")` held 1, then 2, then 3 entries, every one at 127.0.0.1:52773 (the container's own web server, the one gateway; the old host names state `i`, the current one `a`), and `CloseConnections("*")` with `Version = "0.0.0"` answered ok on each, in 1 to 91 ms. An OK from any entry closes that one gateway, so "OK when one entry closed" hides no failure on a stack.
- `WebJobCount` by job type: on fresh stack e33t after 12 GETs, `JobType = 27` (`$$$CSPSRV`) counted the same 12 jobs as the old routine filter (all idle at that moment).
- AC 2 as worded: `bash ci/tests/python-unit.test.sh` with `OCD_DATASET_CACHE` on a copy of the host cache, while a loop of 300 `ci/dataset.py fetch` filled the same copy: PASS, 1748 tests; 0 loop fetches failed.
- Fresh stack e33t (tier 3, after the review patches, one per call): `web-jobs.test.sh` `web_jobs_stage_seconds=103`, `web_jobs_after_stage=27/27`, `web_jobs_after_unstage=27/27`, `web_jobs_seconds=111`, `web_jobs_fails=0`; `confirm.test.sh` `confirm_fails=0` and no cleanup failure; `minimum-days.test.sh` `minimum_days_fails=0`; `ConfirmFlowTest` 3 tests, `DecisionFlowTest` 5, `MinimumDaysFlowTest` 1, all passed.
- Fresh stack e33u (tier 2, one per call): `BridgeTest` 15 tests, `RecomputeTest` 14, `ConfirmTest` 26, `ListsRowsTest` 6, all passed.
- mutation: `BridgeTest.RecycleOutcome` answers `$$$OK` whatever it is given (its first line `Quit $$$OK`) -> `BridgeTest` red on `TestARecycleThatClosedNothingWhileWebJobsExistIsAnError` (4 assertions; the other 14 tests pass): the rule that a recycle that reached no gateway is an error, and the "Gateway idle" row; restored by `cp`, `git status --short` and `git diff --stat` unchanged.
- mutation: `CandidateKpiFixture.Unplant` ends with an error status -> `ListsRowsTest` red, 6 of 6 tests, each with the error raised by `RowsOf` and logged from `OnAfterOneTest` (DW-711: the callers surface `Unplant`'s status); restored by `cp`, tree unchanged.
- mutation: `CandidateKpiFixture.Unplant` recycles without deleting (`RemoveFile` replaced by `RecycleWebJobs`) -> `web-jobs.test.sh` red: "the stack was not unstaged: with plug-in files left: ocudocket/kinds/zz_test_decision.py", `web_jobs_fails=1`, while `web_jobs_after_unstage=27/27` (the burst alone does not see a removal that failed); restored by `cp`, tree unchanged.
- mutation: `python/tests/dataset_cache.py` back to its baseline text (`git show 2791ed31:python/tests/dataset_cache.py`: `load_folder` fills `cache_folder()` with the offline opener) -> `test_dataset_cache` red, 4 run, 2 failures: `test_an_in_flight_part_file_of_another_process_stays_and_the_folder_is_private` ("the shared load/ folder lost another process's in-flight file") and `test_the_shared_cache_is_not_changed_by_a_call` (AC 1 and AC 2); restored by `cp`, tree unchanged. The QA line above with 4 failures came from another edit that is not recorded exactly; this line is the reproducible one.
- F-14 after the last patch: `bash ci/tests/python-unit.test.sh` PASS, 1748 tests; `bash ci/static-checks.sh` rc=0. Also `ci/tests/package-files.test.sh` 76 PASS, `python3 -I ci/clock.py check` rc=0, `bash -n` of both changed scripts.
- Docker at the end: no `ocd-epic-33` stack.

## Auto Run Result

Status: done
Blocking condition: none
lock: grant not given

Summary: DW-578 is closed on the test side: `python/tests/dataset_cache.py` `load_folder()` builds its `load/` folder in a process-private temp folder through `dataset_fetch.fetch` with an opener that reads the verified shared cache, so a reader never writes, renames or removes anything in the shared cache. DW-503 is closed on the test side: `BridgeTest.WriteFile` and the new `BridgeTest.RemoveFile` call the new `BridgeTest.RecycleWebJobs`, which closes the web gateway's connections (through the registry manager's older transport, measured, see Design Notes (f)); `CandidateKpiFixture.Unplant` and `RecomputeTest.Unplant` remove through `RemoveFile`.

Files changed:
- `python/tests/dataset_cache.py`: private load folder.
- `python/tests/test_dataset_cache.py` (new): 4 tier 1 tests of the cache contract and the planted in-flight file.
- `src/OcuDocket/Test/Rules/BridgeTest.cls`: `RecycleWebJobs`, `WebJobCount`, `RemoveFile`, `WriteFile` recycles; two new tests and a probe helper.
- `src/OcuDocket/Test/Product/CandidateKpiFixture.cls`, `src/OcuDocket/Test/Flow/RecomputeTest.cls`: `Unplant` through `RemoveFile`, returning a status.
- `ci/tier3/web-jobs.test.sh` (new): the DW-503 forced script.
- `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh`: tier3 term of 5 (timeout 131 to 136), mutant values re-derived.

Forced tests (red, then green): `test_dataset_cache` red on the unchanged helper (4 run, 2 failures), green after (4 OK). `web-jobs.test.sh` red on the baseline classes (`web_jobs_after_stage=0/27`, all 500; the unstage row did not reproduce on the baseline), green on fresh and reloaded stacks (27/27 and 27/27, `web_jobs_fails=0`, 57 to 141 s). Concurrent fill: baseline 1744 tests passed (flake not triggered, data only), fixed tree 1748 passed.

Review findings: patches applied 5 (steps restore, precondition output, mutant values, two BridgeTest tests, mutation lines); deferred 2 (see frontmatter); rejected findings with reasons are in the Review Triage Log.

Verification: `bash ci/tests/python-unit.test.sh` 1748 tests rc=0; `ci/static-checks.sh`, `ci/clock.py check`, `ci/tests/package-files.test.sh` (all PASS), `ci/tests/tier.test.sh`, `bash -n ci/tier3/web-jobs.test.sh` pass. On fresh stacks: `BridgeTest` 14 tests, `RecomputeTest` 14, `ListsRowsTest` 6, `ConfirmFlowTest` 3, `approve.test.sh` and `confirm.test.sh` `*_fails=0`; Stage/Unstage three times in one session all OK. Mutations recorded under Verification, each observed red and reverted.

Footprint extensions: none. Held files untouched. Follow-up review recommended: false.

Residual risks: the `Version = "0.0.0"` property on the registry manager relies on the manager choosing its transport by that property (measured, not read from source); callers that ignore the `Unplant` status (deferred); one registry entry's failure hidden when another closes (deferred, unverified). DW-10 (logging the stale-package refusal) is not touched and stays the lead's call.
