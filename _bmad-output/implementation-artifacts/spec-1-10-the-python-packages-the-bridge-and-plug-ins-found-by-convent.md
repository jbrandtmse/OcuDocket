---
title: 'Story 1.10: The Python packages, the bridge, and plug-ins found by convention behind the step switch'
type: 'feature'
created: '2026-12-01'
status: 'done'
baseline_revision: '830f5531f46fe266aecf0ad3da317a06813df2bc'
baseline_commit: '830f5531f46fe266aecf0ad3da317a06813df2bc'
review_loop_iteration: 0
followup_review_recommended: true
context:
  - '{project-root}/_bmad-output/implementation-artifacts/epic-1-context.md'
warnings: [multiple-goals, oversized]
deferred:
  - summary: >-
      Bridge arguments are parsed with JSON floats, so a fractional money argument would reach the rules as a float.
    evidence: |-
      Bridge.Invoke calls json.loads on the argument list; to_plain refuses floats only in results. No caller passes a fraction yet.
    location: >-
      src/OcuDocket/Rules/Bridge.cls (Invoke)
    severity: low
  - summary: >-
      A result larger than the ObjectScript string limit makes the bridge answer "the Python side did not answer".
    evidence: |-
      Invoke returns the JSON as one string. No function or tool returns more than a few kilobytes today.
    location: >-
      src/OcuDocket/Rules/Bridge.cls (Run, Invoke)
    severity: low
  - summary: >-
      The tables reader's default query (str or None values, column names) has no executed value-type assertion.
    evidence: |-
      The tier 1 test uses a fake query and the --rules probe checks counts and structure only.
    location: >-
      python/ocudocket_io/tables.py (_iris_query)
    severity: low
---

<intent-contract>

## Intent

**Problem:** `python/` holds only `.gitkeep` files. No ObjectScript can call Python, nothing finds a kind, job or warning, and no step can be switched off. The package copies no Python, and a module removed from the source would stay on an instance: a planning measurement (Code Map) shows IPM's `FileCopy` keeps stale files on a reload. Nothing in CI stops a layer from crossing into another (AD-1) or a plug-in from naming an unknown step (AD-23).

**Approach:**
- Python skeleton for 3.12, standard library only, with three pure parts in `ocudocket`: the plug-in scan, the boundary conversion, and empty `engine/`, `kinds/`, `jobs/`, `warnings/`. `ocudocket_io` gets the CSV reader and the tables reader. `ocudocket_tools` stays empty. Tier 1 runs with `unittest`.
- One bridge class, `OcuDocket.Rules.Bridge`: call a core or reader function, run a named tool, scan the plug-ins. It returns plain data.
- The step switch: `Config.Steps()`, a `Step` parameter on ObjectScript plug-ins that the one subclass query reads, and `STEP` in Python modules.
- The package copies the three packages and `release/`. The installer removes stale copied files and stops on a broken plug-in. The status call lists plug-in features.
- Two CI scans, `ci/layers.py` (AD-1) and `ci/steps.py` (step names), each proven by mutants.
- An install-tier mode, `--rules`, proves on a stack: the bridge, the tool, both readers, the features, removal on reload, a broken module stopping the install, and survival of a restore and a re-create.

## Boundaries & Constraints

**Always:**
- `python/ocudocket/`: standard library only, no `iris`, no clock, file, network or environment read (AD-1). The scan reads a plug-in's `STEP` from its source through the import system (`importlib.util.find_spec(...).loader.get_source`, then `ast`) and imports only the modules whose step is on.
- Plug-in contract (`kinds/`, `jobs/`, `warnings/`, one module each):
  - `STEP` is a module-level string literal;
  - `KIND` is a string equal to the module name with `_` as `-` (Consistency Conventions, kind ids);
  - `detect` is callable;
  - `plan`, when present, is callable.

  A breach raises one error naming the module (`ocudocket.warnings.x`) and what it breaks. The scan stops at the first breach in module-name order.
- Steps on = `0` (always: the skeleton), plus the lines of the copied `release/steps`, plus `OCUDOCKET_STEPS` (names split on commas or spaces). `Config.Record()` records them in `^OcuDocket.Config("steps")`. A recorded value beats the live computation. A name outside the eight is refused at `Record()` with a plain message naming it. `release/steps` is never edited.
- An ObjectScript plug-in (an `Area` or `Catalog` subclass) declares `Parameter Step`. `Subclasses.ByPrefix` skips a class whose step is not on, so the router, the renderer and the status call do not see it. An empty step is off.
- The bridge converts results to plain data:
  - `Decimal` becomes a decimal string (`format(d, "f")`);
  - `int`, `bool`, `str` and `None` pass unchanged;
  - lists and tuples become lists, and dicts with string keys stay dicts;
  - a `float` or any other type is refused with an error naming the function.

  Message keys are strings and pass unchanged.
- Python packages are copied to `${mgrdir}python/<package>/`, one `FileCopy` per package folder, never the whole `python/` folder: IPM keeps its own dependencies there (E-96 below). `release/` goes to `${mgrdir}ocudocket/release/`.
- One `Installer` parameter lists every copy as source and target pairs. `ci/tests/package-files.test.sh` pins it equal to `module.xml`'s `FileCopy` entries.
- `Installer.Install()` runs, in this order:
  1. `EnsureUser`;
  2. `Dataset.Load`;
  3. `Config.Record`;
  4. `RemoveStale`: every file or folder under a copy target with no counterpart under the module's source root (`%IPM.Storage.Module` `ocudocket`, `Root`, called with `$ClassMethod` so the class compiles without IPM). It removes nothing outside the listed targets;
  5. `CheckPlugins`: the scan, so a breach stops the install with its message;
  6. `RecordInstallEnded`, last.

  On any error, when no earlier install has ended, it removes every copy target (`RemoveCopies`).
- Status `features` = the sorted, de-duplicated union of the loaded areas' prefixes and the loaded plug-ins' ids. It adds `soft-goods` when a loaded plug-in names that step.
- Tests that need an instance run on stacks from `ci/stack.sh`. Slot A only loads, compiles and runs the pure ObjectScript test classes. Public-text rules hold.

**Never:**
- pip, a `requirements.txt` or a wheel resource;
- `importlib.reload` or any reload;
- a cache of the scan that outlives a process;
- an edit to `release/steps`, the root `README.md`, `irislib/` or `irissys/`;
- a version bump;
- committed test-only plug-ins, tools or fixtures. Tests create them at run time, in a temporary folder or the tier's own tree copy;
- the screen (Story 1.4), declarations (1.11), commands (1.12), the reference-figure comparison (1.14).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Scan, on | Probe `warnings/zz_probe.py` (`STEP "0"`, `KIND "zz-probe"`, `detect`) | Listed: `{group: warnings, id: zz-probe, step: 0}` | none |
| Scan, off | `kinds/zz_later.py`, `STEP "back-test"`, whose body raises when imported | Not listed, never imported | none |
| Scan, breach | No `detect`; a non-literal `STEP`; `KIND` not matching the name; `plan = 3` | Error naming `<package>.<group>.<module>` and the breach | Bridge and installer return it as `%Status` |
| Steps | Recorded `0 back-test` | A `back-test` probe module (one that imports cleanly) and a `Step = "back-test"` area are loaded | none |
| Bad step | `OCUDOCKET_STEPS=bogus` | `Record()` refuses, naming `bogus` | `%Status` |
| Boundary | `{"money": Decimal("12.50"), "n": 3, "key": "common.x.y", "rows": (1, 2)}` | `{"money":"12.50","n":3,"key":"common.x.y","rows":[1,2]}` | float: error naming the function |
| Readers | `data/supplied/` by its manifest; the instance's tables after install | 17 keys in manifest order, each a list of row dicts, at the manifest's counts, from both readers | missing manifest: error naming the folder |
| Integration | Status call on a stack with the probe | `features` holds `status` and `zz-probe`, not `zz-later` | n/a |
| Stale | Probe removed from the tree copy, then `ci/stack.sh reload` | The copied file is gone, and `zz-probe` is not listed | n/a |
| Broken | `zz_broken.py` without `detect`, then `reload` | Reload fails; `failed` names `ocudocket.warnings.zz_broken` | exit 1 |
| Refused first IPM install | `--ipm manifest` and `other` | No `${mgrdir}python/ocudocket*/` folder left (added to the nothing-remains list) | n/a |

</intent-contract>

## Code Map

- `python/{ocudocket/{engine,kinds,jobs,warnings},ocudocket_io,ocudocket_tools,tests}/.gitkeep` -- replace each with `__init__.py`. Static checks' source-tree list (`ci/static-checks.sh` L36-41) stays valid.
- `src/OcuDocket/Core/Subclasses.cls` -- `ByPrefix(base)`, L7-38: the one subclass query, used by `Area.Prefixes`/`Resolve` (`Api/Area.cls` L29-58) and `Text/Renderer.cls` L55. Add the step filter here. There are no other callers.
- `src/OcuDocket/Core/Config.cls` -- `Env`, `Record` (L50-60) and `InstallEnded`. Its test double `Test/Core/ConfigEnv.cls` overrides `Env`, so `Steps()` must read the environment through `..Env`.
- `src/OcuDocket/Product/Dataset.cls` -- `Root()` L28-31 (the manager directory + `ocudocket/`), `RemoveRoot()` L196-203, `Load` L248 (removes on error unless an earlier install ended).
- `src/OcuDocket/Api/Status.cls` -- `Get()`, `features` at L31. `src/OcuDocket/Api/Area.cls`, `src/OcuDocket/Text/Catalog.cls` (`Parameter Prefix`). `Text/Common.cls` and `Text/Shell.cls` are the plug-ins.
- `src/OcuDocket/Ops/Installer.cls` -- `Install()` L34-46, errors use the `$$$ERROR($$$GeneralError, "<plain>")` pattern.
- Tests that create plug-ins at run time through `Test/Core/ClassFixture.cls`: `Test/Api/AreaTest.cls` (XData `AreaSource`, L8+; features L131-144), `Test/Text/CatalogTest.cls` (`CatalogSource`). `Test/Api/StatusTest.cls` L41-46 pins features = prefixes. `Test/Ops/InstallerTest.cls` pins the order. `ErrorWriterTest` fixtures are not plug-ins.
- `module.xml` -- two `FileCopy` entries and two `Invoke`s. `Dockerfile` -- five `COPY` sources. `ci/tests/package-files.test.sh`:
  - `module_check` L38-102 (`want_copies`);
  - `dockerfile_check` L144-176 (sources list);
  - `workflow_check` L211+ (install job step order L245-256).
- `ci/install-tier.sh` (1,311 lines):
  - modes at L55-100;
  - helpers `http`, `json`, `token`, `iris_script`, `in_tree`, `wait_healthy`, `final_check` (L113-345);
  - in-instance unit-test runner L1047-1080 (every `OcuDocket.Test.*Test` class);
  - `--ipm` nothing-remains checks;
  - `--stack` has the re-create (`docker compose up -d --force-recreate`) and restore code to reuse.
- `ci/stack.sh` -- `up|reload --from DIR --name N`, `restore`, `session --dir`, `down --name`.
- `ci/static-checks.sh` -- §5b runs `ci/dataset.py` (pattern for new checks); DataLoader rule L167-173. `ci/tests/dataset.test.sh` -- the temporary-copy mutant pattern. `ci/dataset.py` -- the stdlib CLI shape.
- `data/supplied/manifest.json` -- `files[{file, table, rows, loader}]`. The CSV files are CR LF (E-95), so open them with `newline=""`.
- `.github/workflows/ci.yml` -- the install job runs `--down`, then `--stack`, then `--no-bash` (timeout 25). The static job runs every `ci/tests/*.test.sh`. `ubuntu-24.04`'s `python3` is 3.12.
- Planning measurements, 2026-12-01, for E-96:
  - Slot A (`ocudocket-slot-a`, 2026.1 Build 234U):
    - `ManagerDirectory()` `/durable/iris/mgr/`;
    - `sys.path` has `/usr/irissys/mgr/python` first and `/durable/iris/mgr/python` seventh;
    - IPM is absent.
  - A throwaway stack (`ci/stack.sh up --name plan110`, Apple silicon Mac, removed afterwards):
    - `/durable/iris/mgr/python/` exists and holds IPM's own pip-installed dependencies (`attrs`, `certifi`, `jsonschema`, `oras`, `requests` 2.32.3, `urllib3` 2.6.3, ...);
    - `%IPM.Storage.Module` `ocudocket` has `Root` = `/opt/ocudocket/pkg/`;
    - a stale file and a stale folder planted in `/durable/iris/mgr/ocudocket/expected/` were captured into the saved copy, and both survived `ci/stack.sh reload` (19 s). IPM's `FileCopy` without `Overlay` does not remove stale files, which confirms E-9 and corrects Story 1.9's Code Map reading.
- Spike C (`sco-test/spike-architecture-2026-11-29/spike-c/`, outside the repo) copied Python with `FileCopy` to `${mgrdir}python/<pkg>/` and imported it (E-7, E-26). OcuTalon uses the same target.

## Tasks & Acceptance

**Execution:**
- `python/ocudocket/__init__.py`, `engine/__init__.py`, `kinds/__init__.py`, `jobs/__init__.py`, `warnings/__init__.py` (empty) -- replace the `.gitkeep` files.
- `python/ocudocket/plugins.py` -- `scan(steps, groups=("ocudocket.kinds", "ocudocket.jobs", "ocudocket.warnings"))` returns `[{group, id, step}]`, sorted by group, then id. `PluginError(module, reason)`. The contract is as stated under Always. It uses `pkgutil.iter_modules` on each group package's `__path__`, reads `STEP` statically and imports on-step modules with `importlib.import_module`.
- `python/ocudocket/plain.py` -- `to_plain(value, where)`, as stated under Always.
- `python/ocudocket_io/{__init__,manifest,csv_files,tables}.py`:
  - `manifest.load(folder)` reads and checks the manifest;
  - `csv_files.read(folder)` returns `{table: [row dict]}` in manifest order;
  - `tables.read(manifest, query=None)` runs `SELECT * FROM <table>` per entry, with the table name matching `^SC_Data\.[A-Za-z]+$`. Its default `query` imports `iris` lazily (`iris.sql.exec`). Values are `str`, or `None` for NULL.
- `python/ocudocket_tools/__init__.py` -- empty. A tool is a module exposing `main(args: list[str])` that returns plain data.
- `python/tests/{__init__,test_plugins,test_plain,test_readers}.py` -- tier 1 tests that build the probe packages in a `tempfile` folder added to `sys.path`:
  - every Scan row of the matrix, including that the off module was not imported;
  - the boundary row, and the float refusal;
  - the CSV reader on `data/supplied/` (17 tables at the manifest's counts);
  - the tables reader with a fake `query` (the same structure, and the table pattern enforced);
  - the real groups scan to `[]`.
- `ci/tests/python-unit.test.sh` (new) -- picks `python3.12`, else `python3`, and fails unless the version is 3.12. Runs `-m unittest discover -s tests -t .` in `python/` and prints PASS or FAIL. The CI static job runs it through the glob.
- `src/OcuDocket/Core/Config.cls`:
  - `Parameter StepNames = "0 1 2a health-view second-dataset 3 soft-goods back-test"`;
  - `PackageFolder()` (moved from `Dataset.Root()`);
  - `Steps()` (space-separated), `IsOn(step)`;
  - `Record()` validates and records the steps.
- `src/OcuDocket/Product/Dataset.cls` -- `Root()` delegates to `Config.PackageFolder()`.
- `src/OcuDocket/Core/Subclasses.cls` -- skip a class whose `Step` is not on. Update the doc comment.
- `src/OcuDocket/Api/Area.cls`, `src/OcuDocket/Text/Catalog.cls` -- `Parameter Step As STRING;` with a doc comment. `Status.cls`, `Common.cls`, `Shell.cls`: `Parameter Step = "0";`.
- `src/OcuDocket/Rules/Bridge.cls` (replaces `Rules/.gitkeep`). Python-language helpers do the import, the call, `to_plain` and `json.dumps`; ObjectScript returns `%DynamicAbstractObject`. Entry points:
  - `Call(target, args, .result) As %Status`. The target is `<module>:<function>`, with the module under `ocudocket.` or `ocudocket_io.`.
  - `Tool(name, args, .result) As %Status`. It runs `ocudocket_tools.<name>.main(args)`, with the name matching `^[a-z][a-z0-9_]*$`, and calls `importlib.invalidate_caches()` first.
  - `Plugins(.list) As %Status`. It runs the scan with `Config.Steps()`.
  - Before any import, the bridge drops the `None` entries from `sys.path_importer_cache` and calls `importlib.invalidate_caches()`. A process may have started Python before `${mgrdir}python/` existed (E-96). This is not a reload.
  - `Features() As %DynamicArray`. It holds the plug-in ids, plus `soft-goods` when a plug-in names that step, and throws on a scan error.

  Python errors become plain `%Status` text.
- `src/OcuDocket/Api/Status.cls` -- `features` = the union, as stated under Always.
- `src/OcuDocket/Ops/Installer.cls`:
  - `Parameter Copies` (comma-separated `source>target` pairs, targets relative to the manager directory);
  - `RemoveStale()`, `RemoveCopies()` and `CheckPlugins()`, following the `Install()` order stated under Always.
- `module.xml` -- `FileCopy` for `release/` and for `python/ocudocket/`, `python/ocudocket_io/` and `python/ocudocket_tools/`, each targeting `${mgrdir}...`. `Dockerfile` -- `COPY` `python/` and `release/` into `/opt/ocudocket/pkg/`. Update `package-files.test.sh`: the copies, the seven sources, and `Copies` equal to the `FileCopy` list.
- Tests:
  - `src/OcuDocket/Test/Core/SubclassesTest.cls` (new, slot A): a step-0 fixture catalog and a `back-test` one; the recorded steps switch the second on. Saves and restores `^OcuDocket.Config`.
  - `ConfigTest`: `Steps`, `IsOn`, `OCUDOCKET_STEPS` through `ConfigEnv`, the refused name, the recording.
  - `InstallerTest`: the new order.
  - `AreaTest`, `CatalogTest`: the fixtures gain `Parameter Step = "0";`, and an off-step area is not forwarded or listed.
  - `StatusTest`: features are the union.
  - `src/OcuDocket/Test/Rules/BridgeTest.cls` (new, stacks only): `Plugins` is `[]`, `Call` refuses a module outside the two packages, `Tool` refuses a bad name.
- `ci/layers.py` (new, stdlib, `check [root]`) -- one PASS or FAIL per rule, exit 1 on a FAIL:
  - (a) a `python/ocudocket` import outside the standard library (`sys.stdlib_module_names`), or of `iris`, `os`, `io`, `time`, `socket`, `ssl`, `urllib`, `http`, `subprocess`, `pathlib`, `shutil`, `glob`, `tempfile`, `sqlite3`, `requests`, `asyncio`; a call to `open`, `getenv`, `.now`, `.today`, `.utcnow`, `.fromtimestamp`;
  - (b) a `.cls` outside `src/OcuDocket/Rules/` that imports `ocudocket*` (`%SYS.Python` `Import`, or `import`/`from` in a `Language = python` method);
  - (c) outside `src/OcuDocket/Product/` and `src/OcuDocket/Test/Product/`: `##class(SC.`, `$ClassMethod("SC.`, `Extends SC.`, `/api/SC/` (any case), or an SQL `INSERT`/`UPDATE`/`DELETE`/`TRUNCATE`/`LOAD DATA` into `SC_`, in `.cls` or `python/` files. `sourceClass="SC.` is allowed in `src/OcuDocket/BI/`;
  - (d) `reload(` in `python/` or `src/`;
  - (e) a `requirements.txt`, or `pip install`/`ensurepip` in a tracked file outside `docs/` and `_bmad*`.
- `ci/steps.py` (new, stdlib, `check [root]`) -- fails on:
  - a `release/steps` line, a Python plug-in `STEP` or a `.cls` `Parameter Step = "x"` naming anything outside the eight names;
  - a non-literal or missing `STEP`;
  - a class whose declaration line extends `OcuDocket.Api.Area`, `OcuDocket.Text.Catalog`, `OcuDocket.Core.Declaration` or `OcuDocket.Flow.Command` without `Parameter Step`;
  - `Config`'s `StepNames` differing from the eight.
- `ci/static-checks.sh` -- run both scans, plus the header lines. `ci/tests/layers.test.sh` and `ci/tests/steps.test.sh` (new) -- the repository passes, and one mutant per rule in a temporary copy goes red.
- `ci/install-tier.sh --rules` -- on a tree copy `<tree>-rules`, a stack from `ci/stack.sh up --from <copy> --name rules`, always removed. The probes are written into the copy:
  - `warnings/zz_probe.py` (step `0`), `kinds/zz_later.py` (step `back-test`; it imports cleanly, because this tier switches it on), `jobs/zz_soft.py` (step `soft-goods`);
  - `engine/zz_probe.py` (`sample()` returns the boundary row, `bad()` returns a float);
  - `ocudocket_tools/zz_probe.py` (`main` reads both readers and returns per-table counts, whether the structures match, and its args).

  Checks, through HTTP and `session`:
  - features (`status` and `zz-probe`; neither `zz-later` nor `soft-goods`); after recording `0 back-test soft-goods`, also `zz-later` and `soft-goods`, with the record restored afterwards;
  - `Bridge.Call` on `sample` (JSON equal to the row), and on `bad` (an error naming it);
  - `Bridge.Tool("zz_probe", ...)`: both readers at the manifest's counts and the same structure;
  - the files under `/durable/iris/mgr/python/ocudocket*/`, `ocudocket/{data,expected,release}/` and the features again, after `restore` and after a `--force-recreate`;
  - the probe removed, then `reload`: the file is gone and the id is no longer listed;
  - `zz_broken.py` added, then `reload`: exit 1 with the module named.

  `--ipm` nothing-remains lists gain the three Python folders. Update the header usage. CI: add the `--rules` step to the install job after `--stack`, and raise its timeout to 30. Pin the order in `package-files.test.sh`.
- `addendum.md`, rows from E-96:
  - E-96: the planning measurements (Code Map);
  - where the Python packages land on the Docker path and on the bare IPM path, that they import in a fresh process, and that they and `data/`, `expected/` and `release/` survive a restore and a re-create;
  - the installer's stale removal on reload, and a broken module stopping it;
  - times (`--rules` run, reload).

  Update §3: Python packages tested. Add a line: "Where the screen's bundle lands, and that it survives a re-create and a restore: checked by Story 1.4." Extend `ci/tests/addendum.test.sh`: rows from E-96 once each and in order after E-95, and the §3 line naming Story 1.4 for the bundle.

**Acceptance Criteria:**
- Given `python/`, when `ci/tests/python-unit.test.sh` runs, then the tree is as the epic states, every tier 1 test passes on 3.12, and `ci/layers.py` finds no pip, wheel, `requirements.txt` or reload.
- Given each AD-1 rule and each step rule, when `ci/tests/layers.test.sh` and `ci/tests/steps.test.sh` run, then the repository passes and every mutant fails, naming its rule.
- Given an installed stack, when the install tier's default run executes every `OcuDocket.Test.*Test` class inside it, then all pass, including `BridgeTest`, `StatusTest`, `AreaTest` and `SubclassesTest`.
- Given a bare stack, when `--ipm clean` runs, then the status call answers 200 with the Python packages under `/usr/irissys/mgr/python/`. When `--ipm manifest` and `--ipm other` run, no `ocudocket*` Python folder remains.
- Given a tree copy with the probes, when `ci/install-tier.sh --rules` runs, then every matrix row from Integration through Broken holds, and the copies survive a restore and a re-create.
- Given the story's end, when `ci/tests/addendum.test.sh` reads the addendum, then it holds E-96 onward, and §3 names Story 1.4 for the bundle.

### Review Findings

Code review 2026-12-01 (full review, four layers: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor, plus the reviewer's own Rule 2 and AD checks). 57 raw findings became 21 entries (high 1, medium 9, low 11), all patched in this pass; 29 were rejected (appendix). Fix-risk is low for every entry: each change is local, and its suite was run after it.

- [x] [Review][Patch] **high** AD-2: `test_tree.py` pinned the exact contents of `ocudocket/`, `ocudocket_io/` and the empty plug-in and tool packages, a list every later lane would have to edit. It now pins what must be there and that the plug-in and tool packages' `__init__.py` stay empty (nothing registered). Sources: acceptance-auditor+blind-hunter. [python/tests/test_tree.py:13]
- [x] [Review][Patch] **medium** AD-1 (c) missed the Python call of a product class (`iris.cls("SC.`), `$ZOBJCLASSMETHOD`, and the SQL writes IRIS also accepts (`INSERT` without `INTO`, `DELETE` without `FROM`, a `%keyword` after the verb). Four mutants added. Sources: acceptance-auditor+blind-hunter. [ci/layers.py:37]
- [x] [Review][Patch] **medium** AD-1 (e) missed `irispip install` (the IRIS image's pip), `pip3.12 install` and `requirements-*.txt`, and had no wheel check although AC1 names one. Four mutants added. Sources: acceptance-auditor+blind-hunter. [ci/layers.py:45]
- [x] [Review][Patch] **medium** AD-1 (c)'s `Extends` pattern ran into the class keyword list, so a BI cube declaring `DependsOn = SC.Data.X` (as every product cube does) would fail CI. The match now stops at `[`. An allowed case was added. Source: blind-hunter. [ci/layers.py:37]
- [x] [Review][Patch] **medium** `ci/steps.py` ignored an unquoted `Parameter Step = 4;` (passed) and reported `Parameter Step = 3;` as missing. Both forms are now read, with a mutant and an allowed case. Source: blind-hunter. [ci/steps.py:28]
- [x] [Review][Patch] **medium** Rule 2: `ci/steps.py` repeated `ci/layers.py`'s `files`, `text_of`, `line_of` and `SKIPPED`, so the two scans could come to list different files. `steps.py` now imports them from `layers.py`, and `steps.test.sh` copies both. Source: reviewer. [ci/steps.py:21]
- [x] [Review][Patch] **medium** Rule 19 hermeticity: `SubclassesTest` deleted the recorded steps, so its off-step assertions read the instance's `release/steps` and `OCUDOCKET_STEPS`. It now records step `0` before each test. Sources: verification-gap+reviewer. [src/OcuDocket/Test/Core/SubclassesTest.cls:71]
- [x] [Review][Patch] **medium** Rule 19: the status call's "sorted, each once" could not fail. `--rules` sorted the list before comparing, and `StatusTest` sees one feature. `--rules` now compares the list as the call gives it, and a second soft-goods probe makes `soft-goods` appear once. Source: verification-gap. [ci/install-tier.sh:712]
- [x] [Review][Patch] **medium** Rule 19: no check read the copied `release/steps` on an instance. `--rules`' stale reload now also writes `back-test` into the tree copy's `release/steps` (never the repository's) and checks the record `0 back-test` and the `zz-later` feature. Sources: verification-gap+blind-hunter. [ci/install-tier.sh:826]
- [x] [Review][Patch] **medium** Rule 19: `BridgeTest`'s refusal cases passed with the guard removed, because the Python side failed on those targets anyway. Each now asserts it was refused before the Python side ran, and a private target that would run (`ocudocket.plugins:_modules`) is refused. Source: verification-gap. [src/OcuDocket/Test/Rules/BridgeTest.cls:23]
- [x] [Review][Patch] **low** AD-1 (a) missed the standard library's file, network and operating-system modules (`ftplib`, `smtplib`, `fileinput`, `zipfile`, `ctypes`, `posix`, `_io` and others) and `pkgutil.get_data`. Added to the lists, with two mutants. Sources: acceptance-auditor+blind-hunter+edge-case-hunter. [ci/layers.py:31]
- [x] [Review][Patch] **low** `allowed()` in `layers.test.sh` and `steps.test.sh` ignored a failed setup command, so an untouched copy passed. It now fails. Source: verification-gap. [ci/tests/layers.test.sh:63]
- [x] [Review][Patch] **low** `InstallerTest`'s "the whole python folder is never copied" missed a first pair. Source: verification-gap. [src/OcuDocket/Test/Ops/InstallerTest.cls:50]
- [x] [Review][Patch] **low** The plug-in stop message nested `ERROR #5001:` mid-sentence on the IPM path. It now uses `GetOneStatusText`, as `CodedError` does. Source: blind-hunter. [src/OcuDocket/Ops/Installer.cls:129]
- [x] [Review][Patch] **low** A shipped plug-in of an off step had its `KIND`/`detect` checked only when its step was switched on, at an install. A tier 1 test now scans the real groups with every step on, and it pins no list. Source: blind-hunter. [python/tests/test_plugins.py:76]
- [x] [Review][Patch] **low** The bridge passed any `ocudocket.*` exception through by its text alone, without naming the function. Only the scan's, the conversion's and the manifest's own errors pass unchanged now. Source: edge-case-hunter. [src/OcuDocket/Rules/Bridge.cls:120]
- [x] [Review][Patch] **low** `Call`/`Tool`'s doc comments promised an object, but a scalar result comes back as the value (empty for None). Doc comments corrected. Source: acceptance-auditor. [src/OcuDocket/Rules/Bridge.cls:17]
- [x] [Review][Patch] **low** `RemoveStale` had no guard against an empty Copies pair, which would make the manager directory itself a prune target. CI pins Copies, but the guard is the one `RemoveCopies` already has (product default 2). Source: edge-case-hunter. [src/OcuDocket/Ops/Installer.cls:87]
- [x] [Review][Patch] **low** `--rules`' `features()` could compare the previous answer when a status request failed. It now prints `?` unless the call answers 200. Source: edge-case-hunter. [ci/install-tier.sh:712]
- [x] [Review][Patch] **low** Rule 2: `--rules` repeated `stack_field` (a third copy) and `iris_script`. `stack_field` is now one top-level helper, `rules_lines` extends `iris_script`, and `--stack` and `--ipm clean` were re-run. Source: reviewer. [ci/install-tier.sh:233]
- [x] [Review][Patch] **low** `layers.test.sh`, `steps.test.sh` and `python-unit.test.sh` were mode 100644 while every other `ci/tests/*.test.sh` is 100755. Source: blind-hunter. [ci/tests/layers.test.sh:1]

Rejected:
- acceptance-auditor, `--rules` writes the steps global after the capture: spec-bound (the Tasks ask for recorded steps). The AD route (`release/steps`, reload, `Record()`) is now also run (entry above).
- acceptance-auditor, the runtime scan accepts a step name outside the eight: spec-bound. The epic gives that check to the CI scan, and `Record()` refuses unknown names, so only valid names are ever on.
- acceptance-auditor, step 0 is not forced on the Python side: low. Only a hand-written global can omit it, since `LiveSteps` always starts with `0`, and the fix adds a branch.
- acceptance-auditor, `ci/steps.py` refuses an empty `Step`: false. An empty Step is a class that can never load, and refusing it is the "declares a Step" rule.
- acceptance-auditor, the unknown-step message names only `OCUDOCKET_STEPS`: low. A bad name in `release/steps` cannot pass `ci/steps.py` and the static check, and the wording is veto-approved public text (U-8).
- acceptance-auditor, stale removal does nothing when the module's `Root` cannot be read: low. `Root` was measured on both supported paths (E-96, E-99). Doing nothing is the safe default, and a warning adds a branch and new public text.
- acceptance-auditor, the diff includes uncommitted QA files: false. The lead commits QA's files; this is not a defect.
- verification-gap, the parts of an AC with no `mutation:` line: false. Rule 19 asks for one demonstrated mutation per AC, and each AC has one.
- verification-gap, `InstallerTest` checks the order of `Install()` in its source text: low. This is the pattern from Stories 1.1 and 1.9, and `--rules` exercises the order (stale removal before the scan, a broken module stopping the reload).
- verification-gap, `test_the_real_groups_hold_no_plug_in` and `BridgeTest.TestThePackageShipsNoPlugIn` pin the empty tree: spec-bound ("the real groups scan to []"), as the first review pass ruled. The new forward-compatible scan test covers the contract.
- edge-case-hunter, a symlinked entry or a symlinked copy target: low. Nothing places a link in a copy target, and the fix adds guards.
- edge-case-hunter, a failed `Delete`/`RemoveDirectoryTree` is ignored: low, as the first pass ruled (no reachable failure shown).
- edge-case-hunter, `Dataset.Load` runs before `RemoveStale`: spec-bound (the Always order).
- edge-case-hunter, a second namespace's failed install removes copies the first uses: low. Only one namespace (`SC`) is supported.
- edge-case-hunter, the status call answers 500 on a broken scan: spec-bound, as the first pass ruled.
- edge-case-hunter, the plug-in stop message when the scan fails for a reason that is not a plug-in: low. It is reachable only when the copies or Python are missing, and the fix adds a branch and new public text.
- edge-case-hunter, a plug-in file that is not UTF-8: low. It is unlikely (Rule 14 keeps source ASCII), and the fix adds a guard.
- edge-case-hunter, an integer above 2^63 crosses the bridge: low. No figure is that large, and money is a Decimal.
- edge-case-hunter, a result above the string limit: duplicate of DW-23.
- edge-case-hunter, object arguments to `Call`: low, as the first pass ruled.
- edge-case-hunter, `Call` can import an off-step plug-in module: low. No caller passes a plug-in target, and the fix adds a guard and a scan per call.
- edge-case-hunter, the manifest's `file` path, a repeated table, ragged CSV rows (three rows): low, as the first pass ruled. The dataset is committed and checked by `ci/dataset.py` and the counts.
- edge-case-hunter, `ci/layers.py` on Python before 3.10: low. CI and tier 1 require 3.12, and the fix adds a guard.
- edge-case-hunter, blind-hunter, dynamic `import_module("os")`/`__import__` in the core (the rest of that entry was patched): low. It is unlikely, and the fix adds a call analysis.
- blind-hunter, two plug-ins in different groups can share an id: low. It is unlikely under the kind-id convention, and the fix adds a check with new error text.
- blind-hunter, every status call runs the scan: low. No plug-in ships yet, and a per-process memo adds complexity. Reopen if the status call's time grows measurably with the shipped plug-ins.
- blind-hunter, `.env.example` does not list `OCUDOCKET_STEPS`: false. It is the lanes' and tests' setting (AD-23), deliberately not offered in the jurors' template, and its message appears only when it is set.

## Spec Change Log

## Review Triage Log

### 2026-12-01 - Review pass
- verdicts: 21 rows grouping the layers' 35 findings (Blind Hunter 11, Edge Case Hunter 17, Verification Gap 7, Intent Alignment 0) - high 0, medium 7, low 14, false 0, maybe-false 0
- findings:
  - `[low]` `[reject]` Blind 1 / Edge 1, 2: a failed reload leaves a broken plug-in and the status call throws - spec-bound: Bridge.Features throws on a scan error by the spec; the reload exits 1 and names the module, and the next good reload recovers (E-99).
  - `[medium]` `[patch]` Blind 2 / Edge 3: Prune empties a target when its source folder is missing - guard added in Prune; InstallerTest pins it.
  - `[medium]` `[patch]` Blind 3 / VGap 1: the failed reload keeping the earlier install's copies is not checked - `--rules` now checks five copied files between the broken and the recovery reload.
  - `[medium]` `[patch]` Blind 4 / VGap: AreaTest and CatalogTest off-step tests read the live steps - each sets the recorded steps to `0` first (CatalogTest puts the record back).
  - `[low]` `[patch]` Blind 5 / Edge 6: Call reaches underscore-leading functions - TargetPattern requires a letter first; BridgeTest pins a private name.
  - `[low]` `[reject]` Blind 6, 7: rule (a) and (c) labels - the lists are the spec's; wording only.
  - `[low]` `[reject]` Blind 8 / Edge 10, 11, 17: manifest `file` path, ragged CSV rows - the dataset and manifest are committed and checked by the counts and `ci/dataset.py`; no reachable failure.
  - `[low]` `[reject]` Blind 9: the readers' row keys differ - recorded in E-100; "same structure" is tables, order and counts by the spec.
  - `[low]` `[reject]` Blind 10: tests pin "no plug-in ships" - the spec's AC ("the real groups scan to []"); the next plug-in story edits them.
  - `[low]` `[reject]` Blind 11 / Edge 12: a long-lived process keeps an old plug-in module - AD-1 forbids reload; no failure shown.
  - `[low]` `[reject]` Edge 4, 8, 14, 16: silent delete failure, non-array args, weaker order assertion, class scope in steps.py - no reachable failure.
  - `[low]` `[defer]` Edge 7: JSON arguments parse fractions as float (Epic 2 decides the money arguments).
  - `[low]` `[defer]` Edge 9: a result above the string limit surfaces as "did not answer" (no result is that large today).
  - `[medium]` `[patch]` Edge 5: the re-create exit code is discarded - `--rules` now checks the container id changed.
  - `[low]` `[patch]` Edge 13: `-I` ignores the bytecode variable - `-B` added to `python-unit.test.sh`.
  - `[medium]` `[patch]` Edge 15: `sourceClass="SC.` is never flagged outside BI - added to rule (c) with a mutant and an allowed case.
  - `[medium]` `[patch]` VGap 2: the off-module assertion cannot fail by itself - the off module now writes a marker file when its body runs.
  - `[low]` `[defer]` VGap 3: `_iris_query` value types (str or None) have no executed assertion (Epic 2 consumes them).
  - `[medium]` `[patch]` VGap: the StatusTest sorted check used a comparison that is never true - fixed to `previous ] feature`.
  - `[low]` `[reject]` VGap: restore and re-create rows have no marker - the files are checked and the container id now changes; no reachable false pass.
  - `[low]` `[patch]` VGap: missing `mutation:` lines - lines added for the scan, plain, steps, layers (c), Prune and the Status sort check.
  - Intent audit: no divergence from the reading the diff implements (installed-instance, with the pure layer); its notes on `__pycache__` pruning and the status call on a broken scan are covered by the rows above.

## Design Notes

**Governing ADs:**
- AD-1: core purity, the one importer, the Product-only crossings, no pip and no reload, the CI scan.
- AD-2: plug-ins found by convention, no list edited.
- AD-14: the status call's features.
- AD-17: the package copies, stale removal, a refused install leaving nothing.
- AD-22: the tiers.
- AD-23: the step switch and the step-name scan, `ci/stack.sh` only.
- AD-26: results go to the addendum.
- AD-12: the saved copy holds the copies.

Conventions: Python, Kind ids, Test classes, Stacks, Datasets, Public text.

**Decided in-stage (reversible):**
- Step `0` is always on. It is the skeleton, and `release/steps` holds it permanently. Slot A (no copied `release/`) keeps the catalogs and the status area.
- Steps are recorded at install, like the as-of date. A newly switched step reaches an instance only by `reload` (AD-17).
- The switched-off test reads `STEP` without importing, so "not loaded" is literal. This reads AD-1's "reads no file" as covering data inputs, not the import system loading the package's own modules. It is an interpretation, not an amendment.
- `KIND` must equal the module name with hyphens. This enforces the kind-id convention at the scan.
- A float crossing the bridge is an error (AR-38; product default 2).
- Stale removal compares against IPM's module `Root` (measured), not `FileCopy` `Overlay`, which was measured not to remove anything.
- Tests in `OcuDocket.Test.Product` count as the Product layer for scan (c).
- `soft-goods` is listed when a loaded Python plug-in names that step.
- (Implement) The scan skips a package inside a group and any module whose name starts with `_`; a plug-in is one public module.
- (Implement) A plug-in module that cannot be imported, once its step is on, is a breach naming the module and the import error.
- (Implement) `Config.IsOn(step, steps)` takes the steps when the caller holds them (the subclass query reads them once). `Config.ReleaseSteps()` is a separate method so a test double supplies the text of `release/steps`.
- (Implement) The installer's `Prune` is the recursive removal of what a target holds that its source does not; `RemoveStale()` calls it per copy pair. `RemoveCopies()` also removes the package folder `ocudocket/` through `Dataset.RemoveRoot()`.
- (Implement) The `--rules` tier writes the stale-removal probe as a file and a folder with a file, and runs one more reload after the broken one to show that the next reload succeeds and removes the broken file.
- (Implement) The tables reader's default query reads column names from `result.ResultSet._GetMetadata()` (measured, E-100). The two readers agree on tables, order and row counts; the product's column names differ from the CSV headers.
- `OCUDOCKET_STEPS` is the configuration name. Story 1.12's Config AC already lists "extra steps"; it consumes this.

**Last AC, the bundle half.** Story 1.4 is parked, and its spec already plans to measure where the bundle lands and that it survives a re-create and a restore. This story measures the Python packages, `data/`, `expected/` and `release/`. It records the bundle in §3 as Story 1.4's, measuring nothing it cannot produce.

**For the lead: veto-window items.**
1. Move the bundle half of Story 1.10's last AC to Story 1.4's AC block in `epics.md` (an ask-first AC move).
2. New public text:
   - the plug-in contract errors;
   - the unknown-step message;
   - the `failed` line naming a broken module.
3. Rule 20 spine items:
   - a Conventions row "Python packages and the bridge": copies to `${mgrdir}python/<package>/`, `Bridge.Call`/`Tool`/`Plugins`/`Features`, plain data with floats refused;
   - a row "Step switch": `Step` parameter, `OCUDOCKET_STEPS`, recorded steps, step 0 always on;
   - Datasets/AD-17: the installer's `RemoveStale` against the module root, and `RemoveCopies` on a refused first install;
   - `ci/layers.py`, `ci/steps.py`, `--rules`;
   - the AD-1 reading above.
4. IPM pip-installs its own dependencies into the manager directory's `python/` (measured). OcuDocket installs nothing with pip, and its copies never touch that folder as a whole.
5. No new third-party dependency: standard library only, plus the image's Python 3.12.3. Tier 1 needs Python 3.12 on the host, and `ubuntu-24.04` has it.

**Split (product default 4; the lead decides; no AC is trimmed).** Recommended:
- 1.10a covers the Python skeleton, the scan and conversion, the readers, the tier 1 tests, the step switch in ObjectScript (Config, Subclasses, Step parameters, fixtures, SubclassesTest), `ci/layers.py`, `ci/steps.py` and their tests. Tier 1 and slot A only.
- 1.10b covers the Bridge, Status features, the installer steps, `module.xml`/Dockerfile, `--rules`, the `--ipm` additions, the workflow and the addendum. 1.10b needs 1.10a.

Kept whole, every part still verifies in calls under 10 minutes.

**Rule 1/2.** Integration AC: `OcuDocket.Api.Status` reads `Bridge.Features()`, and the status call on a stack lists the probe plug-in (matrix row "Integration"). `Installer.Install()` consumes `Bridge.Plugins()` (row "Broken").
- Consumed-by:
  - 1.11: declarations carry `Step` and the subclass filter;
  - 1.12: `Config` grows; commands carry `Step`;
  - 1.14: the comparison covers the loaded plug-ins, through `Bridge.Plugins`;
  - 1.15: the signature test pins `Bridge`, `Subclasses`, `Config.Steps` and both scans;
  - Epic 2: engine functions through `Bridge.Call`, and the two readers' agreement;
  - Epic 21 and the back-test: tools through `Bridge.Tool`.
- Consumes:
  - 1.1: `Installer`, `module.xml`, the Dockerfile;
  - 1.2: `Area`, `Status`, `Catalog`, `Subclasses`;
  - 1.3: `ci/stack.sh`, the install tier, `reload`;
  - 1.9: the manifest, `Dataset.Root`, the `--ipm` cases.
- Extend, don't copy:
  - `Config.PackageFolder` takes over `Dataset.Root`;
  - the step filter goes into the one subclass query;
  - `--rules` reuses the tier's helpers and the `--stack` re-create code;
  - the new CLIs follow `ci/dataset.py`, and the new tests follow `dataset.test.sh`.

**Ledger inbox:** none.

**NFR-2:** nothing here uses a model or a key.

**Lead rulings at spec validation (2026-12-01, unattended run 20261130T2257Z-1-29):**
- Split: decided — keep Story 1.10 whole; every check fits one foreground call, and a split adds a second full pipeline with no earlier delivery.
- Veto item 1: the bundle half of the last AC moved to Story 1.4 in `epics.md` (marked [AMENDED]); this story measures the Python packages, `data/`, `expected/` and `release/` only — inbox U-8.
- Veto item 2 (public text) and the AD-1 reading (the scan reads `STEP` without importing; "reads no file" covers data inputs): kept — inbox U-8.
- No new dependency; OcuDocket installs nothing with pip (decided).
- Rule 20 items are written into the spine by the lead at the story commit. Addendum rows start at E-96.

## Verification

Export `TMPDIR` as the stage's session scratchpad (common.md), and make every temporary folder with `mktemp -d "$TMPDIR/ocd.XXXXXX"`.

**Commands:**
- (loop) `bash ci/tests/python-unit.test.sh` -- all pass. Planned mutation: the scan imports off-step modules → red on "the off module was not imported".
- (loop) `bash ci/static-checks.sh`, then `bash ci/tests/layers.test.sh`, then `bash ci/tests/steps.test.sh` -- exit 0, every mutant red. Planned mutation: rule (b) skips `Language = python` → red.
- (loop) `bash ci/tests/package-files.test.sh` and `bash ci/tests/static-checks.test.sh` -- all pass.
- (loop) Slot A:
  1. `iris_server_info` (`server: "ocudocket-slot-a"`) reports 2026.1;
  2. `iris_doc_load` and `iris_doc_compile` of `src/OcuDocket` (`namespace: "SC"`), no errors;
  3. one `iris_execute_tests` call each, waiting for each, for `OcuDocket.Test.Core.SubclassesTest`, `ConfigTest`, `CatalogTest` and `InstallerTest`.

  Never run installer steps or Python-backed tests on the slot. Planned mutation: `ByPrefix` ignores `Step` → `SubclassesTest` red.
- (loop, timeout 600000) `idx=$(mktemp -u "$TMPDIR/idx.XXXXXX"); t=$(GIT_INDEX_FILE=$idx sh -c 'git read-tree HEAD && git add -A && git write-tree'); rm -f "$idx"; D=$(mktemp -d "$TMPDIR/ocd.XXXXXX")/ocd-it-$(date +%s); bash ci/release-tree.sh --ref "$t" "$D" && bash ci/install-tier.sh --tree "$D" --rules` -- every check passes; `ci/stack.sh ls` shows none of its stacks. Planned mutation: `RemoveStale` removed → red on the stale row.
- (loop, timeout 600000, a fresh tree as above) `bash ci/install-tier.sh --tree "$D" --down` -- pass, including every unit test class in the instance.
- (once, timeout 600000, one call each on fresh trees) `--ipm clean`, `--ipm manifest`, `--ipm other`, `--stack` -- pass.
- (loop) `bash ci/tests/addendum.test.sh` -- pass. Planned mutation: the E-96 row removed → red.
- (once) every `ci/tests/*.test.sh`, one command per file -- pass.

Mutations (Rule 19), each applied, observed red, reverted with the file byte-identical:
- mutation: `plugins.scan` imports an off-step module (swallowing its error) before the step check -> `python/tests/test_plugins.py` `test_an_off_module_is_not_listed_and_never_imported` red in `ci/tests/python-unit.test.sh`, on the marker the off module's body writes.
- mutation: `layers.py` rule (b) skips the `Language = python` methods -> the three Python-method mutants of `ci/tests/layers.test.sh` red.
- mutation: `Subclasses.ByPrefix` ignores `Step` (no `IsOn` call) -> `OcuDocket.Test.Core.SubclassesTest` red on slot A (4 methods ran, the class failed).
- mutation: `Installer.Install()` without the `RemoveStale()` call -> `ci/install-tier.sh --rules` red on "stale: after the reload the removed file or folder is still in the instance", the features row, and the recovery row.
- mutation: `Installer.RemoveCopies()` without its removal loop -> `ci/install-tier.sh --ipm other` red on "OcuDocket left something behind" (`RES python 3`).
- mutation: `plain.to_plain` accepts a `float` -> `python/tests/test_plain.py` `test_a_float_is_refused_naming_the_function` red.
- mutation: `ci/steps.py` skips the `release/steps` line check -> the two `release/steps` mutants of `ci/tests/steps.test.sh` red.
- mutation: `ci/layers.py` does not flag `sourceClass="SC.` outside `src/OcuDocket/BI/` -> the "cube source" mutant of `ci/tests/layers.test.sh` red.
- mutation: `Installer.Prune` without its source-folder guard -> `OcuDocket.Test.Ops.InstallerTest` `TestPruneRemovesOnlyWhatTheSourceNoLongerHolds` red on slot A (1 of 4 methods failed).
- mutation: the `StatusTest` sorted check compared as before (a comparison that is never true) -> a descending list, `zz` then `status`, still scored sorted; with `previous ] feature` it scores unsorted (measured on slot A with the comparison alone).
- mutation: `Installer.Install()` removes the copies on every error (the `'earlier` test dropped) -> `ci/install-tier.sh --rules` red on "broken: the failed reload removed the copies".
- mutation: the E-96 row removed (and the E-100 row, the `Root` phrase, the bundle line of section 3) -> `ci/tests/addendum.test.sh` red on "E-96 is missing" and the others.
- (QA, test renamed in code review) mutation: `python/ocudocket_tools/__init__.py` holds a line (something is registered where tools are found by name) -> `python/tests/test_tree.py` `test_the_plug_in_and_tool_packages_have_an_empty_init` red in `ci/tests/python-unit.test.sh` (re-run in code review); restored with `git checkout`.
- (QA) mutation: `plugins._modules` no longer skips a module whose name starts with `_` -> `python/tests/test_plugins.py` `test_a_module_whose_name_starts_with_an_underscore_is_not_a_plug_in` red; restored with `git checkout`.
- (QA) mutation: `import os` in a new `python/ocudocket/zz_mutant.py` (the lead's AD gate) -> `ci/layers.py check` prints `FAIL AD-1 (a)` naming the file and the import; with the file removed the five rules pass.
- (QA) mutation: `Bridge.TargetPattern` accepts any module (`os:getcwd` passes) -> `ci/install-tier.sh --down` red on "unit tests: 16 classes ... 110 of 110 methods ran (1 failed): OcuDocket.Test.Rules.BridgeTest" (the third AC; the stack was removed, `ci/stack.sh ls` empty); `Bridge.cls` restored with `git checkout`.
- (CR) mutation: `ci/layers.py` with three edits in one run (no `iris` alternative in `PIP`, no `iris.cls` in `PRODUCT_USE`, no wheel check) -> `ci/tests/layers.test.sh` red on exactly the three matching mutants: "a Python file calls a product class", "the IRIS build of the package installer in a Dockerfile" and "a wheel in the tree". Restored with `cp`, byte-identical.
- (CR) mutation: `ci/steps.py` `step_value` reads only a quoted value -> `ci/tests/steps.test.sh` red on "a class names a step that does not exist, without quotes" and "an area names its step without quotes". Restored with `cp`.
- (CR) mutation: a `python/ocudocket/warnings/zz_broken.py` with step `back-test` and no `detect` -> `test_plugins.py` `test_every_shipped_plug_in_keeps_the_contract_with_every_step_on` red (and `test_the_real_groups_hold_no_plug_in`). The file was removed afterwards.
- (CR) mutation: `Status.Features` pushes in arrival order with no union, and `Config.ReleaseSteps` returns empty, in one run that each check tells apart -> `ci/install-tier.sh --rules` red on "steps: with the steps recorded the features are ['status', 'zz-soft', 'soft-goods', 'zz-soft-two', 'soft-goods', 'zz-later', 'zz-probe']" (unsorted, `soft-goods` twice: the first mutation), and on "release/steps: after the reload the recorded steps are 'RES steps 0'", the stale features row and the recovery row (the second mutation). `ci/stack.sh ls` empty afterwards; restored with `git checkout`.
- (CR) mutation: `Bridge.TargetPattern`'s function part allows a leading `_` -> `ci/install-tier.sh --down` red on "unit tests: 16 classes, 16 test cases (1 failed), 110 of 110 methods ran (1 failed): ... OcuDocket.Test.Rules.BridgeTest" (the private `ocudocket.plugins:_modules` target runs). Restored with `cp`; `ci/stack.sh ls` empty.

(QA) tests added: `python/tests/test_tree.py` (new); `python/tests/test_plugins.py` (four tests added: an underscore-led module, a package inside a group, a module that is not valid Python, a kind with digits).

Shared surfaces:
- the status call's `features` (`StatusTest`, `AreaTest`, `final_check`, `--stack`);
- the ObjectScript plug-in fixtures (`AreaTest`, `CatalogTest`), which need `Step`;
- `Installer.Install()`'s order (`InstallerTest`);
- `module.xml`'s copies, the Dockerfile's sources and the install job's steps (`package-files.test.sh`);
- the `--ipm` nothing-remains lists;
- `^OcuDocket.Config` (new key `steps`; tests that save and restore it);
- the static-checks lines (`static-checks.test.sh`);
- the machine's `ocd-*` count (one `rules` stack).

Every test added or changed passes on a fresh environment, in either order. Destructive checks run only on stacks that `ci/stack.sh` starts and the tier removes. Nothing destructive runs on slot A.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** Python skeleton for 3.12 (plug-in scan, boundary conversion, CSV and tables readers, tier 1 tests); the step switch (`Config.Steps/IsOn/Record`, `Step` parameter, step filter in `Subclasses.ByPrefix`); `OcuDocket.Rules.Bridge` (`Call`, `Tool`, `Plugins`, `Features`); the status call's `features` as the union; the installer's copies, `RemoveStale`, `CheckPlugins` and `RemoveCopies`; `module.xml`, `Dockerfile` and workflow changes; `ci/layers.py`, `ci/steps.py` and their mutant tests; `install-tier.sh --rules`; addendum rows E-96 to E-100.

**Files changed.**
- `python/ocudocket/`, `python/ocudocket_io/`, `python/ocudocket_tools/`, `python/tests/`: the packages and tier 1 tests.
- `src/OcuDocket/Core/{Config,Subclasses}.cls`, `Api/{Area,Status}.cls`, `Text/{Catalog,Common,Shell}.cls`, `Product/Dataset.cls`: the step switch and features.
- `src/OcuDocket/Rules/Bridge.cls`, `Ops/Installer.cls`: the bridge and the install steps.
- `src/OcuDocket/Test/**`: new `SubclassesTest` and `BridgeTest`; changed `ConfigTest`, `InstallerTest`, `AreaTest`, `CatalogTest`, `StatusTest`, `ConfigEnv`, `ClassFixture`.
- `ci/layers.py`, `ci/steps.py`, `ci/static-checks.sh`, `ci/install-tier.sh`, `ci/tests/{layers,steps,python-unit,package-files,static-checks,addendum}.test.sh`: scans and tiers.
- `module.xml`, `Dockerfile`, `.github/workflows/ci.yml`, the architecture addendum.

**Review.** Four layers, 35 findings, grouped in 21 rows. Patched: 7 medium (Prune source guard, kept-copies check after a failed reload, step-pinned off-step tests, container re-create check, `sourceClass` scan, off-module marker, StatusTest sort comparator) and 3 low. Deferred: 3 low (float arguments, large results, tables reader value types). Rejected: 11 rows, reasons in the triage log.

**Follow-up review recommended: true.** Seven medium patches landed in a first pass. Unverified risk: the `sourceClass` rule (c) has not met a real BI cube yet, and the `Prune` guard has run only against the copy targets of this package.

**Verification.** Every `ci/tests/*.test.sh` and `ci/static-checks.sh` pass. Slot A (`ocudocket-slot-a`, IRIS 2026.1): `src` loaded and compiled; `SubclassesTest`, `ConfigTest`, `CatalogTest`, `InstallerTest` pass through `DebugRunTestCase` with a temporary folder, `^UnitTestRoot` as found. On trees built from the working tree: `--rules` (21 checks, about 119 s), the default run with `--down` (80 checks, 110 methods in 16 classes), `--ipm clean`, `--ipm manifest`, `--ipm other` and `--stack` pass; `ci/stack.sh ls` shows no stack afterwards. Mutations observed red and reverted are listed in `## Verification`.

**Residual risks.** Public text new in this story (plug-in contract errors, the unknown-step message, the `failed` line prefix) is listed in the veto items. The status call needs the copied Python packages, so `StatusTest`, `AreaTest` and `BridgeTest` run on stacks only. Slot A was not used for installer steps.
