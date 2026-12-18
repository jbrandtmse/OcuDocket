---
title: 'Story 1.11: The product adapter: one service account, the data API client, declarations in order, `OcuSetting` and the cube build'
type: 'feature'
created: '2026-12-01'
status: 'done'
baseline_revision: '82ca9c55893e7a76a04b4bdf7610837d82560a7c'
baseline_commit: '82ca9c55893e7a76a04b4bdf7610837d82560a7c'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-context.md'
warnings: [multiple-goals, oversized]
deferred:
  - summary: >-
      The license-unit test (three callers) has no positive control showing that its 0.2 s sampler can see a rise.
    evidence: |-
      DataApiTest.TestThreeCallersTakeNoMoreLicenseUnits samples LUConsumed every 0.2 s while three jobs read for under a second each, and asserts only that it never rose. A client that took a unit briefly per call could pass if the sampler missed it. (unverified)
    location: >-
      src/OcuDocket/Test/Product/DataApiTest.cls
    severity: medium (unverified)
  - summary: >-
      OcuDocket_User holds %Ens_Portal:U, which may open Interoperability portal pages beyond the five the Dashboards row proves refused (for example the credentials page).
    evidence: |-
      The adapter tier asserts 403 for the Analyzer, the Architect, the production configuration, the users page and the roles page only. Settling it takes a GET of EnsPortal.Credentials.zen and the other Interoperability pages as the demo account on a stack, and reading what each answers and shows (the credential's password is stored there). The resource-level grant is the lead's veto item U-9. (unverified)
    location: >-
      src/OcuDocket/Ops/UserRole.cls:12; ci/install-tier.sh --adapter dashboards block
    severity: high (unverified)
---

<intent-contract>

## Intent

**Problem:** OcuDocket cannot reach the product yet. It has no service account, no client for the data API or the data model API, and no way for a later epic to declare a role, custom object, seed file, production item, cube, KPI or setting without editing the installer. `OcuSetting` does not exist, and nothing builds a cube. IRIS BI is off for `/csp/sc` (measured on slot A), so the dashboards have no way in. Two of the spine's Confirm items are still open: the data model API called with the third role, and a create of something that already exists.

**Approach:**
- An abstract base, `OcuDocket.Core.Declaration`, with seven abstract type bases in `OcuDocket.Ops`. The installer finds every declaration whose step is on with the one subclass query and runs them by type rank, then by class name. The two roles become role declarations.
- A service account that is not the superuser. It holds the third role only while the installer runs.
- One loopback HTTP transport, with a data API client and a data model API client on top. Any product error becomes an OcuDocket code.
- `OcuSetting` with its minimum-days record.
- One full cube-build method, and the production item added through the production's configuration.
- IRIS BI turned on for `/csp/sc`, and the portal's resource added to `OcuDocket_User`.
- A new install-tier mode, `--adapter`, proves it all on a stack, and the addendum records the results from E-101.

## Boundaries & Constraints

**Always:**
- **Declarations.**
  - `OcuDocket.Core.Declaration` is abstract. It declares `Parameter Step`, `Parameter Rank` and `Parameter TypeName`, and `ClassMethod Apply() As %Status`.
  - The seven abstract type bases set `Rank` and `TypeName` and implement `Apply`:

    | Rank | Type base |
    | --- | --- |
    | 1 | `RoleDeclaration` |
    | 2 | `CustomObjectDeclaration` (objects and attributes) |
    | 3 | `SeedDeclaration` |
    | 4 | `ProductionItemDeclaration` |
    | 5 | `CubeDeclaration` |
    | 6 | `KpiDeclaration` |
    | 7 | `SettingDeclaration` |

  - A concrete declaration extends one type base, sets its own `Step` and data, and is never abstract.
  - `Declaration.Ordered(first, last)` returns the class names, in run order, of the loaded (step on) declarations of ranks `first` to `last`. `Declaration.Run(first, last)` applies them and stops at the first error. Its message names the class.
  - No list of declarations, or of types, is kept anywhere (AD-2).
- **Installer order.**
  - `Roles()` (Compile, After) runs `Declaration.Run(1, 1)`, so the roles still exist before the application that names them.
  - `Install()` order:
    1. `EnsureUser`;
    2. `Dataset.Load`;
    3. `Config.Record`;
    4. `RemoveStale`;
    5. `CheckPlugins`;
    6. `EnableAnalytics`;
    7. `RunDeclarations`;
    8. `RecordInstallEnded`, last.
  - `RunDeclarations()` = `ServiceAccount.Raise()`, then `Declaration.Run(1, 7)`, then `ServiceAccount.Lower()`. `Lower` always runs once `Raise` was attempted, even on an error.
  - Declarations other than roles run after the dataset's checks and the plug-in scan. A refused install therefore creates no custom object: the data model API writes from another process, so IPM's rollback does not remove those writes (E-90).
- **Service account.**
  - The account is `ocudocket_service`, with full name "OcuDocket service account", namespace `SC`, enabled, and no forced password change.
  - After an install it holds exactly `SC_SC_API_CRUD` and `SC_SC_API_Analytics`, and never `%All`. `Raise()` adds `SC_SC_API_Datamodel_Admin`, and `Lower()` removes it.
  - An existing account of that name holding any other role stops the install with a plain message.
  - Every `Raise()` sets a new password: Base64 of `$SYSTEM.Encryption.GenCryptRand(24)`. It is stored only in the instance, as the interoperability credential `OcuDocket Service` (`Ens.Config.Credentials`, user and password). No `OCUDOCKET_` variable, file, log or output ever holds it.
- **Transport.**
  - `OcuDocket.Product.Client` sends every product call to `http://127.0.0.1:<port>/api/SC/<path>`. The port is the instance's `Config.Startup` `WebServerPort`, read in `%SYS` and never a literal.
  - It uses HTTP Basic as the account in the credential, a JSON body, and a timeout of 30 s.
  - A 2xx answer returns its parsed JSON. A 404 returns a status carrying `CodedError` `not-found`. Any other answer, or a transport failure, returns `internal`. The product's message never appears in a returned status.
  - `Send` also returns the HTTP code, for tests and for the installer's checks.
- **Data API** (`/api/SC/scdata/v1/`), keyed on `uid` only, never a row ID or a creation time:
  - `DataApi.Get(path, uid, .record)`;
  - `Create(path, record, .reply)`;
  - `Update(path, uid, changes)`, which is a PATCH;
  - `Delete(path, uid)`;
  - `PathOf(objectName)`, the lower-case name plus `s`. The custom-object type checks this against the `APIPath` the create answers, and fails on a mismatch.

  A lot is a `productinventories` record.
- **Data model API** (`/api/SC/scmodel/v1/`): `DataModel.Definition(name, .definition)` (`GET objects/{name}`, `not-found` when missing), `Create(name, description, attributes)` (`POST objects`) and `AddAttribute(name, attribute)` (`POST attributes/{name}`). Every attribute carries `required` (defect D6), and descriptions hold no hyphen (it answers 400).
- **Custom-object type.** The declaration has `Parameter ObjectName`, `Parameter Description` and `XData Attributes` (a JSON array of `{name, dataType, maxLength, required, description}`).
  - Object missing: create it with every attribute.
  - Object present (custom or product): add only the attributes it lacks.
  - It never re-creates anything that exists. That is how a repeated run passes, whatever E-103 records.
- **`OcuSetting`** (`OcuDocket.Ops.OcuSettingObject`, step `0`): one attribute, `settingValue` (`String`, maxLength 512, required 1). The value is text in its type's one form: whole numbers for days and hours, a whole percent, money as a decimal string, a list as JSON. A record's `uid` is the setting's key.
- **Setting type** (`Parameter Key`, `Parameter Default`): if `Get("ocusettings", key)` finds the record, it is left as it is; on `not-found`, it is created through the data API; any other error stops the install. `OcuDocket.Ops.MinimumDaysSetting` declares key `minimum-days`, default `21`, step `0`.
- **Seed type.** The declaration has `Parameter ObjectName` and `Parameter File`, a path under the package folder's `data/`. The file is a JSON array of records, each with its `uid`. The type acts on `SELECT COUNT(*)` of `SC_Data.<ObjectName>`:

  | Count | Action |
  | --- | --- |
  | 0 | Create every record through the data API, then require the count to equal the file's records |
  | Equal to the file's records | Leave them |
  | Anything else | Stop the install, naming the object, its count and the file's |
- **Production-item type** (`ItemName`, `ItemClass`, `PoolSize` 1, `Enabled` 1, optional `XData Settings`). `Product.Production.EnsureItem` opens `Ens.Config.Production` for `SC.Core.BP.SCDefaultProduction`, inserts the item only when no item has its name, and calls `%Save()`. It never calls `SaveToClass` or `UpdateProduction`, and starts nothing; Story 1.12 starts its item after IPM's transaction. Because a recompile of the product's class drops the item, every run checks for it again.
- **Cube type** (`Parameter CubeClass`): `Product.Cubes.GrantListing(cubeClass)` runs `GRANT SELECT ON <schema>.Listing TO ocudocket_service`, where the schema is the class name with `_` for `.`. `Product.Cubes.Build(cubeName)` is the one build method: `%DeepSee.Utils.%BuildCube(cubeName, 0, 0)`, a synchronous full build. No installer step calls it.
- **KPI type.** It holds rank 6. Its `Apply` refuses with "OcuDocket was not installed: <class> declares a KPI, and KPI declarations are applied from build step 1." The KPI story writes the real `Apply`.
- **Roles.**
  - `OcuDocket.Ops.UserRole`: `OcuDocket_User`, with `OcuDocket_Api:U,%Ens_Portal:U`. It creates the resource `OcuDocket_Api`.
  - `OcuDocket.Ops.AppRole`: `OcuDocket_App`, with `%DB_SC:R`.
  - Both are step `0`.
  - `Installer.EnsureResource` and `EnsureRole` switch to `%SYS` themselves, so a declaration in `SC` can call them.
- **Analytics.** `Installer.EnableAnalytics()` sets `DeepSeeEnabled` = 1 on `/csp/sc` only when it is 0, and changes no other property.
- Every call to an `SC` class, to `/api/SC/`, to `%DeepSee.Utils` or to the product's production configuration lives in `OcuDocket.Product` (AD-1, AD-5, AD-8). Other layers only read `SC_Data` tables by SQL (the seed type's count). Tests that need an instance run on stacks from `ci/stack.sh`. Slot A only loads, compiles and runs the pure test classes. Public-text rules hold.

**Never:**
- the superuser or `%All` for the service account;
- a password in `.env`, a file, the repository or any output;
- `SaveToClass`, `UpdateProduction`, or an edit to `SC.Core.BP.SCDefaultProduction` or the core package;
- a call to the product other than its documented REST APIs (the dataset loader excepted);
- committed test-only declarations, seed files or cubes, since the installer would run them;
- a cube build in any installer step;
- an edit to `module.xml` (`package-files.test.sh` pins its single application and its Invoke order), the root `README.md`, `release/steps`, `irislib/` or `irissys/`;
- the screen (1.4), the change item and its `OcuDocket Changes` declaration (1.12), the demo setting (1.13), the figure comparison (1.14), the sign-in group (1.13).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Order | Probe declarations, step 0: setting `ZzA`, role `ZzB`, seed `ZzC`, cube `ZzD`, production item `ZzE`, KPI `ZzF`, custom object `ZzG`; role `ZzH` at step `back-test` | `Ordered(1,7)` has the probes as ZzB, ZzG, ZzC, ZzE, ZzD, ZzF, ZzA, with `ZzH` absent; `Run` applies the probes in that order | none |
| Stop | Probe at rank 2 whose `Apply` fails | Ranks after it are not applied | `%Status` naming the probe class |
| Install | Fresh stack | `SC_Data.OcuSetting` holds uid `minimum-days` = `21`; the account holds exactly CRUD and Analytics; `/csp/sc` BI is on; `OcuDocket_User` holds `%Ens_Portal:U` | none |
| Repeat | `minimum-days` set to `14`, installer run again | Still `14`, one record; nothing is created; the third role is gone again | none |
| Third role gone | Data model `GET objects` as the service account after the install | HTTP 403 | test reads the code from `Send` |
| Lot by uid | uid of one `SC_Data.ProductInventory` row | Record with that uid and the same `quantity` as SQL | none |
| Unknown uid | `Get("productinventories","zz-none")` | n/a | `not-found`; the status text has no product message |
| Product refusal | `Create` with an existing uid | n/a | `internal`; no product message |
| Three callers | 3 jobs, 100 reads each | `$SYSTEM.License.LUConsumed()` never above its value before | none |
| Seed | `--adapter` probes: object `OcuZzSeed`, a 3-record file | 3 rows, the file's uids; the same 3 after a repeat, a restore and a reload | none |
| Seed, other state | `OcuZzSeed` holding 1 of 3 | n/a | Stops naming `OcuZzSeed`, 1 and 3 |
| Production item | Probe item (`Enabled` 0, `EnsLib.File.PassthroughOperation`), run twice | One item of that name in the production's configuration; the product class's `ProductionDefinition` XData and its `TimeChanged` are unchanged | none |
| Cube | Probe cube over `SC.Data.ProductInventory` | `Build`: the fact table's rows equal the source's; the cube probe's declaration lets the service account select its `Listing` | `%Status` from the build |
| Dashboards | `sam` (only `OcuDocket_User`), page sign-in | User portal home and dashboard viewer: 200. Analyzer, Architect, `EnsPortal.ProductionConfig.zen`, `/csp/sys/sec/_CSP.UI.Portal.Users.zen`, `.../Roles.zen`: 403 | none |
| Refused IPM | `--ipm manifest`, `--ipm other` | No `ocudocket_service`, no credential `OcuDocket Service`, no `SC.Data.Ocu*` class | n/a |
| Integration | `MinimumDaysSetting`, through `DataApi`, during an IPM clean install | `SC_Data.OcuSetting` row `minimum-days` = `21` read by SQL | n/a |

</intent-contract>

## Code Map

**Installer and core:**
- `src/OcuDocket/Ops/Installer.cls`:
  - `Roles()` L23-36 becomes `Declaration.Run(1,1)`.
  - `Install()` L42-58 gets the new order. On error, when no earlier install has ended, it removes the copies.
  - `EnsureUser` L147-165 checks that the account holds exactly `OcuDocket_User` and creates it with full name "Sam".
  - `EnsureResource` L168 and `EnsureRole` L179 have the caller in `%SYS` today.
  - The parameters `ApiResource`, `UserRole` and `AppRole` (L7-13) stay; `InstallerTest.TestSharedNames` pins them.
- `src/OcuDocket/Core/Subclasses.cls` `ByPrefix` L8-40: `%Dictionary.ClassDefinitionQuery:SubclassOf` returns every descendant (`GetAllDerivedClasses^%occLibrary`), and `Config.IsOn(step, steps)` filters by step. An empty step is off, so the abstract type bases are never loaded.
- `src/OcuDocket/Core/Config.cls`:
  - `Env` L22, `Password()` L47 (never stored), `PackageFolder()` L54, `Steps()` L60;
  - `^OcuDocket.Config` keys `asOf`, `dataset`, `steps`, `installEnded`.
- `src/OcuDocket/Api/CodedError.cls`: `%New(code)`, `CodeOf(status)`. `contract/codes.json` holds the four codes. This story adds none.
- `src/OcuDocket/Product/Dataset.cls` `Root()` L27 (= `Config.PackageFolder()`). It is the only caller of the loader and the model for plain stop messages (`OtherStateMessage` L12).

**Tests:**
- `src/OcuDocket/Test/Core/ClassFixture.cls`: `Source(owner, xdata, name, prefix, step)` replaces `@NAME@`, `@PREFIX@` and `@STEP@`; `Create(name, text)` and `Remove(name)`. It is the way to make probe declarations at run time.
- `src/OcuDocket/Test/Ops/InstallerTest.cls` `TestInstallRecordsItsEndLast` L17-40 pins `Install()`'s source order with `$Find`. It also pins that only `..RemoveCopies()` follows the end, so `Lower` belongs inside `RunDeclarations`.

**CI:**
- `ci/steps.py`:
  - `BASES` L26 holds `OcuDocket.Core.Declaration`;
  - `rule_declared` L86-99 checks only a direct `Extends`, and requires a non-empty `Step`.
  - Extend it: add the seven type bases to `BASES`, and exempt a class whose declaration line is marked `[ Abstract`.
- `ci/install-tier.sh`:
  - modes L52-115;
  - helpers `http` L189, `json` L197, `token` L210, `iris_script` L228 (stdin to `ci/stack.sh session`, returns the `RES` lines), `final_check` L351;
  - `--rules` L630+ is the tree-copy-with-probes pattern to copy for `--adapter`;
  - `--ipm` L898+ holds the nothing-remains lists;
  - the default run L1148+, and its unit runner L1338-1369 (every `OcuDocket.Test.*Test` in `SC`, as the OS superuser).
- `ci/tests/package-files.test.sh` pins the workflow's install-job steps and `module.xml` (one application, Invoke order). `ci/tests/addendum.test.sh` pins E-89 to E-100, says later rows start at E-101, and adds the story's `has(...)` checks and mutants the same way.
- `ci/layers.py` rule (c) L37-44: `/api/SC/` (any case), `##class(SC.`, `sourceClass="SC.`, and SQL writes to `SC_` are allowed only in `src/OcuDocket/Product/` and `src/OcuDocket/Test/Product/`. So probe cubes and product-calling tests live in `Test/Product`.
- `.github/workflows/ci.yml` install job: `--down`, `--stack`, `--rules`, `--no-bash`, timeout 30.

**Product facts** (cited by class name, from planning reads on slot A and in `irislib`, plus the spikes outside the repository):
- **Data API:** `/api/SC/scdata/v1`, dispatch `datamodelAPI.disp`.
  - Lot: `GET productinventories/{uid}`.
  - Custom records: `POST|GET|PATCH|DELETE <plural>[/{uid}]`.
  - `uid` is supplied by the caller and is the primary key. A missing or duplicate uid answers 400. Product errors are `{"Status":"Error","Message":…}`, and a wrong role answers 403.
- **Data model API:** `/api/SC/scmodel/v1`, dispatch `scmodelAPI.disp`.
  - `GET objects`, `GET objects/{name}`, `POST objects`, `POST attributes/{name}`, `POST updatecustomapi`.
  - Object names match `[A-Z][A-Za-z0-9]{1,31}`, and attribute names `[a-z][A-Za-z0-9]{1,31}`.
  - `dataType` is one of String, Integer, Boolean, Numeric, DateTime, Date.
  - A create answers 200 in about 1.3 s with `APIPath`.
  - The record class is `SC.Data.<Name>` (extends `SC.Core.Data.CustomObjectBase`), and the table is `SC_Data.<Name>`. The product generates it in its own package; it is not one of our classes.
  - A custom object's `uid` may default to MAXLEN 50 (unmeasured), so setting keys stay under 50.
- **Roles (slot A):**
  - CRUD: `SC_Data_API:RWU`, `SC_Data_Model_API:R`.
  - Analytics: `SC_BI_API:RWU` plus the DeepSee resources.
  - Datamodel_Admin: `SC_Data_Model_API:RWU`, the only role that holds the write.
- **`/csp/sc`:** resource `%Ens_Portal`, MatchRoles `:%DB_SC`, `DeepSeeEnabled` 0 (`Security.Applications` in `%SYS`). `%DeepSee_Portal` is public `U`. Spike C's viewer held only `%Ens_Portal:U`, and got the results of the Dashboards row; its page sign-in is `spike-c/host/t6-bi.sh`, which posts `IRISUsername`, `IRISPassword` and `IRISLogin` to the portal home.
- **Production:** `SC.Core.BP.SCDefaultProduction` is running, with 7 items.
  - A compile rebuilds the persistent `Ens.Config.Production`/`Item` rows from the class's XData (`LoadFromClass`).
  - `%Save()` leaves the class as it is; `SaveToClass` rewrites it.
  - Spike A's `ArchSpike.Setup.AddItem` added items this way, and spike C's T5c went from 7 items to 9 with the class unchanged.
- **Cubes:**
  - `%BuildCube(name, async, verbose)` takes the logical name, not the class name.
  - Class `Pkg.Cls` generates the tables `Pkg_Cls.Fact` and `Pkg_Cls.Listing`. Spike A's grant was `GRANT SELECT ON <schema>.Listing TO <user>` (E-21).
  - `OcuPilot`'s build call was asynchronous; use 0.
- **Credentials and license:**
  - `Ens.Config.Credentials`: `SetCredential(id, user, password, overwrite)`. Its password is kept through `%SYS.Ensemble.SecondaryGet`/`SecondarySet` (OcuTalon and OcuPilot keep outbound secrets here).
  - `Config.Startup.WebServerPort` is 52773 by default.
  - Spike A measured license units with `$SYSTEM.License.LUConsumed()` and three background jobs (E-23).

## Tasks & Acceptance

**Execution:**
- **`src/OcuDocket/Core/Subclasses.cls`:** add `Loaded(base) As %DynamicArray`, the step-on descendants sorted by class name. Share one private query and step filter with `ByPrefix`; do not copy it.
- **`src/OcuDocket/Core/Declaration.cls` (new):** as stated under Always.
  - `Ordered` sorts by `Rank`, then class name, over `Subclasses.Loaded`.
  - `Run` writes nothing to the terminal. Its error is "OcuDocket was not installed: the declaration <class> failed. <text>".
- **`src/OcuDocket/Product/{Client,DataApi,DataModel,Cubes,Production}.cls` (new):** as stated under Always.
  - `Client` holds `Parameter CredentialsId = "OcuDocket Service"` and `Send(method, path, body, .reply, .httpCode) As %Status`.
  - `DataModel` calls `POST updatecustomapi` after `AddAttribute` only if the measurement shows it is needed (record in E-103).
- **`src/OcuDocket/Ops/Installer.cls`:**
  - `EnsureResource`/`EnsureRole` switch to `%SYS` themselves.
  - Extend `EnsureUser` into `EnsureAccount(name, password, roles, fullName, owned)`, where `owned` lists the roles an existing account may hold for it to count as OcuDocket's. `EnsureUser` and `ServiceAccount` both call it.
  - `Roles()` and `Install()` as stated under Always, with `RunDeclarations()` and `EnableAnalytics()`.
- **`src/OcuDocket/Ops/ServiceAccount.cls` (new):**
  - `Parameter Name`, `Roles`, `AdminRole`;
  - `Raise()` (create or modify through `EnsureAccount`, new password, store the credential under `Product.Client.#CredentialsId`) and `Lower()`.
- **`src/OcuDocket/Ops/{RoleDeclaration,CustomObjectDeclaration,SeedDeclaration,ProductionItemDeclaration,CubeDeclaration,KpiDeclaration,SettingDeclaration}.cls` (new, abstract):** each type's `Apply`, as stated under Always. Every product call goes through `OcuDocket.Product`.
- **`src/OcuDocket/Ops/{UserRole,AppRole,OcuSettingObject,MinimumDaysSetting}.cls` (new):** the four shipped declarations, all step `0`.
- **`ci/steps.py`:** add the seven type bases to `BASES` and exempt `[ Abstract` classes. In `ci/tests/steps.test.sh`, add mutants: a concrete setting declaration with no `Step` goes red; an abstract type base stays green.
- **Tests:**
  - **`src/OcuDocket/Test/Core/DeclarationTest.cls` (new; slot A and stacks):** the Order and Stop rows, with `ClassFixture` probes whose `Apply` appends to `^||OcuDocketTest("applied")`. The probes are removed afterwards.
  - **`src/OcuDocket/Test/Core/SubclassesTest.cls`:** add `Loaded` (sorted, step-filtered).
  - **`src/OcuDocket/Test/Ops/InstallerTest.cls`:** pin the new order and that `Lower` runs on error inside `RunDeclarations`; pin the role declarations' names equal to the installer's parameters.
  - **`src/OcuDocket/Test/Product/{ServiceAccountTest,DataApiTest,DataModelTest,CubesTest,ProductionTest}.cls` (new; stacks only):**
    - the Third role gone, Lot, Unknown uid, Product refusal, Three callers, Production item and Cube rows;
    - `ServiceAccountTest` also checks that two `Raise()` calls store different passwords (compared in memory) and that the client still authenticates. It ends with `Lower()`;
    - `DataModelTest` creates `OcuZzProbe` only if missing, then shows that a second `CustomObjectDeclaration` run creates nothing and adds a missing attribute;
    - each test removes the records, items and classes it made; custom objects stay, as they are permanent.
- **`ci/install-tier.sh --adapter` (new mode; header and usage updated):** stack `adapter` from a tree copy `<tree>-adapter`, always removed.
  - **Probes**, written into the copy only:
    - `src/OcuDocket/Test/Ops/ZzObject.cls` (custom object `OcuZzSeed`, attribute `zzLabel`);
    - `ZzSeed.cls` (seed `OcuZzSeed`, file `zz-seed/records.json`);
    - `data/zz-seed/records.json` (3 records).
  - **Checks**, through `iris_script` and `curl`, printing no secret:
    - the Install and Seed rows;
    - the Dashboards row, signing out afterwards;
    - the Repeat row (`Installer.Install()` run again in a session);
    - `ci/stack.sh restore` (the seed and `21` are back);
    - `reload` (still 3 seed rows).
  - It prints `adapter_seconds=`.
- **`ci/install-tier.sh --ipm`:**
  - `clean` also checks the Integration row, the account's roles and `/csp/sc` BI.
  - `manifest` and `other` add the Refused IPM row to their nothing-remains lists.
- **`.github/workflows/ci.yml`:** add `--adapter` to the install job after `--rules`, and set the timeout to 35. Update `ci/tests/package-files.test.sh`'s pinned step order.
- **Addendum** (`_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md`): new section "The product adapter (Story 1.11)", rows from E-101:
  - E-101: the planning facts in the Code Map's product facts;
  - E-102: the service account calling the data model API with its third role (each call and code), and 403 without it;
  - E-103: a `POST objects` and a `POST attributes` for something that already exists (codes and effect, measured once by hand on a throwaway stack), and whether `updatecustomapi` is needed;
  - E-104: `OcuSetting`'s class, table, `APIPath` and uid length;
  - E-105: data API times, and license units with three callers;
  - E-106: the dashboard pages for an `OcuDocket_User` account;
  - E-107: the IPM path (data model calls from inside IPM's transaction; a refused install leaving no custom object);
  - E-108: the production item through the configuration, and `--adapter` times.

  In section 3, remove the two lines about the third role and an existing create. Extend `ci/tests/addendum.test.sh`: rows E-101 to E-108 once each, in order, after E-100, each holding its facts; the two lines gone; mutants for both.

**Acceptance Criteria:**
- Given the steps rules, when `ci/tests/steps.test.sh` runs, then the repository passes and a concrete declaration with no `Step` fails, naming it.
- Given slot A, when `DeclarationTest`, `SubclassesTest` and `InstallerTest` run, then all pass.
- Given an installed stack, when the install tier's default run executes every `OcuDocket.Test.*Test` class inside it, then all pass, including the five new `Test/Product` classes and `DeclarationTest`.
- Given a tree copy with the probes, when `ci/install-tier.sh --adapter` runs, then the Install, Repeat, Seed and Dashboards rows hold, the seed and setting records survive a restore and a reload, and `ci/stack.sh ls` shows none of its stacks.
- Given bare stacks, when `--ipm clean`, `--ipm manifest` and `--ipm other` run, then the Integration row holds after the clean install and nothing of the adapter remains after either refusal.
- Given the story's end, when `ci/tests/addendum.test.sh` runs, then E-101 to E-108 are there and section 3 no longer lists the two items.
- [x] [Lead] Third read-only gate: before any write, compare each manifest file's data-row count with the manifest and refuse on a difference (plain stop message naming the file); `--ipm manifest` then leaves nothing (Refused IPM row). Record the post-load loader-fault limit in the addendum (inbox U-10).

### Review Findings

Code review, 2026-12-01: full review, four layers (Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor) over `82ca9c5..HEAD` plus QA's uncommitted tests, and the reviewer's DW-26 probe on a stack. 58 raw findings; 15 patches applied, 5 deferred to the ledger, 24 rejected; no HIGH.

**DW-26 probe (security; HIGH until disproved): disproved.** On a stack from `ci/stack.sh` (removed afterwards), signed in as `sam` (only `OcuDocket_User`) at the portal's own sign-in page:
- Pages that show or edit credentials: `EnsPortal.Credentials.zen` (with and without an id) answered 403, and so did `EnsPortal.MessageContents.zen` asked for the credential's class and id. A sweep of every concrete `%CSP.Page` class in `SC` through `/csp/sc` showed no page that holds the credential's name or user. The dialogs that act on the server and were opened (compile, file browse) answered "not permitted".
- SQL: the account has no channel. The superserver is not published. The portal's SQL pages, `/api/atelier` and `/api/mgmnt` refuse the account. `/api/deepsee`, `/api/docdb`, `/api/iknow` and `/api/uima` give it no access to `SC`. The product's `/api/SC/*` and `/api/interop-editors` answer 403. None of `sam`, `OcuDocket_User`, `%DB_SC` and `%EnsRole_InteropEditorsAPI` holds SELECT on `Ens_Config.Credentials`; only the Ens administrator, operator and web-developer roles do.
- The password itself is kept in the `SCSECONDARY` database (`%DB_SCSECONDARY`, no public permission). A session with exactly the web session's roles (`OcuDocket_User` and `%DB_SC`) opens the credential object and reads its user, but its password comes back empty. With SELECT granted on the table (on the throwaway stack only), the `Password` column also comes back empty. The superuser's read returns it (positive control). So QA's "cleartext to any SQL reader with SELECT" holds only for a reader that can also open `SCSECONDARY`.
- Pin: `--adapter` now also requires 403 for `EnsPortal.Credentials.zen`. With `%Ens_Credentials:R` added to `OcuDocket_User`, that page answered 200 and the tier went red. Every check printed a boolean, a user name or a code, never a password.
- For the lead's adjudication: DW-26 can close `resolved-by` this story (probe and pin). What else the portal resource opens is DW-29 (low, `wontfix-accepted`).

- [x] [Review][Patch] [med] `ServiceAccountTest`'s check "nor does a refusal of the account" tested a call that created `ocdzzother` (with the live service password) instead of refusing it [src/OcuDocket/Test/Product/ServiceAccountTest.cls:110] — the other account is made first, the refusal is asserted, then the password's absence.
- [x] [Review][Patch] [med] `InstallerTest.TestInstallRecordsItsEndLast` stayed green with `ServiceAccount.Remove()` deleted from `Install()` (`$Find` 0 < n) [src/OcuDocket/Test/Ops/InstallerTest.cls:67] — the call's presence is asserted.
- [x] [Review][Patch] [med] `ServiceAccount.Remove()` and its `IsOurs()` guard were run by no test [src/OcuDocket/Test/Product/ServiceAccountTest.cls] — `TestRemoveTakesOnlyOcuDocketsAccountAndTheCredential` (an account holding another role stays; OcuDocket's account and the credential go; it ends with Raise and Lower).
- [x] [Review][Patch] [med] `Declaration.ApplyOne`'s exception path was untested [src/OcuDocket/Test/Core/DeclarationTest.cls] — a probe of rank 94 that throws; `TestADeclarationThatThrowsStopsTheRunWithTheStopMessage`.
- [x] [Review][Patch] [low] A failing declaration's stop message said "OcuDocket was not installed:" twice (KPI, seed, custom-object messages wrapped by `FailedMessage`) [src/OcuDocket/Core/Declaration.cls:78] — `ApplyOne` takes that start off the wrapped text; pinned by the same test.
- [x] [Review][Patch] [low] AC 1's mutants checked only the rule label, not that the failure names the class [ci/tests/steps.test.sh:93] — the labels are now "class OcuDocket.Ops.Zz has no Parameter Step" and "... has an empty Step".
- [x] [Review][Patch] [low] "Raise stored a password" could pass on an earlier test's password [src/OcuDocket/Test/Product/ServiceAccountTest.cls:104] — it now requires a password other than the one before.
- [x] [Review][Patch] [low] `ProductionTest.RemoveItem` took the item out of the list but left its stored `Ens.Config.Item` row [src/OcuDocket/Test/Product/ProductionTest.cls:56] — uses the product's `RemoveItem`, which also deletes the row (7 rows before and after on a stack).
- [x] [Review][Patch] [low] `SeedDeclarationTest` would write its probe records into an empty `Carrier` table [src/OcuDocket/Test/Product/SeedDeclarationTest.cls:44] — it stops after the failed assertion.
- [x] [Review][Patch] [low] `ServiceAccount.Remove`'s doc said the credential goes only with OcuDocket's account; the code always removes it [src/OcuDocket/Ops/ServiceAccount.cls:57] — doc corrected.
- [x] [Review][Patch] [low] `DataModel.Complete`'s doc said the product needs `required`; E-103 measured 200 without it [src/OcuDocket/Product/DataModel.cls:43] — doc says the field is always sent (defect D6).
- [x] [Review][Patch] [low] E-102 said `ServiceAccountTest` checks the refused write after every `Lower()`; one method does [addendum.md E-102] — "after a `Lower()`".
- [x] [Review][Patch] [low] E-108's unit count was stale (139 in 22) [addendum.md E-108] — the review's `--down` run: 158 methods in 27 classes.
- [x] [Review][Patch] [low] The `--ipm clean` pass line said "read by SQL, through the data API" [ci/install-tier.sh:1275] — "through the data API, read back by SQL". `DeclarationTest`'s "ranks 90 to 94" is now true.
- [x] [Review][Patch] [low] `--adapter` discarded the sign-out's answer that E-106 reports [ci/install-tier.sh] — it requires 200 and a sign-in page next; with the credentials page added to the refused pages (DW-26 pin). E-106 records both.
- [x] [Review][Defer] [med] A first install refused after the declarations ran (a declaration failing after the custom objects were made, or a loader fault) can leave `ocudocket_service`, `SC.Data.OcuSetting` and the setting records [src/OcuDocket/Ops/Installer.cls:45-58] — deferred: DW-27 `escalated` (fix-risk high: the product has no custom-object delete, E-103, and the alternative changes AD-12's order). The spec's Always ("A refused install therefore creates no custom object") is not met for these triggers; U-10 named only the loader fault. E-107, section 3, `Install()`'s doc and `addendum.test.sh` now state the wider limit, claiming only what the product does; accepting it is the owner's call.
- [x] [Review][Defer] [med, unverified] The instance's 90-day inactivity limit may disable `ocudocket_service` (and the demo account) on a long-running demo restored from an older capture [src/OcuDocket/Ops/Installer.cls EnsureAccount] — deferred: DW-28 routed to 1.13; measured `InactiveLimit` 90 and `AccountNeverExpires` 0. What settles it: whether a restore brings back an old last sign-in time. The fix is a privileges veto item.
- [x] [Review][Defer] [med, unverified] The three-callers license test has no positive control [src/OcuDocket/Test/Product/DataApiTest.cls] — deferred: occurrence on DW-25 (routed to 1.13).
- [x] [Review][Defer] [low] The README's IPM part does not describe the third gate's message, the refusal limit, or what the install creates in a user's instance (account, credential, IRIS BI, `OcuSetting`) [docs/readme/40-ipm.md] — deferred: occurrence on DW-20 (routed to 1.14); the README is in this story's Never list.
- [x] [Review][Defer] [low] The demo account's portal resource opens portal pages beyond the dashboards; none shows or reads the service credential [src/OcuDocket/Ops/UserRole.cls:12] — deferred: DW-29 `wontfix-accepted`, reopen_if a page an `OcuDocket_User` account opens shows the credential, changes data or runs code.

Rejected:
- Blind: a partial seed stops later installs with no remedy in the message — the spec's count rule (earlier triage, Blind 7).
- Blind/Edge: a declaration outside ranks 1 to 7 is never run — earlier triage (Edge 6).
- Blind/Edge: `TYPE_BASES` and `Run(1, 7)` against "no list" — the spec's text (earlier triage, Blind 3).
- Blind: product refusals give only `internal`; no pre-checks for key length or object name — earlier triage (Blind 2, Edge 3).
- Blind: attributes compared by name only; `CheckPath` only on create — earlier triage (Blind 8, Edge 14).
- Blind: `addendum.test.sh` pins section 3's open limit — the pin keeps the owner's recorded limit from disappearing unseen; a story that closes it edits the test with it.
- Edge: a seed failing partway; equal count with other uids — earlier triage (Edge 7, Edge 8).
- Edge: a seed into a dataset table would make the load refuse — no shipped seed does; reopen_if a seed declaration names a table of the manifest.
- Edge: a setting with an empty key — earlier triage (Edge 2).
- Edge: `PathOf`'s plural rule — earlier triage (Edge 14, VG 4).
- Edge: a uid outside ASCII is URL-escaped wrongly — uids are ASCII keys; not met in use.
- Edge: an abstract subclass that turns a step on is applied — not met in use; `steps.py` exempts abstract classes by design.
- Edge: `Lower()` failing on a repeat install — the install fails loudly and the next one lowers (earlier triage, Blind 1).
- Edge: the client with the private web server off or a URL prefix — the dataset gate requires the contest image, where the port was measured.
- Edge: `DataApiTest`'s poll loop across midnight — needs a hung reader and midnight; not met in use.
- Edge: `steps.py` on `[ Not Abstract ]` — not met in use.
- Auditor: the third gate's new message instead of the existing one — the Implementation Notes give the reason (the existing text says "after the load"); the wording keeps the sibling `CheckFailedMessage`'s form and claims only what the gate does. The lead vets it as new public text.
- Auditor: more new installer messages than U-9's four — no defect; listed for the lead.
- Auditor: `settingValue` without the `ocu` prefix — the spec names it.
- VG: `EnableAnalytics`'s place after the gates is pinned by source text only — `InstallerTest` is the spec's chosen pin; reopen_if IRIS BI is found on after a refused IPM install.
- VG: AC 5's clean clause has no `mutation:` line — Rule 19 asks one per AC, and AC 5 has one.
- VG: three `mutation:` lines with no run recorded — false: the Review Triage Log records each red (Edge 4, VG 1, VG 8).
- VG: product tests rely on the installed state — stacks-only tests on the installed instance, by design; each fails loudly.
- VG: `DataModelTest`'s message about the `required` default — message wording only.

## Spec Change Log

- 2026-12-01 lead: implement-stage intent gap answered — third read-only gate (file rows vs manifest) before any write; post-load loader-fault leftovers recorded as a limit (U-10); departures accepted; status reset to in-progress with the stage's uncommitted work kept in the tree.

- 2026-12-01 lead: spec-validation rulings appended to Design Notes (AD-12 compliance: read-only gates before declarations, declarations before the dataset load, own-declaration cleanup on a late refusal; AD-2 seed-record placement; inbox U-9).

- 2026-12-01 implement: built in the lead's order (gates, then declarations, then the dataset load). The refused-IPM row failed for `--ipm manifest` (since fixed by the third gate): see `## Implementation Notes`.

- 2026-12-01 implement (re-dispatch): the third read-only gate built (`Dataset.Decide` compares each data file's rows with the manifest before any write); `--ipm manifest` now leaves nothing; E-107 and section 3 record the loader-fault limit.

## Review Triage Log

### 2026-12-01 - Review pass
- verdicts: 42 findings - high 0, medium 4, low 32, false 4, maybe-false 2 (the descriptive intent audit is one low row)
- findings:
  - Blind 1 `[low]` `[reject]` a failed `Lower()` is hidden when a declaration also fails; a killed process leaves the third role until the next install - reachable only by a kill or a double fault; reopen_if=the third role is found on the account after a refused install.
  - Blind 2 `[low]` `[reject]` the client drops the HTTP code and product message from stop messages - by design: the spec returns `internal` and never the product's message; `Send` returns the code.
  - Blind 3 `[low]` `[reject]` no list of types, yet `Run(1, 7)` and `TYPE_BASES` name seven - by design: the spec states `Run(1, 7)` and the seven bases in `BASES`; the `[ Abstract` exemption is the spec's.
  - Blind 4 `[low]` `[reject]` irreversible declarations run before the dataset load - by design: AD-12's order, the lead's ruling and the recorded limit (E-107, U-10).
  - Blind 5 `[low]` `[reject]` no uninstall path and no README note - out of scope: `module.xml` and the root `README.md` are in the spec's Never list.
  - Blind 6 `[maybe-false]` `[defer]` `%Ens_Portal:U` reaches other portal pages - what would settle it: a GET of the credentials page as the demo account.
  - Blind 7 `[low]` `[reject]` a partial seed locks the install; uids are not compared - by design: the spec's count rule ("anything else stops").
  - Blind 8 `[low]` `[reject]` existing attributes are not compared, inputs not validated - by design: "adds only the attributes it lacks".
  - Blind 9 `[low]` `[reject]` source-text pins and untested failure paths - the source pins are the spec's own test (`InstallerTest`); the failing-run case is patched (VG 1); the rest are not everyday paths.
  - Blind 10 `[low]` `[reject]` `DataModelTest` adds a permanent probe attribute per run and has no guard - custom objects are permanent by the spec, and the class says stacks only.
  - Edge 1 `[false]` `[reject]` an empty line flips the quote state - the length of an empty string by a delimiter is 1 on this build, so there is no flip; checked on slot A with a mutated copy, where a pinning test stayed green.
  - Edge 2 `[low]` `[reject]` an empty uid hits the collection path - only a declaration with no `Key` reaches it; reopen_if=a setting is declared with an empty key.
  - Edge 3 `[low]` `[reject]` a setting with an empty or long key or empty default - developer error that the product refuses with `internal`; same reopen_if.
  - Edge 4 `[medium]` `[patch]` `Client.Send` writes a character body to a binary stream, so a wide character throws - the body is now converted to UTF-8; `DataApiTest.TestAValueOutsideAsciiTravelsBothWays` is green, and red under the mutation.
  - Edge 5 `[low]` `[reject]` `Run(1, 7)` hard-codes the ranks - the spec's text; see Blind 3.
  - Edge 6 `[low]` `[reject]` a declaration with no `Rank` is skipped - the type bases set it and `steps.py` checks concrete classes by their base.
  - Edge 7 `[low]` `[reject]` a seed failing partway leaves the object stuck - the spec's count rule; see Blind 7.
  - Edge 8 `[low]` `[reject]` equal count with other uids passes - same.
  - Edge 9 `[low]` `[reject]` `Raise` changes the password, then the credential write fails - the next `Raise` sets both; reopen_if=a credential write failure is seen.
  - Edge 10 `[low]` `[reject]` a kill between `Raise` and `Lower` - see Blind 1.
  - Edge 11 `[low]` `[reject]` `Remove` ignores a failed delete - same reopen_if as Blind 1.
  - Edge 12 `[false]` `[reject]` a refusal deletes a look-alike account - `Remove` deletes only an account holding nothing but OcuDocket's roles, under OcuDocket's own account name.
  - Edge 13 `[low]` `[reject]` the port read switches to `%SYS`, which an API account cannot do - already recorded in Design Notes (inference, risk 2): the first API-side consumer measures it.
  - Edge 14 `[low]` `[reject]` the path check runs only on a create - the spec's own text ("against the `APIPath` the create answers").
  - Edge 15 `[low]` `[reject]` `steps.py` reads one header line - the sibling rules share the limit; reopen_if=a multi-line class header appears in `src`.
  - Edge 16 `[low]` `[reject]` the restore check does not call the client afterwards - the reload and the default run authenticate after a restore; reopen_if=a restore leaves the client unable to sign in.
  - Edge 17 `[false]` `[reject]` the file gate checks files the plan does not load - the ruling says every file in the manifest.
  - Edge 18 `[low]` `[reject]` the abstract-class exemption covers all bases - the spec says to exempt `[ Abstract` classes.
  - Edge 19 `[low]` `[reject]` the "no list of types" claim - see Blind 3.
  - Edge 20 `[low]` `[reject]` `CheckPath` on an existing object - see Edge 14.
  - VG 1 `[medium]` `[patch]` the lowering after a failed declaration was pinned by source text only - `ServiceAccountTest.TestAFailingDeclarationStopsTheRunAndTheAccountIsLoweredAllTheSame` runs `RunDeclarations` with a failing KPI probe and reads the roles; red under "lower only after success".
  - VG 2 `[low]` `[patch]` the KPI refusal never ran - the same test asserts its text and the class name.
  - VG 3 `[low]` `[reject]` seed file parsing branches untested - not everyday; reopen_if=a seed file is added that is not a plain array.
  - VG 4 `[low]` `[reject]` `CheckPath` mismatch untested - reopen_if=the product's plural rule changes.
  - VG 5 `[maybe-false]` `[defer]` the license test has no positive control - what would settle it: a control or a client mutation that takes a unit.
  - VG 6 `[medium]` `[patch]` order-dependent or vacuous tests - `DataModelTest` makes the probe object in `OnBeforeAllTests`, so the hyphen test's last assertion can fail; `ProductionTest` clears the item before each test and now checks the setting's name and value.
  - VG 7 `[low]` `[patch]` ACs without a `mutation:` line - the lines are written under `## Verification`, including the Dashboards row.
  - VG 8 `[medium]` `[patch]` the dashboards check did not assert the sign-in - it now requires a token and no login form; red under `UserRole` without `%Ens_Portal:U`, naming the sign-in.
  - VG other 1 `[low]` `[reject]` the adapter mode removes its tree copy with `rm -rf` - the committed script's own throwaway folder, as `--rules` does (Rule 22 allows it).
  - VG other 2 `[false]` `[reject]` the `left` count could read 0 on a failed `ls` - the check also requires the stack's folder to be gone.
  - VG other 3 `[low]` `[reject]` `Subclasses.Found` reads prefix and step in two blocks - the step stays when the prefix read throws; no class does that.
  - Intent audit `[low]` `[reject]` six divergences (install order, the third gate, the Seed row on `Carrier`, the Order and Stop rows by probes, the CI timeout and `steps.py`, the Dashboards in the tier) - all are the lead's rulings or the spec's own text; the Seed row is pinned by `SeedDeclarationTest` and by `--adapter`.

## Design Notes

**Governing ADs:**

| AD | What it governs here |
| --- | --- |
| AD-1 | Only `OcuDocket.Product` calls the product; any layer reads by SQL |
| AD-2 | Declarations found by convention, and their order |
| AD-5 | One full-build method in Product |
| AD-8 | Documented REST calls only; IRIS BI on `/csp/sc`; production items through the configuration |
| AD-12 | Installer steps; the saved copy holds the records |
| AD-13 | `uid` keys; custom objects are permanent and only the installer creates them |
| AD-16 | The service account; `OcuDocket_User` holds the portal resource |
| AD-17 | Safe to repeat; roles before applications; nothing started inside IPM's transaction |
| AD-22 | Tiers |
| AD-23 | `Step` on declarations; `ci/stack.sh` only |
| AD-26 | Results go to the addendum |

Conventions: Product-side names, Ids, Errors, Configuration, Test classes, Stacks, Step switch, Public text.

**Decided in-stage (reversible):**
- **Type bases.** The types are seven abstract classes, each carrying its rank, so no list of types exists. `steps.py` checks concrete classes through the type bases.
- **Where declarations run.** Every declaration except roles runs after the dataset's checks and the plug-in scan (see Always). Roles run first at Compile, After, and again inside the run.
- **`OcuSetting`'s shape.** One attribute. The key is the record's `uid`, so lookups need no query.
- **Seed files** are JSON arrays with uids. The count decides what happens, the same way `Dataset.Plan` decides.
- **The KPI type** refuses until build step 1 gives it the KPI definitions call (`POST /api/SC/scbi/v1/kpi/definitions`, held by Analytics). A silent no-op would claim what the product does not do.
- **Production items** are added only to the configuration. Starting them is Story 1.12's, after IPM's transaction.
- **Error mapping.** Product 404 → `not-found`, everything else → `internal`. No new code, and no change to `codes.json` or the catalogs.
- **The service account's name**, `ocudocket_service`, uses an underscore so that the SQL `GRANT` needs no quoted identifier.
- **The test for "generated at install"** compares two `Raise()` calls in memory. Nothing prints or logs the password.

**For the lead: veto-window items.**
1. **Security and privileges:**
   - the account `ocudocket_service` and its role grants (CRUD and Analytics; Datamodel_Admin only inside `RunDeclarations`);
   - `SELECT` on cube listing tables, granted to the user;
   - `OcuDocket_User` gains `%Ens_Portal:U`, so any `OcuDocket_User` account, including the demo's, can open `/csp/sc` portal pages within that resource;
   - `DeepSeeEnabled` on `/csp/sc`.
2. **How the credential is stored:** a new random password on every installer run, kept as `Ens.Config.Credentials` `OcuDocket Service` (the house pattern), never in `.env`. (Inference) A later caller running as an API account rather than an installer, test or production job may not be able to read it. The first such consumer (Story 1.12's change item, or a step 1 KPI read) measures that and records it.
3. **Stored-data shape:** `OcuSetting` = `settingValue` only. It is permanent on an instance.
4. **New public text:** the declaration failure, the KPI refusal, the seed other-state stop, and the service-account conflict message.
5. **Rule 20 spine items:**
   - AD-2's order gains "seed records" between custom objects and production items, as the story's AC states;
   - AD-12's step list should read "roles; then, after the dataset's checks, every other declaration";
   - Conventions rows: Declarations (base, type ranks, `Ordered`/`Run`), Product adapter (Client, DataApi, DataModel, Cubes, Production, uid keys, error mapping), Service account, `OcuSetting` (uid = key, `settingValue`), and Seed files.
6. **Dependencies:** none new; platform classes only.

**(Inference) risks the tiers measure:**
- the data model API compiling `SC.Data.OcuSetting` in a web process while IPM's transaction is open (`--ipm clean`, and the Docker path);
- Basic sign-in as an account created inside that transaction;
- `PathOf`'s plural rule;
- the uid length.

A failure in any of these is an `intent gap` for the lead, not a workaround.

**Split (product default 4; the lead decides; no AC is trimmed).** Recommended:
- **1.11a:** the declarations, the role, custom-object, seed, setting and KPI types, the service account, the transport and both clients, `OcuSetting`, `steps.py`, and `--adapter` without the Dashboards row. Addendum E-101 to E-105 and E-107.
- **1.11b:** the production-item and cube types, `Cubes.Build`, analytics and the portal resource, the Dashboards row, E-106 and E-108. It needs 1.11a.

Kept whole, every check still fits one foreground call.

**Rule 1/2.**
- **Integration AC:** the matrix's Integration row. `Installer.Install` runs `MinimumDaysSetting` through `DataApi`, and the record is read by SQL on a clean IPM install. The second integration proof is the `--adapter` Seed row.
- **Consumed-by:**
  - 1.12: the `OcuDocket Changes` production-item declaration; the context reads `OcuSetting`; the change item calls `Cubes.Build`; the credential read path;
  - 1.13: the demo account holds `OcuDocket_User`;
  - 1.14: runs before capture, after these steps;
  - 1.15: the signature test pins `Declaration`, `DataApi`, `Cubes.Build` and `ServiceAccount`;
  - Epic 2: settings, custom objects, the recorded-sample seed and the KPI type's `Apply`;
  - Epic 10: the executor writes through `DataApi`;
  - step 3: `ocuChasedTime` through the custom-object type;
  - Epics 4 and 16: cubes, KPIs and settings.
- **Consumes:**
  - 1.1: `Installer`, `module.xml`;
  - 1.2: `CodedError`;
  - 1.3: `ci/stack.sh`, the install tier, `reload`;
  - 1.9: `Dataset`, `--ipm`;
  - 1.10: `Subclasses`, `Config.Steps`, `steps.py`, the `--rules` pattern.
- **Extend, don't copy:**
  - `Subclasses.Loaded` shares `ByPrefix`'s query;
  - `EnsureAccount` generalizes `EnsureUser`;
  - role declarations call `EnsureRole`/`EnsureResource`;
  - `--adapter` reuses `--rules`' copy-and-probe code and the tier's helpers;
  - the seed type's count rule follows `Dataset.Plan`.

**Ledger inbox:** none.

**NFR-11:** every deployed-stub behavior this story relies on is confirmed on a stack and recorded in E-101 to E-108.

**Lead rulings at spec validation (2026-12-01, unattended run 20261130T2257Z-1-29) — these override the plan where they differ:**
- Split: decided — keep Story 1.11 whole; every check fits one foreground call.
- Security, privileges, credential storage, the `OcuSetting` shape and the four installer messages: kept — inbox U-9.
- **AD-12 (comply, no amendment):** AD-12's Rule orders the installer's writes as "run every declaration, then load the dataset". The plan's "declarations after the dataset's checks" would load data before declarations and so reverse that order; a runner may not amend an AD (doctrine U7/U14). Decided instead: before anything writes, the installer runs the read-only gates — the dataset's plan decision (`OcuDocket.Product.Dataset`'s count-based plan: load / leave / bill of materials only / refuse) and the plug-in scan — and refuses there with nothing written. Then roles and every other declaration run, then the dataset load and its row-count checks, exactly in AD-12's order. If a refusal comes after declarations ran (a row-count check failing after the load, on a first install), the installer removes what its own declarations created in this run, as it already removes its copies, so Story 1.9's "a refused install keeps nothing of OcuDocket" still holds; if the data model API cannot remove a custom object it created, HALT with an `intent gap` naming it. The `--ipm manifest` and `--ipm other` cases must prove no custom object is left.
- **AD-2 (comply, no amendment):** AD-2's order does not name seed records. Seed records are their own declaration type placed right after custom objects and attributes and before production items, as the story's AC states; this fills a case AD-2 does not address, contradicts nothing in it, and is recorded as a Conventions row by the lead at the commit, not as an AD edit.
- Rule 20 rows (declarations, the adapter, the service account, `OcuSetting`, seed files) are written into the spine's Conventions by the lead at the story commit. Addendum rows start at E-101.

**Lead ruling on the implement-stage intent gap (2026-12-01, clarification round 1):**
- Decided option (b), plus a recorded limit: add a THIRD read-only gate before anything writes — for every file in the manifest, count the data rows of the file the install will load and compare with the manifest's row count; any difference refuses with the existing plain stop message naming the file, before roles, declarations or the load. With it, `--ipm manifest` is refused before any write and must leave nothing (the Refused IPM row stands for `manifest` and `other`).
- Recorded limit (veto, inbox U-10): if every file matches the manifest but a row-count check fails AFTER the load (a loader fault), a refused first install may leave `ocudocket_service` and `SC.Data.OcuSetting`; the installer still removes everything it can (copies, credential, roles, application, product rows). Write this as an addendum row and in section 3; do not build a test that forces a loader fault.
- AD-12's order is unchanged (gates, then declarations, then the load). Option (a) would amend AD-12 and is not taken.
- The two departures are accepted (decided): the third-role check uses `POST objects` → 403 (the CRUD role may read the data model); `Config.Record` runs before the plug-in scan.

## Verification

Export `TMPDIR` as the stage's own session scratchpad. Make temporary folders with `mktemp -d "$TMPDIR/ocd.XXXXXX"`, and never remove them (Rule 22).

**Commands:**
- (loop) `bash ci/static-checks.sh`, then `bash ci/tests/steps.test.sh`, `bash ci/tests/layers.test.sh` and `bash ci/tests/package-files.test.sh`. Expected: exit 0, every mutant red.
  - Planned mutation: `steps.py` drops the type bases from `BASES` → the concrete-declaration mutant goes red.
- (loop) Slot A:
  1. `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1;
  2. `iris_doc_load` and `iris_doc_compile` of `src/OcuDocket` (`namespace: "SC"`) show no errors;
  3. one `iris_execute_tests` call each, waiting for each, for `OcuDocket.Test.Core.DeclarationTest`, `SubclassesTest` and `OcuDocket.Test.Ops.InstallerTest`.

  Never run installer steps, `Test/Product` classes or anything that writes security or product data on the slot.
  - Planned mutation: `Ordered` sorts by name only → `DeclarationTest` red.
- (loop, timeout 600000) Build a fresh tree, then run the adapter tier:

  ```
  idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(export GIT_INDEX_FILE="$idx"; git read-tree HEAD && git add -A && git write-tree); D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-it-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D" && bash ci/install-tier.sh --tree "$D" --adapter
  ```

  Expected: every check passes and `ci/stack.sh ls` lists none of its stacks.
  - Planned mutation: `RunDeclarations` without `Lower()` → red on "the service account still holds SC_SC_API_Datamodel_Admin".
- (loop, timeout 600000, a fresh tree as above) `bash ci/install-tier.sh --tree "$D" --down`. Expected: pass, including every unit-test class in the instance.
  - Planned mutation: `Client` returns the product's message in the status → `DataApiTest` red on "Product refusal".
- (once, timeout 600000, one call each on fresh trees) `--ipm clean`, `--ipm manifest`, `--ipm other`, `--rules`, `--stack`. Expected: pass.
  - Planned mutation: `RunDeclarations` before `Dataset.Load` → `--ipm other` red on `SC.Data.OcuSetting` remaining.
  - Planned mutation: `Dataset.Decide` without the file-rows gate → `--ipm manifest` red on "the failure is not as expected" and on `SC.Data.OcuSetting` remaining.
  - Planned mutation: `Dataset.Records` without taking off the header → `DatasetTest` red.
- (loop) `bash ci/tests/addendum.test.sh`. Expected: pass.
  - Planned mutation: the E-102 row removed → red.
- (once) every `ci/tests/*.test.sh`, one command per file. Expected: pass.

`mutation:` lines (one per acceptance criterion's pinning test; the full list of runs is under `## Mutations run (Rule 19)`):
- mutation: `steps.py` drops the type bases from `BASES` -> `steps.test.sh` red on the concrete-declaration mutants (AC 1).
- mutation: `Declaration.Ordered` sorts by name only -> `DeclarationTest` red; `Subclasses.Found` without the step filter -> `SubclassesTest` red; `RunDeclarations` lowering only after success -> `InstallerTest` red (AC 2).
- mutation: `Client` returns the product's text in the status -> `DataApiTest` red; `RunDeclarations` lowering only after success -> `ServiceAccountTest.TestAFailingDeclarationStopsTheRunAndTheAccountIsLoweredAllTheSame` red; `Client` writes the body without the UTF-8 conversion -> `DataApiTest.TestAValueOutsideAsciiTravelsBothWays` red; `SeedDeclaration.Apply` without its other-state stop -> `SeedDeclarationTest` red (AC 3; the other Test/Product classes are under Mutations run).
- mutation: `RunDeclarations` without `Lower()` -> `--adapter` red on the third role; `UserRole` without `%Ens_Portal:U` -> `--adapter` red on "OcuDocket_User holds", on the sign-in and on the denied pages (AC 4).
- mutation: `Dataset.Decide` without the file-rows gate -> `--ipm manifest` red; `RunDeclarations` before `Dataset.Check` -> `--ipm other` red (AC 5).
- mutation: the E-102 row removed -> `addendum.test.sh` red (AC 6).

**QA stage (2026-12-01).** Test files added or changed (QA), each run on a stack from `ci/stack.sh` (`--down`: 156 methods in 27 classes pass, up from 145 in 23) and, for the pure class, on slot A:
- `src/OcuDocket/Test/Ops/CustomObjectDeclarationTest.cls` (QA, new; pure, slot A and stacks): the custom-object type's path check against the product's answer.
- `src/OcuDocket/Test/Product/SettingDeclarationTest.cls` (QA, new; stacks only): the setting type's create, leave and refusal.
- `src/OcuDocket/Test/Product/RoleDeclarationTest.cls` (QA, new; stacks only): the role type's resource, role and repair.
- `src/OcuDocket/Test/Product/AnalyticsTest.cls` (QA, new; stacks only): `EnableAnalytics` turns BI on and changes no other property.
- `src/OcuDocket/Test/Product/ServiceAccountTest.cls` (QA, changed): `TestThePasswordIsNeverPrintedReturnedOrKeptWhereItCouldBeRead`.

`mutation:` lines (QA; each applied, observed red, reverted with `git checkout -- <file>` and `cmp` against a copy):
- mutation: `CustomObjectDeclaration.CheckPath` always passes -> `CustomObjectDeclarationTest` red on the other-path and no-entry tests (the Always rule "fails on a mismatch").
- mutation: `SettingDeclaration.Apply` always creates -> `SettingDeclarationTest.TestARecordThatExistsIsLeftAsItIsAndNoSecondOneIsMade` red; `Apply` ignores the create's status -> `TestARefusalByTheProductStopsTheDeclarationAndLeavesNoRecord` red (the Setting type paragraph).
- mutation: `Installer.EnsureRole` does not reset an existing role's resources -> `RoleDeclarationTest.TestARoleThatGainedAnotherResourceIsBroughtBack` red (the Roles paragraph).
- mutation: `EnableAnalytics` also sets the application's description -> `AnalyticsTest.TestItTurnsBIOnAndChangesNoOtherProperty` red (the Analytics paragraph).
- mutation: `ServiceAccount.Raise` writes the new password to the terminal -> `ServiceAccountTest.TestThePasswordIsNeverPrintedReturnedOrKeptWhereItCouldBeRead` red on "Raise and Lower write nothing to the terminal" (the Service account paragraph: the password is in no output).
- mutation (the lead's AD gate): a `##class(SC.Data.Carrier)` call added to `src/OcuDocket/Api/Status.cls` -> `ci/layers.py check` red on AD-1 (c), naming `Api/Status.cls:71`; reverted, `git status` unchanged.

Gaps left, with the reason: the setting type's stop on a Get error other than not-found cannot be produced without a product fault (a wrong credential would fail the create as well, so the test could not tell the two apart); the license-unit control (the deferred item) was built and then dropped, because a portal session's unit is held for the web session grace period after the session ends (measured: the count stayed at 4 for a minute after a logout), so the control cannot remove its own state and would use up the Community Edition's 8 units on repeated runs.

`mutation:` lines (code review, 2026-12-01; each applied, observed red, restored with `cp` from a copy and compared with `cmp`):
- mutation: `Declaration.ApplyOne` without its Try/Catch -> `DeclarationTest.TestADeclarationThatThrowsStopsTheRunWithTheStopMessage` red ("the error names the class", "it is the stop message"); `ApplyOne` without taking the failure's own "OcuDocket was not installed: " off -> the same test red ("which says once that OcuDocket was not installed"). Slot A.
- mutation: `Install()` without `ServiceAccount.Remove()` -> `InstallerTest.TestInstallRecordsItsEndLast` red ("and removes the service account"). Slot A.
- mutation: `ServiceAccount.Remove` deleting the account without `IsOurs()`, and `EnsureAccount`'s refusal carrying the password -> `ServiceAccountTest` red on "Remove leaves an account that holds another role" and "and its refusal does not hold the password" (and `TestAnAccountOfAnotherKind...` on its message). A stack.
- mutation: `steps.py` dropping the class from its declared-step messages -> `steps.test.sh` red on both declaration mutants (AC 1, "naming it").
- mutation: `OcuDocket_User` also holding `%Ens_Credentials:R` -> `--adapter` red on "not refused: /csp/sc/EnsPortal.Credentials.zen=200" (the DW-26 pin; AC 4).

Code review runs on the patched tree: `--adapter` passed (`adapter_seconds` 74), `--down` passed (158 methods in 27 classes), slot A `DeclarationTest` (8) and `InstallerTest` (6) passed, and `steps`, `layers`, `package-files` and `addendum` tests and `ci/static-checks.sh` passed. `ci/stack.sh ls` was empty afterwards.

Shared surfaces:
- `Install()`'s source order (`InstallerTest`);
- the install job's steps (`package-files.test.sh`);
- `steps.py` `BASES` (`steps.test.sh`);
- `OcuDocket_User`'s resources (the default run's resource gate);
- the `--ipm` nothing-remains lists;
- addendum rows and section 3 (`addendum.test.sh`);
- the product's production configuration (`ProductionTest` adds and removes its probe item);
- `SC_Data.OcuSetting` rows (`DataApiTest` removes its probe record);
- permanent probe custom objects `OcuZzProbe`/`OcuZzSeed` on throwaway stacks only;
- the machine's `ocd-*` count (one `adapter` stack).

Every test added or changed passes on a fresh environment, in either order. Destructive checks run only on stacks that `ci/stack.sh` starts and the tier removes; nothing destructive runs on slot A.

## Implementation Notes

**Intent gap (answered by the lead, built).** The AD-12 order (read-only gates, then declarations, then the dataset load) left two things behind when the install was refused after the declarations ran (`--ipm manifest`: the manifest says one row more than the file): the class `SC.Data.OcuSetting` and the account `ocudocket_service` (E-103, E-107). The lead chose a third read-only gate. `Dataset.Decide` (shared by `Check` and `Load`) now compares each manifest file's data rows (`Records`, `FileRows`, `FirstFileMismatch`) with the manifest after the plan decision and before any write, whenever the plan loads something, and refuses with `FileRowsMessage`, which names the table, its file, the rows found and the manifest's. A plan of `none` loads nothing, so it reads no file. The plan's refusal comes first, so a manifest and tables that both differ still give the other-state message (the `--ipm clean` third run pins that). `--ipm manifest` is now refused before any write and leaves nothing (the Refused IPM row). The limit the lead recorded (U-10) is in E-107 and section 3: a loader fault after the load may leave `ocudocket_service` and `SC.Data.OcuSetting`; no test forces one.

**Decided in-stage (implementation, reversible).**
- `Install()` order: `Dataset.Check` (read-only: manifest, counts, plan, the data files' rows), `Config.Record`, `RemoveStale`, `CheckPlugins`, `EnsureUser`, `EnableAnalytics`, `RunDeclarations`, `Dataset.Load`, `RecordInstallEnded`. `Config.Record` stays before the plug-in scan because both the scan and the declaration filter read the recorded steps.
- `Dataset.Check` shares one method (`Decide`) with `Load`, so the gate and the load refuse with the same text.
- The third gate's message is new public text (`Dataset.FileRowsMessage`): the lead's "existing plain stop message" says "after the load", which would be false before it. It keeps the form `<table> (<file>) ...`, so the tier's grep for the table and file holds. A file that is missing counts 0 rows. Data rows are CSV records below the header: a line end inside double quotes does not end a record, and a line of white space is no record.
- On an error with no earlier install, `Install()` also calls `ServiceAccount.Remove()` (the account and the credential, only when the account holds nothing but OcuDocket's roles) before `RemoveCopies()`.
- The matrix's Third role gone row expects 403 for `GET objects`. The measured answer is 200 (the data API's role holds `SC_Data_Model_API:R`), and the write answers 403, so the tests check `POST objects` (E-102).
- `DeclarationTest` applies only probes of ranks 90 to 94 with `Run`, so it never applies a shipped declaration on a development slot; the order of the seven types is read with `Ordered`. The Stop row uses a failing probe of rank 92.
- `DataModel.Create` has an optional fourth argument, the product's answer, which the custom object type reads for the `APIPath` check.
- `EnsureAccount` has an optional sixth argument, the advice added to the conflict message.

## Mutations run (Rule 19)

Each was applied, observed red, and reverted from a backup copy (the tree was byte-identical afterwards, checked with `cmp`):
- `steps.py` drops the type bases from `BASES`: `steps.test.sh` red on "a concrete setting declaration declares no Step" and "a concrete role declaration declares an empty Step".
- `Declaration.Ordered` files every class under rank 0 (sorts by name only): `DeclarationTest` red, 5 of 7 methods.
- `Declaration.Run` without the stop at the first error: `DeclarationTest` red on `TestRunStopsAtTheFirstErrorAndNamesTheClass`.
- `Subclasses.Found` without the step filter: `SubclassesTest` red on its four step tests and on `TestLoadedListsTheClassesOfAStepThatIsOnByName`.
- `Install()` with `RunDeclarations` after `Dataset.Load`: `InstallerTest` red on "loads and checks the dataset after the declarations".
- `RunDeclarations` lowering only after success: `InstallerTest` red on `TestRunDeclarationsLowersTheAccountWhateverHappens`.
- `Client` returns the product's text in the status: `DataApiTest` red on "the status says nothing but the code".
- `ServiceAccount.Lower` does nothing: `ServiceAccountTest` red on the roles after `Lower` and on the refused write.
- `CustomObjectDeclaration.Apply` without the definition read: `DataModelTest` red on the added attribute.
- `Production.EnsureItem` without the check for the item: `ProductionTest` red on "adds no second item".
- `Cubes.GrantListing` returns at once: `CubesTest` red on the listing privilege.
- `RunDeclarations` without `Lower()` and the seed type without its count rule: `--adapter` red on "the service account still holds SC_SC_API_Datamodel_Admin" and on the repeat.
- The setting type that always creates: `--adapter` red on the repeat.
- `SeedDeclaration.Apply` without the stop for a count that is neither none nor the file's (the Seed, other state row): `SeedDeclarationTest` red on `TestAnObjectHoldingOtherThanNoneOrTheFilesRecordsStops` (`--down`, one failed class of 23); the file was restored from a copy and compared.
- `RunDeclarations` before `Dataset.Check`: `--ipm other` red on "OcuDocket left something behind" (`custom 2`, `service 1`).
- `Dataset.Decide` without the third gate (the file check skipped): `--ipm manifest` red on "the failure is not as expected", on "a check or a loader line is shown" and on "OcuDocket left something behind" (`custom 2`, `service 1`).
- `Dataset.Records` returns the records without taking off the header: `DatasetTest` red on `TestRecordsAreTheRowsBelowTheHeader`, `TestARecordMayHoldLineEndsInQuotes` and `TestFirstFileMismatchNamesTheFirstFileThatDiffers`.
- The adapter step removed from `ci.yml`: `package-files.test.sh` red on the install job order.
- The addendum's rows and section 3 lines: `addendum.test.sh` holds a mutant for each (E-101, E-102, E-108, the order, six facts, and for E-107 the third gate and the loader-fault limit, and section 3's loader-fault line), all red.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The product adapter is built: the declaration base and seven type bases with `Ordered`/`Run`, the service account (third role only inside `RunDeclarations`), the loopback client with the data API and data model API clients, `OcuSetting` and its minimum-days setting, the seed, production-item and cube types, `EnableAnalytics`, the portal resource on `OcuDocket_User`, `--adapter`, and addendum rows E-101 to E-108. This pass added the lead's third read-only gate (each data file's rows against the manifest, before any write): `--ipm manifest` is now refused before any write and leaves nothing. The post-load loader-fault limit is in E-107 and section 3.

**Files changed.**
- `src/OcuDocket/Core/{Declaration,Subclasses}.cls`: the declaration base, `Ordered`/`Run`, and `Subclasses.Loaded`.
- `src/OcuDocket/Ops/*`: `Installer` (order, `EnsureAccount`, `RunDeclarations`, `EnableAnalytics`), `ServiceAccount`, the seven type bases and the four shipped declarations.
- `src/OcuDocket/Product/{Client,DataApi,DataModel,Cubes,Production,Dataset}.cls`: the adapter, and the dataset's third gate.
- `src/OcuDocket/Test/**`: `DeclarationTest`, `SubclassesTest`, `InstallerTest`, `DatasetTest` and the six `Test/Product` classes (`DataApi`, `DataModel`, `ServiceAccount`, `Cubes`, `Production`, `SeedDeclaration`).
- `ci/steps.py`, `ci/install-tier.sh` (`--adapter`, `--ipm` checks), `.github/workflows/ci.yml`, `ci/tests/{steps,package-files,addendum}.test.sh`: the type bases, the new tier mode and its pins.
- The addendum: "The product adapter (Story 1.11)", E-101 to E-108, and section 3.

**Review.** 42 findings: 0 high, 4 medium, 32 low, 4 false, 2 maybe-false. Patches applied (6): the client's UTF-8 body; a run of `RunDeclarations` with a failing KPI probe (account lowered, KPI refusal text); order-independent `DataModelTest` and `ProductionTest`; the dashboards sign-in assertion; the `mutation:` lines; the seed other-state test added by the Matrix Test Audit (`SeedDeclarationTest`). Deferred (2, both unverified): the license test's missing positive control, and `%Ens_Portal:U` reaching other portal pages (the credentials page). Rejected: every other finding, each with its reason in the triage log.

**Follow-up review recommended: true.** Four medium findings were patched. The unverified risk: the patches are tests, a UTF-8 conversion and a sign-in assertion verified by stack runs and mutations, not by a second review.

**Verification.** `ci/static-checks.sh`, `steps`, `layers`, `package-files` and `addendum` tests pass; every `ci/tests/*.test.sh` passes. Slot A: 64 classes compile; `DeclarationTest` (7), `SubclassesTest` (5), `InstallerTest` (6) and `DatasetTest` pass. `--adapter`, `--down` (145 methods in 23 classes), `--ipm clean`, `--ipm manifest`, `--ipm other`, `--rules` and `--stack` pass on fresh trees, and `ci/stack.sh ls` was empty after each. Mutations are recorded under `## Verification` and `## Mutations run (Rule 19)`.

**Residual risks.** A loader fault after the load can leave `ocudocket_service` and `SC.Data.OcuSetting` behind (E-107, U-10; not forced by a test). The two deferred items above.
