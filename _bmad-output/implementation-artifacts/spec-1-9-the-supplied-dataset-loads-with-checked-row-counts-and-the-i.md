---
title: 'Story 1.9: The supplied dataset loads with checked row counts, and the IPM install handles all three cases'
type: 'feature'
created: '2026-11-30'
status: 'done'
baseline_revision: 'bc2530807c780158ce20c1f9b38bc8585819f937'
baseline_commit: 'bc2530807c780158ce20c1f9b38bc8585819f937'
review_loop_iteration: 0
followup_review_recommended: false
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-context.md'
warnings: [multiple-goals, oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** `data/` is empty and the installer loads no data. Nothing checks row counts, even though the product's bill of materials loader reports success when it rejects every row. The package carries neither `data/` nor `expected/`. The IPM path (FR-35) is untested, both for an instance the product's own loader filled and for one that holds other data. The README has no IPM part.

**Approach:**
- Commit the supplied dataset as `data/supplied/`: 17 CSV files, with the bill of materials already fixed, and a JSON manifest.
- One `OcuDocket.Product.Dataset.Load()` decides from the tables' row counts whether to load everything, load only part, load nothing or refuse. It loads with the product's loader, checks every table against the manifest and reports each check as a `CHECK` line.
- `module.xml` copies `data/` and `expected/` into the instance. After-start and `install.sh` pass the `CHECK` lines on to the person installing.
- `ci/stack.sh` gains bare stacks (the required image with nothing installed). The install tier runs the README's IPM commands on bare stacks, one per case.

## Boundaries & Constraints

**Always:**
- The dataset folder is `data/<id>/`, where `<id>` is the dataset id from `OcuDocket.Core.Config.Dataset()` (default `supplied`). It holds `manifest.json`, the 17 CSV files, and the upstream MIT `LICENSE`.
- The 16 main CSV files are byte-identical to the contest setup repository's `dataset/` folder (MIT; pin the commit in the manifest).
- The bill of materials is committed already fixed, as `bom.csv`: a lowercase name, the headers `ParentItemId`, `UnitOfMeasure` and `IsAlternate`, and `1`/`0` in place of `YES`/`NO`. The load does not transform it.
- Manifest keys are camelCase: `name`, `snapshotDate` (`2026-12-11`), `horizon` (`2027-01-31`), `source` (`repository`, `commit`, `license`, `changes`) and `files`. `files` is an ordered list of `{file, table, rows, loader}`, with `loader` either `LoadData` or `LoadBOM`. The 16 `LoadData` files come first, in name order, then `bom.csv`. The rows add up to 30,938. The manifest's order is the order of the checks.
- Only `OcuDocket.Product.Dataset.Load()` calls `SC.Core.Util.DataLoader`, and only `LoadData` and `LoadBOM` (AD-8, AD-1).
- The decision on what to load is made from the counts taken before any write, and it is a pure method. Main tables means every `LoadData` table:
  - all empty: run `LoadData`;
  - all at the manifest's counts: leave them;
  - anything else: refuse.
- The bill of materials table: empty means `LoadBOM` (run only if it is still empty after `LoadData`); at its count means leave it; anything else means refuse.
- A refusal writes nothing. It deletes no product row, and it removes the package's copied folder.
- After the loads, every manifest table is counted and checked in manifest order, one `CHECK <plain line>` per passed check. The first difference stops the install with a plain message that names that table's check. No later check is run or reported.
- `Installer.Install()` order: `EnsureUser`, then the dataset `Load`, then `Config.Record()`, then `RecordInstallEnded()` last (InstallerTest pins the last two).
- The `module.xml` copies are `${mgrdir}ocudocket/data/` and `${mgrdir}ocudocket/expected/`, made by IPM `FileCopy` (stale files are removed). `Dataset` resolves its folder from the manager directory. That is the only place that names the path in ObjectScript.
- Every test starts its instance through `ci/stack.sh`. Bare stacks count against `OCD_STACK_CAP`, and each test tears its own stacks down. Installer and dataset steps never run on slot A.
- Installer messages are plain, inline class parameters (precedent: `Installer`, `Config`). There is no catalog entry.
- Public-text rules hold: US spelling, no absolute machine path, no InterSystems source quoted.

**Never:**
- A transform of the bill of materials at load time.
- A delete or replace of existing product rows.
- An `SC` call outside `OcuDocket.Product`.
- A product table written by anything other than the product's loader.
- A test on slot A or on port 52773.
- An edit to `release/steps`, to the root `README.md`, or to `irislib/` or `irissys/`.
- A package version bump.
- The recorded weather sample, the figure comparison (Story 1.14) and the screen.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Clean | All 17 tables empty | `LoadData`, then `LoadBOM` if the BOM is still empty. 17 `CHECK` lines in manifest order. 30,938 rows | none |
| Product-loader state | 16 main at count, BOM 0 | No `LoadData`, so every main table's `MAX(%ID)` is unchanged. `LoadBOM`. 17 `CHECK` lines | none |
| Repeat | All 17 at count | Nothing loaded. 17 `CHECK` lines. Status 1 | none |
| BOM already there | Main all 0, BOM 39 | `LoadData` only. 17 `CHECK` lines (decided in-stage) | none |
| Other data | Main tables mixed or at other counts, or the BOM neither 0 nor 39 | No load and no `CHECK` line. The message says to install on a clean instance of the required image and names the first table that does not match. Nothing of OcuDocket remains | error `%Status`, after removing the copied folder |
| Check fails | After the load, one table differs from the manifest (a one-row change in the manifest, or a BOM rejected by its loader) | `CHECK` lines for the tables before it. Then the message naming `<table>` (`<file>`), the manifest's count and the count found. Nothing after it | error `%Status` |
| No dataset | `data/<id>/manifest.json` missing or unreadable | A plain message naming the id. No load | error `%Status` |
| Display, Docker | The installer's `CHECK` lines | After-start writes them to the sibling `log`. `install.sh` prints each one once, without its prefix, using only lines after the latest "install begins". On a failure it prints the `failed` line after them | `failed` has no `ERROR #n:` prefix |
| Integration, IPM | The README's IPM blocks on a bare stack | The terminal shows the 17 `CHECK` lines. `IsReady()` is 1 with `SavedCopy.Folder()` empty. The status call answers with `capturedAt` null and `resetNumber` 0 | n/a |

</intent-contract>

## Code Map

- `src/OcuDocket/Ops/Installer.cls` -- `Install()` L33-44. Insert the dataset step after `EnsureUser`; `RecordInstallEnded` stays last. `EnsureUser` errors follow the pattern `$$$ERROR($$$GeneralError, "<plain>")` (L57).
- `src/OcuDocket/Core/Config.cls` -- `Dataset()` L32-35 (default `supplied`) and `Env()`. Read only; no change.
- `src/OcuDocket/Core/SavedCopy.cls` -- `Folder()` is empty without `ISC_DATA_DIRECTORY`, and `IsReady()` L39-44 has an IPM branch. Read only.
- `src/OcuDocket/Product/.gitkeep` -- replace it with `Dataset.cls`. `src/OcuDocket/Test/Ops/InstallerTest.cls` -- pins `Record()` before `RecordInstallEnded()` and nothing after it. Keep it green.
- `irislib/SC/Core/Util/DataLoader.cls` -- a deployed stub; cite it by name only. `LoadData(filedir)`, `LoadBOM(filedir)`, both `As %Status`.
  - Spike evidence (sco-test findings §5.1): `LoadBOM` reads lowercase `bom.csv`. It ran `LOAD DATA … INTO SC_Data.BOM`. It printed "BOM Loaded." with status 1 while it rejected all 39 rows. `LoadData()` did not call `LoadBOM`.
  - Not yet known: whether `LoadData` also loads a `bom.csv` in its own folder. The rule "LoadBOM only if the BOM is still empty" covers both answers. Record the answer in the addendum.
- Tables are `SC_Data.<Class>`:

  | File | Table |
  |------|-------|
  | `carriers` | `Carrier` |
  | `customers` | `Customer` |
  | `demandPlan` | `DemandPlan` |
  | `inventoryThresholds` | `InventoryThreshold` |
  | `locations` | `Location` |
  | `productInventory` | `ProductInventory` |
  | `products` | `Product` |
  | `purchaseOrderLines` | `PurchaseOrderLine` |
  | `purchaseOrders` | `PurchaseOrder` |
  | `salesOrderLines` | `SalesOrderLine` |
  | `salesOrders` | `SalesOrder` |
  | `salesShipmentLines` | `SalesShipmentLine` |
  | `salesShipments` | `SalesShipment` |
  | `suppliers` | `Supplier` |
  | `supplyShipmentLines` | `SupplyShipmentLine` |
  | `supplyShipments` | `SupplyShipment` |
  | `bom` | `BOM` |

  Counts parsed with Python's `csv` module, in that order: 3, 10, 38, 24, 17, 120, 24, 2974, 1510, 7161, 3620, 6625, 4204, 6, 2786, 1777, BOM 39. They add up to 30,938, which equals E-50.
- Upstream data: the contest setup repository `sc-developer-contest-setup`, HEAD `90f15b90705043aab2cd79092db925acc3604a62`, MIT, "Copyright (c) 2026 InterSystems Corporation".
  - The local copy is `../../sco-test/repos/sc-developer-contest-setup/dataset/`, relative to the main checkout; it is not in this repository.
  - The files are LF and end with a newline. `locations.csv` and the two shipment files have quoted fields.
  - Origin URL: `https://github.com/isc-chlangle/sc-developer-contest-setup`.
- IPM 0.10.10 behavior, read from the pinned `docker/ipm/zpm-0.10.10.xml` (MIT):
  - `%IPM.Utils.Module` load runs `tstart` around load, compile and Activate unless `DeveloperMode`/`NoTransaction`, and rolls back on any error.
  - `FileCopy` copies during Activate, before the Activate-After `Invoke`. With `Overlay` unset it deletes the target first (`CopyDir(…,'Overlay)`). `${mgrdir}` is a supported expression.
  - `Invoke` calls `$classmethod` directly, with no output redirect (inference: `Write` reaches the session; confirm it).
  - Slot A shows `SC`, `IRISSYS` and `IRISSECURITY` as journaled (`globalJournalState` 3), so a rollback can undo class, security and row writes. Whether `LOAD DATA` rows roll back is untested.
- `module.xml` -- L10-24. Add two `FileCopy` entries.
- `Dockerfile` L9-11 -- add `COPY data/` and `COPY expected/` into `/opt/ocudocket/pkg/`. `.dockerignore` already lets both through.
- `docker/after-start.cos` -- L4: the IPM `load` of `/opt/ocudocket/pkg`. L5 prints `RESULT FAILED <why>` with `GetErrorText`. This is the session the README's IPM block mirrors (load the pinned file in `%SYS`, `enable -map -ns SC -q`, `load` in `SC`).
- `docker/after-start.sh` -- L68-71 filter the transcript to `^(STEP|RESULT) `. Add `CHECK `, and strip `ERROR #<n>: ` in the `failed` line (L82-83).
- `install.sh` -- wait loop L161-188. Each poll already runs `docker compose exec -T iris cat /durable/ocudocket/failed` (L169). Read `/durable/ocudocket/log` the same way.
- `ci/stack.sh` -- dispatch L251-330 (`up` L317, `restore` L264, `reload` L285, `session` L271); usage L36-44.
- `ci/install-tier.sh`:
  - Helpers: `block()` L99-111 (sh fence only, so extend it to take the fence language), `token()`, `wait_status()`, `iris_script`, `json`, `http`.
  - The repeat of the installer steps is at L619-629. The unit-test runner is at L655+; it runs every `*Test` class, `DatasetTest` included.
  - Modes are parsed at L34-60.
- `ci/tests/package-files.test.sh` -- the `module.xml` pin L35-93 (with `want_order`) and the Dockerfile pin L133-165 (`sources == ["docker/","module.xml","src/"]`, L152). The workflow pin expects three jobs.
- `ci/static-checks.sh` -- README content checks L95-128, the sh-block marker rule L101-108, and the pattern for pinning statements with `grep -qF`. Mutants go in `ci/tests/static-checks.test.sh`.
- `ci/tests/{install-sh,container-scripts,stack-sh}.test.sh` -- the fake `docker` and fake `iris` patterns to extend.
- `ci/catalogs.py` and `ci/contract.py` -- the standard-library `check` CLI pattern for `ci/dataset.py`.
- `_bmad-output/planning-artifacts/architecture/architecture-OcuDocket-2026-11-29/addendum.md` -- §2 ends at E-88, so new rows start at E-89. Update §3 "Not tested".
- `docs/readme/` -- `10-install`, `20-reset`, `30-api`. Add `40-ipm.md`.

## Tasks & Acceptance

**Execution:**
- `data/supplied/*.csv`, `data/supplied/manifest.json`, `data/supplied/LICENSE`; delete `data/.gitkeep`.
  - Copy the 16 upstream files unchanged. Write `bom.csv` with the three fixes. Copy the upstream LICENSE verbatim.
  - Write the manifest as described under Always. `source.changes` is one sentence on the BOM fixes.
- `ci/dataset.py` (new; standard library only; `check [<data-dir>]`, default `data`) -- For every `data/*/manifest.json` it checks:
  - the keys, and the date formats;
  - that every listed file exists and no unlisted CSV is present;
  - that the `rows` value equals the parsed data rows;
  - that exactly one `LoadBOM` entry comes last;
  - for `bom.csv`: a lowercase name, no header with a space, and `IsAlternate` only `0`/`1`;
  - that the folder named `supplied` sums to 30,938 and has snapshot date `2026-12-11`.

  It prints PASS/FAIL lines and exits 1 on any FAIL.
- `ci/static-checks.sh` -- Run `ci/dataset.py check data`. Pin `docs/readme/40-ipm.md`:
  - the `ipm-manager` and `ipm-package` blocks;
  - the statements listed below;
  - the stop message, equal to `OcuDocket.Product.Dataset`'s `OtherStateMessage` parameter (read from the class source).

  Every fenced `sh` or `objectscript` block in `docs/readme/` needs a `ci-run` marker. Add mutants to `ci/tests/static-checks.test.sh`.
- `ci/tests/dataset.test.sh` (new, tier 1) -- `ci/dataset.py check` passes on the repository's data. It fails on a temporary copy for each mutant:
  - a row count off by one;
  - `YES` in `IsAlternate`;
  - a header with a space;
  - `BOM.csv` in uppercase;
  - a missing file;
  - an extra unlisted CSV.
- `src/OcuDocket/Product/Dataset.cls` (new) -- `OcuDocket.Product.Dataset`:
  - `Folder(id)`: the manager directory + `ocudocket/data/<id>/`.
  - `Manifest(id, .manifest)` As `%Status`.
  - `Counts(manifest, .counts)`: SQL `COUNT(*)` per manifest table.
  - `Plan(manifest, .counts) As %String`, pure: `all`, `main`, `bom`, `none`, or `refuse:<first table>`.
  - `FirstDifference(manifest, .counts, .passed) As %String`, pure: the passed checks in order, and the first failing table or empty.
  - `Load(id) As %Status`: the one method that calls `LoadData(folder)` and `LoadBOM(folder)` per the plan, then counts, writes the `CHECK` lines and returns the first difference as a plain error.

  Parameters hold the plain message texts: `OtherStateMessage`, plus the check-failed, no-dataset and check-line wording. On refusal, `Load` deletes `${mgrdir}ocudocket/` before it returns.
- `src/OcuDocket/Ops/Installer.cls` -- `Install()` calls `##class(OcuDocket.Product.Dataset).Load(##class(OcuDocket.Core.Config).Dataset())` after `EnsureUser`, guarded by `If $$$ISOK(sc)`. Update the doc comment.
- `src/OcuDocket/Test/Product/DatasetTest.cls` (new) -- A pure test with no SQL writes and no loader call, using an in-memory manifest and count arrays.
  - Cover every plan row of the matrix: all, main, bom, none, and refuse for mixed, other counts and a BOM neither 0 nor at count.
  - `FirstDifference`: the passed list stops before the differing middle table, and nothing later is listed. A BOM at 0 after the load fails on `SC_Data.BOM`.
  - `Folder` ends with `ocudocket/data/<id>/`.
  - `OtherStateMessage` names the required image.
- `module.xml` -- Add `<FileCopy Name="data/" Target="${mgrdir}ocudocket/data/"/>` and the same for `expected/`, after the `Resource` line. `ci/tests/package-files.test.sh` pins both, with `Overlay` absent. Update its `want_order` only if it reads `FileCopy` elements.
- `Dockerfile` -- `COPY --chown=irisowner:irisowner data/ /opt/ocudocket/pkg/data/` and the same for `expected/`. Update the Dockerfile pin in `package-files.test.sh` to five sources.
- `docker/after-start.sh` -- Pass `CHECK ` lines to the log and standard output, in order (streamed or after the session). Remove `ERROR #<digits>: ` prefixes from the reason in the `failed` line. Extend `ci/tests/container-scripts.test.sh`: a fake session that prints CHECK lines puts them in the log; a failure text with the prefix produces a `failed` line without it.
- `install.sh` -- On each poll while the container runs, read the sibling `log`. Print each `CHECK` line found after the latest line containing `install begins`, without its prefix, once and in order. Print them before a `failed` message too. Update the header comment. Extend `ci/tests/install-sh.test.sh` with a fake log:
  - the lines are printed once across polls;
  - older install sessions' lines are not printed;
  - on `failed`, the checks come first, then the failure, then exit 1.
- `ci/bare-compose.yml` (new) and `ci/stack.sh` -- Add `up --bare [--name N] [--ref R | --from DIR]`:
  - It assembles the tree as for `up`, pins a port in `.env`, and starts the required image unchanged, with no build, no install and no volume. It publishes `127.0.0.1:<port>:52773`.
  - The tree is visible read-only in the container at `/tmp/ocudocket`.
  - It waits until an IRIS session in `SC` answers and the web port answers (bounded by `OCD_STACK_WAIT`), then prints `project=`, `dir=`, `port=` and `url=`.
  - It records that the stack is bare in its folder. `session` and `down` work on it. `restore` and `reload` refuse it with a plain line and exit 1.

  Extend `ci/tests/stack-sh.test.sh` with fake-docker cases for: no build or `install.sh` call, the port pinned, the cap counted, the restore/reload refusal, and the usage errors. Pin the bare compose file in `package-files.test.sh`: the required image, the 127.0.0.1 bind, no build.
- `ci/install-tier.sh`:
  - Extract `final_check <url> <session-target>`: a token sign-in as the account, the status call 200 with `status` in `features`, and the 17 tables at the tree's manifest counts. Both the default run and every IPM case end with it.
  - Default run: the README install's output holds the 17 `CHECK` lines in manifest order. The repeat at L619 prints 17 `CHECK` lines, and every table's count and `MAX(%ID)` are unchanged.
  - New mode `--ipm [clean|manifest|loaded|other ...]` (default all, run one after another). Each case uses its own `ci/stack.sh up --bare --name ipm-<case>` and always runs `down` at the end:
    - **clean**: run the README's `ipm-manager` block (`%SYS`) and `ipm-package` block (`SC`) word for word. Expect 17 `CHECK` lines and success. Then `final_check`, `IsReady()=1|Folder()=""`, `capturedAt` null and `resetNumber` 0. A second `ipm-package` run loads nothing (`MAX(%ID)` unchanged) and passes the same 17 checks.
    - **manifest**: the tree copy's manifest has `SC_Data.SalesOrder` rows +1. Expect the checks before it and the failure naming it; no later check, and the IPM load fails. Then assert nothing of OcuDocket remains: no `ocudocket` module, no `OcuDocket.*` compiled class, no `/ocudocket/api` application, no `OcuDocket_*` role, no `sam` account, no `^OcuDocket.Config`, no `${mgrdir}ocudocket/`. Print the 17 counts after the rollback as `rows_after_refusal=`.
    - **loaded**: run `SC.Core.Util.DataLoader.LoadData` on an in-container copy of the dataset folder without `bom.csv`. Assert the precondition (16 at count, BOM 0), then run the README blocks. Expect success, `MAX(%ID)` of the 16 unchanged, the BOM at 39, and `final_check`.
    - **other**: run `LoadData` on a copy with one data row removed from `carriers.csv` and no `bom.csv`, then the README blocks. Expect a failure whose output holds `OtherStateMessage`, no `CHECK` line, nothing of OcuDocket remaining (same list), and product counts unchanged.
  - Update the header usage.
- `.github/workflows/ci.yml` -- A new job `ipm-install` (needs `release-tree`, not on pull requests, its own timeout): pull the image, unpack the tree, `bash ci/install-tier.sh --tree "$TREE" --ipm`. Update the workflow pin in `package-files.test.sh` to four jobs.
- `docs/readme/40-ipm.md` (new) -- Part "Install into your own instance with IPM". It covers:
  - the required image;
  - copying this folder to `/tmp/ocudocket` on the instance's machine (prose, no sh block);
  - `<!-- ci-run: ipm-manager -->` with an `objectscript` block, in `%SYS`: load `/tmp/ocudocket/docker/ipm/zpm-0.10.10.xml`, then map IPM into `SC`;
  - `<!-- ci-run: ipm-package -->` with an `objectscript` block, in `SC`: `zpm "load /tmp/ocudocket"`.

  Pinned statements: it loads the supplied dataset and the bill of materials, and checks every row count; on an instance that already holds exactly the dataset it loads only what is missing and replaces or deletes nothing; any other state stops with the message (quoted) and installs nothing; it compares the reference figures; it has no reset, so to start again you install on a clean instance; the MCP server is a separate, optional piece that the package does not install.
- `addendum.md` -- Add rows from E-89, each labeled with its host:
  - the IPM install on a product-loader instance without the BOM (the loaded case);
  - a refused install inside IPM's transaction: what remains, the `rows_after_refusal` counts, and the copied folder;
  - where copied data lands (`${mgrdir}ocudocket/`) on the Docker durable folder and on the bare image;
  - whether `LoadData` loads a `bom.csv` in its folder;
  - whether an invoked step's `Write` reaches the session;
  - the clean IPM time.

  Update §3 for the two Confirm rows this story checks.

**Acceptance Criteria:**
- Given `data/`, when `ci/dataset.py check` runs (in static checks and `dataset.test.sh`), then `data/supplied/` holds the manifest and the 17 files. The fixed BOM and the 30,938 rows hold, and each mutant fails.
- Given an empty instance, when the Docker install runs (`./install.sh`), then `install.sh` prints the 17 checks in manifest order before it reports ready. The instance holds the manifest's counts, and only `Dataset.Load()` calls `SC.Core.Util.DataLoader` (static grep in `static-checks.sh`: no other file under `src/` names it).
- Given a bare stack of the required image, when `ci/install-tier.sh --ipm` runs each of the four cases, then each holds as its matrix row says. A refused install leaves no OcuDocket module, class, application, role, account, global or copied folder.
- Given an instance where OcuDocket is already installed, when the installer runs again (the Docker repeat, and the second `ipm-package` run in the clean case), then nothing is loaded or replaced (`MAX(%ID)` unchanged), and the same 17 checks pass.
- Given the package, when it installs on the IPM path, then `module.xml` copies `data/` and `expected/`, and the IPM install needs nothing beyond the folder. On the IPM path there is no saved copy, and ready is the installer's end.
- Given the README's IPM part, when `ci/static-checks.sh` reads it, then the two marked blocks and every pinned statement are present, and its quoted stop message equals `OtherStateMessage`.
- Given the story's end, when the addendum is read, then it holds the rows from E-89 and the updated §3.

### Review Findings

Code review (epic-cycle stage, 2026-12-01; tier full-opus; layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor). 42 raw findings, 18 entries after grouping (high 0, medium 4, low 14): 15 patched, 3 deferred to the ledger, 17 rejected. QA's `EntryOf`/`BomCount` fix is correct: an ObjectScript `For` variable keeps its last value after a full loop, so the old code returned the last entry for a table or loader that is not listed; the new code returns an explicit found value, with no change for the supplied manifest. `ci/tests/addendum.test.sh` was half sound: the rows E-89 to E-95 (once each, in order, after E-88), the six facts and the quoted numbers are durable pins, but "the last row is E-95" and section 3's pending lines would have gone red on the next story's addendum edit (AD-2), so those pins were removed and a passing "later story's edit" case was added.

- [x] [Review][Patch] (medium) A refused IPM re-run on an installed instance deleted that install's copied folder: IPM's rollback keeps the earlier install, but `RemoveRoot` ran on any error [src/OcuDocket/Product/Dataset.cls:214,248] — `Load` now removes the folder only when no earlier install has ended (`Config.InstallEnded()`), which keeps "a refusal writes nothing" for a re-run; the clean IPM case gains a third, refused run (manifest with `SC_Data.SalesOrder` plus one) that asserts the module and the folder stay and no row changes. Decided in-stage: the spec's "removes the package's copied folder" is read as "for an install that had nothing before it".
- [x] [Review][Patch] (medium) `ci/tests/addendum.test.sh` pinned the last row number and section 3's transient lines [ci/tests/addendum.test.sh:57,84] — both pins removed, mutants adjusted, and a case where a row E-96 and closed section 3 items must pass.
- [x] [Review][Patch] (medium) The `other` case could not see a refusal that loads first, because IPM's rollback hides the rows [ci/install-tier.sh case_other] — it now fails on any loader line in the refused install's output.
- [x] [Review][Patch] (medium) The loader-line absence checks had no positive control, and the count and `MAX(%ID)` check was labeled "loads nothing" [ci/install-tier.sh case_clean, repeat] — the clean case now requires the loader's 17 `Loaded` lines in the first run's output; the two pass texts now say "deletes and replaces nothing".
- [x] [Review][Patch] (low) `Load`'s doc comment said a failed check writes no product row [src/OcuDocket/Product/Dataset.cls:205] — reworded: the rows stay with the caller's transaction (E-90).
- [x] [Review][Patch] (low) The nothing-remains check counted class definitions only, not compiled classes [ci/install-tier.sh remains] — it counts both.
- [x] [Review][Patch] (low) `ci/dataset.py` did not check the supplied folder's `LICENSE` [ci/dataset.py:126] — checked, with a mutant in `dataset.test.sh`.
- [x] [Review][Patch] (low) `ipm_clean_seconds` did not reach `$GITHUB_STEP_SUMMARY` [ci/install-tier.sh case_clean] — appended under "IPM tier" (the x64 figure stays pending: DW-1 occurrence).
- [x] [Review][Patch] (low) The static-check headers did not name python3 [ci/static-checks.sh:2, ci/tests/static-checks.test.sh:11] — added.
- [x] [Review][Patch] (low) `ci/tests/dataset.test.sh` was committed 100644 while its siblings are 100755 [ci/tests/dataset.test.sh] — made executable.
- [x] [Review][Patch] (low) The install tier's header said the default run ends with `final_check`; it ends the first stack's checks [ci/install-tier.sh:15] — header corrected.
- [x] [Review][Patch] (low) `up --bare` measured its readiness wait from before the wait for a place under the cap [ci/stack.sh up --bare] — the readiness wait gets its own `OCD_STACK_WAIT` after the containers start.
- [x] [Review][Patch] (low) `IsPlainId`'s comment said hyphens and underscores only inside [src/OcuDocket/Product/Dataset.cls:63] — comment states the pattern.
- [x] [Review][Patch] (low) The loader-method static check passed a forbidden call on the line of an allowed one [ci/static-checks.sh 5b] — it checks each call; mutant added.
- [x] [Review][Patch] (low) E-92, E-93 and E-95 had no host label [addendum.md §2] — labeled; E-92 was confirmed on a bare stack by the clean case (16 `Loaded` lines from `LoadData`, then `BOM Loaded.`).
- [x] [Review][Defer] (low) README IPM part: "exactly the dataset" against "only what is missing", "in the same way" for a different message, no account named [docs/readme/40-ipm.md] — deferred: approved public text; DW-20 `decision-pending` for the owner's wording call.
- [x] [Review][Defer] (low) `in_bare` repeats `ci/stack.sh`'s bare-stack compose addressing [ci/install-tier.sh in_bare] — deferred: DW-21 `wontfix-accepted`, reopen_if the addressing changes and the loaded/other preconditions fail.
- [x] [Review][Defer] (low) `install.sh`'s first poll after a re-run can print the previous session's `CHECK` lines [install.sh show_checks] — deferred: same root cause as DW-18 (occurrence appended).

Rejected:
- (low) The `main` plan never ran live: the state needs `LoadBOM` run alone; a loader that touched the bill of materials would fail the post-load check and roll back.
- (low) `ci/dataset.py`'s first check names no key: diagnostics only, first met by Story 21.1's generator.
- (low) The default run buffers the install's output: lost only if the job times out during the untimed build; the fix is more than a direct correction.
- (false) `ci/dataset.py` mode: the `ci/*.py` files are 100644, like `catalogs.py` and `contract.py`.
- (false) `final_check` copied, not extracted: the early sign-in feeds the later API checks; both use the shared `token`, `http` and `json` helpers.
- (low) A changed `OCUDOCKET_DATASET` between install and reload makes `Load` use the recorded id and `Record()` store the new one: needs a second dataset (Story 21.1) and a reload with a changed `.env`; AD-12 makes another dataset another install.
- (low, maybe-false) A readiness `iris session` that blocks during a stuck start: unverified; the job timeout bounds it.
- (low) Two concurrent runs of the same `--ipm` case in one lane: no caller does that.
- (low) `csv.Error` gives a traceback: a loud failure, and the check still exits non-zero.
- (low) Blank CSV lines count as rows: the loader's handling is unmeasured and no file has one (earlier ruling).
- (low) `ci/dataset.py` and `Dataset.IsEntry` validate tables and ids differently: the committed data passes both (earlier ruling).
- (low) Two `LoadBOM` entries: `ci/dataset.py` enforces one, last, on every committed manifest.
- (low) Foreign data at exactly the 17 manifest counts: AD-12's rule is the counts.
- (false) The CRLF exemption is narrower than `data/**/*.csv`: it matches the Datasets convention `data/<id>/*.csv`.
- (low) An instance with a newer IPM: the README asks for a clean instance of the required image.
- (low) `--from` a bare stack's own folder: no caller does that.
- (rejected by ruling) The README's reference-figures sentence: lead ruling, Story 1.14 delivers it in this epic.

## Spec Change Log

## Review Triage Log

### 2026-12-01 - Review pass
- verdicts: 38 findings - high 0, medium 2, low 30, false 6, maybe-false 0
- findings:
  - `[low]` `[patch]` Blind: the `ipm_clean_seconds` figure and E-94's two block times disagree - the timer covers both blocks; addendum reworded to the two blocks together (18 to 19 s).
  - `[low]` `[patch]` Blind and Edge: a failed `ipm_up` leaks its bare stack - `ipm_up` now runs `down --name` on its own failure.
  - `[medium]` `[patch]` Blind and Gap: the repeat's "loads nothing" is not pinned at the tier (a `LoadBOM` repeat keeps count and `MAX(%ID)`) - the default run and the clean case now also fail when the repeat's output holds a loader line; mutation recorded.
  - `[low]` `[reject]` Blind: the README claims the reference-figure comparison - lead ruling in Design Notes (Story 1.14 delivers it inside Epic 1); the fix edits the spec's decision.
  - `[low]` `[reject]` Blind: `ci/dataset.py` and `Dataset.IsEntry` validate differently (table pattern, negative rows) - the committed data passes both; the fix adds guards for a manifest nobody hand-writes before Story 21.1.
  - `[low]` `[patch]` Blind: pure helpers `IsManifest`, `IsEntry` untested - `DatasetTest` gains `TestAManifestNeedsCompleteEntries`; mutation recorded.
  - `[low]` `[reject]` Blind and Edge: `RemoveRoot` runs on any error - a failed install must leave no copied folder (AC 3, check-failed rows), and IPM re-copies on each load; the removal is shown needed (mutation).
  - `[false]` `[reject]` Blind: the `package-files` comment and timeout pins mislead - the four jobs do not run on pull requests, as the comment says; the spec asks only for "its own timeout".
  - `[low]` `[reject]` Blind and Edge: `ci/dataset.py` counts blank lines as rows - the loader's treatment of blank lines is unmeasured and no data file has one; a guard for a case no one meets.
  - `[low]` `[reject]` Blind: the README IPM part gives no after-install guidance - its content is fixed by the spec's Tasks.
  - `[false]` `[reject]` Blind: dated 2026-12-01 against a 2026-11-30 session date - the spec's own validation entry carries 2026-12-01; a time-zone artifact.
  - `[low]` `[patch]` Edge: a dataset folder with no `manifest.json` is skipped by `ci/dataset.py` - every folder under `data/` now needs one; mutant added to `dataset.test.sh`.
  - `[low]` `[reject]` Edge: blank rows - same as the Blind row on blank lines.
  - `[low]` `[reject]` Edge: `entries_ok` misses the table pattern and negative rows - same as the Blind row on the two validators.
  - `[low]` `[reject]` Edge: `IsManifest` does not enforce one `LoadBOM` last, no duplicate tables - `ci/dataset.py` enforces it on every committed manifest; no hand-written manifest reaches `Load` before Story 21.1.
  - `[false]` `[reject]` Edge: `LoadData` may also load `bom.csv` in plan `main` - measured: it does not (E-92, and the `loaded` case ends with the BOM at 39).
  - `[low]` `[reject]` Edge: no `TSTART` around the loads - IPM's own transaction rolled all rows back (E-90); on the Docker path a partial load is refused next time as other data, by the spec's "no row is deleted".
  - `[false]` `[reject]` Edge: `$Extract(folder, *-N+1, *)` in `TestFolderIsUnderTheManagerDirectory` - the assertion compares the extract with the expected suffix, so a wrong substring fails; it passes on slot A.
  - `[low]` `[reject]` Edge and Gap: `show_checks` is count-based and an older session's lines can print first - the lines of the last install are the same 17; the case needs a changed count between two sessions.
  - `[low]` `[reject]` Edge: the bare readiness loop does not notice an exited container - it fails at `OCD_STACK_WAIT` with a plain line and removes the stack.
  - `[low]` `[reject]` Edge: `ipm_blocks` failing lets the case continue - the following checks fail too and the stack is removed at the end of the case.
  - `[low]` `[reject]` Edge: `run_os_block` loses the session's exit status - a failed session leaves no output and the case fails on it.
  - `[low]` `[patch]` Edge: a failed `ipm_up` leaves a half-created stack - same root cause as the leak row above.
  - `[low]` `[reject]` Edge: the install output is buffered, not streamed - cosmetic in CI; the file is printed after the run.
  - `[false]` `[reject]` Edge: the spec says every case ends with `final_check`, the refusal cases do not - a refused install has no account and no data to check; the manifest and other cases end with the nothing-remains and table checks.
  - `[false]` `[reject]` Edge: the 17 CSV files are not in the diff - they are untracked and added at the finalize commit (the tree builds in the verification runs hold them).
  - `[medium]` `[patch]` Gap: the repeat's tier assertion cannot catch a `LoadBOM` repeat - same root cause as the repeat row above.
  - `[low]` `[patch]` Gap: no mutation recorded for `RemoveRoot`, the BOM check in the `manifest` case, or the `loaded` case - applied in tree copies: `RemoveRoot` removed -> `--ipm manifest` red on "left something behind" (`RES folder 1`); the `bom` plan skipping `LoadBOM` -> `--ipm loaded` red (six checks); lines recorded.
  - `[low]` `[patch]` Gap: the `Manifest()` id-guard assertion cannot fail - the guard is now `IsPlainId`, pinned by `TestAnIdIsAPlainName`; mutation recorded.
  - `[low]` `[patch]` Gap: no assertion on the `If $$$ISOK(sc)` guard of the dataset load in `Install()` - `InstallerTest` pins the guard text.
  - `[low]` `[patch]` Gap: bare readiness checks are not observed by the fakes - the fake session answers only the ready write, the fake `curl` can say 000, and a `barenoweb` case is added; the curl mutation recorded red.
  - `[low]` `[reject]` Gap: nothing pins the 16 CSV files to upstream bytes - the manifest's keys are fixed by the spec; the pinned commit and the row counts are the check, and Story 1.14's figure comparison reads the same files.
  - `[low]` `[reject]` Gap: the `--ipm` cases run on no pull request and have no hermetic test of the tier's helpers - the job placement is a spec decision, and the helpers were run red in the mutation runs above.
  - `[low]` `[patch]` Gap (other): install-tier assertions without mutation lines - recorded for the repeat, `manifest` and `loaded` cases.
  - `[low]` `[reject]` Gap (other): `dataset.test.sh` mutants are inputs, not recorded mutations of the check - each mutant went red by its own FAIL text when the test ran.
  - `[low]` `[reject]` Gap (other): `show_checks` counter - same as the earlier row.
  - `[low]` `[reject]` Gap (other): the poll-count dependence of `install-sh.test.sh`'s fake log - a second read per poll would be a change to the script and its test together.
  - `[low]` `[reject]` Gap (other): the loader-method static check misses a call split across lines - the file-level grep for `DataLoader` still limits the class to one file.
  - Intent alignment: no findings. It describes the instance surface (tier) against hermetic checks and the Docker repeat done in-session; the divergences it names are the ones already above.

## Design Notes

**Governing ADs:**
- AD-8: the loader is the one exception, in one method of `OcuDocket.Product`.
- AD-12: the install steps, the loading rules, and the dataset folder with its manifest.
- AD-17: one package that copies `data/` and `expected/`, the IPM path, `IsReady` on IPM, and both install jobs ending with the same check.
- AD-13: business data is written by the installer's load.
- AD-1: only the Product layer calls `SC`.
- AD-22: the install tier's IPM cases.
- AD-23: stacks only through `ci/stack.sh`.
- AD-26: results go to the addendum.

Conventions: Datasets, Sibling folder, Stacks, README parts, Public text, Test classes.

**Decided in-stage (reversible):**
- The committed copy carries the BOM fixes. No load-time transform, and Story 21.1 uses the same headers.
- The manifest is JSON, read by ObjectScript (`%DynamicObject`) and by Python.
- The BOM is decided apart from the main tables. "Main 0, BOM at count" loads the main tables only. It is consistent with AD-12 and the simplest rule.
- `LoadBOM` runs only when the BOM is still empty after `LoadData`. This holds whatever `LoadData` does with `bom.csv`.
- A refusal deletes the copied folder, because IPM's rollback cannot undo files.
- If the measurement shows `LOAD DATA` rows surviving a rollback, the check-failed message also says to install on a clean instance. The addendum records the counts. No cleanup code deletes rows.
- The README's IPM commands mirror the Docker session (the pinned IPM file, mapped into `SC`) and load from `/tmp/ocudocket`. They do not install from the registry, because publication is owner-only and later.
- The altered-manifest case runs on the IPM path. It also proves the transaction rollback.
- Bare stacks extend `ci/stack.sh` instead of a separate `docker run`, because AD-23 makes `ci/stack.sh` the only starter.
- Installer messages are inline parameters, following the existing Installer and Config precedent.
- `CHECK` lines are not catalog strings.
- (Implement) The upstream CSV files end their lines with CR LF, not LF as the Code Map says (E-95). They are committed byte for byte: `.gitattributes` has `data/**/*.csv -text`, and `ci/static-checks.sh` exempts those files from its LF check. `bom.csv` keeps CR LF too, so the three fixes are the only differences.
- (Implement) `Load` removes `${mgrdir}ocudocket/` on any error (a refusal, a failed check, a missing manifest, a loader error), not only on a refusal: the altered-manifest case must leave no copied folder, and IPM's rollback cannot undo files.
- (Implement) `Plan`'s refusal names the first table in manifest order that differs from the state the first main table shows (empty, or at its count); a bill of materials that is neither empty nor at its count names `SC_Data.BOM`.
- (Implement) `OtherStateMessage` is the fixed stop text; `Load` appends `OtherStateTable` (the first table). The README quotes `OtherStateMessage` alone.
- (Implement) `final_check` ends the `clean` and `loaded` IPM cases and the default run. The `manifest` and `other` cases end with the nothing-remains check and the product counts, because no account, application or full dataset exists after a refusal.
- (Implement) Bare stacks pick their compose file, project name and `.env` through `COMPOSE_FILE`, `COMPOSE_PROJECT_NAME` and `COMPOSE_ENV_FILES` set for each docker call (the folder holds `.bare`), so the tree's own `docker-compose.yml` is never read. `ci/bare-compose.yml` mounts the folder with a relative `..`.
- (Implement) The `ipm-install` job has a timeout of 45 minutes.

**For the lead: veto-window items.**
1. New public text: the stop message, the check-failed message, the no-dataset message, the `CHECK` line wording, the README IPM part, and the `failed` line without its `ERROR #` prefix.
2. A third-party dependency (data) under MIT. It is pinned to upstream commit `90f15b90…` and committed with the modified BOM and its LICENSE notice beside it. The license notice is the same pattern as `docker/ipm/LICENSE`. The manifest's `source.repository` carries the upstream URL, whose owner is an InterSystems employee account and not a contest entrant. There are no transitive dependencies.
3. A claim ahead of the product: the README IPM part says the install compares the reference figures. That is Story 1.14, and the AC fixes the text. Epic 1 merges whole.
4. Rule 20, architectural weight, for the lead's spine commit:
   - a Datasets convention: `data/<id>/manifest.json` with its keys and order;
   - copied package files land in `${mgrdir}ocudocket/`;
   - Stacks gains `up --bare`;
   - the sibling `log` carries `CHECK` lines, which `install.sh` shows;
   - `ci/dataset.py check`.

   These extend AD-12, AD-17 and AD-23, and contradict none of them.
5. Privileged in tests only: the tier runs the product's loader and reads `%SYS` on its own bare stacks.

**Split (the lead decides; no AC is trimmed).** Recommended: keep 1.9 whole. Every part verifies in calls of under 10 minutes, with one `--ipm` case per call. If the lead wants it smaller:
- 1.9a: data, manifest, `ci/dataset.py`, `Dataset`, `Installer`, `module.xml`/`Dockerfile`, after-start/`install.sh` display, and the default-run additions.
- 1.9b: `up --bare`, `--ipm`, the CI job, `40-ipm.md` and the addendum's IPM rows. 1.9b needs 1.9a.

**Rule 1/2.** Integration AC: `Installer.Install()` consumes `Dataset.Load()`. The observable effect is the `CHECK` lines in `install.sh`'s output, and the IPM cases (matrix rows "Display, Docker" and "Integration, IPM").
- Consumed-by:
  - 1.12 (the context reads `horizon` and the dataset from the manifest);
  - 1.14 (the comparison runs after the load and reads `expected/` from the copy);
  - 1.15 (the signature test pins `Dataset.Load`, `ci/stack.sh up --bare` and the `CHECK` line protocol);
  - 21.1 and 21.3 (a generated dataset with the same layout and manifest, loaded with no code change).
- Consumes:
  - from 1.1: `Installer`, `Config.Dataset()`, `module.xml`, after-start and `install.sh`;
  - from 1.3: `SavedCopy.IsReady()`, `ci/stack.sh` and the install tier.
- Extend, don't copy:
  - `final_check` is extracted from the default run's existing checks;
  - `block()` takes a fence language;
  - `up --bare` reuses `up`'s assembly, port and cap code;
  - `ci/dataset.py` follows `ci/catalogs.py`'s CLI shape;
  - `DatasetTest` follows `InstallerTest`'s pure style.

**Ledger inbox:** none. DW-16's `reopen_if` (`IsReady()` during a repeat IPM install) is not observed here. Nothing reads `IsReady` during an install before Story 1.12.

**Lead rulings at spec validation (2026-12-01, unattended run 20261130T2257Z-1-29):**
- Split: decided — keep Story 1.9 whole.
- Public text and the MIT dataset dependency: kept — inbox U-7.
- The README's claim that the install compares the reference figures: decided — keep; Story 1.14 delivers it inside Epic 1, which merges whole. If Story 1.14 does not land, the line is removed before the merge.
- The tier running the product's loader on its own bare stacks: decided (throwaway stacks).
- Rule 20 items are written into the spine by the lead at the story commit.

## Verification

**Commands:**
- (loop) `bash ci/static-checks.sh` -- expected: exit 0.
- (loop) `bash ci/tests/dataset.test.sh` -- expected: all pass. Planned mutation: `rows` check off → red on "row count off by one".
- (loop) `bash ci/tests/install-sh.test.sh` -- expected: all pass. Planned mutation: print every `CHECK` line in the log, with no "install begins" anchor → red on "an older session".
- (loop) `bash ci/tests/container-scripts.test.sh` -- expected: all pass. Planned mutation: the filter without `CHECK` → red.
- (loop) `bash ci/tests/stack-sh.test.sh` -- expected: all pass. Planned mutation: `restore` allowed on a bare stack → red.
- (loop) `bash ci/tests/package-files.test.sh` and `bash ci/tests/static-checks.test.sh` -- expected: all pass.
- (loop) Slot A: `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1. Then `iris_doc_load` and `iris_doc_compile` of `src/OcuDocket` (`namespace: "SC"`): no errors. Then one `iris_execute_tests` call each, waiting for each, for `OcuDocket.Test.Product.DatasetTest` and `OcuDocket.Test.Ops.InstallerTest`: pass. Never call `Dataset.Load` or `Installer` steps on the slot. Planned mutation: `Plan` returns `main` for mixed counts → red.
- (loop, timeout 600000) `idx=$(mktemp -u); t=$(GIT_INDEX_FILE=$idx sh -c 'git read-tree HEAD && git add -A && git write-tree'); rm -f "$idx"; D=$(mktemp -d)/ocd-it-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D" && bash ci/install-tier.sh --tree "$D" --down` -- expected: every check passes, including the 17 `CHECK` lines and the repeat. No `ocd-it-*` project is left.
- (loop, timeout 600000, one call per case, each on a fresh tree assembled as above) `bash ci/install-tier.sh --tree "$D" --ipm clean`, then `--ipm manifest`, then `--ipm loaded`, then `--ipm other` -- expected: each passes and `ci/stack.sh ls` shows none of its stacks. Planned mutation: `Load` skips the BOM check → red in manifest/BOM checks; `Plan` without the refuse branch → red in `other`.
- (once) Every `ci/tests/*.test.sh` file, one command per file -- expected: all pass.
- (once, timeout 600000) `bash ci/install-tier.sh --tree "$D2" --stack`, then `--no-bash`, on fresh trees -- expected: pass, or a printed skip for `--no-bash` when 52773 is taken.

Mutations (Rule 19; each applied, red observed, then reverted with the file byte-identical):
- mutation: the `rows` check of `ci/dataset.py` disabled (`if False:`) → `ci/tests/dataset.test.sh` red on "a row count off by one".
- mutation: `install.sh`'s awk without the `install begins` reset → `ci/tests/install-sh.test.sh` red on "dataset checks: each CHECK line is printed once" (an older session's lines are printed).
- mutation: the `grep` filter of `docker/after-start.sh` without `CHECK` → `ci/tests/container-scripts.test.sh` red on "the CHECK lines of the install session are in the log"; the `ERROR #` strip replaced by `cat` → red on "the failed line has no ERROR #<number>: prefix".
- mutation: `restore` allowed on a bare stack (its `is_bare` line removed) → `ci/tests/stack-sh.test.sh` red on "restore refuses a bare stack".
- mutation: `Plan` returns `main` for mixed counts (slot A) → `OcuDocket.Test.Product.DatasetTest` red; `FirstDifference` skipping the bill of materials (slot A) → `DatasetTest` red on the empty bill of materials.
- mutation: `Plan` without its refuse branch (in a tree copy) → `ci/install-tier.sh --ipm other` red on "the stop message is not in the output".
- mutation: `Plan` returns `main` when every table is at its count (slot A) → `DatasetTest` red on "every table at its count: load nothing" (the AC of a repeat that loads nothing). The same change in a tree copy, run by `--ipm clean`, did not end in a red: the second load over 30,899 existing rows had not finished after 5 minutes and was stopped, so the tier's `MAX(%ID)` check was not shown red by a code mutation. A `LoadBOM`-only repeat (a tree copy that runs the bill of materials loader again) stayed green, because the product's loader rejects the 39 duplicate rows and the count stays 39.
- mutation: `module.xml`'s data `FileCopy` with `Overlay="true"` → `ci/tests/package-files.test.sh` red on "file copies".
- mutation: a second class naming the product's data loader, an IPM part with another stop message or without a pinned statement, a dataset row count off by one → `ci/tests/static-checks.test.sh` mutants red (15 added).
- mutation: a repeat that runs the bill of materials loader (a tree copy: `Load` runs `LoadBOM` whatever the plan) -> `ci/install-tier.sh --ipm clean` red on "the second ipm-package run ran the product's loader"; the count and `MAX(%ID)` check stayed green on the same change (the loader rejects the 39 duplicates).
- mutation: `Dataset.Load` without `RemoveRoot()` on an error (a tree copy) -> `--ipm manifest` red on "OcuDocket left something behind" (`RES folder 1`).
- mutation: the `bom` plan skipping `LoadBOM` (a tree copy) -> `--ipm loaded` red (the install does not succeed; the BOM stays at 0).
- mutation: `IsPlainId` returning 1 and `IsEntry` without its table pattern (slot A) -> `DatasetTest` red.
- mutation: the web-port test removed from the bare readiness loop of `ci/stack.sh` -> `ci/tests/stack-sh.test.sh` red on "up --bare whose web port never answers".

QA stage (2026-12-01), gaps filled against the ACs and the matrix:
- `ci/tests/addendum.test.sh` (QA, new) -- AC 7: rows E-89 to E-95 once each and in order after E-88, the six facts the tasks list, the numbers the rows quote against `data/supplied/manifest.json`, and section 3.
- `ci/tests/dataset.test.sh` (QA, extended) -- AC 1: eleven manifest mutants (a lost or added key, an empty source field, an unknown loader, rows as text, an impossible date, a misformatted horizon, another supplied snapshot date, main files out of name order, a table or file listed twice).
- `src/OcuDocket/Test/Product/DatasetTest.cls` (QA, extended) -- five pure methods: a manifest with no bill of materials, a missing count, `FirstDifference` at either end, `EntryOf` and `BomCount`, and the refusal's table sentence.
- mutation: the addendum without its E-92 row (the tree file, reverted) -> `ci/tests/addendum.test.sh` red on "E-92 is missing" (AC 7).
- mutation: the snapshot and horizon date check of `ci/dataset.py` replaced by `True` (reverted) -> `ci/tests/dataset.test.sh` red on "an impossible snapshot date" and "a horizon in another format"; the name-order check replaced by `True` (reverted) -> red on "the main files out of name order" (AC 1).
- mutation: `Plan` with `bomEmpty = 1` for a manifest with no bill of materials (slot A) -> `DatasetTest` red on `TestPlanOfADatasetWithNoBillOfMaterials`; `FirstDifference` reading a missing count as the manifest's rows (slot A) -> red on `TestFirstDifferenceAtEitherEnd`.
- mutation: the original `EntryOf` and `BomCount` (a `For` loop variable read after the loop) -> `TestEntryOfAndBomCount` red on "a table that is not in the manifest has no entry" and "no bill of materials table: the count is -1"; a real defect, fixed in `OcuDocket.Product.Dataset` (see Decisions below).
- Slot A after the QA changes: `DatasetTest` 15 methods and `InstallerTest` 2 methods pass through `DebugRunTestCase` with a temporary folder (removed), `^UnitTestRoot` left as found. `ci/static-checks.sh`, `dataset.test.sh`, `addendum.test.sh`, `static-checks.test.sh` and `package-files.test.sh` pass. `mutations_demonstrated=6`.
- Decisions (QA): (1) `EntryOf` and `BomCount` returned the last manifest entry when the table or loader was not found (the loop variable keeps its last value after a full loop); rewritten with an explicit found value, no behavior change for a manifest with a bill of materials and every table present. (2) No hermetic test pins the host label of E-92 and E-95: they name no host (the spec asks that each row is labeled with its host).

Code review stage (2026-12-01), patches and their evidence:
- Runs on a tree built from the working tree (the recipe above): `--ipm clean` (16 checks, 29 s), `--ipm other`, `--ipm manifest` and `--ipm loaded` each pass, one call each; the default run with `--down` passes (80 checks, `install_seconds=38`, `reset_seconds=11`); `ci/stack.sh ls` shows no stack afterwards. Every `ci/tests/*.test.sh` passes, and `ci/static-checks.sh` exits 0. Slot A: `Dataset` and `DatasetTest` load and compile; `DatasetTest` (15 methods) and `InstallerTest` (2) pass through `DebugRunTestCase` with a temporary folder (removed, with the `^UnitTestRoot` folder it needed), `^UnitTestRoot` unchanged.
- Lead AD gate evidence: `ci/dataset.py check data` exits 0; on a copy whose manifest says `SC_Data.SalesOrder` holds 3,621 rows it prints FAIL for the rows check and for the 30,938 total.
- mutation: `Load` removing the copied folder on any error again (a tree copy) -> `--ipm clean` red on "after the refused run: RES module 1 ... RES folder 0" (the earlier install stays without its folder).
- mutation: `Load` running `LoadBOM` before the plan refuses (a tree copy) -> `--ipm other` red on "the refused install ran the product's loader"; every other `other` check stayed green (the rollback hides the rows).
- mutation: the addendum check pinning the last row at E-95 again (reverted, file byte-identical) -> `ci/tests/addendum.test.sh` red on "a later story's edit fails the check: the last row is E-96, not E-95".
- mutation: the loader-method static check reading whole lines again (reverted, byte-identical) -> `ci/tests/static-checks.test.sh` red on "another loader method on the line of an allowed call".

Shared surfaces:
- the sibling `log` line protocol (`container-scripts`, `install-sh`, `failure-chain` tests and the install tier);
- `module.xml`, the Dockerfile and the CI jobs (`package-files.test.sh`);
- `ci/stack.sh` usage and the machine's `ocd-*` count, which bare stacks add to (`stack-sh.test.sh`, cap);
- the README parts (`static-checks.sh` and `static-checks.test.sh`);
- the install tier's check list;
- the product tables of every installed stack, which now hold the dataset (`ci/saved-copy-age.sh` prints `SC_Data.Issue` counts, which may change);
- `Installer.Install()`'s order (`InstallerTest`).

Every test added or changed passes on a fresh environment, in either order. Destructive checks run only on stacks that `ci/stack.sh` starts under the tier's scratch root and removes itself; nothing destructive runs on slot A.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** The supplied dataset (17 CSV files, a JSON manifest, the upstream MIT notice) is committed under `data/supplied/`. `OcuDocket.Product.Dataset.Load()` decides from the row counts whether to load all, part, none or refuse, loads with the product's loader, checks every table against the manifest and writes one `CHECK` line per passed check. `Installer.Install()` runs it after `EnsureUser`. `module.xml` and the Dockerfile carry `data/` and `expected/`. After-start and `install.sh` pass the `CHECK` lines on. `ci/stack.sh up --bare` and `ci/install-tier.sh --ipm [clean|manifest|loaded|other]` test the README's IPM commands on bare stacks, with a new `ipm-install` CI job and `docs/readme/40-ipm.md`. The addendum holds E-89 to E-95 and the updated section 3.

**Files changed.** `data/supplied/*` (dataset, manifest, LICENSE), `.gitattributes` (CSV files kept byte for byte), `ci/dataset.py` and `ci/tests/dataset.test.sh` (the dataset check), `src/OcuDocket/Product/Dataset.cls`, `src/OcuDocket/Ops/Installer.cls`, `src/OcuDocket/Test/Product/DatasetTest.cls`, `src/OcuDocket/Test/Ops/InstallerTest.cls`, `module.xml`, `Dockerfile`, `docker/after-start.sh`, `install.sh`, `ci/bare-compose.yml`, `ci/stack.sh`, `ci/install-tier.sh`, `ci/static-checks.sh`, `ci/tests/{container-scripts,install-sh,package-files,stack-sh,static-checks}.test.sh`, `.github/workflows/ci.yml`, `docs/readme/40-ipm.md`, and the architecture addendum.

**Review.** 38 findings from four layers (rows, after merging sightings of one root cause under one row): 12 patched, 0 deferred, 26 rejected with their reasons in the Review Triage Log. Patched by verdict: medium 1 entry (the repeat that loads nothing, two findings), low 10. Patches: the stack leak after a failed bare `up`, the loader-output check on both repeats, a manifest-less dataset folder, pure tests for `IsManifest`, `IsEntry` and `IsPlainId`, the `Install()` guard pin, the bare-readiness fakes and a no-web case, and mutation lines.

**Follow-up review recommended:** false. Only one medium entry was patched.

**Verification.** `ci/static-checks.sh` exit 0. All 13 `ci/tests/*.test.sh` files pass, no FAIL line. Slot A: `iris_server_info` 2026.1; `src/OcuDocket` loads and compiles; `DatasetTest` (10 methods) and `InstallerTest` pass through `DebugRunTestCase` with a temporary folder, `^UnitTestRoot` left as found; the installer and dataset steps were never run on the slot. On a tree built from the uncommitted work: the default tier run (80 checks) passes with the repeat, and `--ipm clean`, `manifest`, `loaded` and `other` each pass, one call each, `--stack` passes, `--no-bash` prints its skip (port 52773 is taken). `ci/stack.sh ls` shows no stack afterwards.

**Residual risks.** The `ipm-install` job has not yet run on an x64 Linux runner (the addendum says so). The CSV files keep the upstream CR LF line endings, which differs from the Code Map's "LF" (E-95). Nothing pins the CSV bytes beyond the pinned upstream commit and the row counts. The README sentence on comparing reference figures depends on Story 1.14 (lead ruling).
