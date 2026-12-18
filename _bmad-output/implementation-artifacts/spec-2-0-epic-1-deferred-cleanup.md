---
title: 'Story 2.0: Epic 1 deferred cleanup: the install''s repeat and rerun cases'
type: 'bugfix'
created: '2026-12-02'
status: 'done'
baseline_revision: 'f191feefb91f79d22bd5ea9d5a286b1110c30398'
baseline_commit: 'f191feefb91f79d22bd5ea9d5a286b1110c30398'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-retro-2026-12-03.md'
warnings: [oversized, multiple-goals]
deferred:
  - summary: >-
      The container-side time arithmetic of install.sh's marker read (stat, the boot time, field 20 of process 1's stat, CLK_TCK) is run by no test with a stale marker on a real container; the tier-1 fakes answer the numbers.
    evidence: |-
      A wrong field index or tick rate that makes the computed start too early leaves every marker counted, and every test stays green (the fresh-marker install-tier cases and the fakes pass either way).
    location: >-
      install.sh:107-136
    severity: medium (unverified)
  - summary: >-
      The refused-repeat row of the matrix (a gate refusal after the record moved before the gate, inside IPM's transaction) has no test of its own.
    evidence: |-
      The row rests on E-90 (the rollback takes the record back) and needs a refusal on an installed stack; no second dataset exists until Epic 21, and --adapter covers a successful repeat only.
    location: >-
      src/OcuDocket/Ops/Installer.cls Install
    severity: low

---

<intent-contract>

## Intent

**Problem:** A repeat or retried install can gate one dataset and load another (R-1), can read an empty instance as one that held data (R-2), and can leave `sign-in.json` disagreeing with the shared account's password after a later step fails (R-3). On the host side, `install.sh` can report an earlier run's `failed` marker (R-11), names a local account under the demo setting (R-12), and gives up after 600 s while the installer may still be inside its own waits (R-20, DW-73). Epic 18's demo host and a juror's rerun take these paths.

**Approach:** Record the configuration before the dataset gate; decide "held data" from the table counts; snapshot `sign-in.json` before the install touches it and put it back on a failed repeat inside the caller's transaction; keep rotating the passwords on a successful repeat (decided below, with a test that the screen still signs in after a reload); and in `install.sh` accept only a marker newer than the container's current start, print a demo line under the demo setting, and make the wait ceiling cover the installer's own waits, with a tier-1 tripwire.

## Boundaries & Constraints

**Always:** Every new or changed install case runs on a throwaway stack (`ci/stack.sh`, `ci/install-tier.sh`), never on slot A. `Installer.Install` keeps AD-12's step order after the gate, and the demo setting keeps AD-16's order: the rule is lifted first and set last. A password never appears in output, a log or a file other than `sign-in.json` (the demo tier's existing scan keeps passing). `install.sh` stays bash 3.2 and holds no install logic (AD-17). The `ci/seams.txt` signatures stay as they are (only a contract story edits that file).

**Never:** Touch `demo/**` or the Epic 18 worktree. Store, log or keep any password anywhere new: the snapshot of `sign-in.json` lives only in a local variable of `Install`. Plan or fix R-7, R-8, R-13, R-14, R-16, R-18, R-19 (Story 2.5) or split `install-tier.sh` or the installer (Story 2.6). Change the README parts in `docs/readme/` or what `reset.sh` does. Read a clock in the installer (AD-3).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| R-1 repeat with another recorded dataset | Installed stack; `^OcuDocket.Config("dataset")` set to `zz-recorded` (no such folder); `OCUDOCKET_DATASET` unset, so the default `supplied` is configured | `Install()` returns 1; afterwards the recorded dataset is `supplied` | Before the fix the gate reads `zz-recorded` and stops with the no-dataset message |
| R-1 refused repeat | Repeat whose configured dataset the gate refuses, inside IPM's transaction | Stops with the gate's message; IPM's rollback takes the new record back (E-90) | None added |
| R-2 empty instance, manifest with no `LoadBOM` entry | Bare clean stack, IPM install from a tree copy whose manifest has no bill-of-materials entry, no expected file | Installs: 16 dataset `CHECK` lines, the bill-of-materials table empty, no figure stop | Before the fix: the figure stop with the "held data" detail |
| R-2 instance that holds data | Any manifest table count above 0 and no earlier install | Held is 1; with no reference figures the figure stop stands (`--ipm unchecked` unchanged) | Unchanged |
| R-3 failed repeat inside a transaction | Demo stack; in one session `TSTART`, `Install()` fails at a declaration after `WriteSignIn`, `TROLLBACK` | `sign-in.json` holds the password it held before the call, and that password signs in (token, 200) | The restore is best effort, like the other failure-path steps: its error never replaces the step's error |
| R-3 failed repeat with no transaction | Demo stack; `Install()` called directly fails at the same declaration | `sign-in.json` holds the new password, and it signs in (the account change stood, so the new file stands) | None |
| R-3 service credential after a failed repeat | The two rows above | A read through `OcuDocket.Product.DataApi` with the stored credential still answers | Measured. If it is refused, stop with `## Clarification Needed` (see Design Notes): do not change how the credential is rotated |
| R-3 successful repeat | Demo reload (`ci/stack.sh reload`) | `sign-in.json` holds a new password that signs in; the old one answers 401; `demo.spec.ts` passes again in Chromium after the reload | None |
| R-11 stale marker | `failed` older than the container's current start, then healthy | `install.sh` does not print it; it waits on and exits 0 | None |
| R-11 fresh marker | `failed` newer than the container's current start | Printed, exit 1 (as today) | None |
| R-12 demo setting | `.env` holds `OCUDOCKET_DEMO=1` | Closing lines: `Open:` and `Sign in:  Enter the demo`; no `User:` line, no README password line | `OCUDOCKET_DEMO` unset or `0`: the closing lines as today |
| R-20 / DW-73 ceiling | `install.sh` source and the installer's wait constants | The default ceiling is at least the sum in Design Notes | Tier-1 tripwire fails when a constant or a new install-time command breaks it |

</intent-contract>

## Code Map

- `src/OcuDocket/Ops/Installer.cls` -- `Install` L112-L156: the gate (`Dataset.Check` L117) and `Held` (L118) run before `Config.Record()` (L119), which is R-1. `EnsureShared`/`RemoveStale`/`WriteSignIn` L122-L124 run before the later steps, and the failure path (L138-L154) restores no file, which is R-3. `Held` L290-L293 reads the plan's name, which is R-2. `WriteSignIn` L161-L188 is the sibling for the restore. `CommandWait` L55, `ListedWait` L58 and `StartChanges` L523-L542 (60 polls, literal) feed R-20. The class doc L1-L2 claims "a repeated run changes nothing that is already right".
- `src/OcuDocket/Core/Config.cls` -- `Dataset()` L97-L100 reads the recorded id first; `Record()` L179-L215 writes the configured one and validates every value. Read only.
- `src/OcuDocket/Product/Dataset.cls` -- `Check` L233-L236 wraps `Decide` L308-L333, which already outputs `manifest`, `counts` and `plan`. `Plan` L148-L173 answers `main` for an empty instance when the manifest has no `LoadBOM` entry. `Check`'s signature is pinned in `ci/seams.txt` L203. Read only.
- `src/OcuDocket/Ops/ServiceAccount.cls` L30-L41 (`Raise`: a new password and credential on every run) and `src/OcuDocket/Ops/DemoSetting.cls` L68-L76 (`EnsureShared`: a new shared password on every run). Read only; their rotation stays.
- `src/OcuDocket/Test/Ops/InstallerTest.cls` -- `TestInstallRecordsItsEndLast` L51-L110 pins the step order and the failure-path tail by source text; `TestHeldIsTrueOnlyForAFirstInstallThatHoldsData` L112-L121 pins the old `Held`. Pure, so it runs on slot A.
- `install.sh` -- `max_wait` L39 (600, documented in the header L10-L12 and L18-L19); the unchecked `cat .../failed` L192-L199; closing lines L218-L223 print `User: $account` and the README password whatever the demo setting; `env_value` L66-L81 reads `.env`.
- `reset.sh` L84-L91 -- the freshness pattern R-11 follows (a marker counts only when newer than the run's own reference). Read only.
- `docker/before-start.sh` L19 removes `failed` only when the container starts; `docker/after-start.sh` writes `failed`. Read only.
- `ci/tests/install-sh.test.sh` -- the fake docker L58-L104 (`exec` answers `cat` of `*/failed` by `$6`); cases at L153-L159 and L188-L195 assert `User:`; the failed case L226-L232.
- `ci/tests/failure-chain.test.sh` L1-L20, L154-L162 -- joins before-start and `install.sh` through its own fake docker; its fake must answer `install.sh`'s new marker read.
- `ci/install-tier.sh` -- `--adapter` repeat L1883-L1901 (the R-1 home); `--ipm` case list L266-L290 and the cases `unchecked`/`loaded` (L150-L167 header) as the pattern for a new `nobom` case; `--demo` helpers L2689-L2735 (`signin_read`, `demo_login`, `demo_sc`), step 5 L2979-L3000, step 6 reload L3002-L3015, and part 2's run-time probe `ZzFailAfterRule` L3163-L3181 (the pattern for this story's probe); header L1-L200 documents every case.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Ops/Installer.cls` -- In `Install`: call `Config.Record()` first, then the gate as `Dataset.Decide(Config.Dataset(), .manifest, .counts, .plan)` (the body of `Check`, which keeps its pinned signature), then `Set held = ..Held(earlier, .counts)`. Change `Held` to `Held(earlier As %Boolean, ByRef counts) As %Boolean`: 1 only when no earlier install ended and some count is above 0. Before `RemoveStale`, read the bytes of `PackageFolder()_"web/sign-in.json"` into a local when the file exists. In the failure path, when `earlier` is true and `$TLevel > 0` held at entry, put those bytes back (best effort, in a `Try`). Add `Parameter ChangesWait = 60` and use it in `StartChanges`. Rewrite the class doc and `Install`'s doc so they say what the code does: the record comes first, a repeat sets new passwords (service account; under the demo setting the shared and the image's accounts), and the file is restored on a failed repeat inside a transaction -- R-1, R-2, R-3, DW-73.
- `src/OcuDocket/Ops/Installer.cls` -- Factor the file write of `WriteSignIn` into a private helper that the restore also calls (Rule 2: extend `WriteSignIn`, no second copy of the folder and stream code). `WriteSignIn`'s signature and output stay byte for byte.
- `src/OcuDocket/Test/Ops/InstallerTest.cls` -- Update `TestInstallRecordsItsEndLast`: the record comes before the gate; `Held(earlier, .counts)` comes after the gate and before `CheckFigures`; the snapshot comes before `RemoveStale`; the tail allows the restore, under `earlier` and the transaction test. Replace the `Held` test with a table: no counts, all zero, one table above zero, and an earlier install ended. Add a test that `WriteSignIn` still writes exactly `{"demo":false}` and the demo form after the refactor (the existing tests may already pin it; keep them green).
- `install.sh` -- R-11: read the marker in one `docker compose exec`. The first line holds two epoch-second numbers read inside the container: the marker's modification time and the container's current start (process 1's start time, or Docker's `State.StartedAt`, converted in the container). The rest is the marker's text. Accept the marker only when its time is later than the start. R-12: when `env_value OCUDOCKET_DEMO` is `1`, print `  Sign in:  Enter the demo` in place of the `User:` line, and omit the README-password line. R-20: raise the default of `OCUDOCKET_INSTALL_WAIT` to 1080 and document its derivation in the header. Keep every other message, flag and override.
- `ci/tests/install-sh.test.sh` -- Extend the fake docker for the new marker read (it answers a canned `<mtime> <start>` line plus the text). Add these cases: a stale marker (older than the start) then healthy gives exit 0 with the text not printed; a fresh marker gives exit 1 with the text printed (the existing case, kept); `.env` with `OCUDOCKET_DEMO=1` prints `Sign in:  Enter the demo` and no `User:` or `README`; `OCUDOCKET_DEMO=0` prints `User:` as before. Add a ceiling case that parses the default from `install.sh` and `ChangesWait`, `CommandWait` and `ListedWait` from `Installer.cls`, counts the non-test classes under `src/OcuDocket/` with `Parameter InstallOrder` of 1 or more, and fails unless default >= 300 + ChangesWait + CommandWait x commands + ListedWait + 120, with a message naming both numbers -- R-11, R-12, R-20, DW-73.
- `ci/tests/failure-chain.test.sh` -- Make its fake docker answer `install.sh`'s new marker read itself, and not run it on the host, because the in-container commands are GNU/procps commands. It answers with the real `failed` file's modification time and a start time that its `up`/`restart` records before it runs before-start, so "the capture copy fails" still passes. Update its header if the join's description changes.
- `ci/install-tier.sh` -- `--adapter`: before the existing repeat, set `^OcuDocket.Config("dataset")="zz-recorded"`. Assert `RES install 1|` and that the recorded dataset is `supplied` afterwards (R-1). `--ipm nobom` (new, added to the default `--ipm` list and the usage line): a bare stack and a tree copy whose manifest drops its `LoadBOM` entry, then the README IPM blocks over the shipped tree (no expected file). Assert success, the 16 main tables at their counts, `SC_Data.BOM` at 0, the 16 `CHECK` lines and no figure stop (R-2). `--demo`: write a run-time probe declaration `ZzFailRepeat` into the demo copy (on `ZzFailAfterRule`'s pattern) that fails only while `^OcuDocket.Test("failRepeat")` is set. After step 5, add step 5b: the flag, `TSTART`, `Install()`, `TROLLBACK`, kill the flag. Assert that the call failed with the probe's message, that `sign-in.json`'s password is unchanged and signs in, and that a `DataApi` read with the credential answers. Add step 5c: the same with no transaction. Assert a new password in `sign-in.json` that signs in, and that the `DataApi` read answers. After step 6, run `demo.spec.ts` again in Chromium (R-3). Update the header for every changed case. Every password stays masked.

- [x] [Ruling] R-3, the service account on a repeat (lead ruling 2026-12-03, veto window, see Design Notes item 3): on a repeat install, when the service account's stored interoperability credential still signs in (checked with the same data API client call the adapter check uses, no new place that stores or prints a password), the installer keeps that password and credential and does not rotate them; it rotates only on a first install or when the stored credential is refused. A failed repeat inside a transaction then leaves the service account untouched, so `--demo` 5b keeps its `DataApi` read assertion and it must pass. Add a tier 2 or install-tier assertion that a successful repeat leaves the service credential unchanged and still signing in, with its `mutation:` line. The shared demo account keeps the rotation and `sign-in.json` restore already specified.

**Acceptance Criteria:**
- Given an installed stack whose recorded dataset is `zz-recorded` and whose configured dataset is `supplied`, when `Install()` runs again, then it returns 1 and the recorded dataset is `supplied`. `--adapter` goes red when the record is moved back after the gate (R-1).
- Given a clean bare instance and a manifest with no bill-of-materials entry, when the IPM install runs, then it installs with no figure stop. `--ipm nobom` goes red when `Held` ignores the counts (R-2).
- Given a demo stack and a repeat that fails after `WriteSignIn`, with or without a transaction, when the call returns (and the transaction rolls back), then the password in `sign-in.json` signs in as `demo`. `--demo` 5b goes red without the restore, and 5c goes red when the restore ignores the transaction test (R-3).
- Given a successful demo reload, when the screen is opened again, then `demo.spec.ts` passes in Chromium with the new password, and the old password answers 401 (R-3, rotation decided).
- Given `install.sh`, when the marker is stale, the demo setting is on, or the ceiling falls below the installer's waits, then `install-sh.test.sh` shows the behavior in the matrix (R-11, R-12, R-20, DW-73).
- Given this story's changes, when the install tier and tier 2 run on throwaway stacks, then the default install, the demo install and `--ipm clean` still pass.

### Review Findings

Code review, 2026-12-03 (first review; full-opus tier; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). Measured outside the layers: on a throwaway stack, `ci/stack.sh reload` (the package manager's load in after-start, a repeat inside IPM's transaction) left `ocudocket_service`'s password change time and the stored credential unchanged, and `ServiceAccount.Works()` answered 1 before and after, so the lead's ruling (U-39) holds on the real repeat path. After the patches, on throwaway stacks from a fresh tree: `--demo` (both parts, 48 checks), `--marker`, `--adapter` (28 checks) and `ci/tier.sh 2` (34 classes, 247 methods) pass; `InstallerTest` 16 of 16 on slot A; `install-sh.test.sh`, `failure-chain.test.sh`, `package-files.test.sh` and `ci/static-checks.sh` pass. Mutations are in `## Verification`.

- [x] [Review][Patch] (med) The reload's account check measured "changed again" against the service account's password change, which a repeat now keeps, so it passed whether or not the reload gave the image's accounts new passwords (AD-16, "a reload included") [ci/install-tier.sh accounts_lines, --demo step 6] — `accounts_lines` takes an optional reference; step 6 passes the instance's UTC time read just before the reload.
- [x] [Review][Patch] (med) Step 5c moved step 6's baseline: a reload that put the saved copy back and did not rotate the shared password still passed, because the saved copy's password differs from 5c's [ci/install-tier.sh --demo step 6] — the reload's password must also differ from the first install's (the saved copy's), and that one must answer 401 too.
- [x] [Review][Patch] (med) No check that the real repeat path keeps the service account: every "kept" assertion called `Install()` from a session, none went through after-start's package load [ci/install-tier.sh --demo step 6] — step 6 now reads the service account's password change time before and after the reload (equal) and reads through the data API with the stored credential.
- [x] [Review][Patch] (med, Rule 2) `wait_unhealthy` in `--marker` was a near-copy of `wait_healthy` with the predicate turned round [ci/install-tier.sh wait_healthy] — `wait_healthy` takes an optional `not`, and `--marker` calls it.
- [x] [Review][Patch] (low) Fixed passwords for the service account in the tests (`--adapter` refused-credential case, `ServiceAccountTest`) [ci/install-tier.sh --adapter; src/OcuDocket/Test/Product/ServiceAccountTest.cls] — generated in the session with `ServiceAccount.NewPassword()`, never printed, as `lu_control_pw` already is.
- [x] [Review][Patch] (low) `TestInstallRecordsItsEndLast` searched the restore condition without `$$$ISERR(sc)`, so a restore on success stayed green at tier 1; one message said "before" for an "after" check [src/OcuDocket/Test/Ops/InstallerTest.cls] — the search includes `If $$$ISERR(sc)`; the messages say what is checked.
- [x] [Review][Patch] (low) `read_failure`'s equal-second and unreadable-times branches had no test [ci/tests/install-sh.test.sh] — two cases, both printed with exit 1.
- [x] [Review][Patch] (low) The ceiling counter dropped every file when the checkout path holds `/Test/`, and missed a quoted value or a keyword list (`Parameter Step = "0";` is the repository's own style) [ci/tests/install-sh.test.sh count_install_commands] — paths relative to the folder; quotes and `[ ... ]` accepted; the fixture sits under a folder named Test and holds a quoted, keyworded command.
- [x] [Review][Patch] (low) `--marker`'s stale case never checked that the stale file survived install.sh in the same container start [ci/install-tier.sh --marker] — it does now (the file's text, `State.StartedAt` unchanged).
- [x] [Review][Patch] (low) `--marker` evaluated a sed range with no end check, so a changed closing line would run the rest of install.sh in the tier's shell [ci/install-tier.sh --marker] — the text is evaluated only when it ends with the command's `cat` line.
- [x] [Review][Patch] (low) Step 8's password scan left out 5c's shared password, the one in effect before the reload [ci/install-tier.sh --demo step 8] — scanned too.
- [x] [Review][Patch] (low) Stale text: the reload re-run's comment spoke of an open page (each test opens a new one); `ci.yml` said the IPM job has eight cases; `package-files.test.sh`'s header left `--marker` out [ci/install-tier.sh; .github/workflows/ci.yml; ci/tests/package-files.test.sh].
- [x] [Review][Patch] (low, Rule 19) AC 6 (the default install, the demo install and `--ipm clean` still pass) had no `mutation:` line [spec ## Verification] — `Held` answering `'earlier` turned `--ipm clean` red; the line is recorded.
- [x] [Review][Defer] (low) A VM clock step after the container start (a Mac waking from sleep) moves `/proc/stat` btime later, so a failure of the current run can read as stale and install.sh waits the full ceiling [install.sh marker_command] — deferred: DW-78, wontfix-accepted, reopen_if probe in the ledger (inference, not measured).
- [x] [Review][Defer] (low) The 1080 s ceiling outlasts the healthcheck's `start_period: 600s`, so a valid install slower than about 615 s shows `health unhealthy` while it still completes [docker-compose.yml:18] — deferred: DW-79, wontfix-accepted (out of footprint; the measured install takes 49 s).

Rejected:
- `Works()` treats a transport failure as a refusal (acceptance-auditor): low; with the web path down the declarations fail too, and rotating then is what every repeat did before this story; a fix adds branches.
- The adapter's fail line prints raw session output (acceptance-auditor): false; `adapter_lines` keeps only `RES` lines.
- An equal-second marker counts as fresh; unreadable times count (acceptance-auditor, edge-case-hunter): by design, the safe direction (install.sh's comment; earlier triage); now pinned by two cases.
- Spec text not updated after the ruling (Approach, a matrix row, Code Map, footprint list, frontmatter `deferred:`) (acceptance-auditor): the fix edits the spec under review; the Spec Change Log and Design Notes item 3 record the ruling. Reported to the lead.
- `CommandWait` cannot turn the ceiling red today (verification-gap): by design (0 install-time commands); the counter's fixture covers the counting.
- Run-order dependence of `--adapter`'s refused repeat and `--demo` 5b/5c (verification-gap): each mode is one scenario on a stack it starts; by design.
- A repeat that fails with no caller transaction keeps the new record (edge-case-hunter): both real paths run inside IPM's transaction (Design Notes item 2; matrix row R-1 refused repeat).
- No `sign-in.json` before a repeat that fails in a transaction (edge-case-hunter): needs the file deleted by hand; low, a fix adds a branch.
- The caller commits after a failed repeat (edge-case-hunter): IPM rolls back a failed load; earlier triage.
- Bill-of-materials rows outside a manifest with no `LoadBOM` entry (edge-case-hunter): by design ("any manifest table count above 0").
- The credential names another user (edge-case-hunter): only `Grant` writes it, with `..#Name`; theoretical.
- `.env` value with a trailing space, a comment or `export` (edge-case-hunter): low; `env_value` reads every key the same way; a fix changes a shared helper.
- `Exists(...,.u)` reads a cached object (edge-case-hunter): false; `Security.Users.Modify` saves through the same in-memory object, and the implement stage's mutation (`RunDeclarations` always raising) turned `svckept` red.
- An inherited `InstallOrder` is not counted (edge-case-hunter, blind-hunter): low; a fix needs the class hierarchy.
- The closing lines read `.env`, not the instance's recorded setting (blind-hunter): low; needs `OCUDOCKET_DEMO` changed on an existing volume; a fix reads the container.

## Spec Change Log

- 2026-12-03, implement intent gap (round 1 of 3): service credential refused after a failed repeat in a transaction. Lead ruling (veto window): keep a working service password on a repeat; see Design Notes item 3 and the `[Ruling]` task. Status reset to `in-progress`; the first pass's uncommitted implementation stays in the tree and is part of this story's diff.

## Review Triage Log

### 2026-12-03 — Review pass
- verdicts: 29 findings — high 0, medium 2, low 27, false 0, maybe-false 0
- findings:
  - `[low]` `[reject]` Record before the gate leaves the record after a refused install (blind, edge) — by design: the matrix row and Design Notes say the record comes first and IPM's rollback takes it back (E-90); fixing it edits the intent.
  - `[low]` `[reject]` Held ignores a table outside the manifest (blind) — by design: the matrix says "any manifest table count above 0".
  - `[medium]` `[defer]` The marker arithmetic in the container is run by no test with a stale marker (blind, edge, verification-gap) — closing needs a real container with an aged marker; deferred with the probe in the frontmatter.
  - `[low]` `[reject]` 5b and 5c do not assert the password rule is back on (blind) — the rule's return is pinned by the earlier failure-after-the-lift step; a second assertion adds no new risk.
  - `[low]` `[reject]` Install doc says "inside a transaction" where the code also needs `earlier` and a file (blind) — the doc names the earlier install in the same sentence.
  - `[low]` `[reject]` ReadSignIn and PutSignIn have no unit test of their own (blind) — their behavior is pinned through 5b/5c and the WriteSignIn tests; a byte-exact copy for non-UTF-8 text is not reachable (the installer writes the file as UTF-8).
  - `[low]` `[reject]` Keep's status is not asserted (blind) — the following assertions (password, credential and role) fail when Keep fails.
  - `[low]` `[reject]` Works answers 0 for any failure, not only a refusal (blind, edge) — the safe direction: the account gets a new password, as on a first install.
  - `[low]` `[patch]` The ceiling tripwire reads one empty parameter as 0, counts only an unqualified `As` type, and has no fixture for the counter (blind, edge, verification-gap) — each number is checked on its own, the pattern takes `%` and dotted types, and a fixture case shows the counter finds one command and skips a base class and a test class.
  - `[low]` `[reject]` The closing lines read the demo setting from `.env` only (blind, edge) — compose reads the same `.env`, and install.sh reads every other value the same way.
  - `[low]` `[reject]` Docs outside the diff are not updated (blind) — the README parts are out of scope by the Never list.
  - `[low]` `[reject]` Failed repeat then COMMIT instead of rollback restores the file against the new password (edge) — the caller is IPM, which rolls back on a failed load; no reachable path commits.
  - `[low]` `[reject]` ReadSignIn failure skips the restore silently (edge) — best effort by the matrix.
  - `[low]` `[reject]` A no-transaction repeat that fails in RemoveStale or the write leaves no sign-in.json (edge) — the removal of the file existed before this story; no new exposure.
  - `[medium]` `[patch]` `$Find` of the in-transaction read returns 0 when the line is gone, so the order assertion passes (edge, verification-gap) — a presence assertion added; mutation recorded, red on slot A.
  - `[low]` `[reject]` Works treats a transient failure as a refusal (edge) — safe direction, as above.
  - `[low]` `[reject]` Equal-second marker is kept (-lt) (edge) — one-second resolution; the safe direction is to report; the failure-chain join writes the marker in the second of the start.
  - `[low]` `[reject]` WriteSignIn builds the JSON outside the Try (edge) — a %DynamicObject of three strings does not throw.
  - `[low]` `[patch]` The reload re-run of demo.spec.ts has no mutation of its own (verification-gap) — mutation recorded: the re-run pointed at a dead address goes red alone.
  - `[low]` `[defer]` The refused-repeat row has no test (verification-gap, intent-alignment) — rests on E-90, needs a refusal on an installed stack; deferred in the frontmatter.
  - `[low]` `[reject]` ServiceAccountTest's new method leaves the account missing if it fails midway (verification-gap) — the class's own Remove test already works the same way, and every later method raises the account first.
  - `[low]` `[reject]` Password change time equality has no stated resolution (verification-gap) — the installs take more than a second between the reads.
  - `[low]` `[reject]` Intent alignment: the ruling changes the service credential's rotation where the original intent said not to (intent-alignment) — the lead's ruling of 2026-12-03 (Design Notes item 3, Spec Change Log) authorizes it.
  - `[low]` `[reject]` Intent alignment: R-3 and R-2 behavior is pinned by text-position tests and synthetic counts at tier 1 (intent-alignment) — the behavior rows are also pinned by the install and demo tiers, as the matrix says.
  - `[low]` `[reject]` Intent alignment: the 300 and 120 in the ceiling are literals (intent-alignment) — stated in Design Notes item 6 and in the header; the tripwire's job is the installer's own constants.
  - `[low]` `[reject]` Intent alignment: IPM's own transaction is simulated by TSTART/TROLLBACK (intent-alignment) — Design Notes item 2 records this as an inference from E-90.
  - `[low]` `[reject]` Verification-gap: 5b/5c/reload depend on the earlier steps of one stack (verification-gap) — the demo tier is a sequence by design, and each step creates its own state.
  - `[low]` `[reject]` Edge: install_commands grep uses a path match on `/Test/` for a fixture (edge) — covered by the fixture case.
  - `[low]` `[reject]` Verification-gap: the ceiling's ChangesWait term has no mutation of its own (verification-gap) — it is summed the same way as ListedWait, whose mutation is recorded.

## Design Notes

**Governing ADs:** AD-12 (the installer's steps; refused installs leave nothing), AD-16 (the demo setting: a generated shared password written into `sign-in.json`, the rule lifted first and set last on every run), AD-17 (one installer, safe to repeat; `install.sh` holds no install logic), AD-3 (no clock read in the installer: the restore uses no time), AD-22/AD-23 (install cases on throwaway stacks), AD-24 (on the demo the "starting fresh" page reloads the tab after a restart, which is why rotation reaches an open sign-in page).

**Integration ACs:** this story adds no service, module or shared component (Rule 1 does not apply). Consumes: Story 1.9 (dataset gate and load), 1.11 (service account), 1.13 (demo setting, `sign-in.json`), 1.14 (held rule, figure gate), and `install.sh` from 1.1 and 1.3. Consumed-by: Epic 18 (the demo host installs with these fixes); Story 2.6 (moves `Installer` code and splits `install-tier.sh`, so the new cases move with it); any later story that adds an install-time command (`InstallOrder` 1 or more) must raise `install.sh`'s ceiling, and the R-20 tripwire fails until it does.

**Decided in-stage:**
1. *R-3, a successful repeat rotates the passwords.* This keeps the current behavior (AD-16: "a password it generates"; AD-16: the service account's password "is generated at install"). The installer keeps no copy of either password: the service password is only in the interoperability credential, and the shared one only in the public `sign-in.json`. Keeping a password would mean reading it back from one of those places and checking it, which would change how credentials are handled (a veto category). So rotation is the safe choice, and it changes nothing about how credentials are stored or rotated. The screen copes: a reload reads the new `sign-in.json` (the existing step-6 check, plus `demo.spec.ts` after the reload), the shell re-reads the file after a refused refresh (AD-16), and on the demo the "starting fresh" page reloads the tab (AD-24). The class doc's claim is narrowed to match (product default 5; it is a code comment, not public text). [AMENDED by item 3: the service account's password and credential are kept on a repeat whose stored credential still signs in; the shared account's rotation stands.]
2. *R-3, the failed-repeat mechanism is a restore, conditioned on the caller's transaction.* Both real paths run `Install` inside the package manager's transaction (`after-start.cos` and the README's IPM block both `load`). E-90 measured that its rollback takes back the accounts and `^OcuDocket.Config` the installer's process wrote, but not files. So the shared account returns to its old password while a rewritten `sign-in.json` would not, and putting the snapshot back makes them agree. With no transaction (a direct call, as the tiers make), the account change stands, so the new file must stand. The demo tier's `TSTART`/`TROLLBACK` stands in for IPM's transaction (inference, from E-90). A failing `ci/stack.sh reload` would leave the stack failed for the steps after it.
3. *R-3, the service account after a failed repeat.* [AMENDED 2026-12-03, lead ruling at the implement intent gap, veto window, inbox item] Measured by implement: after a failed repeat inside a transaction (`--demo` 5b), the service account's stored credential is refused (twice reproduced; likely the E-107 effect). Ruling: a repeat does not rotate a service password that still works (the install's own claim, "a repeated run changes nothing already right", and this story's AC first branch); it rotates only on a first install or when the stored credential is refused. This removes the failed-repeat disagreement at its root without saving any password anywhere. Rejected: accepting the limit (leaves the product unable to read data after a failed repeat until the next install) and restoring the old password in the failure path (keeps a second copy of a secret in memory across steps). The shared demo account keeps item 1's rotation.
4. *R-11, "this run's start" is the container's current start.* The marker is the after-start command's, written once per container start. Whenever this run's `docker compose up -d` starts or recreates the container, that start is later than this run's start, so both readings agree. When `up -d` leaves a running container alone, its marker belongs to the install nothing will re-run, and it is still reported at once, with the existing advice to restart. The literal alternative (this script's own start time) would wait out the full ceiling there and report nothing useful. The in-container comparison avoids host-against-VM clock skew. The bash comparison keeps the hermetic test meaningful.
5. *R-12 wording.* `  Sign in:  Enter the demo` is built from the fixed UX strings "Sign in" and "Enter the demo" (EXPERIENCE.md S1, the Sign-in table) in `install.sh`'s existing label format. No new sentence is added.
6. *R-20 / DW-73 ceiling.* The installer's waits on the Docker path, after the package load, are the change item's start (`ChangesWait`, 60 s), each install-time command (`CommandWait`, 600 s) and the candidate wait (`ListedWait`, 600 s). The package load itself (fetch included) gets the install tier's timed limit of 300 s (measured: 49 s), and the capture restart gets 120 s (inference). Today there are 0 install-time commands, so the ceiling is 300 + 60 + 0 + 600 + 120 = 1080 s. `ListedWait` is counted even with no head object, to stay on the safe side. The fetch's worst case with retries (17 files x 94 s) is not covered: it is bounded only by the install allowance, and its own stop writes the marker.
7. *R-2 needs no seam change.* `Install` calls `Dataset.Decide` (which `Check` wraps) to get the counts, so `Check`'s pinned signature stays.
8. *R-1 test without a second dataset.* No second dataset exists until Epic 21, so a decoy recorded id is the falsifier: the gate must read the configured id, not the recorded one.

**Declined DW:** none (the inbox holds only DW-73, addressed above).

**Footprint extensions (outside Epic 2's footprint, story-required):** `install.sh`, `src/OcuDocket/Ops/Installer.cls`, `src/OcuDocket/Test/Ops/InstallerTest.cls`, `ci/install-tier.sh`, `ci/tests/install-sh.test.sh`, `ci/tests/failure-chain.test.sh`. None is under `demo/**`.

**Epic 1 triage (X.0 gate, lead, 2026-12-03; covers Epic 1's retrospective, ledger and open action items):**

| Item | Source | Disposition |
|---|---|---|
| A-10 (R-1, R-2, R-3, R-11, R-12) | retro | own:2-0-epic-1-deferred-cleanup |
| R-20 (DW-73) | retro, ledger | own:2-0-epic-1-deferred-cleanup |
| A-11 (R-7); R-8, R-13, R-14, R-16, R-18, R-19 (DW-66, 67, 68, 70, 71, 72) | retro, ledger | own:2-5-epic-1-deferred-cleanup-part-2-the-status-call-stands-alone |
| A-5, A-6 | action_items | own:2-6-epic-1-deferred-cleanup-part-3-the-install-tier-and-the-inst |
| A-4 (DW-63); DW-35, DW-58, DW-59, DW-61 | action_items, ledger | own:2-1-work-stock-the-can-ship-rule-and-the-next-expiring-lot-in-th (routed at Epic 1's close, veto U-36) |
| R-5 (DW-64), R-6 (DW-65), R-15 (DW-69) | retro, ledger | terminal:wontfix-accepted (reopen_if probes in the ledger) |
| DW-27, DW-36 | ledger | skipped: waiting on the owner (inbox U-34, U-35) |
| A-1, A-2, A-3, A-7, A-8, A-9, DW-40 item | action_items | human-owned; stay open in action_items |

## Verification

Export `TMPDIR` as the stage's session scratchpad. Make temporary folders with `mktemp -d "$TMPDIR/ocd.XXXXXX"` and never remove them (Rule 22). Restore a mutated file with `cp` or `git checkout --`, then check `git status --short`. Fresh tree for every install-tier call:
```
idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-20-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"
```

**Commands** (each in its own foreground call with `timeout: 600000`; one test-runner call at a time):
- (loop) `bash ci/static-checks.sh`, then one call each: `bash ci/tests/install-sh.test.sh`, `bash ci/tests/failure-chain.test.sh`. Expected: exit 0.
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1 on port 1960. Then `iris_doc_load` and `iris_doc_compile` of `Installer.cls` and `InstallerTest.cls` (`namespace: "SC"`) with no errors, then one `iris_execute_tests` call: `OcuDocket.Test.Ops.InstallerTest`. Its count must equal its `Test` methods. Never run `Install`, `Record` or an install case on the slot.
- (loop) One call each, each on a fresh tree: `bash ci/install-tier.sh --tree "$D" --adapter`, `--ipm nobom`, `--demo`. Expected: every check passes, and `ci/stack.sh ls` lists none of their stacks afterwards. It is an inference that `--demo` fits one call: Epic 1 ran it whole. If it does not fit, stop with `## Clarification Needed` rather than detach it.
- (once) One call each, each on a fresh tree: the default run with `--down`, `--ipm clean`, `--ipm unchecked`, `--ipm loaded`, `--stops`, `--stack`. Expected: pass.
- (once) `bash ci/tier.sh 2` (measured 94 s in Epic 1). Expected: pass, with the method count equal to the `Test` methods.
- (once) Every other `ci/tests/*.test.sh`, one command per file. Expected: pass.

**Mutations (Rule 19; the implement stage applies each, records the red test, restores, and checks `git status`):**
- R-1: `Config.Record()` moved back below the gate in `Install` (tree copy) → `--adapter` red on the decoy repeat; `InstallerTest:TestInstallRecordsItsEndLast` red on slot A.
- R-2: `Held` returns `'earlier` regardless of the counts → `--ipm nobom` red (figure stop) and the `Held` table test red.
- R-3: the restore removed → `--demo` 5b red (the file's password answers 401); the `$TLevel` condition dropped → 5c red.
- R-3 rotation: `EnsureShared` keeps no new password, so `WriteSignIn` writes the old one (tree copy) → step 6 red.
- R-11: the freshness comparison removed from `install.sh` → the stale-marker case red.
- R-12: the demo branch removed → the demo-line case red.
- R-20: the default back to 600 → the ceiling case red; then `CommandWait` raised to 900 → red.

Recorded mutations (restored byte-identical each time; `git status --short` shows only the story's files):
- mutation: `Held` returns `'earlier` regardless of the counts (slot A) -> InstallerTest:TestHeldIsTrueOnlyForAFirstInstallThatHoldsData red (15 of 16 pass)
- mutation: `Config.Record()` moved below the gate in `Install` (slot A) -> InstallerTest:TestInstallRecordsItsEndLast red
- mutation: the freshness comparison removed from `install.sh` -> install-sh.test.sh "stale failed file" red
- mutation: the demo branch removed from `install.sh` -> install-sh.test.sh "demo setting" red
- mutation: `install.sh` default back to 600 -> install-sh.test.sh "wait ceiling" red
- mutation: `ListedWait` raised to 900 -> install-sh.test.sh "wait ceiling" red; `CommandWait` raised to 900 stays green by design (0 install-time commands, so 900 x 0)
- mutation: `RunDeclarations` made to raise whatever the credential does (`If earlier && ...Works()` replaced by `If 0`, slot A) -> InstallerTest:TestRunDeclarationsLowersTheAccountWhateverHappens red (15 of 16 pass)
- mutation: `Config.Record()` moved below the gate in `Install` (tree copy) -> `--adapter` red: "the recorded dataset afterwards is: zz-recorded" and the refused-credential repeat stops with the no-manifest message
- mutation: `Held` returns `'earlier` regardless of the counts (tree copy) -> `--ipm nobom` red: the install stops at the figure gate, no 16 CHECK lines
- mutation: the sign-in.json restore removed (`If $$$ISERR(sc) && earlier && inTransaction && hadFile` replaced by `If 0`, tree copy) -> `--demo` 5b red: the password of sign-in.json is changed and does not sign in
- mutation: the transaction test dropped (`inTransaction = 1`) together with `RunDeclarations` always raising (`If 0` in place of `If earlier && ...Works()`, tree copy, one run) -> `--demo` 5c red (the password of sign-in.json is unchanged, expected changed) and 5b and 5c "the service account's password was changed by the failed repeat" red, and 5b's data API read refused (the failure the ruling removes)
- mutation: `DemoSetting.EnsureShared` returns a fixed password (tree copy) -> `--demo` reload red: "the password of sign-in.json did not change, or the old one still signs in" (5c red too)
- mutation: `RunDeclarations` always raising (`If 0`, tree copy) -> `--adapter` "repeat: the service credential ..." red (`svckept 0`)
- mutation: `ServiceAccount.Works()` always answering 1 (tree copy) -> `--adapter` "repeat: the refused service credential" red (the install stops at a declaration with the credential refused, `svcrotated 0`)
- mutation: the reload's `demo.spec.ts` re-run pointed at an address that does not answer (tree run, restored with cp) -> `--demo` "reload: screen: demo.spec.ts failed or skipped a test" red, and nothing else red
- mutation: the ceiling counter's class-name pattern without `%` (restored with cp) -> install-sh.test.sh "the counter found '0' install-time commands in a folder that holds exactly one" red
- mutation: `Set inTransaction = ($TLevel > 0)` replaced by `Set inTransaction = 0` in `Install` (slot A, restored) -> InstallerTest:TestInstallRecordsItsEndLast red ("whether the caller is in a transaction is read")
- mutation: `ServiceAccount.Keep` written as `Raise` (tree copy, `ci/tier.sh 2 --from`) -> OcuDocket.Test.Product.ServiceAccountTest red (1 of 34 classes failed, 247 of 247 methods ran)

QA additions (QA stage; no new test file: both cases live in `ci/install-tier.sh`, wired into CI by `.github/workflows/ci.yml` and `ci/tests/package-files.test.sh`):
- (QA) DW-75, `ci/install-tier.sh --marker` (new mode, in the `install-probes` job after `--adapter`): on a real stack it runs install.sh's own container-side marker command (cut from install.sh's text) over a `failed` file 10 s older than the container's start and compares the start it reports with Docker's `State.StartedAt` (within 5 s); then, with the ready marker put aside, a stale `failed` (older than the start: not printed, install.sh waits on and exits 0 once a detached in-container command puts the ready marker back) and a fresh one (printed, exit 1).
- (QA) DW-76, `ci/install-tier.sh --adapter`, "refused repeat" rows: a session whose process has `OCUDOCKET_DATASET=zz-refused`, `TSTART`, `Install()`, `TROLLBACK`: the call fails with the gate's own message, the record reads `zz-refused` inside the transaction and `supplied` after the rollback, the earlier install is still recorded as ended, minimum-days stays 14, and the service credential still reads through `DataApi`.
- mutation: `cut -d" " -f20` changed to `-f19` in install.sh's marker command (tree copy) -> `--marker` red: "the read answered ... start 1795877726 (Docker says 1796273738)" and "stale marker: install.sh exited 1" (the stale text was printed)
- mutation: `$((b + t / h))` changed to `$((b + t))` in install.sh's marker command (tree copy) -> `--marker` red: "the read answered ... start 1835490061 (Docker says 1796273850)" and "fresh marker: install.sh exited 1" (the fresh text was not printed; it waited the 240 s ceiling)
- mutation: `Config.Record()` moved below the gate in `Install` (tree copy) -> `--adapter` refused-repeat rows red: "the call answered: ... the dataset zz-recorded has no readable manifest.json", "inside the transaction: zz-recorded|1", and the earlier R-1 rows
- (QA) `ci/tests/package-files.test.sh` pins `--marker` in the `install-probes` job, in order after `--adapter`; it passes.

Code review additions (2026-12-03; each mutation applied to a tree copy, a scratch copy loaded on slot A, or a file restored with `cp`/`git checkout --`; `git status --short` showed only the review's own files afterwards):
- mutation: `DemoSetting.Secure` gives the covered accounts no new password once an install has ended, `RunDeclarations` always raises (`If 0`), and a repeat inside a transaction keeps the shared password and puts the saved file back (three changes, tree copy, one `--demo` run) -> `--demo` reload rows red: "Admin has no password changed during this install; IAM ...", "the password of sign-in.json did not change, or the saved copy's or 5c's still signs in", and "the service account: its change time was ... before the reload; after it: ..." (plus the known 5b/5c rows of the raise); the first demo install's rows stayed green, 6 checks failed in all
- mutation: `If $$$ISERR(sc) && earlier && inTransaction && hadFile` written with `$$$ISOK(sc)` (slot A, real class loaded back) -> InstallerTest:TestInstallRecordsItsEndLast red ("only on an error, a repeat puts sign-in.json back")
- mutation: `-lt` changed to `-le` in `read_failure` -> install-sh.test.sh "failed file of the start second" red
- mutation: the not-two-numbers branch of `read_failure` also clears the message -> install-sh.test.sh "failed file whose times cannot be read" red
- mutation: `count_install_commands` greps the absolute folder again (no `cd`) -> install-sh.test.sh "the counter found '0' install-time commands in a folder that holds exactly two" red
- mutation (AC 6): `Held` answers `'earlier` whatever the counts (tree copy) -> `--ipm clean` red: "the install did not succeed" (the figure stop: "The instance held data before the install")

**Shared surfaces:** `OcuDocket.Ops.ServiceAccount` (new `Keep`, `Works`; the pinned `Name`, `Raise`, `Lower`, `Remove` are unchanged) and `RunDeclarations`; the `Install()` step order and failure-path tail (`InstallerTest`); `install.sh`'s closing lines (`install-sh.test.sh`; `install-tier.sh` parses `Open:` at L3824) and its marker read (the fakes in `install-sh.test.sh` and `failure-chain.test.sh`); `install.sh`'s default ceiling; the `--ipm` default case list and usage line; the `--demo` step sequence and run-time probe list; the `--adapter` repeat. Code review: `accounts_lines` takes an optional reference time and `wait_healthy` an optional `not` (install-tier helpers; every existing call is unchanged).

Standing criterion: every test added or changed passes on a fresh environment, in either order.

## Auto Run Result

Status: done
Blocking condition: none

Summary (this pass): the lead's ruling is implemented. A repeat install keeps the service account's password and credential when the stored credential still signs in (`ServiceAccount.Works()` is a data API read with it; `Keep()` grants the roles and leaves the password and the credential alone), and rotates them on a first install or when the credential is refused. A failed repeat inside a transaction therefore leaves the service account untouched, which removes the refused credential that stopped the earlier pass. The earlier pass's work (record before the gate, `Held` from the counts, the `sign-in.json` snapshot and restore, `install.sh` marker freshness, demo closing lines and the 1080 s ceiling, and their tests) stands.

Files changed: `src/OcuDocket/Ops/Installer.cls` (record first, counts-based `Held`, snapshot and restore of `sign-in.json`, `ChangesWait`, keep-or-rotate in `RunDeclarations`); `src/OcuDocket/Ops/ServiceAccount.cls` (`Works`, `Keep`, private `Grant`); `src/OcuDocket/Test/Ops/InstallerTest.cls`; `src/OcuDocket/Test/Product/ServiceAccountTest.cls` (tier 2 test of keep and refuse); `install.sh`; `ci/install-tier.sh` (`--adapter` R-1 and the service credential, `--ipm nobom`, `--demo` 5b, 5c and the reload re-run); `ci/tests/install-sh.test.sh`; `ci/tests/failure-chain.test.sh`.

Review: 29 findings across four layers; 3 patched (the ceiling counter's guards and fixture; the in-transaction presence assertion; the mutation line for the reload re-run); 2 deferred (the stale-marker arithmetic on a real container, medium unverified; the refused-repeat record row, low); the rest rejected with reasons in the Review Triage Log. Follow-up review recommended: false (no high patched; one medium patched).

Verification (this pass): `ci/static-checks.sh`, `install-sh.test.sh` and `failure-chain.test.sh` pass after the last patch; `InstallerTest` 16 of 16 on slot A; on throwaway stacks `--adapter` (21 PASS), `--ipm nobom`, `--demo` (both parts), the default run with `--down` (97 PASS), `--ipm clean`, `--ipm unchecked`, `--ipm loaded`, `--stops` and `--stack` pass, and `ci/stack.sh ls` lists none of them afterwards; `ci/tier.sh 2` passes (34 classes, 247 methods); every other `ci/tests/*.test.sh` passes. Every mutation in `## Verification` was applied to a tree copy or a restored file and went red.

Residual risks: the stale-marker arithmetic is checked only with fakes (deferred); `Works()` reads through the web path, so a stack whose web server is not yet answering rotates the service password as a first install does (the safe direction); the password-change time comparison in the tier assumes `Lower` and `Keep` do not move it (the tier passes).
