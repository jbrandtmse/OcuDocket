---
title: "Story 1.13: The demo setting inside the instance, and what a sign-in costs in license units"
type: 'feature'
created: '2026-12-02'
status: 'done'
baseline_revision: 'fa668a663282569eda66bf05283e84cea9e5d69f'
baseline_commit: 'fa668a663282569eda66bf05283e84cea9e5d69f'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-context.md'
  - '{project-root}/.claude/rules/iris-mcp-objectscript-pre-write.md'
warnings: [oversized]
deferred:
  - summary: >-
      A page session's license unit is taken away by a call that carries a token or Basic credentials for the same account from the
      same address; whether the dashboard's page session keeps working after that is not tested.
    evidence: |-
      E-122: after a page session of sam (units 2, holder sam@<address>, type CSP) one Bearer status call as sam read 1, with the
      application in the portal's sign-in group and with it out. The install tier's license rows read the units right after a sign-in
      and again after the status call because of it. Epic 4's dashboard work meets it when a screen's token calls and a dashboard's
      page session share an account and an address.
  - summary: >-
      A page session's unit stays 300 s as type Grace after its sign-out in some runs and goes within 2 s in others; the cause of the
      difference is not found.
    evidence: |-
      lu_control_held_seconds printed 2 in some runs and -1 (still held after 60 s, type Grace, grace 234 left) in others, on the same
      tree and the same host. The control has its own account, so the difference never reaches a row's verdict.
  - summary: >-
      No run fails a first demo install after the shared account exists, so the cleanup that removes the account and puts the rule
      back on that path (Installer.Install error path with no earlier install, DemoSetting.Remove) is checked only by a source-text
      test.
    evidence: |-
      The tier's failure row is a repeat run, where the earlier install exists and Remove is not called. Deleting the Remove call
      from the error path turns no row red. A second throwaway stack that fails a first install after EnsureShared would show it.
    location: >-
      src/OcuDocket/Ops/Installer.cls Install error path, ci/install-tier.sh --demo failure row
    severity: medium
---

<intent-contract>

## Intent

**Problem:** The installer has a recorded demo setting (`Config.Demo()`, Story 1.12) but does nothing with it: `sign-in.json` is always `{"demo":false}`, no shared account exists, and the accounts and security settings the image ships are untouched. The license-unit rows have no positive control (DW-25), one of them flaked (DW-47), and the Confirm items for the sign-in group, HTTP Basic and the demo setting are unmeasured.

**Approach:** Under the demo setting the installer, before the capture, lifts its password rule, makes the shared account "Demo visitor" with a new password, writes the demo form of `sign-in.json` beside the existing write, and at the end gives every other shipped account apart from the web gateway's a random password it does not keep, sets the wrong-password limit to 0 and sets the password rule last. A local install changes none of this. A new `--demo` install-tier run proves it on a throwaway stack, with a Chromium spec. It also measures the sign-in group, HTTP Basic and account inactivity for the addendum, and gives every license-unit sampler a settle step, a positive control and a list of who holds each unit.

## Boundaries & Constraints

**Always:**
- Owner-fixed: "One token sign-in everywhere. The demo has one Enter the demo button with a shared account." U-9: the shared account holds only `OcuDocket_User` (exactly `OcuDocket_Api:U,%Ens_Portal:U`, unchanged). No `%Ens_*` resource or portal grant is added to any role.
- AD-16 order under the demo setting, on every installer run (a reload included): the rule is lifted first and set again last. `sign-in.json` is written directly after `RemoveStale`, and the shared account and its password already exist at that point.
- The shared password is generated on every run, written only into `sign-in.json` (public by design, FR-38), and kept nowhere else: not in `^OcuDocket.Config`, a log, the install output, a test's printed lines or a file of the repository. The shipped accounts' new passwords are never kept or printed.
- Every security call runs in `%SYS` with `New $Namespace`. The values are passed in from `SC` (Installer's existing pattern). Errors use `$$$ERROR($$$GeneralError, "<plain>")`, with message texts as class parameters.
- Every test that changes security state runs only on a `ci/stack.sh` stack that the tier starts and always removes. Nothing runs on slot A except loads, compiles and the pure test classes.
- Committed text (code, comments, tests, the addendum, this spec) says what the installer does, never why the two demo security settings exist. It never calls the shipped accounts blocked and holds no detail of how an account could be reached.

**Never:**
- No change to a local install's accounts, `Security.System` settings or routines in `%SYS`; no shared account on a local install.
- No local account (`OCUDOCKET_USER`) under the demo setting (Design Notes, veto 3).
- No change to the web gateway's account other than putting it on the rule's list. No class overrides the platform's login. No new screen component and no change to the shell's session code: Stories 1.7 and 1.8 built the demo variant, the silent re-sign-in and `ocu-demo-reset-info`.
- No `demo/` folder, proxy or host check. They are Epic 18's.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Local install | demo setting 0 (default), the install and its repeat | `sign-in.json` is exactly `{"demo":false}`; no account named `demo`; `PasswordValidationRoutine` empty; `InvalidLoginLimit` 5 (as shipped); every account but `sam` and `ocudocket_service` has a `PasswordChangedDateTime` earlier than `ocudocket_service`'s `CreateDateTime` | none |
| Demo install | `OCUDOCKET_DEMO=1` | account `demo`, FullName "Demo visitor", roles exactly `OcuDocket_User`, `ChangePassword` 0, enabled; `sign-in.json` = `{"demo":true,"name":"demo","password":"<generated>"}` (UTF-8, one line), whose password signs in (token and Basic); no `sam`; every account apart from `CSPSystem`, `demo` and `ocudocket_service` has a password changed (for every covered account whose password the platform lets change: all but `_Ensemble` and `irisowner`, whose stored password is the platform's unchangeable value) [AMENDED 2026-12-02, lead ruling U-31, measured] during this install; `InvalidLoginLimit` 0; the rule is on, and a password change of `demo` or of any shipped account (`CSPSystem` included) is refused, while an unlisted throwaway account's change is accepted | an existing `demo` that holds any other role stops the install: "The account demo already exists and is not an OcuDocket account. Remove or rename that account, and install again." |
| Failure after the lift | repeat run under the demo setting, rule on, a step after `LiftRule` fails | `Install()` returns the error, and the rule is on again before it returns; on a first install the shared account is removed with the service account and the copies | the rule's re-set is best effort; its own error does not replace the step's error |
| Reload, rule on | `ci/stack.sh reload` of a demo stack | ready again; `sign-in.json` holds a new password that signs in, and the old one answers 401; every covered account's password changed again; the rule is on; one "Demo visitor" account | none  (for every covered account whose password the platform lets change: all but `_Ensemble` and `irisowner`, whose stored password is the platform's unchangeable value) [AMENDED 2026-12-02, lead ruling U-31, measured] |
| Enter the demo (Chromium) | demo stack, a tab with no token | the demo sign-in shows; "Enter the demo" opens `ocu-home` at `#/`; the header's `ocu-demo-reset-info` reads the `shell.header.not-due` text | none |
| Press as the visitor | the tab's token, POST to the test-only `zz-press/applied` | 200; `who` = "Demo visitor"; within 10 s the header shows a clock time instead of "Not due" | none |
| Sign-in ends | the tab's tokens refused by a `/logout` sent from outside | the next status read is refused, the shell signs in again from `sign-in.json`, repeats the read (200), and never shows the sign-in | none |
| Sampler control (DW-25) | a portal page session on `/csp/sc` (E-67) or, in-instance, a job holding `$SYSTEM.License.Login(id)` (measured on slot A: 0, then 1, then 0) | the sampler sees the baseline plus one, and the holder list names the control's identity | not seen: the row fails, "the sampler did not see the control's unit" |
| Settle and attribute (DW-47) | the baseline before a license row | the sampler reads every 2 s until three equal readings, up to 60 s; each sample also lists the holders (`%SYSTEM.License:UserList`: UserId, LU) | a unit held by `<account>@...` (the account under test) fails the row; a rise held by another identity passes with the holder printed; no settle within 60 s prints the holders and fails |

</intent-contract>

## Code Map

- `src/OcuDocket/Ops/Installer.cls` -- `Install()` L81-105: the step order; error path L100-103 (`ServiceAccount.Remove`, `RemoveCopies` when `'earlier`). `WriteSignIn(folder)` L109-132 writes `{"demo":false}` (`%DynamicObject`, UTF-8 `%Stream.FileCharacter`): extend it with the demo form. `EnsureAccount`/`SetAccount`/`HoldsOnly` L245-293 (create or change an account, record the full name; an existing account that holds other roles is an error with advice) is the account helper to reuse. `UserRole` parameter L10.
- `src/OcuDocket/Ops/ServiceAccount.cls` -- `NewPassword()`: the Base64 of 24 random bytes (32 characters, within `PasswordPattern` `3.255ANP`). Reuse it for the shared and the shipped passwords. `Remove()`/`IsOurs()` is the pattern for removing the shared account.
- `src/OcuDocket/Core/Config.cls` -- `Demo()` L66 (the recorded value; `Record()` runs before every demo step), `UserName()`, `Password()`, `PackageFolder()`, `RecordFullName`/`FullName`.
- `src/OcuDocket/Text/Shell.cls` -- `"shell.demo.visitor-name": "Demo visitor"` (Fixed; `ci/tests/catalogs.test.sh` anchors on the line, so leave it as it is). The installer reads the full name through `OcuDocket.Text.Renderer.Render("shell.demo.visitor-name")`. `shell.header.not-due` holds the "Not due" text.
- `src/OcuDocket/Flow/Press.cls`, `Flow/FullNameLookup.cls` -- `Who` = the security tables' full name, else `Config.FullName`, else the name (1.17, E-116). `EnsureAccount` sets both.
- `src/OcuDocket/Test/Ops/InstallerTest.cls` -- `Source(method)` reads a method's text; `TestInstallRecordsItsEndLast` pins the order; `TestWriteSignInWritesDemoFalse` (temp folder, exact bytes) is the model for the demo-form test.
- `src/OcuDocket/Test/Product/DataApiTest.cls` -- `TestThreeCallersTakeNoMoreLicenseUnits` L105-133 (three jobs, `LUConsumed()` sampled every 0.2 s, `^IRIS.TempOcuDocketTest`); `Reader` is the job-body pattern.
- Platform (read only): `irissys/Security/System.cls` `InvalidLoginLimit` L240, `PasswordValidationRoutine` L380 (a routine in `%SYS`, called with the lower-case user name and the new password on create and on change, returns a `%Status`), `InactiveLimit` L232. `irissys/Security/Users.cls` `PasswordChangedDateTime` L211, `CreateDateTime` L59, `LoginDateTime` L136, query `List`. `irissys/Security/Applications.cls` `GroupById` L138 (the portal group on `/csp/sc` is `%ISCMgtPortal`, slot A). `irislib/%SYSTEM/License.cls` `LUConsumed`, `Login(UserIdentifier)` L589, query `UserList` (columns `UserId,Type,Connects,MaxCon,CSPCon,LU,Active,Grace`, slot A). The image's accounts (slot A): `Admin`, `CSPSystem`, `IAM`, `SuperUser`, `UnknownUser`, `_Ensemble`, `_PUBLIC`, `_SYSTEM`, `irisowner`. Test sessions (`iris session -U`) use OS authentication as `irisowner`, so a changed password does not stop them (inference, measured by the reload row).
- `module.xml` -- `/ocudocket/api` WebApplication (no `GroupById` yet). `GroupById="%ISCMgtPortal"` is accepted by IPM in the owner's earlier project's module.xml.
- `ci/install-tier.sh` -- `lu_read` L329 (one session, `LUConsumed()`); the 20-sign-in row L2718-2742; the `--screen` 500-fetch row L2086-2116; `signin_json_check` L450 (default `{"demo":false}`, keep); the `--adapter` portal sign-in and `bi_page` L1269-1290 (hoist into shared helpers: positive control, sign-in group dashboard); the `--changes` probes L1380-1615 (`ZzApplied` command, `ZzPress` area `zz-press/applied`): hoist the writing of `ZzApplied` + `ZzPress` into one function both runs call (DW-50: no fourth copy); Playwright runs L2612-2620 and L3075-3090 (mask passwords with `sed`, fail on `skipped`); the header comment L1-150 lists every run; options L159-200.
- `web/browser/sign-in.spec.ts` -- `watch(page)` (console errors, dialogs, requests), the `OCD_SCREEN_*` env pattern, the session key `ocudocket.session`; texts come from `ci/catalogs.py dump`. `web/playwright.config.ts` runs every file in `web/browser/`.
- `web/src/app/shell/{session.ts,shell-api.ts,frame.ts,demo-reset-info.component.*,app-header.component.html}` -- already built (read only): `SignInFile` demo form, re-sign-in and repeat once, `Frame.demo()`, `startsFreshAt` → "Not due" or the time.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- section 2 ends at E-118 (L229); section 3 L231-249 holds the two lines this story closes ("The token sign-in on an application inside the portal's sign-in group…", "The password rule and random passwords…"). `ci/tests/addendum.test.sh` pins rows by range and facts.
- `ci/tests/package-files.test.sh` -- pins module.xml's applications and attributes. `.github/workflows/ci.yml` L100-113 -- the install-tier job's steps.

## Tasks & Acceptance

**Execution:**
- `src/OcuDocket/Ops/DemoSetting.cls` (new) -- the demo setting's steps, each in `%SYS`:
  - Parameters: `Name = "demo"`, `FullNameKey = "shell.demo.visitor-name"`, `WebGatewayAccount = "CSPSystem"`, `RuleRoutine = "OcuDocket.PasswordRule"`, the rule's refusal text and the conflict advice "Remove or rename that account, and install again.".
  - `LiftRule(Output wasOn) As %Status`: clears `PasswordValidationRoutine` when it names the rule.
  - `EnsureShared(Output name, Output password) As %Status`: a new `ServiceAccount.NewPassword()`, then `Installer.EnsureAccount(Name, password, UserRole, <rendered full name>, UserRole, advice)`.
  - `Secure() As %Status`: every account of `Security.Users:List` that `Covered` returns gets a `NewPassword()`, with only `Password` modified. Then `InvalidLoginLimit` 0. Last, `SetRule`.
  - `SetRule(names) As %Status`: saves and compiles the routine from an `XData` block. The routine's `Check(Username,Password)` refuses a name listed in `^OcuDocket.PasswordRule("refuse",<lower-case name>)` and returns OK otherwise. `SetRule` then rewrites that list and sets `PasswordValidationRoutine` to `Check^OcuDocket.PasswordRule`.
  - `Covered(accounts, local, Output randomize, Output listed)`: a pure method. `randomize` = every account but the web gateway's, `Name`, `ServiceAccount.#Name` and `local`. `listed` = `randomize` plus the web gateway's and `Name`.
  - `Remove()`: deletes `demo` only when it holds exactly `OcuDocket_User`.
  - Extends `Installer.EnsureAccount` and `ServiceAccount.NewPassword` (Rule 2), never copies them.
- `src/OcuDocket/Ops/Installer.cls` -- `Install()` becomes: `Dataset.Check` → `Config.Record` → [demo] `DemoSetting.LiftRule(.wasOn)` → [demo] `DemoSetting.EnsureShared(.name, .password)` → `RemoveStale` → `WriteSignIn(folder, name, password)` → `CheckPlugins` → [demo off] `EnsureUser` → `EnableAnalytics` → `RunDeclarations` → `Dataset.Load` → [demo] `DemoSetting.Secure()` → `ScheduleAfterInstall` → `RecordInstallEnded` (still last).
  - On error with `'earlier`, it also calls `DemoSetting.Remove()`.
  - On error after a lift that found the rule on, it calls `SetRule` again (best effort; it never replaces the step's error).
  - `WriteSignIn(folder, name = "", password = "")` writes the demo form, keys in the order `demo,name,password`, when a name is given, and is unchanged otherwise.
  - Update both doc comments.
- `src/OcuDocket/Test/Ops/InstallerTest.cls` -- update the order test to the new order: the lift before the shared account, the shared account before `RemoveStale`, `WriteSignIn` directly after `RemoveStale`, `EnsureUser` only when the setting is off, `Secure` after `Dataset.Load` and before `ScheduleAfterInstall`, `RecordInstallEnded` last. Add `TestWriteSignInWritesTheDemoForm`: exact bytes `{"demo":true,"name":"n","password":"p"}`, and a second call with no name writes `{"demo":false}` again.
- `src/OcuDocket/Test/Ops/DemoSettingTest.cls` (new, pure, safe on slot A) -- `Covered` on the image's nine names plus `demo`, `ocudocket_service` and `sam`; the rendered full name equals "Demo visitor"; the routine `XData` holds the `Check` label and reads the `refuse` list; `Name` is not one of the image's accounts. It calls no security method.
- `src/OcuDocket/Test/Product/DataApiTest.cls` -- in the three-callers test:
  - settle the baseline first (three equal readings 0.5 s apart, at most 40 tries);
  - then a positive control: a `Hold` job calls `$SYSTEM.License.Login("ocudocket-control")` and waits on a `^IRIS.TempOcuDocketTest` flag (bounded by an iteration count, no clock read). Assert that a sample sees the baseline plus 1, release the job and settle again;
  - then the three readers as now. A failed assertion's message lists the holders from `%SYSTEM.License:UserList` (DW-25, DW-47).
- `ci/install-tier.sh`:
  - Shared helpers:
    - `lu_sample <dir>`: one session prints `RES lu` and one `RES holder <UserId> <LU>` per row;
    - `lu_settle <dir>`;
    - `lu_control <dir> <account> <password>`: a portal page session on `/csp/sc` as that account (the hoisted `--adapter` sign-in), seen as the baseline plus 1 with a `<account>@` holder, then signed out (`IRISLogout=end`) and settled;
    - `portal_sign_in`/`portal_page`, used by `--adapter` too;
    - `write_press_probes <tree>`, used by `--changes` too.
  - Default run:
    - the local-install rows of the matrix, after the repeat of the installer;
    - the 20-sign-in row becomes settle → control → settle → loop with attribution (DW-47);
    - a new HTTP Basic row: settle, 20 Basic status calls as the account with a sample after each, then a sample every second for up to 60 s until no `<account>@` holder and the baseline. It prints `lu_basic_before=`, `lu_basic_peak=`, `lu_basic_holder=` and `lu_basic_held_seconds=` and passes when all 20 calls answer 200 and every reading is numeric.
  - `--screen`: `lu_control` before the 500 fetches.
  - New `--demo` run, on a copy `<tree>-demo` with `write_press_probes`, `ci/stack.sh up --from <copy> --env OCUDOCKET_DEMO=1`, always removed. In order:
    1. the Demo install row;
    2. the instance still serves `/ocudocket/` anonymously and is ready;
    3. `demo.spec.ts` in Chromium (`OCD_SCREEN_URL`, `OCD_SCREEN_DEMO=1`), failing on `skipped`;
    4. the sign-in group measurement (Design Notes);
    5. the Failure-after-the-lift row: the `demo` roles get `%Developer`, `Installer.Install()` runs in a session, the conflict message comes back and the rule is still on, then the roles are put back;
    6. the Reload row (it prints `reload_seconds=`);
    7. DW-28: after a token sign-in, read `demo`'s `LoginDateTime`, run `ci/stack.sh restore`, and read it again (`restore_login_back=`). Then set `LoginDateTime` to 91 days before the value read (no clock read) through the `Security.Users` object and try a token sign-in (`inactive_signin=`, `inactive_enabled=`, or `inactive=not-measurable` when the save is refused);
    8. the shared password read from `sign-in.json` is in no file of the tree copy and no line of the container's log.
  - Passwords never reach output (`sed` masks them).
  - Update the header comment and usage.
- `web/browser/demo.spec.ts` (new) -- skipped unless `OCD_SCREEN_DEMO` is set. It covers the Enter the demo, Press as the visitor and Sign-in ends rows. It reads texts with `ci/catalogs.py dump` and the token from `sessionStorage` `ocudocket.session` through `page.evaluate`. It allows only the refused-call (401) console lines, and fails on any other console error, any dialog or any security policy violation.
- `module.xml` and `ci/tests/package-files.test.sh` -- only if the sign-in group measurement holds all three facts: add `GroupById="%ISCMgtPortal"` to `/ocudocket/api` and pin it. Then the group row in `--demo` becomes a gate (`group_from=module`, and the three must hold).
- `.github/workflows/ci.yml` -- add the step "The demo setting, on a stack with the demo setting on" running `--demo`, after `--changes`.
- `addendum.md` and `ci/tests/addendum.test.sh` -- add the rows from E-119, each stating what was measured:
  - the demo setting: every account the image ships covered (names and count), the rule refusing each, the wrong-password limit, the reload with the rule on and the failure row;
  - the sign-in group: the three facts and the dashboard;
  - HTTP Basic: the units and how long;
  - the samplers: the controls seen, settle and attribution, DW-47's cause if seen;
  - account inactivity (DW-28).

  Remove the two section-3 lines this story closes. Pin the new rows (range E-119 on, once each, in order, their facts) and leave the next row free.

**Acceptance Criteria:**
- Given an install with `OCUDOCKET_DEMO=1`, when it has installed (before the capture), then the Demo install row holds, exactly as the matrix states it, and the generated passwords appear in no output, log or file.
- Given a local install (and its repeat), when it has installed, then the Local install row holds.
- Given a demo stack, when the installer runs again (`ci/stack.sh reload`), or a repeat run fails after the lift, then the Reload and Failure-after-the-lift rows hold: the rule is lifted first and on again last.
- Given a demo stack in Chromium, when a visitor presses "Enter the demo", then the home view opens with "Not due" in the header. Then a test-only press records "Demo visitor" (Integration: `Flow.Press` consumes the full name `EnsureAccount` recorded, and `ocu-demo-reset-info` consumes `startsFreshAt`). When the tab's sign-in ends, the screen signs in again from `sign-in.json` and repeats the call once (Integration: the shell consumes the demo form of `sign-in.json`).
- Given the sign-in group test with the shared account (10 token sign-ins from separate clients, then one client's sign-out), when it runs, then it prints whether the sign-ins took no unit, whether any call was refused, whether the other nine stay signed in, and whether a dashboard opens with no second sign-in. module.xml joins the group only if the first three hold, and the result is in the addendum and in the Auto Run Result line "For the Contest Planner".
- Given HTTP Basic calls on `/ocudocket/api`, when the default run samples the units during and after them, then the units and seconds are printed and recorded in the addendum. Any unit held is reported in "For the Contest Planner".
- Given every license-unit row (20 sign-ins, HTTP Basic, `--screen`, the group, `DataApiTest`), when it runs, then a positive control is first seen by its sampler, the baseline is settled, and a unit is attributed to its holder (DW-25, DW-47).
- Given DW-28, when `--demo` runs, then the addendum records whether a restore brings back an older `LoginDateTime` and what a sign-in does after 91 inactive days. No account's lifetime setting is changed.
- Given any file of the repository, when it is read, then no generated password is in it, no text calls the shipped accounts blocked, and no text says why the two demo security settings exist.

- [x] [Gap] Amend the `--demo` checks in `ci/install-tier.sh` (the Demo install, refusal and Reload rows) to cover every covered account whose password the platform lets change, excluding `_Ensemble` and `irisowner` (ruling U-31); then run the full Verification, the review layers and finalize.

### Review Findings

Code review 2026-12-02 (tier full-opus; layers blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 59 rows, 25 entries after grouping, 20 rejected). Each entry: severity, fix-risk, footprint, disposition.

- [x] [Review][Decision] Older planning text says why the demo's two security settings exist or calls the shipped accounts blocked — AC 9 says "any file of the repository". Outside this story's files: addendum E-64 and E-65, the section 5 row "The accounts the image ships", the spine's AD-16 `Prevents` line, the review records `reviews/reconcile-prd.md`, `reviews/review-update-second-pass.md`, `upstream-changes.md`, `prds/.../reconcile-handoff.md`, and `docs/handoff/ocudocket-bmad-handoff.md` line 135. AR-106 itself cites E-64 and E-65 and asks only for "no detail". Medium, fix-risk low (text) but owner-only public text; resolved as `decision-pending owner=burndown` (ledger DW-58).
- [x] [Review][Decision] Under the demo setting `Secure` and `Listed` still leave out the local account's name (`Config.UserName()`), though no local account is made — so `OCUDOCKET_USER` naming a shipped account, or a `sam` left by an earlier local install, keeps a known password off the rule. The Design Notes ("OcuDocket's three") and U-27 chose this; changing it is a security-posture call. Recommendation: pass `""` as the local name under the demo setting. Medium, fix-risk low, in-story; resolved as `decision-pending owner=burndown` (ledger DW-59).
- [x] [Review][Patch] Sign-in group: the positive control signs in as `demo`, the account under test, so a leftover `demo` unit (Grace, E-122) masks any unit the sign-ins take; E-120's baseline 2 fits that [ci/install-tier.sh:2600] — medium, fix-risk med, in-story. Fixed: the control uses `ocdcontrol`, a token call as `demo` gives back a page unit first, and the baseline must hold no unit of `demo` (waited for up to 330 s, else the row fails); re-measured, E-120 rewritten.
- [x] [Review][Patch] Sign-in group: "the sign-ins took no unit" includes the sample after the dashboard page opens, which takes a page unit (E-24, E-67); unmasked, the gate would go red on it, so its green depended on the masking [ci/install-tier.sh:2643-2679] — medium, fix-risk med, in-story. Fixed: the dashboard's sample is read apart (`group_dashboard_holder`), and the re-measured run saw its unit held by `demo@`.
- [x] [Review][Patch] Sign-in group: `group_dashboard=open` for any answer without the password field (a 403, 500 or timeout included) [ci/install-tier.sh:2645] — medium, fix-risk low, in-story. Fixed: `portal_asks` keeps the status, and `open` needs 200.
- [x] [Review][Patch] Sign-in group: "the other nine stay signed in" holds even when client 1's `/logout` did not answer 200 [ci/install-tier.sh:2681] — low, fix-risk low, in-story. Fixed: the gate needs the logout's 200.
- [x] [Review][Patch] License samples record a holder only when the count is above the baseline, so a unit of the account under test taken while another unit expires goes unseen; the group row repeats the sample block three times [ci/install-tier.sh:3442-3452, 2614-2650] — low, fix-risk low, in-story. Fixed: `lu_note` records the new holders on every sample; the 20-sign-in row and the group row use it.
- [x] [Review][Patch] Failure after the lift checks only the rule's name, never the list `Listed()` writes (an empty list would refuse nothing) [ci/install-tier.sh:2697-2714] — medium, fix-risk low, in-story. Fixed: `refusal_check` runs after the install and again after the failure row.
- [x] [Review][Patch] Step 7 (DW-28) passes when the last sign-in time was not read; AC 8 has no `mutation:` line [ci/install-tier.sh:2756-2790] — low, fix-risk low, in-story. Fixed: an unread time fails (`not-measurable` stays for a refused save only); mutation line added.
- [x] [Review][Patch] `accounts_check demo` never judges `CSPSystem`, `_Ensemble` and `irisowner`, while the PASS line says they kept their passwords [ci/install-tier.sh:550] — low, fix-risk low, in-story. Fixed: `CSPSystem` must have no password changed; the PASS line and header call `_Ensemble` and `irisowner` exempt (U-31); fixture flipped.
- [x] [Review][Patch] `lu_verdict` passes a rise that no new holder explains [ci/install-tier.sh:430-445] — low, fix-risk low, in-story. Fixed, with a `tier-checks` case.
- [x] [Review][Patch] `lu_control_account`'s result is ignored, so a failed account reads as "the sampler did not see the control's unit" [ci/install-tier.sh:2324,3435] — low, fix-risk low, in-story. Fixed: each call fails with its own message.
- [x] [Review][Patch] `lu_control` waits the full 60 s and reports -1 when the units fall below the baseline after the sign-out [ci/install-tier.sh:470] — low, fix-risk low, in-story. Fixed (`-le`).
- [x] [Review][Patch] Step 8 never reads the tier's own output, so a printed password would pass [ci/install-tier.sh:2845-2858] — low, fix-risk low, in-story. Fixed: the `--demo` run tees its output into the run's folder, which step 8 searches.
- [x] [Review][Patch] The committed-text password scan skips `_bmad-output/`, and the test file is not executable like its siblings [ci/tests/tier-checks.test.sh:214] — low, fix-risk low, in-story. Fixed (planning files scanned; mode 755).
- [x] [Review][Patch] The QA word list spells out, beside the demo's security settings, the words it keeps out of public text, which says why those settings exist (AC 9) [ci/tests/tier-checks.test.sh:220-224] — medium, fix-risk low, in-story. Fixed: the pattern is stored encoded and the comment names AR-106 only.
- [x] [Review][Patch] Addendum section 4 still held the old wording for the predefined accounts (AC 9; lead-flagged), and the scan covers only the rows from E-119 [addendum.md:289] — medium, fix-risk low, in-story (the story edits the addendum). Fixed: "Left as the image ships them"; the scan reads the whole addendum.
- [x] [Review][Patch] A first install that fails after `Secure` leaves the password rule on, against veto 8 ("A first install that fails leaves no rule") [src/OcuDocket/Ops/Installer.cls:110-120] — medium, fix-risk low, in-story. Fixed: a first install's cleanup clears the rule, and the rule is set again only after an earlier install; pinned by `InstallerTest` (the runtime test stays with DW-57).
- [x] [Review][Patch] `demo.spec.ts` copies `watch`, the refused-call line and its filter from `sign-in.spec.ts` and `frame.spec.ts` with no stated reason (Rule 2; DW-46's reopen_if is met) [web/browser/demo.spec.ts:19-53] — medium, fix-risk med, in-story with in-epic siblings. Fixed: `web/browser/watch.ts` holds the watch core, the refused-call line and its filter, used by all three specs.
- [x] [Review][Patch] `demo_sys`/`demo_sc` are a fourth copy of the per-block session helper (`rules_lines`, `adapter_lines`, `changes_lines`) (Rule 2; DW-50's reopen_if is met) [ci/install-tier.sh:2432-2433] — medium, fix-risk low, in-story with in-epic siblings. Fixed: `session_lines` is the one helper; the five block helpers call it.
- [x] [Review][Patch] E-123 states as measured that the installer sets `Enabled` 1 on every run; no run installs again after the disabling sign-in [addendum.md E-123] — low, fix-risk low, in-story. Fixed: E-123 says it is read from the account step.
- [x] [Review][Patch] E-120 says "separate clients" without saying they share one address, and section 3 gained no line for this story's open items (DW-55, DW-56, DW-57, many addresses) [addendum.md E-120, section 3] — low, fix-risk low, in-story. Fixed: E-120 says one address; four section 3 lines added.
- [x] [Review][Patch] `DemoSetting`'s class doc leaves out the service and local accounts [src/OcuDocket/Ops/DemoSetting.cls:1-5] — low, fix-risk low, in-story. Fixed.
- [x] [Review][Patch] `DemoSettingTest`'s order assertion passes when the refusal's `Quit` is missing [src/OcuDocket/Test/Ops/DemoSettingTest.cls:79] — low, fix-risk low, in-story. Fixed (the refusal's presence is asserted first).
- [x] [Review][Patch] AC 4's third clause (the re-sign-in from `sign-in.json`) has no `mutation:` line (Rule 19, closed in this pass) [web/browser/demo.spec.ts test 3] — low, fix-risk low, in-story. Closed: mutation observed and recorded under Verification.

Rejected:
- `low` Sampling only between calls overclaims "took no unit" — the spec's Tasks fix "a sample after each", the Design Notes define "more than a moment", and E-121 states its sample points.
- `low` The attribution rule is not used by `--screen`, `DataApiTest` and the HTTP Basic row — those rows are stricter (any rise fails) and print the holders; a foreign unit on a throwaway stack is rare, and the fix adds per-sample holder files to two more rows.
- `low` Step 8 does not search inside the instance — no code path writes the shared password to a global, and `Install()`'s `Try`/`Catch` logs nothing; reopen if a step ever stores it.
- `false` The default run leaves `ocdcontrol` on the README instance — it is made before the README's `reset` block, which restores the capture (the run already makes probe accounts there before it and checks they are gone).
- `false` The QA test file is uncommitted — QA stages leave files for the lead's commit (its mode is fixed above).
- `false` E-119 names the two accounts the platform keeps unchangeable — it states what the installer's call left, as ruling U-31 does; no detail of reaching an account.
- `false` `sam:ocudocket` is a committed password — it is the README's public local account (`docs/readme/10-install.md`).
- `false` Step 7's extra never-signed-in reading and the `ci.yml` rename go beyond the Tasks — no bad outcome; the rename closes DW-52.
- `maybe-false` Section 3's "a password change, tried against each account the image ships" is half closed — it may mean the sign-in's own change flow, which E-119 did not try; low either way.
- `low` `demo.spec.ts` tests 1 and 2 need a demo with no counted press — AC 4 asks for "Not due" before a press; the tier gives each run a fresh stack, and the file runs serial with its precondition stated.
- `low` `RemoveStale` failing after `EnsureShared` on a repeat leaves an unknown password — that install is not ready, a restore brings back the capture with its matching file and account, and the next run writes both again.
- `low` Turning the demo setting off after it was on leaves `demo`, the rule and the limit — no documented path turns a demo instance into a local one; the fix adds a removal path.
- `low` A foreign password rule is overwritten — veto 2 (U-27) accepts it; the image ships none.
- `maybe-false` With several security domains the rule may get `name@domain` — the image runs one domain and the platform's doc names no such form; low if true.
- `low` `Listed()` returns an empty list when the account query fails in the error path — theoretical; the failure row's new refusal check now catches an empty list on the tested path.
- `false` `GroupById` on local installs is unmeasured — the default run is a local install with `GroupById` from `module.xml`, and its sign-in row and Chromium specs pass.
- `low` A failing log read makes step 8 pass silently — the container log always holds the install's lines; the fix adds branches.
- `low` A broken rule makes the refusal check change `demo`'s password and later rows fail too — the refusal row fails first and names the cause.
- `low` `DataApiTest`'s second baseline may settle higher — the control's in-instance unit was measured to go when its job ends; a stricter assertion adds flake risk with no defect seen.
- `false` `--demo` alone prints no HTTP Basic figures — the spec's Tasks put that row in the default run, which CI runs, and the `--demo` header claims none.

## Spec Change Log

- 2026-12-02, lead (ruling U-31, veto window): the implement stage halted on a measured intent gap: `_Ensemble` and `irisowner` keep the platform's unchangeable stored password. The Demo install and Reload rows now hold for every covered account whose password the platform lets change. Status set to `in-progress`; the implementation is in the working tree (uncommitted) and the re-dispatch works only the open `[Gap]` item.

## Review Triage Log

### 2026-12-02 — Review pass
- verdicts: 36 findings — high 0, medium 2, low 29, false 4, maybe-false 1
- findings:
  - `[low]` `[reject]` Blind: the demo setting has no way back (demo off after demo on leaves `demo`, limit 0, rule on) — outside the matrix and the veto items; a demo instance is not re-installed as a local one, and the fix adds a removal path.
  - `[low]` `[reject]` Blind: a `sam` that exists before a demo install keeps its password — `Covered` takes the local name out by the spec's own Tasks line, and the Docker path starts with none.
  - `[low]` `[reject]` Blind: a failure after `Secure` leaves passwords changed and the limit at 0 — the passwords are kept nowhere by design, and only two quick steps follow `Secure`.
  - `[low]` `[reject]` Blind: `SetRule` replaces a foreign password rule — veto item 2 accepts it for an instance OcuDocket did not start; the image ships none.
  - `[low]` `[patch]` Blind: the `Secure` comment says every covered account gets a new password while the platform keeps two — comment reworded.
  - `[low]` `[patch]` Blind: `accounts_check` never reads the unchangeable flag and the pass text claims it — a flag-based exemption was tried; the flag reads 0 for both accounts on the instance, so the exemption stays by name as ruling U-31 states and the unused field was removed from `accounts_lines`.
  - `[false]` `[reject]` Blind: the group gate leaves out the dashboard — the spec's AC 5 makes the first three facts the gate and the dashboard a report.
  - `[low]` `[reject]` Blind: `lu_settle` accepts a raised baseline after a Grace unit — the open Grace item is already in `deferred:`; the harm needs a second change at the same moment.
  - `[low]` `[reject]` Blind: the inactivity step cannot fail — AC 8 asks for a record and veto 5 leaves the lifetimes alone; each outcome is printed and pinned in the addendum.
  - `[false]` `[reject]` Blind: HTTP Basic is never a gate — the spec says the units are reported, never a gate.
  - `[low]` `[reject]` Blind: `DeleteAccount` is no longer private and `Remove` clears a full-name record it did not make — `Remove` is reached only on a first install, where the record is this install's.
  - `[low]` `[reject]` Blind: a source-text test and a 30 s wait in `demo.spec.ts` — the text test pins the spec's order and the screen polls; the run passed three times.
  - `[false]` `[reject]` Blind: the rule's lookup depends on the case of the name — the tier's refusal row changes `Admin`, `SuperUser` and `_SYSTEM` and each is refused, so the platform passes the lower-case name the list holds.
  - `[low]` `[reject]` Edge: the group row's control signs in as `demo` — the spec's Design Notes say the group measurement starts with `lu_control` for the shared account.
  - `[low]` `[reject]` Edge: demo off after demo on — same as the first Blind row.
  - `[low]` `[reject]` Edge: an existing `sam` — same as the second Blind row.
  - `[low]` `[reject]` Edge: `Listed` with an unreadable account list writes an empty list on the failure path — needs a failed security read in a best-effort step; theoretical.
  - `[low]` `[reject]` Edge: a failure after `Secure` — same as the third Blind row.
  - `[low]` `[reject]` Edge: a foreign rule — same as the fourth Blind row.
  - `[false]` `[reject]` Edge: the rule's lookup and the name's case — same as the Blind row (refused for the mixed-case names).
  - `[low]` `[reject]` Edge: `RemoveStale` fails after `EnsureShared` on a re-install and `sign-in.json` holds the old password — the install has failed and the next run writes both again.
  - `[low]` `[reject]` Edge: the control job in `DataApiTest` is not checked for starting — both waits are bounded and the class runs in the tier only; it passed in the default run twice.
  - `[low]` `[reject]` Edge: `lu_control` does not fail when the unit stays as Grace — same root as the Grace item already in `deferred:`.
  - `[maybe-false]` `[reject]` Edge: a demo install inside IPM's transaction — IPM sets no environment value, so the setting is off there; if it were on, the rollback behavior is unmeasured and would be low.
  - `[low]` `[reject]` Edge: `lu_settle` says 60 s and counts tries — the spec states the same shape.
  - `[low]` `[reject]` Edge: the group row's control is the account under test — same as the first Edge row.
  - `[low]` `[patch]` Verification gap: the unchangeable-flag exemption is not read — same root as the sixth Blind row (fixed there).
  - `[low]` `[patch]` Verification gap: the amended per-account checks have no `mutation:` line — two mutations applied, red observed, restored; both lines are in `## Verification`.
  - `[low]` `[reject]` Verification gap: no mutation for `lu_settle`'s settle clause and step 7 passes on any reading — the settle only matters on a busy host and cannot fail on an idle instance (`reopen_if`: a sampler row that disagrees with a held unit); step 7 is a record by AC 8.
  - `[medium]` `[patch]` Verification gap: the group row's runtime branch passes whatever the three facts hold — now that `module.xml` names the group, that branch fails the row.
  - `[medium]` `[defer]` Verification gap: a first install that fails after the shared account exists is not run — a second throwaway stack is a larger test; recorded in `deferred:`.
  - `[low]` `[patch]` Verification gap: `demo.spec.ts` depends on its own order and on an instance with no earlier press — the file runs serial and its header states the precondition.
  - `[low]` `[reject]` Verification gap (other): the group control uses the account under test — same as the first Edge row.
  - `[low]` `[reject]` Verification gap (other): changed checks not re-mutated — same as the mutation row above.
  - `[low]` `[reject]` Verification gap (other): four tests assert source text — they pin the order the spec states; the behavior is covered by the `--demo` rows and noted here.
  - `[low]` `[patch]` Verification gap (other): step 8's search counts a grep error as no leak — an error now lists `file-unreadable` and fails the row.
  - Intent alignment: no findings; its divergences (the press and the logout are API calls from the tab's token, the failure row forces the earliest failure) are the spec's own wording.

## Design Notes

**Governing ADs:**
- AD-16: the demo setting's content and order; one sign-in; HTTP Basic; the sign-in group decided once; `Who`.
- AD-24: the demo story owns nothing inside the instance; the installer does it before the capture.
- AD-12 and AD-17: before the capture; a reload runs the whole installer; safe to repeat.
- AD-22 and AD-23: the tiers; every test on a `ci/stack.sh` stack.
- AD-14: `startsFreshAt`.
- AD-13: one writer (the installer writes `sign-in.json` and the rule).

No AC contradicts an AD's Rule.

**Ledger inbox:** DW-25 → positive controls (matrix row "Sampler control", Tasks for `DataApiTest`, `lu_control`). DW-47 → matrix row "Settle and attribute", the 20-sign-in row. DW-28 → measured in `--demo` step 7 and recorded. The account lifetimes are left as they are (veto 5).

**Decided in-stage (reversible):**
- The shared account's name is `demo`, which is not one of the image's accounts. The full name is read from the Fixed catalog entry, so the screen and the account cannot differ.
- "Every account the image ships" = every account on the instance when `Secure` runs, apart from the web gateway's and OcuDocket's three. On the Docker path that set is exactly the image's accounts (the tier pins the nine names). See veto 2.
- The shipped passwords and the shared password are new on every run (AD-16 "every run"). The shipped passwords reuse `ServiceAccount.NewPassword()`.
- Positive controls: a portal page session in the tier (E-67: one unit for each account and address) and a `$SYSTEM.License.Login` job in-instance (measured on slot A, 2026-12-02: 0, then 1, then 0 after the job ended). The routine used for that measurement was removed.
- "More than a moment" for HTTP Basic = any unit attributed to the account after the last call. It is reported, never a gate.
- Sign-in group measurement: `lu_control` with the shared account first, then 10 clients, each with its own cookie jar.
  - `GroupById` is set at run time when module.xml lacks it, and put back afterwards.
  - Checks: the samples and holders, the refused calls among the 10 sign-ins and 10 status reads, client 1's `/logout`, then the other nine's status reads, and client 2's jar opening `/csp/sc/_DeepSee.UserPortal.Home.zen` without the `IRISPassword` field.
  - Printed: `group_from=`, `group_lu_peak=`, `group_holder=`, `group_refused=`, `group_others_after_signout=` and `group_dashboard=open|asks`.
- `DataApiTest`'s flag wait is an iteration count: `ci/clock.py` refuses new clock reads.

**For the lead: veto-window items** (each applied as written unless vetoed):
1. **Security settings the demo changes.**
   - `InvalidLoginLimit` 0.
   - `PasswordValidationRoutine` = `Check^OcuDocket.PasswordRule`, a routine the installer writes and compiles in `%SYS` (IRISSYS), with its list in `^OcuDocket.PasswordRule` there. It is new code and stored data outside `SC`, and the saved copy carries it.
   - Alternative, not taken: a package mapping of `OcuDocket` into `%SYS`. It would expose every class there and is unmeasured.
   - Smaller alternative: no rule and no limit change. That departs from AD-16's Rule, so it would be an AD amendment.
2. **Which accounts get random passwords.**
   - The run-time set covers an image that adds an account.
   - The cost: on an instance OcuDocket did not start, `OCUDOCKET_DEMO=1` would change accounts a person made. IPM sets no environment value, so the setting is off there.
   - Safer alternative for such instances: a fixed list of the nine names, which misses a new image account.
3. **No local account under the demo setting.** `sam` with the README's public password would be a second account on the demo, outside the rule.
   - Alternative, less safe: create it as on a local install.
   - Note for Epic 18: `install.sh` still prints the local account's line.
4. **The shared password.**
   - It is stored in plain text in `<manager directory>ocudocket/web/sign-in.json`, served anonymously with `no-cache` (FR-38: public by design), and made again on every run.
   - The browser holds it only while it signs in (1.7's `Session`).
   - Alternative: keep one password across runs. That is no safer, and the restore already ends the old tokens.
5. **Account lifetimes (DW-28).**
   - Unchanged: the 90-day `InactiveLimit` stays, and no account gets `AccountNeverExpires`. The demo's daily install (AD-24) keeps every saved copy about a day old. The measurement says what a local install meets.
   - Alternative, more convenient and less safe: `AccountNeverExpires` on `ocudocket_service`, `demo` and the local account.
6. **The sign-in group (only if all three facts hold).**
   - `/ocudocket/api` joins `%ISCMgtPortal`, so a token sign-in also opens a portal page session (E-67, E-71). The proxy never passes `/csp/sys` (U-9, AD-24).
   - Safer alternative: stay out, and the dashboard asks for the account once more.
7. **New public text.**
   - The rule's refusal "The password of this account cannot be changed."
   - The conflict stop for `demo` (the existing `EnsureAccount` wording plus the advice).
   - The tier's PASS and FAIL lines.
8. **Failure handling.** A failed run sets the rule again only if it was on when the run began. A first install that fails leaves no rule and removes `demo`.

**Rule 20 candidates (for the lead's spine commit):**
- Conventions row "Demo setting": `Ops.DemoSetting`, the order, the shared account `demo`, the rule's routine and list.
- `sign-in.json`'s demo form.
- The license-sampling helpers (settle, control, holders).
- The sign-in group decision once measured (AD-16 says the skeleton decides it once).

**Rule 1/2.**
- Integration ACs: AC 4 (the shell and `Frame` consume `sign-in.json`; `Flow.Press` consumes the recorded full name; `ocu-demo-reset-info` consumes `startsFreshAt`).
- Consumed-by:
  - Epic 18: the host check, release test and scheduled job read `sign-in.json`; the release test covers the shipped accounts; task check 2's command depends on the HTTP Basic result;
  - step 1, task 4 (dashboards): the second sign-in or none;
  - Story 1.15: its signature test pins `DemoSetting` and `WriteSignIn`;
  - Epic 19: the demo script signs in with "Enter the demo".
- Consumes:
  - 1.7: `WriteSignIn` and the shell's demo path;
  - 1.8: `Frame.demo()` and `startsFreshAt` in the header;
  - 1.11: `EnsureAccount` and `NewPassword`;
  - 1.12: `Config.Demo()`;
  - 1.17: `Press.Run`, `Who` and `zz-press`.
- Extends, not copies: `EnsureAccount`, `NewPassword`, `WriteSignIn`, the `--adapter` portal sign-in, the `--changes` press probes and `lu_read`.

**(Inference) risks the tiers measure** (an unexpected result is an `intent gap` for the lead, never a workaround):
- a random password on `_Ensemble`, `UnknownUser` and `irisowner` leaves the production, the anonymous screen and the OS-authenticated sessions working;
- `Security.Users.Modify` with a `Password` calls the rule for an administrator's change (E-69);
- IPM accepts `GroupById` in module.xml.

**For the Contest Planner** (the implement stage fills these in its Auto Run Result): the sign-in group result and the HTTP Basic result.

## Verification

Export `TMPDIR` as the stage's session scratchpad. Make temporary folders with `mktemp -d "$TMPDIR/ocd.XXXXXX"`, and never remove them (Rule 22). Restore a mutated file with `cp` or `git checkout --`, then check `git status --short`. Fresh tree:
```
idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-113-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D"
```

**Commands** (each in its own foreground call with `timeout: 600000`; one test-runner call at a time):
- (loop) `bash ci/static-checks.sh`. Then one call each: `bash ci/tests/addendum.test.sh`, `bash ci/tests/package-files.test.sh`, `bash ci/tests/layers.test.sh`, `bash ci/tests/clock.test.sh`, `bash ci/tests/catalogs.test.sh`. Expected: exit 0, and every mutant red.
- (loop) `(cd web && npm run lint && npx playwright test --list)` -- expected: exit 0, and `demo.spec.ts`'s tests are listed (the spec compiles).
- (loop) Slot A:
  1. `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1;
  2. `iris_doc_load` and `iris_doc_compile` of `src/OcuDocket` (`namespace: "SC"`) show no errors;
  3. one `iris_execute_tests` call each: `OcuDocket.Test.Ops.InstallerTest`, `OcuDocket.Test.Ops.DemoSettingTest`.

  Never run `Install`, any `DemoSetting` method but `Covered`, `DataApiTest` or a security change on the slot.
- (loop) A fresh tree, then `bash ci/install-tier.sh --tree "$D" --demo`. Expected: every check passes, `demo.spec.ts` is not skipped, the measurements are printed, and `ci/stack.sh ls` lists none of its stacks.
- (loop) A fresh tree, then `bash ci/install-tier.sh --tree "$D" --down`. Expected: pass, including the local-install rows, the controls and the HTTP Basic row; `RES unit` shows no failure, and the count equals the `Test` methods.
- (loop) A fresh tree, then `bash ci/install-tier.sh --tree "$D" --screen`. Expected: pass, with the control seen.
- (once) One call each, each on a fresh tree: `--changes`, `--adapter`, `--ipm clean`, `--stack`, `--rules`, `--ipm manifest`, `--no-bash`. Expected: pass.
- (once) Every other `ci/tests/*.test.sh`, one command per file. Expected: pass.

**Shared surfaces:**
- `Install()`'s step order (`InstallerTest`);
- the default run's license rows and their printed keys;
- `web/browser/` (the default run executes every spec; `demo.spec.ts` skips without `OCD_SCREEN_DEMO`);
- module.xml's `/ocudocket/api` attributes (`package-files.test.sh`), if the group is joined;
- the addendum's rows (`addendum.test.sh`);
- `ci.yml`'s install-tier steps;
- the `--changes` probes, now written by a shared function.

Every test added or changed passes on a fresh environment, in either order. Security changes happen only on the `--demo` stack, which the tier starts and removes.

**Planned mutations** (Rule 19; record each as `mutation:` once observed):
- AC 1: `Secure` skips `InvalidLoginLimit` → `--demo` red. `SetRule` before the random passwords → `--demo` red (the installer's own changes are refused). `WriteSignIn` ignores the name → `InstallerTest` and `--demo` red.
- AC 2: the demo branch runs with the setting off → the default run's local rows red.
- AC 3: no `LiftRule` → the reload red. No re-set on failure → the failure row red.
- AC 4: `EnsureShared` passes the account name as the full name → the demo spec red on "Demo visitor". `Frame.demo` forced false → the demo spec red.
- AC 7: the control's sign-in removed → the row red ("did not see"). A page sign-in added to the 20-sign-in loop → that row red (attributed to `sam@`).
- AC 9: the shared password printed by the tier → the step-8 grep red.
- AC 5, 6 and 8 (measurements): the sampling or the reading removed → the row red ("not read"). Once the group is joined, a `UseSession` 1 router (a test-only edit) → the group gate red, if it then takes a unit.

**Observed mutations** (Rule 19; each applied to the working tree or the tier script, red observed, then restored byte for byte with `cp` and `cmp`):
- mutation: `DemoSetting.Secure` skips `InvalidLoginLimit` -> `--demo` red ("the wrong-password limit and the rule read ['5', 'Check^OcuDocket.PasswordRule'], not 0 and the rule", on the demo install row and the reload row).
- mutation: `Secure` calls `SetRule` before the random passwords -> `--demo` red (the install is refused by its own rule: "demo stack: ci/stack.sh up exited 1").
- mutation: `WriteSignIn` ignores the name -> `InstallerTest` red (`TestWriteSignInWritesTheDemoForm`: "the file holds exactly the demo form") and `--demo` red ("sign-in.json is not the demo form (14 bytes)", and 11 more checks).
- mutation: `Install()` runs `Secure()` with the demo setting off -> the default run's local row red ("local install: the wrong-password limit and the rule read ['0', 'Check^OcuDocket.PasswordRule'], not 5 and none; Admin has a password changed at or after the service account's creation ...") and `InstallerTest` red.
- mutation: `Install()` has no `LiftRule` -> `--demo` red ("reload: ci/stack.sh reload ended with 1").
- mutation: `Install()` does not set the rule again after a failure -> `--demo` red on the failure row ("failure after the lift: ... RES rule  ..." with the rule empty).
- mutation: `EnsureShared` passes the account name as the full name -> `--demo` red (the account row reads the full name `demo`, and `demo.spec.ts` fails on "Demo visitor").
- mutation: `Frame.demo` forced false (`web/src/app/shell/frame.ts`, a rebuilt tree) -> `demo.spec.ts` red on the `ocu-demo-reset-info` text.
- mutation: the control's portal sign-in removed from `lu_control` -> the default run's control row red ("license control: the sampler did not see the control's unit (baseline 1, read '1', page token missing ...").
- mutation: a page sign-in of `sam` added to the 20-sign-in loop -> the default run's row red ("license units: a unit is held by sam@... (sam@<address> 1;)").
- mutation: `DataApiTest`'s `Job ..Hold(..#Control)` removed -> the default run's unit step red (`DataApiTest` failed with `InstallerTest`: "2 failed").
- mutation: the HTTP Basic sampling removed -> the default run's row red ("license units: HTTP Basic: 20 of 20 calls answered 200, readings numeric 0").
- mutation: the first group sample removed -> `--demo` red ("sign-in group: the units were not read").
- mutation: `Api.Router` with `UseSession` 1 (a test-only edit) -> `--demo` red on the group gate ("sign-in group: only 0 of 10 token sign-ins answered 200"; `group_refused` 20, `group_others_after_signout` 0of9, `group_dashboard` asks).
- mutation: `EnsureShared` writes the shared password into a `STEP` line of the install -> `--demo` red ("passwords: a generated password was found in: ocudocket-log docker-log ocudocket-log").
- mutation: `DemoSetting.Secure` skips `Admin` in its loop -> `--demo` red on the Demo install row ("Admin has no password changed during this install") and on the reload row.
- mutation: `DemoSetting.Secure` sets the rule from the randomized list only (no `CSPSystem`, no `demo`) -> `--demo` red on the refusal row (the change of `CSPSystem` and of `demo` is accepted). Both mutations ran in one stack run; the working tree was restored with `cp` and `cmp` after it.
- mutation: `addendum.test.sh`'s own mutants (a row lost, out of order, a fact removed, a section 3 line back) -> each red, built into the test.
- (QA) `ci/tests/tier-checks.test.sh` -- the tier's judging functions on fixtures, no stack: `accounts_check` (local and demo, each departure named, `_Ensemble` and `irisowner` exempt by ruling U-31, the control's account ignored), `lu_settle`, `lu_rise`, `lu_verdict`, and a scan of the story's committed files and the addendum rows from E-119 on for a generated password and for the words kept out of public text. 37 checks, run by the default `ci/tests/*.test.sh` loop.
- mutation (QA, AC 2): `accounts_check` local branch accepts a password changed at or after the service account's creation (`value >= 0` became `value >= 1e9`, on a copy named by `OCD_TIER_SCRIPT`) -> `tier-checks.test.sh` red ("accounts_check local: a password changed after the service account's creation is named").
- mutation (QA, AC 1): `accounts_check` demo branch accepts an account with no password changed (`value <= 0` became `value <= -1e9`) -> red ("demo: an account whose password was not changed is named"); `accounts_check` demo branch skips the limit and rule check -> red on the limit row and the rule row.
- mutation (QA, AC 7, DW-47): `lu_settle` ends on two equal readings (`-ge 3` became `-ge 2`) -> red on three checks; `lu_verdict` no longer fails a unit held by the account under test -> red ("a unit held by the account").
- mutation (QA, AC 9): a comment in `DemoSetting.cls` calling the shipped accounts by the kept-out word -> red ("committed text: a word kept out of public text is in: src/OcuDocket/Ops/DemoSetting.cls"); an untracked file holding the demo form of `sign-in.json` with a 32-character password -> red ("a generated password form is in"). Both restored (`cp` and `cmp`, and the one extra file removed); `git status --short` shows only the new test file.
- mutation (review, veto 8): the error path of `Install()` no longer clears the password rule on a first install (`LiftRule(.cleared)` removed) -> `InstallerTest` red on slot A ("and clears the password rule, so a first install that fails leaves no rule"); restored with `cp` and `cmp`, recompiled, 11 of 11 green.
- mutation (review, AC 1): `accounts_check demo` without the web gateway's check (a copy named by `OCD_TIER_SCRIPT`) -> `tier-checks.test.sh` red ("a password change of the web gateway's account is named").
- mutation (review, AC 7): `lu_verdict` without the unexplained-rise branch (a copy named by `OCD_TIER_SCRIPT`) -> `tier-checks.test.sh` red ("an unexplained rise read 'PASS ... not sam ()'").
- mutation (review, AC 9): the addendum's section 4 row as it stood (its old wording) -> `tier-checks.test.sh` red ("a word kept out of public text is in: .../addendum.md"); a kept-out word appended to `ci/install-tier.sh` -> red; an untracked file under `_bmad-output/` holding the demo form with a 33-character password -> red ("a generated password form is in"). Each restored (`cp` and `cmp`; the probe file removed); `git status --short` unchanged.
- mutations (review, one `--demo` run on a tree built from the mutated sources; restored with `cp` and `cmp`, `git status --short` and `git diff` byte-identical after): `DemoSetting.Listed()` returns an empty list -> red ("failure after the lift: the rule's refusals read: change Admin|accepted ..."); the dashboard's sample counted as one of the sign-ins' (the row's earlier shape) -> red on the group gate ("the three facts do not hold (units none 0, holders that rose: demo@<address> 1 ...)"); the last sign-in time before the restore not read -> red ("inactivity: the last sign-in time was not read before and after the restore"); the tier prints the shared password -> red ("passwords: a generated password was found in: file", the run's own output); the shell's demo branch never taken (`shell-api.ts`, `file?.demo && file.name === ''`) -> red ("screen: demo.spec.ts failed or skipped a test", AC 4's re-sign-in). 6 checks failed, one row each (two for the inactivity read).
- green after the review patches, each on a fresh tree: `--demo` 22 PASS (group: baseline holders `ocdcontrol@<address> 1;00 1`, units 2, peak 2, no new holder, `group_dashboard` open with `group_dashboard_holder=demo@<address> 1`), the default run 98 PASS (240 methods in 34 classes inside the instance), `--screen` 67, `--adapter` 17, `--changes` 32, `--rules` 22; on slot A `InstallerTest` 11 and `DemoSettingTest` 8; `tier-checks.test.sh` 38, `addendum.test.sh`, `package-files.test.sh`, `static-checks.test.sh`, `stack-sh.test.sh`, `ci/static-checks.sh`, `npm run lint`, the Playwright list (40 tests in 6 files) and `shell-gates.test.mjs` pass.

## Auto Run Result

Status: done
Blocking condition: none

This pass (re-dispatch after ruling U-31) worked the open `[Gap]` item and then ran the whole Verification and the review layers on the story diff.

- The `--demo` checks in `ci/install-tier.sh` now hold for every covered account whose password the platform lets change: the Demo install and Reload rows skip `_Ensemble` and `irisowner` (6 of the 9 image accounts have a password changed, `CSPSystem` keeps its own), and the refusal row expects the rule's text for `demo` and the 7 accounts that can change. The reload row's one-Demo-visitor count now reads the full-name column (it never matched before), and an empty reason is named.
- Review patches: the group row fails when the application is not in the group from `module.xml`; step 8 fails on a grep error; `demo.spec.ts` runs serial with its precondition stated; the unused flag field was removed from `accounts_lines`; the `Secure` comment says what the platform keeps. Two `mutation:` lines were added.
- Findings: 36 (high 0, medium 2, low 29, false 4, maybe-false 1); 6 patched (1 medium, 5 low), 1 deferred (medium: a first install that fails after the shared account exists is not run), the rest rejected with their reasons in the triage log.
- Follow-up review recommendation: false (this pass patched no high).
- Verification: static checks, the five `ci/tests` files named in the loop and the other 15 pass; `npm run lint` and the Playwright list pass (`demo.spec.ts` listed); on slot A the sources load and compile and `InstallerTest` (11) and `DemoSettingTest` (8) pass; `--demo` (green, `demo.spec.ts` ran and was not skipped, 21 checks, no stack left), `--down`, `--screen`, `--changes`, `--adapter`, `--ipm clean`, `--stack`, `--rules` and `--ipm manifest` pass on fresh trees. `--no-bash` reported SKIP (the default port 52773 is taken on this host).
- Residual risks: the Grace unit that stays 300 s after a page sign-out (open in `deferred:`); the settle step is not shown red on an idle instance.

For the Contest Planner: (1) The sign-in group: `/ocudocket/api` in `%ISCMgtPortal` took no license unit for 10 token sign-ins from separate clients (units 2 before and 2 at the peak, no new holder), no call was refused (0 of 20), the other nine clients stayed signed in after client 1's sign-out (9 of 9), and a dashboard page opened on a client's cookie with no second sign-in. All three facts hold, so `module.xml` joins the group; IPM accepted `GroupById`, and `--demo` now fails if the application is not in the group after the install. (2) HTTP Basic: 20 calls took no unit (before 2, peak 2, no holder, 0 s held after the last call). (3) DW-28: a token sign-in writes `LoginDateTime`, a restore brings back an older one, and with it 91 days back a token sign-in answers 401 and disables the account; the installer's `Enabled` 1 on every run brings it back. (4) A page session's unit stays 300 s as type Grace after its sign-out in some runs, and a call that carries a token takes the same account's page unit away again; both are in E-122. (5) `_Ensemble` and `irisowner` keep the platform's stored password (ruling U-31); the other 6 covered accounts change on every run.
