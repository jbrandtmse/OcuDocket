---
title: 'Install with the second dataset by one setting'
type: 'feature'
created: '2026-12-13'
status: 'done'
baseline_revision: '289e3e62fc5f43602c5dff25685c904e00f02461'
baseline_commit: '289e3e62fc5f43602c5dff25685c904e00f02461'
review_loop_iteration: 0
followup_review_recommended: true
context: []
warnings: [oversized]
deferred: []
---

<intent-contract>

## Intent

**Problem:** The committed generated dataset `data/second/` (seed 1, snapshot date 2026-12-11, no `expected/` folder) cannot be installed. The Docker image leaves out its CSV files (`.dockerignore` has `data/**/*.csv`), and the install's fetch refuses a manifest with no `source` ("it has no source"). Nothing tells the installing person that the figure comparison did not run, and nothing tests the install, the decision list, the task checks or the reset on that dataset. Three ledger items on the next-expiring call and guide step 6 (DW-137, DW-166, DW-167) must land before another dataset installs.

**Approach:** `OCUDOCKET_DATASET=second` installs it through the same installer path:
- The fetch step takes a generated dataset's listed files from its own folder.
- The image carries `data/second/*.csv`.
- The figure step prints one plain `CHECK` line when the dataset has no `expected/` folder.

A new install-tier case installs `second` from a release tree on a bare container and checks every AC over the API, a browser spec and the README's own blocks. It also runs the generator inside the instance against the committed folder. A new README part says how to generate a dataset and how to install with `second`. The DW-137, DW-166 and DW-167 fixes are small and land in the same pass.

## Boundaries & Constraints

**Always:**
- One setting: `OCUDOCKET_DATASET=second` (in `.env`) picks the dataset. `Config.Dataset()` and `Config.AsOf()` (as-of = the manifest's `snapshotDate`, 2026-12-11) are unchanged. The installer runs the same steps (`Installer.Install`: Record, Decide, Held, CheckFigures, RunDeclarations, Load, CompareFigures).
- Generated dataset (fetch side), same shape as `ci/dataset.py` `generated()`:
  - the manifest keys are exactly `name, snapshotDate, horizon, generator, files`, in that order, with no `source`;
  - `generator` is exactly `{tool: "ocudocket_tools.generator", seed: 1-9 digits, no leading zero}`;
  - every `file` is a plain name of letters, digits, `.`, `_` and `-` that ends in `.csv`, with no `..`.
  - For such a manifest, `dataset_fetch.fetch` requests nothing. It copies each listed file from the manifest's own folder into `load/` (the same write and stale-file removal as the sourced path, with `fix_bom` on the `LoadBOM` entry) and returns None. A listed file that is missing or unreadable raises `ManifestError` with plain text naming the file and the folder. Every other manifest with no `source` is refused as today. A sourced manifest is fetched exactly as today.
- Skip line, exactly (a `Parameter` of `OcuDocket.Ops.Figures`): `CHECK The figure comparison is skipped: the dataset {dataset} has no expected/ folder.`
  - It is written once, by `CompareFigures`, only when no figure was compared and the package's `expected/<dataset>/` folder does not exist.
  - A dataset that has an `expected/<dataset>/` folder is compared as today, and never prints the line.
  - `install.sh` shows it with the `CHECK ` prefix dropped, like the row-count lines.
- The row-count lines are the existing `CHECK {table} holds {rows} rows, as {file} says`, one per manifest entry, 17 for `second`.
- Task checks on `second` are "other data": `compared: false`, and `notCompared` is exactly "The README's answers are for the supplied dataset as of Friday, December 11, 2026. This screen is on other data, so nothing is compared." (UX-DR95, verbatim). No row carries `expected` or a mark. There is no code change for this (`Marks.Compared`).
- DW-137: the next-expiring call refuses an `asOf` before `1841-01-01` with 400 `invalid-date` (the code exists in `contract/codes.json`). `docs/readme/52-lots.md:20` says so.
- DW-166: the next-expiring answer and task check 2 depend only on the asked part's inventory rows. A row of another part with no expiry, a non-numeric quantity or a fraction never changes them. `Lots.InventoryRows` reads only the four columns the adapter reads. On a bridge error, the bridge's plain error text is written to the event log before the call answers 500 `internal`.
- DW-167: when guide step 6's raw call answers 404 `unknown-part`, the view still reads and shows task check 2 and reports `taskTwoAnswered`. The web writes no sentence of its own (AD-15).
- Public text (the README part, the skip line, the `52-lots.md` line):
  - US spelling. Claims only what the product does. Names no other contest entry.
  - No line that holds "second dataset" or "generated dataset" also holds "checked" or "reviewed", including words like "unchecked" (the `NoClaim` tier 1 test, DW-706).
  - The README claims only that the second dataset installs by one setting and yields its own decision list from the same rules.
- Constant SQL (U-130). Instants come only from `Core.Clock` (AD-3). Tier 2 and install-tier runs happen only on throwaway stacks, one at a time.

**Never:**
- Edit a held file (`held-files.txt`): `ci/install-tier.sh`, `ci/install-tier/lib.sh` and the other held cases, `ci/tests/install-tier-cli.test.sh`, `ci/tests/package-files.test.sh`, `.github/workflows/ci.yml`, `docker-compose.yml`, `python/tests/test_lots_source.py`, `contract/codes.json`, `src/OcuDocket/Flow/**`, `web/src/app/shell/**`, the held tests and `FigureGateTest.cls`. Only the four grant edits under Design Notes are allowed, and only once the lead records the grant.
- Write anything under `expected/`, or edit `data/second/**`, `python/ocudocket_tools/generator.py`, `src/OcuDocket/Rules/**`, `release/steps`, `demo/**`, the Tableau or Superset paths, or planning artifacts.
- Allow CSV files into the image by a wider pattern than `data/second/*.csv`. Let `data/supplied` CSVs in.
- Weaken the AR-15 guard. On an instance that held data before the install, `CheckFigures(held)` still stops when no reference figures exist (the repeat install of `second` included).
- Bind a value in the inventory read (the held `test_lots_source.py` pins it to bind nothing). Filter by part in Python.
- README text that says another seed's dataset installs, or that the second dataset's figures were compared.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Generated fetch | `fetch(data/second, target)` | 17 files in `target/load/`, byte-equal to `data/second/*.csv` (bom after `fix_bom`, a no-op); no `upstream/`; result None; opener never called | none |
| Generated, file missing | a copy of `data/second` with `carriers.csv` moved away | `ManifestError` naming `carriers.csv` and the folder; `load/` untouched | install stops with that plain text |
| Not generated, no source | seed `"01"`, a tool of another name, a `file` holding `/`, or `source` removed from a sourced manifest | refused as today (`... it has no source` or the existing unsafe-path text) | `ManifestError` |
| Sourced fetch | the supplied manifest | exactly as today (every existing `test_dataset_fetch.py` case green) | as today |
| Skip line | `SkipLine("second")` / `SkipLine("supplied")` | the filled line / `""` | none |
| asOf bound (DW-137) | PART001 with asOf `1840-12-31`, `1800-06-01`; `1841-01-01` | 400 `invalid-date`; 200 | coded error |
| Other part's bad row (DW-166) | PART002 row with NULL expiry, or quantity `abc` or `1.5`; ask PART001 | PART001's answer and task check 2 as without the row | none |
| Raw call 404 (DW-167) | the example part's call rejects with `ApiError` `unknown-part` | the check is read and shown; `taskTwoAnswered` reported once; no failure notice | other errors: the failure notice as today |

</intent-contract>

## Code Map

- `src/OcuDocket/Core/Config.cls` (read only):
  - `Dataset()` :130-133 and `AsOf()` :74-82 take the recorded value, else the environment, else the default. `ManifestAsOf` :86-92.
  - `Record()` :225-254 stores the dataset and the as-of date in `^OcuDocket.Config` (part of the saved copy, so a reset keeps both; `ConfigTest.cls:69-80` pins it with `second`).
  - `LiveSteps` :183 reads release/steps plus `OCUDOCKET_STEPS`. `release/steps` is `0`, so tests pass the steps.
- `src/OcuDocket/Ops/Installer.cls:77-135` `Install()` -- the step order. No change.
- `src/OcuDocket/Product/Dataset.cls` (no change expected):
  - `Folder(id)` :43 is `mgr/ocudocket/data/<id>/`. `FilesFolder(id)` :56 is `fetched/<id>/load/`, which the loader reads.
  - `Decide` :313-336 calls `Fetch` :291-307, the bridge to `ocudocket_io.dataset_fetch:fetch`; a `ManifestError` comes back as plain text. It then runs `FirstFileMismatch` on `FilesFolder`.
  - `Load` :345-375 writes `CheckLine` :34 per passed table.
- `python/ocudocket_io/dataset_fetch.py`:
  - `validate` :47-71, whose refusal is at :51-53.
  - `fetch` :173-230: the write-load loop and the stale removal (:216-229) are the part to share with the new generated branch.
  - `fix_bom` :149.
- `ci/dataset.py:103-120` `plain_csv_name`, `generated` -- the sibling predicate (CI only, not in the package).
- `src/OcuDocket/Ops/Figures.cls`:
  - `CheckFigures` :41-64; `NoFiguresDetail` :17 is the AR-15 guard, unchanged.
  - `CompareFigures` :75-99 writes `FigureLine`. Add the skip line after the `compare_steps` call (:91), when `result.compared` is empty.
  - `expected.compare_steps` returns `{"compared": [], "difference": None}` with no file (`python/ocudocket_io/expected.py:158-160`).
- `docker/after-start.sh:71` logs only `^(STEP|CHECK|RESULT) `. `install.sh:170-183` `show_checks` prints `^CHECK ` lines without the prefix. Neither changes.
- `.dockerignore`: `data/**/*.csv` (add the negation after it). `Dockerfile:11` `COPY data/`. `module.xml:11` copies `data/` whole (IPM: ships). `ci/instance-changed.sh` lists `.dockerignore`.
- `src/OcuDocket/Api/Envelope.cls:11-13` gives `asOf`, `asOfText` and `dataset` on every answer. The web header is `web/src/app/shell/app-header.component.html:4-10` (held, read only; it shows the `asOfText` and a `.dataset` span).
- API for the case (base = `.../ocudocket/api`, bearer token from `POST /login`):
  - `GET /v1/status`.
  - `GET /v1/decisions`: `data.groups[].decisions[].uid`, kind = uid prefix before `__`. The five kinds are `shipping-rule`, `stop-buying` (step 2a), `order-short-parts`, `short-today` and `move-suppliers` (step 3).
  - `GET /v1/decisions/{uid}` and `/{uid}/rows`.
  - Task checks: `GET /v1/kpis/task-checks` (tasks 1 and 4), `GET /v1/lots/next-expiring/task-check` (task 2), `GET /v1/humidity/task-check` (task 3).
  - `GET /v1/lots/next-expiring?part=PART001`.
- `src/OcuDocket/Api/Marks.cls:9-31` and `Text/Checks.cls:14` `checks.task.other-data` -- the UX-DR95 line, already pinned by `KpiAreaTest`, `OnTimeCheckTest`, `HumidityTaskCheckTest` and `task-check.spec.ts`. No change.
- `src/OcuDocket/Api/Lots.cls`:
  - `Answer` :95-110; :105 drops the bridge error.
  - `NowOf` :66-80 maps `unknown-part` to the no-lot row.
  - `InventoryRows` :151-157 is `SELECT *`. Use the four-column literal that `Flow/Lists.cls:342` already has: `SELECT uid, productId, quantity, expirationDate FROM SC_Data.ProductInventory`.
  - Add `Include Ensemble` for `$$$LOGERROR`, as `Api/Settings.cls:1,92` does.
- `python/ocudocket_io/next_expiring.py`:
  - `_day` :29-37.
  - `answer` :53-95: invalid-date at :64; :74 `stock.inventory_lots(tables)` reads every row (the DW-166 cause).
  - `instance_answer` :98-102.
- `python/ocudocket/engine/stock.py:39-61` `_lot` raises on a row with no expiry, a bad date or a non-number. Read only (the core stays unchanged).
- `python/tests/test_lots_source.py:105-127` (held): two reads in `Lots.cls`, one string literal, bound counts `[0, 1]`.
- `web/src/app/lots/next-expiring-check.component.ts:82-97` `run`: the raw call at :88, then the check at :89 and the report at :91, with a `catch` that sets `failed`.
  - The `ApiError` precedent is `web/src/app/decisions/approve-press.ts:33`.
  - The tests are `web/src/app/lots/lots.spec.ts:236-256` (the failure loop) and `web/browser/next-expiring.spec.ts:253`.
  - The example part comes from `expected/supplied/2026-12-11/step-1-engine.json` through `web/tools/gen-examples.mjs` (PART001; `data/second` holds PART001 with 5 lots).
- `ci/install-tier/lib.sh` (held, sourced, read only):
  - `pass`/`fail`, `cleanup`, `tree_env` :72, `run_block` :46, `env_value` :54, `http`/`json`/`token` :125-146, `wait_healthy` :583, `in_tree` :568, `stack_field` :554.
  - The row-count helpers :720-804 are hard-coded to `data/supplied`.
- Sibling cases:
  - `ci/install-tier/stops.sh:24-28`: copies the tree, writes `.env` and runs `run_block install`.
  - `ci/install-tier/default.sh:86,445-460`: the container log read, and the README `reset` block with its status checks (reset number +1, `stateVersion` `<resetNumber>-0`, as-of unchanged).
  - `ci/install-tier/settings.sh:35-46` and `on-time.sh:37,58`: Playwright with `OCD_SCREEN_URL`, `OCD_SCREEN_USER` and `OCD_SCREEN_PASSWORD`.
  - `ci/install-tier/decisions.sh:88-89`: `get` and `validate`.
- `ci/tier2/generator.test.sh:28,66-102`: the in-instance `Run` and its `docker compose cp` plus `diff -r` pattern.
- `docs/readme/10-install.md` (`install` block; the `.env` text block), `20-reset.md` (`reset` block) and `70-back-test.md` (part shape, `ci-run` above an `sh` fence).
  - `ci/static-checks.sh:142-149`: every `sh` or `objectscript` fence needs a `<!-- ci-run: name -->` line.
  - `ci/readme.py`: no marker is needed. It fails on an unmarked number of 3 or more significant digits that equals a loaded figure.
  - `ci/release-tree.sh:45-55` assembles `README.md` from the parts in name order.
- `python/tests/test_second_dataset.py:173-202` `NoClaim` -- the wording guard.
- `python/tests/test_readme_backtest.py` -- the sibling of a tier 1 test that reads a README part's block.

## Tasks & Acceptance

**Execution:**
- `python/ocudocket_io/dataset_fetch.py` -- add `generated(manifest)` (the Always shape). `validate` accepts a generated manifest. `fetch` gets a generated branch: it copies each listed file from `manifest_folder` into `load/` and requests nothing, through one helper shared with the sourced path (the write, `fix_bom` for `LoadBOM`, and the stale removal). A missing or unreadable listed file raises `ManifestError("The dataset folder <folder> has no readable file <file> that its manifest lists.")`. Update the docstrings.
- `python/tests/test_dataset_fetch.py` -- new class `GeneratedFetch`, covering:
  - the matrix rows "Generated fetch", "Generated, file missing" and "Not generated, no source";
  - a stale file in `load/` is removed;
  - the opener is never called;
  - agreement: `dataset_fetch.generated` and `ci/dataset.py` `generated` (loaded with `importlib` from the repo path) give the same answer on `data/second`'s manifest and on each mutant manifest.
- `src/OcuDocket/Ops/Figures.cls` -- `Parameter SkippedLine` (the Always text). `ClassMethod SkipLine(dataset) As %String` returns the filled line when `PackageFolder()_"expected/"_dataset` is not a directory, else `""`. `CompareFigures` writes it after the call when `result.compared` is empty, there is no difference and `SkipLine` is not empty. Update the doc comment.
- `src/OcuDocket/Test/Ops/FigureSkipTest.cls` (new, tier 2; sibling `FigureGateTest`):
  - `SkipLine("second")` equals the filled line;
  - `SkipLine("supplied")` is `""`;
  - the parameter text equals the Always text.
- `.dockerignore` -- add `!data/second/*.csv` right after `data/**/*.csv`.
- `python/ocudocket_io/next_expiring.py`:
  - DW-137: an asOf earlier than `1841-01-01` is `invalid-date`. Apply it where asOf is checked (:64), so other `_day` callers keep their meaning.
  - DW-166: `answer` keeps only the asked part's rows (`ProductId == part`) before `stock.inventory_lots`.
- `python/tests/test_next_expiring_answer.py`:
  - DW-137: `1840-12-31` and `1800-06-01` give `invalid-date`; `1841-01-01` gives an answer.
  - DW-166: another part's row with an empty expiry, a quantity `abc` or `1.5` leaves the asked part's answer unchanged, in both the header form and the `instance_answer` form.
- `src/OcuDocket/Api/Lots.cls`:
  - `InventoryRows` uses the four-column constant SELECT.
  - `Answer` writes `$$$LOGERROR("The next-expiring call failed: " _ <the bridge's plain text, ERROR # prefix stripped>)` before it throws `internal` on a bridge error (`Include Ensemble`).
  - The HTTP answer is unchanged.
- `src/OcuDocket/Test/Api/LotsTest.cls`:
  - DW-137: `CodeOf("PART001","1800-06-01","")` and `("PART001","1840-12-31","")` are `invalid-date`.
  - DW-166: insert one `SC_Data.ProductInventory` row of PART002 with a NULL `expirationDate`, then delete it at the end, even after a failure. `Answer("PART001","","",context)` and `TaskCheck` then equal their values without the row.
  - The existing fraction test also asserts that a new event-log error row holds the bridge's text.
  - The `test_lots_source.py` checks stay green.
- `web/src/app/lots/next-expiring-check.component.ts` (and `.html` if needed) -- on a raw call rejected with `ApiError` `unknown-part`, the view skips the call's sentence, reads the check, shows its table and reports `taskTwoAnswered`. Any other error keeps today's failure notice.
- `web/src/app/lots/lots.spec.ts` -- a 404 `unknown-part` case (shows the check, reports once, no notice) beside the failure loop.
- `docs/readme/52-lots.md:20` -- reword the "accepts any date" bullet: asOf takes a real date from `1841-01-01` on, and an earlier date gets `invalid-date`. Per DW-138's reopen condition, it also names the other end: a date so late that the minimum days run past 9999-12-31 gets `invalid-minimum-days`. All other text is unchanged.
- `docs/readme/12-second-dataset.md` (new; text decided in Design Notes) has three parts:
  - Host generation (`ci-run: generate-dataset`), the seed 1 command.
  - The different-seed line (`ci-run: generate-another-dataset`).
  - In-instance generation (`ci-run: generate-in-instance`): `Run("1","2026-12-11")`, then `docker compose cp` into `generated-1`.
  - Install with `second`: a `text` block `OCUDOCKET_DATASET=second` for `.env` before the first install, then the README's `./install.sh`, with what the install prints (the row-count lines and the skip line).
- `python/tests/test_readme_second_dataset.py` (new, tier 1; sibling `test_readme_backtest.py`):
  - It copies `python/ocudocket_tools` into a temporary root, then runs the `generate-dataset` and `generate-another-dataset` blocks word for word with bash there.
  - The seed 1 folder is byte-equal to `data/second`. The other folder's manifest has a seed other than `"1"` and passes `ci/dataset.py` `generated`.
  - The part names the setting `OCUDOCKET_DATASET=second`, seed `1` and the date `2026-12-11`.
  - Its `generate-in-instance` block holds `Run("1","2026-12-11")`.
- `web/browser/second-dataset.spec.ts` (new; siblings `on-time.spec.ts:146`, `warehouse-task.spec.ts:163`, `decisions-api.spec.ts`; reads `OCD_SCREEN_URL`, `_USER` and `_PASSWORD`):
  - Signed in as sam, the header shows "Data as of" with "Friday, December 11, 2026" and the dataset `second`.
  - The decision list shows at least one decision, with server text.
  - With the guide on, each of the four task checks shows its figures, no mark, and the UX-DR95 line verbatim.
  - No response during the spec has status 500.
- `ci/install-tier/second.sh` (new case `--second`; siblings `stops.sh`, `default.sh` and `settings.sh`). In a copy of the tree (`$tree-second`):
  1. `.env` holds `COMPOSE_PROFILES=`, `OCUDOCKET_DATASET=second` and `OCUDOCKET_STEPS=1 2a second-dataset 3`. Then `tree_env` and `run_block install`, with the output kept.
  2. The output holds the 17 row-count lines of `$tree/data/second/manifest.json`, in manifest order. It has exactly one skip line, verbatim, and no `is ..., as ... says` figure line. The container log holds the same lines.
  3. Status: `dataset == "second"`, `asOf == "2026-12-11"` and `asOfText == "Friday, December 11, 2026"`.
  4. Decisions: count at least 1. Each of the five kinds has at least one uid (the API carries no per-kind reason, so a kind with none fails, naming the kind). Every decision's detail and rows answer 200.
  5. The four task checks: `compared` is false, `notCompared` is the UX-DR95 line verbatim, rows are non-empty, and no row has `expected` or a mark.
  6. `next-expiring?part=PART001` answers 200 with a lot (DW-167 on `second`).
  7. The browser spec passes, with exit 0 and no skipped test.
  8. The `generate-in-instance` block runs word for word, and `diff -r generated-1 "$tree/data/second"` is empty.
  9. The README `reset` block runs. Then the reset number is +1, `stateVersion` is `<resetNumber>-0`, the dataset and the as-of date are unchanged, and the decision uids equal the set after the install.
  10. No HTTP call of the case answers 500.

  It prints `second_seconds=`, and its own trap takes the tree down. A local row-count helper reads `second`'s manifest (`lib.sh`'s are hard-coded to `supplied`; see Design Notes).
- The four held-file edits (Design Notes, "Needs held-file grant") -- only after the lead records the grant in `## Spec Change Log`.

- 2026-12-13 (lead): HELD-FILE GRANT recorded (orchestrator, option (a)), exactly these plain-union additions in Epic 33's held files and nothing else in them: `ci/install-tier.sh` (the `--second` flag, its case and the one-case sum, as Design Notes lists); `ci/tests/install-tier-cli.test.sh` (`second` in `cases` and the usage text, one `ok` row, "nineteen" -> "twenty"); `.github/workflows/ci.yml` (one `bash ci/install-tier.sh --tree "$TREE" --second` step in `install-probes` after `--settings`); `ci/tests/package-files.test.sh:550` (`second` in `modes`). Report the `--second` case's local minutes in the spec. Lead also added three items (DW-705 reopened by the Planner; U-240 A-4 now that Epic 32 merged; DW-138 re-owned here). Epic 32 merged into this branch at d55fbce2.

**Acceptance Criteria:**
- Given a release tree whose `.env` names `OCUDOCKET_DATASET=second`, when `./install.sh` runs on a bare Docker host, then it ends healthy, prints the 17 row-count checks of `second`'s manifest as each passes, and prints exactly one line "The figure comparison is skipped: the dataset second has no expected/ folder." and no figure line (install tier).
- Given the supplied dataset, which has `expected/supplied/`, when it is installed, then its figures are compared as before and no skip line is written (`FigureSkipTest`; the existing default install-tier case unchanged).
- Integration (Rule 1): given the instance's `Dataset.Decide` and `Load`, when they install `second`, then `dataset_fetch.fetch` copies the listed files from `data/second/` with no request, and the loader's tables hold the manifest's rows (install tier). Given a generated folder with a listed file missing, the fetch raises a plain `ManifestError` naming it (tier 1).
- Given the install has finished, when Sam signs in, then the header shows "Data as of" with Friday, December 11, 2026 and the dataset `second`, and the decision list shows at least one decision. Each of the five kinds lists at least one decision, and no call answers 500 (install tier and browser spec).
- Given the four task checks with the guide on, when they open on `second`, then each shows its figures, compares nothing and shows the UX-DR95 line verbatim (API and browser spec).
- Given `second` is installed, when the README's reset runs, then the list starts fresh (`stateVersion` `<n>-0`) on the same dataset, as-of date and decisions (install tier).
- Given the installed instance, when the README's in-instance generation block runs for seed 1, then its output equals `data/second/` byte for byte (install tier).
- Given `docs/readme/12-second-dataset.md`, when `ci/readme.py check`, `ci/static-checks.sh`, the tier 1 README test and `NoClaim` run, then all pass. Its host blocks make `data/second` for seed 1 and a different-seed dataset, and its text makes no claim beyond the Always rule.
- DW-137: given asOf `1840-12-31` or earlier, when the next-expiring call runs, then it answers 400 `invalid-date`, and `52-lots.md` says so (tier 1, tier 2).
- DW-166: given another part's inventory row with no expiry or a non-numeric quantity, when the next-expiring call or task check 2 runs for PART001, then the answer is unchanged. On a bridge error, the event log holds its text (tier 1, tier 2).
- DW-167: given the raw call answers 404 `unknown-part`, when guide step 6's view runs, then it shows task check 2 and reports `taskTwoAnswered` (web unit test).


- [ ] DW-705 (reopened by the Planner, 2026-12-13, extends U-243): the generator (`python/ocudocket_tools/generator.py`) ALSO keeps the supplied basket recipes (which parts go in each basket, PROD001-PROD008) and each part's supplier(s); recipe quantities may vary only within the supplied recipes' range; orders, stock, lots, shipments, demand, prices, quantities and dates stay generated from the seed. Red first: add a tier 1 pin (every generated basket's parts and every part's suppliers equal the supplied mapping, read from the supplied dataset as `python/tests/test_order_short_parts_catalog.py` reads it; quantities inside the supplied range), show it RED on the current generator, then fix. Regenerate `data/second/` (seed 1, 2026-12-11; never hand-edit). Re-run and record: each of the five kinds raises a decision (or states its own no-decision reason) on `data/second`, no call answers 500 (the install-tier case covers the call side), DW-602 and U-209 still hold (`python/tests/test_second_dataset.py`). Public text (README part, generator docstring): the second dataset has "the same catalog of parts, baskets, recipes and suppliers, with its own orders, stock, shipments, demand, prices and dates".
- [ ] U-240 A-4 (Epic 32 retro A-4; Epic 32 has merged): extend `python/tests/test_part_names.py` to `data/second` (its parts hold catalog words, `.one`/`.many` equal across both kinds and equal the dataset's name), and record whether DW-647's reopen condition is met on `data/second` (a short-today part with no catalog words); if it is, reopen DW-647 in the spec's notes for the lead.
- [ ] DW-138 (re-owned to this story by the orchestrator): the DW-137 reword of `docs/readme/52-lots.md:20` names both calendar ends (DW-138's `reopen_if`); the lead closes DW-138 with this story.
**Review patches (pass 1; apply each with the smallest change; then run only the tests that cover the edited files):**
- P1 `ci/install-tier/second.sh`: before the README `reset` block, flip the case's tree `.env` (and the value the container sees, if the case can) from `OCUDOCKET_DATASET=second` to `supplied`, so `Config.Dataset()` can only answer `second` from the saved copy; keep the dataset and as-of checks after the reset. Run the AC 6 mutation (in the stack's copy only: make `Config.Dataset()` prefer the environment), observe red, revert, and write its `mutation:` line.
- P2 `ci/install-tier/second.sh`: the no-500 tally fails on any recorded code >= 500 or `000`, not only `500`; the browser-spec check also requires the Playwright output to report `2 passed`; a task-check row whose `now` figure is numeric 0 is not treated as missing (test `is None`/empty string, not truthiness); and the "every HTTP call" wording says which calls are counted (`second_get` calls).
- P3 `ci/install-tier/second.sh`: one more recorded mutation for the API-side checks of AC 4 and 5 (for example, the stack copy's task check answers `compared: true`, or the `notCompared` text changed), run on the stack's copy, observe red, revert; write the `mutation:` line(s). Combine mutations in one run only if each one's red line is distinct. Record the `--second` minutes of the last green run in `## Auto Run Result`.
- P4 `python/tests/test_dataset_fetch.py` (`GeneratedFetch`): each mutant carries its expected boolean (all False; the original True) and the test asserts `generated(body) is expected` as well as agreement with `ci/dataset.py`. Mutation line: loosen `..` or the seed-digits check in `dataset_fetch.py` only, observe red, revert.
- P5 `src/OcuDocket/Test/Api/LotsTest.cls`: the `ErrorsLogged` assertion counts only the entry that starts with "The next-expiring call failed: " (write the text match as the bridge text it expects) and does not depend on other `ERROR #` rows written by other processes. Run `OcuDocket.Test.Api.LotsTest` alone on ONE fresh stack and tear it down.
- P6 `src/OcuDocket/Test/Ops/FigureSkipTest.cls` doc comment and the spec `## Verification` planned-mutation line for the skip `Write`: state truthfully that `SkipLine` is pinned by `FigureSkipTest` and the `Write` in `CompareFigures` by the install-tier case.
- P7 `docs/readme/52-lots.md:24`: the `invalid-date` clause no longer says only "a date that is not YYYY-MM-DD"; it names the 1841-01-01 lower bound as line 20 does. Run `python3 -I ci/readme.py check`.
- P8 `python/tests/test_readme_second_dataset.py`: the test named `...four_blocks_in_order` is renamed and its docstring corrected to say three blocks.
- P9 `web/browser/second-dataset.spec.ts`: the `runCi(root, 'catalogs.py', ...)` call moves out of module load (into the test or a `beforeAll` that runs only when the spec is not skipped), so a default Playwright discovery does not run it. If the sibling specs do the same at module load, leave it and say so.

### Review Findings

Code review 1 (2026-12-13, full: blind-hunter, edge-case-hunter, verification-gap, acceptance-auditor; 41 raw findings; 18 entries kept after grouping (2 decision, 12 patch, 4 defer), 19 rejected).

- [x] [Review][Decision] The README part says more than the two U-238 claims ("fetches nothing", "byte for byte", the as-of date, "the task checks ... compare nothing") — resolved: keep (by-design). Each statement is true and pinned (`test_readme_second_dataset.py`, the `--second` case), none calls the figures checked or reviewed (AD-21 (c)), and most are the Design Notes text the lead took in the veto window. For the lead's veto window.
- [x] [Review][Decision] The README part does not say that the setting is read at the first install only, or how an installed instance changes dataset (`.env.example` names only `supplied`) — resolved to defer, `decision-pending` (DW-718): public text with a destructive command (`docker compose down -v`), the owner's call.
- [x] [Review][Patch] (medium) AC 6: the reset checks cannot show that the list starts as captured: nothing changes between the install and the reset, and the post-install `stateVersion` line compares the value with itself [ci/install-tier/second.sh:220-222, 354-360]
- [x] [Review][Patch] (medium) AC 2: no test runs `CompareFigures` for a dataset that has its `expected/` folder, so a Write that skipped `SkipLine` would print the line on every supplied install unseen [src/OcuDocket/Ops/Figures.cls:103-107; src/OcuDocket/Test/Ops/FigureSkipTest.cls]
- [x] [Review][Patch] (low) The integration AC's "with no request" has no install-tier check [ci/install-tier/second.sh]
- [x] [Review][Patch] (low) `GeneratedFetch` has no case for a failed write or stale removal in `load/` on the generated branch [python/tests/test_dataset_fetch.py]
- [x] [Review][Patch] (low) `FigureSkipTest`'s doc comment says two tests write nothing (three of four do) and says the install-tier pin twice [src/OcuDocket/Test/Ops/FigureSkipTest.cls:1-6]
- [x] [Review][Patch] (low) Comments the generated branch left untrue: the `Dataset` class comment and `Fetch()`, and the `fetch` docstring's "a network or file error never raises" [src/OcuDocket/Product/Dataset.cls:1-7,287-290; python/ocudocket_io/dataset_fetch.py:255-263]
- [x] [Review][Patch] (low) The README part says the install "prints a line for each file as it loads it"; `Dataset.Load` writes one row-count line per table after the load [docs/readme/12-second-dataset.md:26]
- [x] [Review][Patch] (low) The browser spec fails only on status 500, not on other 5xx [web/browser/second-dataset.spec.ts:70,105]
- [x] [Review][Patch] (low) `assertEqual(date.max.isoformat(), "9999-12-31")` cannot fail [python/tests/test_readme_lots_calendar_ends.py:43]
- [x] [Review][Patch] (low) An `assertIn` that follows an exact equality of the same block cannot fail [python/tests/test_readme_second_dataset.py:74]
- [x] [Review][Patch] (low) `SecondDatasetPartNamesTest` hard-codes 21 minimum days instead of the engine's default [python/tests/test_part_names.py:25,99]
- [x] [Review][Patch] (low) Rule 2: `dataset_fetch.generated` repeats `ci/dataset.py`'s predicate with a weak reason (`ci/dataset.py` already imports `dataset_fetch` for `validate` and `fetch`, and its docstring calls `generated()` "the one predicate"); `ci/dataset.py` now asks `dataset_fetch` [ci/dataset.py:103-120; python/ocudocket_io/dataset_fetch.py:56-61]
- [x] [Review][Defer] (medium, unverified) The second dataset is installed and checked only with steps `1 2a second-dataset 3` and no Superset; the health view, soft goods and back-test plug-ins never run on `data/second` [ci/install-tier/second.sh:158] — deferred: DW-719 `escalated`; settled by an install of `second` with the release's step list and Superset on, and no call answering 5xx
- [x] [Review][Defer] (medium) `install-probes` `timeout-minutes` (127) and its sizing comment carry no term for `--second` [.github/workflows/ci.yml] — deferred: held file (grant: the step only); occurrence on DW-663 (Story 33.4)
- [x] [Review][Defer] (low) `install-tier-cli.test.sh` says "the twenty case files"; `cases` holds 21 (the old "nineteen" was already one short) [ci/tests/install-tier-cli.test.sh:12,159] — deferred: held file beyond the grant; DW-720 `wontfix-accepted`
- [x] [Review][Defer] (low) The 1841-01-01 bound is not in `contract/lots.json`, `mcp/src/tools.ts` or the `invalid-date` message — deferred: occurrence on DW-713, closed `wontfix-accepted` (shared public text)

**Rejected:**
- `validate` does not accept a generated manifest as the task wording says (auditor) — false: `fetch` behaves as the Always rule says, and `validate` accepting it would let `demo/dataset.py check` (never edited here) reach `entry["path"]` and fail with a KeyError.
- `--second` in the held CLI test's header line 5 is outside the grant (auditor) — false: the Design Notes request that the grant (option (a)) answered lists "the header (:5)"; it is a plain-union addition to a comment.
- `ErrorsLogged` matches "contains", not "starts with" (auditor) — low: the ID mark and the call's own words scope it; the fix needs a new parameter and another stack run.
- The README's one-line `.env` does not turn the decision steps on (auditor, gap) — low, already rejected in pass 1: AD-23, `release/steps` is raised at the release.
- AC 1 and AC 4 sub-clauses have no mutation line of their own (gap) — false: Rule 19 asks one demonstrated mutation per AC; AC 1 and AC 4 each have recorded ones.
- The 5xx tally can never be the only red check (gap) — false: a second guard, not a defect.
- A failed copy into `load/` gives `FetchFailedMessage` with an empty URL and names github.com (gap, blind, edge) — low: it needs a full or read-only volume during the install; the fix adds a problem kind and a public message (`wontfix-theoretical`: real if an install of a generated dataset meets such a volume).
- The QA files are untracked (gap) — false: the lead commits them; Python discovery and `ci/tier.sh` find them.
- The catalog sentence leaves out the drawn recipe quantities (blind) — the Planner's DW-705 ruling fixes the phrase as the public text.
- The README blocks leave `data/seed-2` and `generated-1` in the checkout, and a second `docker compose cp` nests (blind, edge) — low, already rejected in pass 1: `.gitignore` is held; the commands are the lead's text.
- `SecondDatasetPartNamesTest` repeats `test_second_dataset.PartNames` (blind) — by-design: U-240 A-4 asked for `test_part_names.py` to cover `data/second`.
- `HostBlocks` links another Python as `python3.12` when it is missing (blind) — low, already rejected in pass 1.
- `next_expiring` filters on `ProductId`, so `stock.inventory_lots`' "one place that knows the columns" is untrue (blind) — by-design: the spec puts the filter there and keeps `stock.py` read-only.
- Changing only the seed in the host command overwrites `data/second` (edge) — low: the README gives the full command for another seed; a guard adds complexity.
- An `unknown-part` answer with a status other than 404 (edge) — false: `ErrorWriter` maps `unknown-part` to 404 only.
- A translated status text keeps its "ERROR #" prefix in the event log (edge) — low: the image's message catalog is English.
- Early exits of the case write no `second_seconds` to the step summary (edge) — low: a failed run's time is not used; a helper adds complexity.
- An `expected/<dataset>/` folder with no file for the as-of date prints no line (edge) — the Always rule prints the line only when the folder is missing; already rejected in pass 1.
- `install.sh`'s header says it prints "each dataset check that passed" (blind) — `install.sh` is a shared file whose existing lines stay; `show_checks` prints the skip line as one of its `CHECK` lines.

## Spec Change Log

- 2026-12-13 (implement stage): AC 6 restated. `stateVersion` after the reset equals `<new reset number>-<change number read right after the install>`, not `<n>-0`: with the case's steps the install leaves the change number at 3, a restore keeps it (measured on a stack). The dataset, as-of date and decision uids are unchanged as before. For the lead to confirm.
- 2026-12-13 (lead): HELD-FILE GRANT recorded (orchestrator, option (a)): exactly the four plain-union additions listed in the Tasks section (`ci/install-tier.sh`, `ci/tests/install-tier-cli.test.sh`, `.github/workflows/ci.yml`, `ci/tests/package-files.test.sh:550`) and nothing else in those files. Every other file in `held-files.txt` stays untouched (`ci/install-tier/lib.sh` included: the case's row-count helper is a local copy). Epic 32 merged into this branch (d55fbce2): `python/tests/test_part_names.py` exists.

## Review Triage Log

### 2026-12-13 - Review pass 1
- verdicts: 51 findings (blind 12, edge 16, gap 5 + 4 other, intent 5 readings; counted by claim) - routes below
- findings:
  - `[medium]` `[patch]` AC 6 reset check cannot fail for a dropped saved dataset; no mutation line (gap) - P1
  - `[medium]` `[patch]` API-side checks of the case have no mutation line (gap) - P3
  - `[low]` `[patch]` `generated()` agreement test pins agreement, not strictness (gap) - P4
  - `[medium]` `[patch]` `LotsTest` `ERROR #` count not scoped to its own entry (blind, gap) - P5
  - `[low]` `[patch]` `FigureSkipTest` doc and the skip-Write mutation line overstate the class's reach (gap) - P6
  - `[low]` `[patch]` `52-lots.md:24` still says `invalid-date` is only for a malformed date (blind) - P7
  - `[low]` `[patch]` README test name says four blocks, asserts three (blind) - P8
  - `[low]` `[patch]` no-500 tally passes 000/5xx; no `2 passed` check; numeric 0 figure; "every call" wording (edge, gap) - P2
  - `[low]` `[patch]` browser spec runs `catalogs.py` at module load (gap) - P9
  - `[low]` `[reject]` README one-line `.env` versus the case's `OCUDOCKET_STEPS` (blind): `release/steps` is set by the release; the README text is the lead-prescribed wording and the supplied install behaves the same; residual risk noted
  - `[low]` `[defer]` message and contract text for `invalid-date` do not name the lower bound (blind) - catalog text is outside this story's footprint; routed in `deferred:`
  - `[low]` `[reject]` untracked `data/seed-2`/`generated-1` folders, `generated-1` re-run nesting (blind, edge): `.gitignore` is held; the owner-prescribed commands
  - `[low]` `[reject]` Python 3.12 not enforced in the README host-block test (blind): the generator is deterministic across versions and the block compares bytes
  - `[low]` `[reject]` `InventoryRows` logs nothing on negative SQLCODE (blind): pre-existing, outside DW-166
  - `[low]` `[reject]` `unknown-part` handling tests only the code, quiet view (blind, edge): AD-15 and the screen lint forbid reading status and writing a sentence; the spec says so
  - `[low]` `[reject]` generated manifest value checks, symlinks, duplicate files, partial write (blind, edge): parity with `ci/dataset.py`'s predicate by spec; repo-controlled input
  - `[low]` `[reject]` `second.sh` redaction too wide; uid with spaces; locale sort; hard-coded `MINIMUM_DAYS` (blind, edge): cosmetic, unreachable
  - `[low]` `[reject]` skip line absent when the folder exists but nothing is compared (edge): by the spec's Always rule (printed only when the folder does not exist)
  - `[low]` `[reject]` `stateVersion` `<n>-0` not asserted (edge, gap): measured unreachable with the case's steps (change number 3 survives a restore); AC restated in Spec Change Log
  - `[low]` `[reject]` `$$$LOGERROR` could throw; log flood; multi-line error prefix; context as-of before 1841 (edge): theoretical or by-design
  - `[low]` `[defer]` the "gave no answer" log branch has no test (gap): needs a bridge stub; routed in `deferred:`
  - `[none]` `[reject]` intent audit (descriptive): reading R1 implemented; DW-167 is pinned in the unit spec and the case's PART001 call by the spec's own design

## Design Notes

**Lead notes (binding; added by the implement stage from the dispatch prompt):**
- Order: do DW-705 FIRST (red-first pin, fix, regenerate `data/second` with the generator, never by hand). The install-tier case and the README part must describe the regenerated folder. Then U-240 A-4 (extend `python/tests/test_part_names.py` to `data/second`; DW-647 note), then the rest.
- DW-138: the `52-lots.md:20` reword names both calendar ends.
- Public text: the README part says the second dataset has "the same catalog of parts, baskets, recipes and suppliers, with its own orders, stock, shipments, demand, prices and dates", that it installs by one setting (`OCUDOCKET_DATASET=second`) and yields its own decision list from the same rules; it gives the exact generator host command, seed 1 and one line for another seed. Never the words "checked" or "reviewed" near "second dataset" or "generated dataset" (the `NoClaim` test, DW-706). US spellings.
- Stacks: the install-tier case starts its own throwaway project (`ocd-it-*`); tier 2 classes run on ONE `ci/stack.sh` stack at a time; tear each down; `docker compose ls -a | grep -E 'ocd-epic-21|ocd-it'` must show none of yours at the end. Run the `--second` case once in the foreground (split per case if needed) and record its minutes in this spec under `## Auto Run Result` (Epic 33's Story 33.4 counts them).
- ObjectScript: read `.claude/rules/iris-mcp-objectscript-pre-write.md` first. Dev slot D (`ocudocket-slot-d`, namespace `SC`, check `iris_server_info`) for any MCP look only; tests do not run on the slot.
- Held files: only the four grant edits; everything else in `~/git/contests/contest-50/OcuDocket/.worktrees/.coordination/epic-21-prompts/held-files.txt` stays untouched.

**Governing ADs:**
- AD-12 and AR-15/AR-25: one installer path; the dataset and the as-of date are in the saved copy; the repeat-install guard is unchanged.
- AD-17: `.env` reaches the installer as an `OCUDOCKET_` value; the IPM package already copies `data/`.
- AD-21 (c): no `expected/` folder means no comparison, said in one plain line; an automated five-kinds and no-500 check; no text calls the figures checked.
- AD-22: tiers 1 and 2, the browser spec and the install tier.
- AD-23: steps are passed with `OCUDOCKET_STEPS`, and `release/steps` stays `0`.
- AD-1: the rules core is unchanged; `ocudocket_io` is the crossing.
- AD-14: the existing `invalid-date` code is reused.
- AD-15: the web adds no sentence.
- AD-3 and U-130: constant SQL.

**Decided in-stage:**
- The install path: a generated branch in `ocudocket_io.dataset_fetch.fetch`, which copies into `load/`. It is not an ObjectScript `FilesFolder` switch, so `Decide`, `FirstFileMismatch` and `Load` stay one path for both datasets.
  - Rule 2: `generated()` repeats `ci/dataset.py`'s predicate, because `ci/` is not in the package and `ocudocket_io` must not import it. A tier 1 test pins that both agree.
  - The copy goes through `fix_bom` like the sourced bill of materials (a no-op on the generated one), to keep one write path.
- Skip line wording (public, veto window for the lead): `CHECK The figure comparison is skipped: the dataset {dataset} has no expected/ folder.` A `CHECK ` prefix is needed for `after-start.sh:71` and `install.sh` to show it.
- README part `docs/readme/12-second-dataset.md` (public, veto window): heading "## A second dataset".
  - It says the repository holds a dataset made by the dataset generator from seed `1` with snapshot date `2026-12-11`, in `data/second/`.
  - Host command, run from the repository's folder with Python 3.12: `cd python && python3.12 -B -c 'from ocudocket_tools import generator; print(generator.main(["1", "2026-12-11", "../data/second"]))'`.
  - Different seed, one line: the same command with `"2"` and `"../data/seed-2"`.
  - In the instance, after an install: `docker compose exec -T iris iris session IRIS -U SC '##class(OcuDocket.Ops.Generator).Run("1","2026-12-11")'`, then `docker compose cp iris:/tmp/ocudocket-generated/1-2026-12-11 generated-1`.
  - Install: put `OCUDOCKET_DATASET=second` in `.env` before the first install, then `./install.sh`. The install prints a row-count line for each of its files, and one line saying the figure comparison is skipped, because the dataset has no `expected/` folder. The decision list then shows the decisions the same rules give on it.
  - It says nothing about installing another seed's dataset. The image carries only `data/second`'s CSV files, and the AC's claim is only about the second dataset.
  - Story 30.1's Bonus Table cites the host command, seed `1` and `OCUDOCKET_DATASET=second` from this part (U-238 condition 6).
- `OCUDOCKET_STEPS=1 2a second-dataset 3` in the case: `release/steps` is `0`. The five kinds are in steps 2a and 3, and the task checks are in step 1.
- Five kinds or a reason: the API has no per-kind no-decision reason, and on `second` all five kinds raise one decision each (measured in 21.2). The case therefore requires at least one per kind, and a kind with none fails, naming the kind. That is the AC's stronger branch.
- DW-137 also rewords line 20 per DW-138's `reopen_if` ("name both calendar ends"). The lead may resolve DW-138 by this story instead of Story 30.2.
- DW-166: the inventory read keeps its shape and binds nothing (held `test_lots_source.py`). The filter by part is in Python. "Keep the bridge error text" is done as an event-log line; the HTTP answer stays `internal`, with the catalog message.
- DW-167 is unreachable on `second` (PART001 is there, with 5 lots). It is fixed in the view anyway (small) and pinned on `second` by the case's PART001 call.
- Repeat install: a `ci/stack.sh reload` or repeat IPM install on an instance holding `second` stops with `NoFiguresDetail` (AR-15 as written). A reset is a restore, not an install, so AC 6 holds.

**Decided in the implement stage (2026-12-13):**
- DW-705 (done first; red first): `python/tests/test_generator_catalog.py` (new, tier 1) reads the supplied mapping from the host cache and pins, for the seeds and dates 1, 21, 5 and 2: every basket holds the supplied basket's parts; the bill of materials rows equal the supplied rows apart from the quantity; a quantity stays inside the supplied range (1 through 4, measured over all 39 supplied rows); every part is bought from the suppliers of the supplied dataset. In the supplied dataset every one of the 6 suppliers supplies every one of the 16 parts, so that is the mapping the generator keeps (`stocked` is every part for every supplier; the old one-supplier-per-part-group `supplier_of` is gone). It was RED on the old generator (12 failures over 5 tests) and is green after the fix. The generator keeps the 8 recipes as the constant `RECIPES` (the part numbers, supplied order, the packaging added last); the ingredients' quantities are still drawn, from 1 through 4. `data/second/` was regenerated with the generator (seed 1, 2026-12-11), never by hand: 11 of its 17 CSV files and `manifest.json` changed (the 6 master-data files are byte-equal). Measured on it: all five kinds raise exactly one decision each (shipping-rule, stop-buying, order-short-parts, short-today, move-suppliers); DW-602 and U-209 hold (`test_second_dataset.py`, 18 tests); `test_generator.py` (40 tests, five decisions for three seeds) is green. The module docstring and the `RECIPES` comment carry the story's sentence about the catalog.
- U-240 A-4: `python/tests/test_part_names.py` gained `SecondDatasetPartNamesTest` (3 tests): both catalogs word exactly the parts of `data/second`; `.one`, `.many` and `.needed`/`.need` agree across the two kinds and `.one` is the dataset's own name; every part short today on it has short-today words. DW-647's reopen condition is NOT met: the one part short today on `data/second` is PART011, and it has catalog words in both catalogs. DW-647 stays as it is.
- DW-138: `docs/readme/52-lots.md:20` now names both ends: `asOf` takes a real date from 1841-01-01 on, an earlier date gets `invalid-date`, and a date so late that the minimum days run past 9999-12-31 gets `invalid-minimum-days`. The lead closes DW-138 with this story.
- DW-167: `lint-screen.mjs` forbids a comparison with `.status` outside `src/app/shell/`, so the view tests the code only (`error instanceof ApiError && error.code === 'unknown-part'`, the way `approve-press.ts` does); the API sends that code with 404 only. The call's sentence and its "full response" toggle are left out of the view when the call is absent; the check's table shows and `taskTwoAnswered` is reported once.
- `stateVersion` after the reset is not `<n>-0` with this case's steps (deviation from the AC's example): with `OCUDOCKET_STEPS=1 2a second-dataset 3` the install-time commands (recompute, reconcile, listing) already leave the change number at 3 right after the install (measured on a stack: `<n>-3` before and after a restore), and a restore puts the capture's change number back (the `stack.sh` case pins the same). The case therefore asserts the reset number +1 and `stateVersion` = `<new reset number>-<the change number read right after the install>`, which still shows the list starts as captured, on the same dataset, as-of date and decision uids. It is 0 only with step 0 alone, where no decision exists.
- The humidity task check's row `now` can be a plain instant string, not `{text, value}`: the case and the browser spec accept both.
- The browser spec runs only when `OCD_SCREEN_DATASET=second` (the default install tier runs every spec of `web/browser/` against the supplied install; the new spec must skip there). It does not use a `ci/stack.sh` stack (the case installs a tree), so it reads nothing through `ci/stack.sh session`.
- The case's tree copy is `$tree-second` (set as `custom`, so the shared `cleanup` and the case's own trap take the project down). `generated()` in `dataset_fetch.py` repeats `ci/dataset.py`'s predicate; the tier 1 agreement test covers the original and 15 mutant manifests. The generated branch shares one helper (`_publish`) with the sourced path for the write, `fix_bom` and the stale removal. A write failure on a generated copy answers a `{"problem": "fetch"}` result with an empty url, as a stale-removal failure does today.
- Footprint extensions beyond the spec's list (not held): `python/ocudocket_tools/generator.py` and the regenerated `data/second/**` (DW-705, the lead's note), `python/tests/test_generator_catalog.py` (new), `python/tests/test_part_names.py` (U-240 A-4), `web/src/app/lots/next-expiring-check.component.html`. Held-file grant edits made, and nothing else in them: `ci/install-tier.sh`, `ci/tests/install-tier-cli.test.sh`, `.github/workflows/ci.yml` (one step after `--settings`), `ci/tests/package-files.test.sh` (`--second` in the `install-probes` modes). `git diff --stat HEAD -- data ... python/ocudocket_tools` is therefore not empty (`data/second/**` and `generator.py`, by DW-705); `expected`, `src/OcuDocket/Rules`, `src/OcuDocket/Flow`, `release/steps`, `demo` and `docker-compose.yml` show no change.

**Ledger inbox:**
- DW-137: addressed (next_expiring, LotsTest, test_next_expiring_answer, 52-lots.md:20). This story ships the fix, so Story 30.2 does not reword line 20.
- DW-166: addressed (Python filter, the four-column read, event-log text, tier 1 and tier 2).
- DW-167: addressed (the view, lots.spec.ts, the install-tier PART001 call).

**Needs held-file grant** (the lead asks the orchestrator; implement edits these only after the grant is recorded in `## Spec Change Log`; if refused, the lead re-plans, because a new file in `ci/install-tier/` turns the held CLI test red):
- `ci/install-tier.sh`:
  - usage lines 5 and 16: ` | --second` after `--log`;
  - `second=0` beside the other flags (after :39);
  - a `--second)` arm (`second=1`, `shift`, `;;`) after the `--decisions)` arm (:111-114);
  - `+ second` in the one-case sum (:155);
  - `elif [ "$second" -eq 1 ]; then tier_case=second` before the default (after :201).
- `ci/tests/install-tier-cli.test.sh`:
  - `second` in `cases` (:41);
  - the usage text (:51) as above;
  - an `ok` row "--second runs second.sh" like :100;
  - the case count word at :12 and :159 (nineteen to twenty);
  - the header (:5).
- `.github/workflows/ci.yml`: one step `bash ci/install-tier.sh --tree "$TREE" --second` in the `install-probes` job after the `--settings` step (:274-460, timeout 127). It is about 4 minutes (inference).
- `ci/tests/package-files.test.sh:550`: `second` in that job's `modes` list, in the same order.

**Rule 1/2:**
- Consumers: `Dataset.Decide`/`Load` (the install-tier case), the browser spec, and the screen's header and task checks.
- Consumed-by: Story 30.1 (the Bonus Table row cites the part's command, seed and setting).
- Consumes: Story 21.1 `OcuDocket.Ops.Generator` and `generator.main`; Story 21.2 `data/second` and `ci/dataset.py generated`.
- Siblings, as named in the tasks. The case's row-count helper is a local copy of `lib.sh`'s, because `lib.sh` is held and hard-codes `data/supplied`. It is routed for unification when Epic 33 releases `lib.sh` (the lead files it).

**Footprint extensions** (not held, report to the lead):
- Edited: `python/ocudocket_io/dataset_fetch.py`, `python/ocudocket_io/next_expiring.py`, `src/OcuDocket/Ops/Figures.cls`, `src/OcuDocket/Api/Lots.cls`, `.dockerignore`, `web/src/app/lots/next-expiring-check.component.ts` (and `.html`), `web/src/app/lots/lots.spec.ts`, `docs/readme/52-lots.md`, `python/tests/test_dataset_fetch.py`, `python/tests/test_next_expiring_answer.py`, `src/OcuDocket/Test/Api/LotsTest.cls`.
- New: `ci/install-tier/second.sh`, `web/browser/second-dataset.spec.ts`, `src/OcuDocket/Test/Ops/FigureSkipTest.cls`, `python/tests/test_readme_second_dataset.py`, `docs/readme/12-second-dataset.md`.
- Re-read `held-files.txt` before editing. If any of these is held by then, stop with `intent gap: held file`.

**Not this story's:** the demo host's dataset handling (`demo/dataset.py` will now copy a generated dataset rather than refuse it; the demo seeds from `upstream/`, so nothing changes there). The README assembly. Epic 32's `test_part_names.py`.

## Verification

Each command runs in its own foreground call with `timeout: 600000`. `SCRATCH` is the session scratchpad, its files are `e21-3-*`, and ci scripts run with `TMPDIR=$SCRATCH`. `PY` is `python3.12`. At most one stack of this worktree is up at a time: check `docker compose ls -a | grep ocd-epic-21` first, and it is empty at the end. Never `rm -r`.

**Commands:**
- (loop) `cd python && PYTHONDONTWRITEBYTECODE=1 $PY -I -B -m unittest discover -s tests -t . -p '<file>'`, one call each, for `test_dataset_fetch.py`, `test_next_expiring_answer.py`, `test_readme_second_dataset.py`, `test_second_dataset.py` and `test_lots_source.py` -- OK.
- (loop) `python3 -I ci/readme.py check; echo rc=$?` -- rc=0, no FAIL.
- (loop) `cd web && npx ng test --watch=false --include src/app/lots/lots.spec.ts` -- all pass.
- (loop) Tier 2, on one stack: `TMPDIR=$SCRATCH OCD_STACK_ROOT=$SCRATCH bash ci/stack.sh up --name e213` (with `OCD_STACK_CAP=8` only if it refuses at the cap) -- `attempt=1`. Then, one class per call: `printf 'Set ^UnitTestRoot="/tmp/ocd-unit"\nDo ##class(%%File).CreateDirectoryChain("/tmp/ocd-unit/OcuDocket/Test")\nDo ##class(%%UnitTest.Manager).DebugRunTestCase("OcuDocket/Test","<class>","/nodelete")\n' | bash ci/stack.sh session --name e213 SC`, for `OcuDocket.Test.Ops.FigureSkipTest`, `OcuDocket.Test.Api.LotsTest` and `OcuDocket.Test.Ops.FigureGateTest` -- every Test method passes, and the counts equal the method counts. Then `bash ci/stack.sh down --name e213`.
- (once) Release tree of the working tree, in one call, as in spec 21.2 (a temporary `GIT_INDEX_FILE` under `$SCRATCH`, `git write-tree`, then `TMPDIR=$SCRATCH bash ci/release-tree.sh "$SCRATCH/e21-3-tree" --ref "$T" > "$SCRATCH/e21-3-tree.log" 2>&1; echo rc=$?`) -- rc=0, `release-check: ok`.
- (once, after the grant) `TMPDIR=$SCRATCH bash ci/install-tier.sh --tree "$SCRATCH/e21-3-tree" --second > "$SCRATCH/e21-3-second.log" 2>&1; echo rc=$?` -- rc=0, no FAIL. It prints `second_seconds=`. Its `ocd-it-*` project is gone afterward.
- (once) `bash ci/tests/install-tier-cli.test.sh` (after the grant) -- no FAIL.
- (once) `bash ci/tests/python-unit.test.sh > "$SCRATCH/e21-3-python-unit.log" 2>&1; echo rc=$?; grep -E 'FAIL:|ERROR:' "$SCRATCH/e21-3-python-unit.log"` -- PASS. Name any DW-578 flake, and do not fix it.
- (once) `bash ci/static-checks.sh > "$SCRATCH/e21-3-static.log" 2>&1; echo rc=$?` -- rc=0.
- (once) `bash ci/tests/package-files.test.sh` (after the grant) -- no FAIL.
- (once) `git diff --stat HEAD -- expected data src/OcuDocket/Rules src/OcuDocket/Flow python/ocudocket_tools release/steps demo docker-compose.yml` -- empty.

**Shared surfaces:**
- The install's `CHECK` output: `install.sh` `show_checks`, the default and IPM install-tier cases (unchanged for `supplied`), and `InstallerTest` (`FigureLine`).
- The `dataset_fetch.fetch` contract: `test_dataset_fetch.py`, the held `dataset_cache.py`, `demo/dataset.py` and `ci/dataset.py`.
- The inventory read in `Lots.cls`: the held `test_lots_source.py`.
- `LotsTest`, `test_next_expiring_answer.py`, task check 2 (`lots.spec.ts`, `web/browser/next-expiring.spec.ts`) and guide step 6.
- The `docs/readme/` part list: the README assembly, `ci/readme.py`, the `ci-run` rule of `static-checks.sh`, `ci/tests/readme.test.sh`, and any test that counts parts (search for it).
- The install-tier case list: the held CLI test, `ci.yml` and `package-files.test.sh`.
- The image's files (`.dockerignore`, `ci/instance-changed.sh`).
- Every test added or changed passes on a fresh environment, in either order. The tier 2 DW-166 row is deleted even after a failure. The case works in its own tree copy and project.

**Planned mutations (Rule 19).** Back up to `$SCRATCH`, restore with `cp` or `git checkout --`, and confirm that `git status --short` is unchanged.
- AC 1:
  - Drop the `.dockerignore` negation → the install-tier case is red (the install stops on the file rows).
  - Drop the skip `Write` → the case's skip-line check is red. `FigureSkipTest` pins `SkipLine` and the parameter text only; the `Write` in `CompareFigures` is pinned by the install-tier case alone.
- AC 2: `SkipLine` ignores the folder test → `FigureSkipTest` "supplied" is red.
- AC 3: the generated branch makes the opener call → `GeneratedFetch` is red. Raise no error for a missing file → the missing-file test is red.
- AC 4 and 5: set the case's `OCUDOCKET_STEPS` to `1 2a` → the five-kinds check is red, naming the step 3 kinds. In the browser spec, expect `compared` → the spec is red (on the stack's copy only).
- AC 6: in the stack's copy only, make `Config.Dataset()` prefer the environment, and change `.env` before the reset → the reset dataset check is red.
- AC 7: change one byte of the tree copy's `data/second/carriers.csv` before the diff → the generator check is red.
- AC 8: change the seed in the README's host block → `test_readme_second_dataset.py` is red. Add "checked" to a line that holds "second dataset" → `NoClaim` is red.
- DW-137: remove the bound → the new tier 1 and `LotsTest` cases are red (`internal`).
- DW-166: remove the part filter → the tier 1 other-part rows and the `LotsTest` NULL-expiry case are red.
- DW-167: remove the `unknown-part` catch → the `lots.spec.ts` 404 case is red.

**Mutation results (Rule 19, implement stage, 2026-12-13).** Each mutation was applied to a backup-restored copy (host files: `cp`; the release tree and the stack's container: scratchpad copies), observed red, and restored; `git status --short` was the same before and after the host runs.
- mutation: DW-705 pin on the OLD generator (before the fix) -> `test_generator_catalog.py` RED, 12 failures in 5 tests (baskets, bill of materials rows, suppliers); GREEN after the fix. A recipe changed (`(2, 3, 5, 9)` for the first basket) -> basket and bill-of-materials tests red for all four seeds. One supplier per group of parts again -> `test_every_part_is_bought_from_the_suppliers_of_the_supplied_dataset` red for all four seeds.
- mutation: U-240 A-4: the second dataset's part names get a suffix -> `test_part_names.SecondDatasetPartNamesTest.test_both_kinds_name_every_part_of_the_second_dataset_the_same_way_and_by_its_name` red for every part.
- mutation: the generated branch asks the opener (`dataset_fetch.fetch`) -> `GeneratedFetch` red (the opener test and the five tests that pass the fake opener error). No error for a missing file -> the missing-file and the unreadable-file tests red.
- mutation: README seed `1` -> `3` in the `generate-dataset` block -> `test_readme_second_dataset.py` red (the folder is no longer `data/second`; the part no longer names seed 1). "checked" added to a line holding "second dataset" -> `NoClaim` red.
- mutation: DW-137, the bound removed (`Python`) -> `test_next_expiring_answer.RequestValues` red for 1840-12-31, 1800-06-01, 1000-01-01 and 0001-01-01; the same mutation in the stack's copy of `next_expiring.py` -> `LotsTest.TestAnUnknownPartAnInvalidDateAndInvalidDaysThrowTheirCodes` red (two asserts).
- mutation: DW-166, the part filter removed -> `test_next_expiring_answer.OtherParts` red (NULL expiry, quantity `abc`, `1.5` and the empty quantity of another part), and `LotsTest.TestARowOfAnotherPartWithNoExpiryChangesNeitherTheAnswerNorTheTaskCheck` red (the call answers internal). `$$$LOGERROR` removed from `Lots.Answer` (class reloaded in the stack) -> `LotsTest.TestALotWithAFractionOfAUnitAnswersInternalAndIsNeverRounded` red (the new log asserts).
- mutation: AC 2, `SkipLine` ignores the folder test (class reloaded in the stack) -> `FigureSkipTest.TestTheSuppliedDatasetHasItsFolderAndGetsNoLine` red.
- mutation: DW-167, the `unknown-part` catch removed -> `lots.spec.ts` "shows the check and reports taskTwoAnswered once ... (DW-167)" red (1 of 21).
- mutation: AC 1, the `.dockerignore` negation dropped (in the release tree) -> the install-tier case red at once: `install: the README command failed`, with the install's own plain stop "The dataset folder ... has no readable file carriers.csv that its manifest lists." (this also shows the integration AC's missing-file branch on a real install).
- mutation: AC 1, the skip `Write` dropped in `Figures.CompareFigures` (in the release tree) -> the case red, two checks: the output holds the skip line 0 times, and the container's log lacks it.
- mutation: AC 4 and 5, the case's `OCUDOCKET_STEPS` set to `1 2a` -> red, naming the three step 3 kinds (order-short-parts, short-today, move-suppliers).
- mutation: AC 7, one byte of the tree copy's `data/second/carriers.csv` changed -> the case red on `generate: generated-1 differs from data/second` only.
- mutation: AC 4 and 5, browser spec: the README column expected to be filled (the spec expects a compared check) -> the case red on `browser: second-dataset.spec.ts did not run, was skipped or failed` only; the spec file was restored from its backup.
- mutation (review pass 1, P1 and P3, one run on a scratchpad copy of the release tree, both files restored with `cp` and compared): `Config.Dataset()` made to prefer the environment (`Quit ..Env("OCUDOCKET_DATASET", $Get(^OcuDocket.Config("dataset"), ...))`), with the case now flipping the copy's `.env` to `OCUDOCKET_DATASET=supplied` and recreating the container before the reset -> the case red on `reset: the dataset is supplied and asOf 2026-12-11` (the dataset check after the reset). In the same run, `Marks.Check` made to answer `compared: true` -> the case red on `checks: task check 1`, `2`, `3` and `4` (`AssertionError: compared is True`), and, as a consequence, on the browser spec line; those red lines differ from the reset line. Unmutated, the same case is green (31 checks, including `reset: the copy's .env and the recreated container's environment say OCUDOCKET_DATASET=supplied`).
- mutation (review pass 1, P4): the `".." not in entry["file"]` check removed from `dataset_fetch.generated` -> `GeneratedFetch.test_dataset_fetch_and_ci_dataset_give_the_same_answer_on_the_manifest_and_each_mutant` red for the mutant `dot dot`; the seed check loosened (`{0,8}` to `{0,9}` in `SEED`) -> the same test red for `seed 10 digits`. Both restored with `cp`; `git status --short` unchanged; the file's 49 tests green. The test now asserts the expected boolean of each mutant (`none`, `seed 0` and `seed 9 digits` are generated; the other 13 are not) as well as agreement with `ci/dataset.py`.

**QA stage (2026-12-13).** Audit of every AC, matrix row and lead item against its pin: the user-facing surfaces on an install of `second` are asserted by `ci/install-tier/second.sh` (status `dataset`, `asOf`, `asOfText`; five kinds; four task checks `compared: false`, verbatim `notCompared`, no `expected` or mark; `2 passed` of `web/browser/second-dataset.spec.ts`, whose first test reads the header "Data as of", the date and the dataset and whose second reads the muted other-data line of each of the four checks). Three gaps were found and pinned; no other test was changed and `second.sh` was not run again (unchanged).
- (QA) `python/tests/test_readme_lots_calendar_ends.py` (new, tier 1): DW-138 and the "52-lots.md says so" half of DW-137 had no pin on the README text (`test_readme_lots.py` reads neither bound). It pins the bullet's lower end (`1841-01-01`, read from `next_expiring.FIRST_DAY`, with the adapter refusing the day before and taking the day itself), the upper end (`9999-12-31`, `invalid-minimum-days`, with the adapter answering that code for the default days and not for 0 days) and the error bullet's bound. mutation: `52-lots.md` bullet `from 1841-01-01 on` -> `from 1800-01-01 on` -> `CalendarEnds.test_the_bullet_names_the_lower_end_the_adapter_enforces` red; restored with `cp`, `git status --short` unchanged.
- (QA) `python/tests/test_dockerignore_second.py` (new, tier 1): "the image carries `data/second/*.csv`, no wider pattern, no supplied CSV" (AC 1, Never list) had no test except the install itself. It reads `.dockerignore` with Docker's last-match rule: the 17 second CSV files and the manifest are in; supplied, `seed-2`, a third dataset and a nested folder are out. mutation: negation widened to `!data/**/*.csv` -> `test_no_csv_file_of_the_supplied_dataset_is_in_the_image` and `test_no_other_dataset_folder_and_no_nested_folder_lets_a_csv_file_in` red; negation deleted -> `test_every_csv_file_of_the_second_dataset_is_in_the_image` red; restored with `cp`, `git status --short` unchanged.
- (QA) `src/OcuDocket/Test/Ops/FigureSkipTest.cls` gained `TestAHeldInstanceOfTheSecondDatasetIsStillStoppedAndACleanOneIsNot` (tier 2; the class saves and restores the install's record around each test): "the AR-15 guard is not weakened, the repeat install of `second` included" had no test with the dataset recorded as `second`. Run alone on one fresh stack (`ci/stack.sh up --name e213qa`, torn down afterwards): 4 of 4 Test methods pass. mutation: `CheckFigures` stops a held instance only when the dataset is `supplied` (the mutated class loaded in the stack's container only) -> the new test red on both asserts, the other three green; the repository's `Figures.cls` was never edited.

**Code review 1 (2026-12-13).** Each mutation was applied to a backup-restored copy or to a stack's container only, observed red, and restored; `git status --short` was the same before and after.
- mutation: AC 2, `CompareFigures` writes `$Replace(..#SkippedLine, "{dataset}", context.Dataset)` instead of asking `SkipLine` (the mutated class loaded in the stack's container only) -> `FigureSkipTest.TestCompareFiguresWritesTheSkipLineForTheSecondDatasetAndNeverForTheSupplied` red on "supplied: the skip line is written 0 time(s)"; the other four Test methods green (the `SkipLine` pins do not see it). Unmutated, on one fresh stack (`ci/stack.sh up --name e213cr`, torn down afterwards): 5 of 5 Test methods pass.
- mutation: the generated branch given the sourced describe (`entry["path"]`) -> `GeneratedFetch.test_a_load_folder_that_cannot_be_written_is_a_fetch_problem_naming_load_and_never_raises` red (KeyError); the stale-removal `except OSError` in `_publish` narrowed to `KeyError` -> `GeneratedFetch.test_a_stale_file_that_cannot_be_removed_is_a_fetch_problem_naming_it_and_never_raises` (and the sourced `FetchTest` twin) red. Restored with `cp`.
- AC 6, the "starts as captured" half: observed in the review's one `--second` run, not by a second install (the stage runs the case at most once). The minimum days change moved `stateVersion` from `1797189373-3` to `1797189373-4`, and after the reset it is `1797189374-3`; a reset that kept the live state would leave `-4` and turn "reset: stateVersion is <reset number>-3" red. The dataset half keeps its pass 1 mutation (`Config.Dataset()` prefers the environment).
- `--second` case after the review patches: 33 checks PASS, `second_seconds=140` (2.3 minutes; the install itself 110 s). New checks: `fetched/second/load/` holds the 17 CSV files and there is no `upstream/`; the minimum days change is applied and moves the change number. Epic 33's Story 33.4 counts the minutes.

## Auto Run Result

Status: done
Blocking condition: none

**Summary.** `OCUDOCKET_DATASET=second` installs through the same installer path: a generated branch in `ocudocket_io.dataset_fetch.fetch` copies the manifest's listed files, `.dockerignore` carries `data/second/*.csv`, and `CompareFigures` prints one skip line when the dataset has no `expected/` folder. DW-705 (the generator keeps the supplied recipes and suppliers; `data/second` regenerated), U-240 A-4 (`test_part_names.py` covers `data/second`; DW-647's reopen condition is NOT met: the one short-today part, PART011, has catalog words in both catalogs), DW-137 and DW-138 (asOf from 1841-01-01; `52-lots.md` names both ends), DW-166 (part filter, four-column read, event-log text) and DW-167 (the view reads task check 2 on a 404 `unknown-part`) landed. New README part `docs/readme/12-second-dataset.md`, install-tier case `--second`, browser spec, tier 1 and tier 2 tests. The four held-file grant edits were made and nothing else in those files.

**Files changed.** `.dockerignore`; `.github/workflows/ci.yml`, `ci/install-tier.sh`, `ci/tests/install-tier-cli.test.sh`, `ci/tests/package-files.test.sh` (grant edits); `ci/install-tier/second.sh` (new case); `docs/readme/12-second-dataset.md` (new), `docs/readme/52-lots.md`; `python/ocudocket_io/dataset_fetch.py`, `python/ocudocket_io/next_expiring.py`; `python/ocudocket_tools/generator.py` and `data/second/**` (regenerated, DW-705); tests `python/tests/test_dataset_fetch.py`, `test_next_expiring_answer.py`, `test_part_names.py`, `test_generator_catalog.py` (new), `test_readme_second_dataset.py` (new); `src/OcuDocket/Api/Lots.cls`, `src/OcuDocket/Ops/Figures.cls`, `src/OcuDocket/Test/Api/LotsTest.cls`, `src/OcuDocket/Test/Ops/FigureSkipTest.cls` (new); `web/src/app/lots/next-expiring-check.component.{ts,html}`, `web/src/app/lots/lots.spec.ts`, `web/browser/second-dataset.spec.ts` (new).

**Footprint extensions (for the lead).** `python/ocudocket_io/dataset_fetch.py`, `python/ocudocket_io/next_expiring.py`, `src/OcuDocket/Ops/Figures.cls`, `src/OcuDocket/Api/Lots.cls`, `.dockerignore`, the lots web files, `docs/readme/52-lots.md`, `LotsTest.cls`, the edited Python tests, plus `python/ocudocket_tools/generator.py`, `data/second/**`, `python/tests/test_generator_catalog.py`, `python/tests/test_part_names.py` (DW-705 and U-240 A-4).

**Review pass 1.** 9 entries patched (medium: AC 6 reset pin, API-side mutation lines, LotsTest log scope; low: generated() strictness, FigureSkipTest doc, 52-lots line 24, README test name, no-500 tally and `2 passed`, browser-spec module-load (left as the siblings do)); 2 deferred (invalid-date message/contract text; the no-answer log branch); the rest rejected with reasons in the Review Triage Log.

**For the lead.** AC 6 is restated in the Spec Change Log (`stateVersion` equals `<new reset number>-<change number after install>`, not `<n>-0`: the install's steps leave the change number at 3 and a restore keeps it). DW-138 can close with this story. DW-647 stays closed. The `git diff --stat HEAD` check over `data` and `python/ocudocket_tools` is not empty by design (DW-705's regeneration).

**`--second` case, local.** `second_seconds=145` (2.4 minutes) on the last green run (31 checks PASS; the install itself took about 117 s). Epic 33's Story 33.4 counts it. (Inference: the hosted runner is slower than this machine.)

**Verification.** Tier 1 files one by one (`test_dataset_fetch` 49, `test_next_expiring_answer` 33, `test_readme_second_dataset` 9, `test_second_dataset` 18, `test_lots_source` 15, `test_generator_catalog` 5, `test_part_names` 5): OK. `ci/readme.py check` rc=0. `ci/static-checks.sh` rc=0. `ci/tests/python-unit.test.sh`: PASS, 1863 tests, no FAIL or ERROR. `install-tier-cli.test.sh` and `package-files.test.sh`: no FAIL. `lots.spec.ts` 21 pass (implement stage). Tier 2 on one stack, one class per call: `FigureSkipTest` 3/3, `FigureGateTest` 3/3 (implement stage), `LotsTest` 15/15 (after the review patches). The `--second` case green after the patches. `git diff --stat HEAD` for `expected`, `src/OcuDocket/Rules`, `src/OcuDocket/Flow`, `release/steps`, `demo` and `docker-compose.yml` is empty. No `ocd-epic-21` or `ocd-it` project is left.

**Follow-up review recommended: true.** Three medium entries were patched (the AC 6 reset pin, the API-side mutation lines and the LotsTest log scope). The unverified risk: the case's reset now recreates the container after flipping `.env`, and that flow ran green once after the patch.

**Residual risks.** The README says the decision list shows the decisions the same rules give on `second`; the case runs with `OCUDOCKET_STEPS`, and the README's one-line `.env` relies on the release's `release/steps` (currently 0) being raised at release. The DW-578 flake did not appear. No release-readiness item was met.
